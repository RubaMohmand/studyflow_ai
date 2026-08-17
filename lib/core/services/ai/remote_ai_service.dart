import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../models/quiz.dart';
import '../../models/subject.dart';
import 'ai_service.dart';
import 'ai_validation.dart';
import 'plan_engine.dart';

/// ---------------------------------------------------------------------------
/// Remote AI provider.
///
/// SECURITY: this class talks to *your own* serverless function, never to a
/// model vendor directly. No provider API key exists anywhere in this Flutter
/// app, and none should ever be added — anything shipped in an APK is
/// extractable in minutes.
///
/// Expected backend shape (see docs/backend.md for a deployable example):
///
///   POST  {endpoint}/plan      -> { "data": { strategy, dailyGoalMinutes, tasks[] } }
///   POST  {endpoint}/quiz      -> { "data": { questions[] } }
///   POST  {endpoint}/explain   -> { "data": { explanation } }
///
/// The function is responsible for:
///   * holding the model API key in its own secret store,
///   * verifying the caller's Firebase ID token,
///   * rate limiting per uid (free vs pro),
///   * asking the model for strict JSON and returning it unchanged.
///
/// TODO(production): set the endpoint at build time, e.g.
///   flutter build apk --dart-define=AI_ENDPOINT=https://your-fn.run.app
/// ---------------------------------------------------------------------------
class AiConfig {
  const AiConfig._();

  /// Injected via --dart-define. Empty means "no backend configured", and the
  /// app transparently uses the on-device planner instead.
  static const String endpoint = String.fromEnvironment('AI_ENDPOINT');

  static bool get isConfigured => endpoint.isNotEmpty;

  static const Duration timeout = Duration(seconds: 25);
}

/// Supplies the caller's auth token for the Authorization header.
typedef AuthTokenProvider = Future<String?> Function();

class RemoteAiService implements AiService {
  RemoteAiService({
    required this.endpoint,
    this.tokenProvider,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String endpoint;
  final AuthTokenProvider? tokenProvider;
  final http.Client _client;

  @override
  String get providerLabel => 'StudyFlow Cloud';

  @override
  bool get requiresNetwork => true;

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final Uri uri = Uri.parse('$endpoint$path');
    final String? token = await tokenProvider?.call();

    late final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(AiConfig.timeout);
    } on TimeoutException {
      throw const AiException('The request timed out. Check your connection.');
    } catch (_) {
      throw const AiException('Could not reach StudyFlow Cloud.');
    }

    if (response.statusCode == 429) {
      throw const AiException(
        'You have hit today\'s AI limit. Upgrade to Pro for unlimited generations.',
        recoverable: false,
      );
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const AiException('Session expired. Sign in again.', recoverable: false);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiException('Service error (${response.statusCode}).');
    }

    try {
      final Object? decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const AiValidationException('response was not a JSON object');
    } on FormatException {
      throw const AiValidationException('response was not valid JSON');
    }
  }

  @override
  Future<PlanDraft> generatePlan(
    PlanRequest request, {
    AiProgressCallback? onProgress,
  }) async {
    onProgress?.call(const AiProgress(0, 'Analyzing your exam…', 0.15));

    final Future<Map<String, dynamic>> pending =
        _post('/plan', request.toJson());

    // Advance the visible stages while the request is in flight so the screen
    // never sits frozen on one line.
    onProgress?.call(
      AiProgress(1, 'Analyzing ${request.subjects.length} subjects…', 0.4),
    );
    final Map<String, dynamic> json = await pending;
    onProgress?.call(const AiProgress(2, 'Calculating study time…', 0.7));

    final int windowDays = max(
      1,
      request.examDate.difference(request.startDate ?? DateTime.now()).inDays + 1,
    );

    final PlanDraft draft = AiValidation.planFromJson(
      json,
      windowDays: min(windowDays, PlanEngine.maxPlannedDays + 1),
      knownSubjects: request.subjects.map((Subject s) => s.name).toSet(),
      generatedBy: 'studyflow-cloud',
    );

    onProgress?.call(const AiProgress(3, 'Creating your schedule…', 0.92));
    onProgress?.call(const AiProgress(4, 'Your plan is ready', 1.0));
    return draft;
  }

  @override
  Future<List<QuizQuestion>> generateQuiz(QuizRequest request) async {
    final Map<String, dynamic> json = await _post('/quiz', request.toJson());
    return AiValidation.quizFromJson(
      json,
      subject: request.subject,
      requested: request.count,
    );
  }

  @override
  Future<String> explainAnswer(ExplainRequest request) async {
    final Map<String, dynamic> json = await _post('/explain', request.toJson());
    return AiValidation.explanationFromJson(json);
  }

  void dispose() => _client.close();
}

/// Wraps a primary provider and silently falls back to a secondary one when
/// the primary fails recoverably (offline, timeout, malformed response).
///
/// This is what makes the app usable on a patchy connection: the user still
/// gets a plan, generated on-device, and the UI notes which engine produced it.
class ResilientAiService implements AiService {
  ResilientAiService({required this.primary, required this.fallback});

  final AiService primary;
  final AiService fallback;

  @override
  String get providerLabel => primary.providerLabel;

  @override
  bool get requiresNetwork => false;

  Future<T> _attempt<T>(
    Future<T> Function(AiService service) run,
  ) async {
    try {
      return await run(primary);
    } on AiException catch (e) {
      if (!e.recoverable) rethrow;
      return run(fallback);
    } catch (_) {
      return run(fallback);
    }
  }

  @override
  Future<PlanDraft> generatePlan(
    PlanRequest request, {
    AiProgressCallback? onProgress,
  }) =>
      _attempt((AiService s) => s.generatePlan(request, onProgress: onProgress));

  @override
  Future<List<QuizQuestion>> generateQuiz(QuizRequest request) =>
      _attempt((AiService s) => s.generateQuiz(request));

  @override
  Future<String> explainAnswer(ExplainRequest request) =>
      _attempt((AiService s) => s.explainAnswer(request));
}

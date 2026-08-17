import 'dart:math';

import '../../models/quiz.dart';
import '../../models/subject.dart';
import '../../utils/id_gen.dart';
import 'ai_service.dart';
import 'ai_validation.dart';
import 'plan_engine.dart';
import 'question_bank.dart';
import 'topic_bank.dart';

/// On-device AI implementation.
///
/// This is the default provider: it works offline, costs nothing, and produces
/// a genuinely useful plan via [PlanEngine]. Crucially it emits the same JSON
/// contract as the remote provider and runs it through [AiValidation], so the
/// production path is exercised from day one.
class MockAiService implements AiService {
  MockAiService({this.simulateLatency = true, Random? random})
      : _random = random ?? Random();

  /// Staged delays make the generation screen show real progress. Disabled in
  /// tests so they run instantly.
  final bool simulateLatency;
  final Random _random;

  @override
  String get providerLabel => 'On-device planner';

  @override
  bool get requiresNetwork => false;

  Future<void> _pause(int ms) async {
    if (!simulateLatency) return;
    await Future<void>.delayed(Duration(milliseconds: ms));
  }

  @override
  Future<PlanDraft> generatePlan(
    PlanRequest request, {
    AiProgressCallback? onProgress,
  }) async {
    onProgress?.call(
      const AiProgress(0, 'Analyzing your exam…', 0.12),
    );
    await _pause(750);

    onProgress?.call(
      AiProgress(
        1,
        'Analyzing ${request.subjects.length} '
        '${request.subjects.length == 1 ? 'subject' : 'subjects'}…',
        0.36,
      ),
    );
    await _pause(850);

    onProgress?.call(const AiProgress(2, 'Calculating study time…', 0.62));
    await _pause(700);

    // The engine emits raw JSON exactly like a model would.
    final Map<String, dynamic> raw = PlanEngine.buildPlanJson(request);

    onProgress?.call(const AiProgress(3, 'Creating your schedule…', 0.88));
    await _pause(650);

    final int windowDays = max(
      1,
      request.examDate.difference(request.startDate ?? DateTime.now()).inDays + 1,
    );

    // Same validation gate the remote provider goes through.
    final PlanDraft draft = AiValidation.planFromJson(
      raw,
      windowDays: min(windowDays, PlanEngine.maxPlannedDays + 1),
      knownSubjects: request.subjects.map((Subject s) => s.name).toSet(),
      generatedBy: 'on-device',
    );

    onProgress?.call(const AiProgress(4, 'Your plan is ready', 1.0));
    return draft;
  }

  @override
  Future<List<QuizQuestion>> generateQuiz(QuizRequest request) async {
    await _pause(900);

    final List<Map<String, Object>> pool =
        List<Map<String, Object>>.from(QuestionBank.forSubject(request.subject));

    // Top up from the study-skills pool if the subject bank is short, so the
    // requested question count is always honoured.
    if (pool.length < request.count) {
      pool.addAll(QuestionBank.filler);
    }
    pool.shuffle(_random);

    final List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
    for (final Map<String, Object> q in pool.take(request.count)) {
      final List<String> options =
          List<String>.from(q['options']! as List<String>);
      final String correct = options[q['correctIndex']! as int];

      // Shuffle options so repeat quizzes are not memorisable by position.
      options.shuffle(_random);

      items.add(<String, dynamic>{
        'id': IdGen.next('q'),
        'subject': request.subject,
        'topic': q['topic'],
        'prompt': q['prompt'],
        'options': options,
        'correctIndex': options.indexOf(correct),
        'explanation': q['explanation'],
      });
    }

    return AiValidation.quizFromJson(
      <String, dynamic>{'questions': items},
      subject: request.subject,
      requested: request.count,
    );
  }

  @override
  Future<String> explainAnswer(ExplainRequest request) async {
    await _pause(700);

    final List<String> topics = TopicBank.forSubject(request.subject);
    final String related = topics[_random.nextInt(topics.length)];

    final StringBuffer b = StringBuffer();
    if (request.chosenAnswer.isNotEmpty &&
        request.chosenAnswer != request.correctAnswer) {
      b.writeln(
        'You picked "${request.chosenAnswer}", but the correct answer is '
        '"${request.correctAnswer}".',
      );
      b.writeln();
      b.writeln(
        'The distinction matters because exam questions in ${request.subject} '
        'often test whether you can separate a plausible-sounding option from '
        'the one the definition actually supports.',
      );
    } else {
      b.writeln('"${request.correctAnswer}" is correct.');
      b.writeln();
      b.writeln(
        'Make sure you can also state *why* — being able to justify the answer '
        'is what transfers to the harder version of this question.',
      );
    }
    b.writeln();
    b.write('Worth revisiting: $related.');

    return AiValidation.explanationFromJson(
      <String, dynamic>{'explanation': b.toString()},
    );
  }
}

import 'package:flutter/foundation.dart';

import '../../models/exam.dart';
import '../../models/quiz.dart';
import '../../models/subject.dart';

/// ---------------------------------------------------------------------------
/// AI abstraction layer.
///
/// Nothing in the feature layer knows which provider is behind this interface.
/// Swapping Claude for another model, or the on-device engine for a hosted
/// one, is a one-line change in `ServiceBundle`.
///
/// Two implementations ship with the project:
///   * [MockAiService]  — deterministic on-device generation, always available,
///                        works offline, used when no endpoint is configured.
///   * [RemoteAiService] — POSTs to YOUR serverless proxy, which holds the
///                        model API key. No provider key ever ships in the APK.
/// ---------------------------------------------------------------------------

/// Progress events emitted while a long generation runs, so the UI can show
/// real stage transitions rather than a fake timer.
@immutable
class AiProgress {
  const AiProgress(this.stage, this.message, this.fraction);

  final int stage;
  final String message;
  final double fraction;
}

typedef AiProgressCallback = void Function(AiProgress progress);

// --- Requests ---------------------------------------------------------------

@immutable
class PlanRequest {
  const PlanRequest({
    required this.examName,
    required this.examType,
    required this.examDate,
    required this.subjects,
    required this.dailyMinutes,
    required this.intensity,
    this.startDate,
  });

  factory PlanRequest.fromExam(Exam exam) => PlanRequest(
        examName: exam.name,
        examType: exam.type,
        examDate: exam.date,
        subjects: exam.subjects,
        dailyMinutes: exam.dailyMinutes,
        intensity: exam.intensity,
      );

  final String examName;
  final String examType;
  final DateTime examDate;
  final List<Subject> subjects;
  final int dailyMinutes;
  final StudyIntensity intensity;
  final DateTime? startDate;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'examName': examName,
        'examType': examType,
        'examDate': examDate.toIso8601String(),
        'startDate': (startDate ?? DateTime.now()).toIso8601String(),
        'dailyMinutes': dailyMinutes,
        'intensity': intensity.name,
        'subjects': subjects
            .map((Subject s) => <String, dynamic>{
                  'id': s.id,
                  'name': s.name,
                  'difficulty': s.difficulty.name,
                  'confidence': s.confidence,
                })
            .toList(),
      };
}

@immutable
class QuizRequest {
  const QuizRequest({
    required this.subject,
    this.topic = '',
    this.count = 10,
    this.difficulty = SubjectDifficulty.medium,
  });

  final String subject;
  final String topic;
  final int count;
  final SubjectDifficulty difficulty;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'subject': subject,
        'topic': topic,
        'count': count,
        'difficulty': difficulty.name,
      };
}

@immutable
class ExplainRequest {
  const ExplainRequest({
    required this.subject,
    required this.question,
    required this.correctAnswer,
    this.chosenAnswer = '',
  });

  final String subject;
  final String question;
  final String correctAnswer;
  final String chosenAnswer;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'subject': subject,
        'question': question,
        'correctAnswer': correctAnswer,
        'chosenAnswer': chosenAnswer,
      };
}

// --- Response drafts --------------------------------------------------------

/// One scheduled block as returned by the AI, before it becomes a [StudyTask].
/// `dayOffset` is relative to the plan start so the model never has to reason
/// about calendars — the app resolves real dates.
@immutable
class TaskDraft {
  const TaskDraft({
    required this.dayOffset,
    required this.subjectName,
    required this.topic,
    required this.startMinutes,
    required this.durationMinutes,
    required this.kind,
  });

  final int dayOffset;
  final String subjectName;
  final String topic;
  final int startMinutes;
  final int durationMinutes;
  final String kind;
}

@immutable
class PlanDraft {
  const PlanDraft({
    required this.strategy,
    required this.dailyGoalMinutes,
    required this.tasks,
    this.generatedBy = 'on-device',
  });

  final String strategy;
  final int dailyGoalMinutes;
  final List<TaskDraft> tasks;
  final String generatedBy;
}

// --- Errors -----------------------------------------------------------------

class AiException implements Exception {
  const AiException(this.message, {this.recoverable = true});

  final String message;

  /// When true the caller may safely fall back to the on-device engine.
  final bool recoverable;

  @override
  String toString() => 'AiException: $message';
}

class AiValidationException extends AiException {
  const AiValidationException(super.message) : super(recoverable: true);
}

// --- Interface --------------------------------------------------------------

abstract class AiService {
  /// Human-readable name of the active provider, shown in Settings.
  String get providerLabel;

  /// True when generation requires connectivity.
  bool get requiresNetwork;

  Future<PlanDraft> generatePlan(
    PlanRequest request, {
    AiProgressCallback? onProgress,
  });

  Future<List<QuizQuestion>> generateQuiz(QuizRequest request);

  Future<String> explainAnswer(ExplainRequest request);
}

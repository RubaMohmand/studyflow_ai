import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/models/quiz.dart';
import 'package:studyflow_ai/core/services/ai/ai_service.dart';
import 'package:studyflow_ai/core/services/ai/ai_validation.dart';

/// These tests exist because the AI layer is the app's trust boundary: a
/// hallucinated or malformed payload must never reach a widget build.
void main() {
  Map<String, dynamic> planJson(List<Map<String, dynamic>> tasks) =>
      <String, dynamic>{
        'strategy': 'Test strategy that is definitely long enough.',
        'dailyGoalMinutes': 120,
        'tasks': tasks,
      };

  Map<String, dynamic> task({
    int dayOffset = 0,
    String subject = 'Biology',
    String topic = 'Cell Structure',
    int start = 540,
    int duration = 45,
  }) =>
      <String, dynamic>{
        'dayOffset': dayOffset,
        'subject': subject,
        'topic': topic,
        'startMinutes': start,
        'durationMinutes': duration,
        'kind': 'focus',
      };

  group('plan validation', () {
    test('accepts a well-formed plan', () {
      final PlanDraft draft = AiValidation.planFromJson(
        planJson(<Map<String, dynamic>>[task(), task(start: 660)]),
        windowDays: 10,
        knownSubjects: <String>{'Biology'},
      );
      expect(draft.tasks.length, 2);
    });

    test('throws when there are no tasks', () {
      expect(
        () => AiValidation.planFromJson(
          planJson(<Map<String, dynamic>>[]),
          windowDays: 10,
          knownSubjects: <String>{'Biology'},
        ),
        throwsA(isA<AiValidationException>()),
      );
    });

    test('drops tasks outside the plan window', () {
      final PlanDraft draft = AiValidation.planFromJson(
        planJson(<Map<String, dynamic>>[
          task(),
          task(dayOffset: 99, start: 600),
          task(dayOffset: -3, start: 620),
        ]),
        windowDays: 10,
        knownSubjects: <String>{'Biology'},
      );
      expect(draft.tasks.length, 1);
    });

    test('rejects a payload that is mostly junk', () {
      // 1 good task against 5 unusable ones should throw rather than render.
      expect(
        () => AiValidation.planFromJson(
          planJson(<Map<String, dynamic>>[
            task(),
            task(dayOffset: 500),
            task(dayOffset: 501),
            task(dayOffset: 502),
            task(dayOffset: 503),
            task(dayOffset: 504),
          ]),
          windowDays: 10,
          knownSubjects: <String>{'Biology'},
        ),
        throwsA(isA<AiValidationException>()),
      );
    });

    test('clamps absurd durations instead of trusting them', () {
      final PlanDraft draft = AiValidation.planFromJson(
        planJson(<Map<String, dynamic>>[task(duration: 100000)]),
        windowDays: 10,
        knownSubjects: <String>{'Biology'},
      );
      expect(draft.tasks.first.durationMinutes,
          AiValidation.maxBlockMinutes);
    });

    test('drops blocks scheduled in the middle of the night', () {
      expect(
        () => AiValidation.planFromJson(
          planJson(<Map<String, dynamic>>[task(start: 120)]),
          windowDays: 10,
          knownSubjects: <String>{'Biology'},
        ),
        throwsA(isA<AiValidationException>()),
      );
    });

    test('snaps case-mismatched subject names back to the real subject', () {
      final PlanDraft draft = AiValidation.planFromJson(
        planJson(<Map<String, dynamic>>[task(subject: 'biology')]),
        windowDays: 10,
        knownSubjects: <String>{'Biology'},
      );
      expect(draft.tasks.first.subjectName, 'Biology');
    });

    test('pushes overlapping blocks apart', () {
      final PlanDraft draft = AiValidation.planFromJson(
        planJson(<Map<String, dynamic>>[
          task(start: 540, duration: 60),
          task(start: 550, duration: 60),
        ]),
        windowDays: 10,
        knownSubjects: <String>{'Biology'},
      );
      final int firstEnd = draft.tasks[0].startMinutes + draft.tasks[0].durationMinutes;
      expect(draft.tasks[1].startMinutes, greaterThanOrEqualTo(firstEnd));
    });

    test('unwraps a {"data": …} envelope', () {
      final PlanDraft draft = AiValidation.planFromJson(
        <String, dynamic>{'data': planJson(<Map<String, dynamic>>[task()])},
        windowDays: 10,
        knownSubjects: <String>{'Biology'},
      );
      expect(draft.tasks, hasLength(1));
    });
  });

  group('quiz validation', () {
    Map<String, dynamic> question({
      String prompt = 'What is the powerhouse of the cell?',
      List<String>? options,
      int correct = 1,
      String explanation = 'Mitochondria generate ATP for the cell.',
    }) =>
        <String, dynamic>{
          'prompt': prompt,
          'options': options ?? <String>['Ribosome', 'Mitochondrion', 'Nucleus'],
          'correctIndex': correct,
          'explanation': explanation,
        };

    test('accepts a valid question set', () {
      final List<QuizQuestion> qs = AiValidation.quizFromJson(
        <String, dynamic>{'questions': <Map<String, dynamic>>[question()]},
        subject: 'Biology',
        requested: 10,
      );
      expect(qs, hasLength(1));
      expect(qs.first.correctAnswer, 'Mitochondrion');
    });

    test('drops a question whose answer index is out of range', () {
      expect(
        () => AiValidation.quizFromJson(
          <String, dynamic>{
            'questions': <Map<String, dynamic>>[question(correct: 7)]
          },
          subject: 'Biology',
          requested: 10,
        ),
        throwsA(isA<AiValidationException>()),
      );
    });

    test('drops questions with duplicate options', () {
      expect(
        () => AiValidation.quizFromJson(
          <String, dynamic>{
            'questions': <Map<String, dynamic>>[
              question(options: <String>['A', 'A', 'B'])
            ]
          },
          subject: 'Biology',
          requested: 10,
        ),
        throwsA(isA<AiValidationException>()),
      );
    });

    test('de-duplicates repeated prompts', () {
      final List<QuizQuestion> qs = AiValidation.quizFromJson(
        <String, dynamic>{
          'questions': <Map<String, dynamic>>[question(), question()]
        },
        subject: 'Biology',
        requested: 10,
      );
      expect(qs, hasLength(1));
    });

    test('never returns more than requested', () {
      final List<QuizQuestion> qs = AiValidation.quizFromJson(
        <String, dynamic>{
          'questions': List<Map<String, dynamic>>.generate(
            20,
            (int i) => question(prompt: 'Unique question number $i here?'),
          )
        },
        subject: 'Biology',
        requested: 5,
      );
      expect(qs, hasLength(5));
    });
  });

  group('explanation validation', () {
    test('strips stray markdown fences', () {
      final String text = AiValidation.explanationFromJson(
        <String, dynamic>{
          'explanation': '```\nBecause ATP is produced there.\n```'
        },
      );
      expect(text, isNot(contains('```')));
      expect(text, contains('ATP'));
    });

    test('throws on an empty explanation', () {
      expect(
        () => AiValidation.explanationFromJson(
          <String, dynamic>{'explanation': '   '},
        ),
        throwsA(isA<AiValidationException>()),
      );
    });

    test('truncates runaway output', () {
      final String text = AiValidation.explanationFromJson(
        <String, dynamic>{'explanation': 'x' * 5000},
      );
      expect(text.length, lessThanOrEqualTo(1201));
    });
  });
}

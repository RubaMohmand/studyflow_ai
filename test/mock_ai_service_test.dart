import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/models/exam.dart';
import 'package:studyflow_ai/core/models/quiz.dart';
import 'package:studyflow_ai/core/models/subject.dart';
import 'package:studyflow_ai/core/services/ai/ai_service.dart';
import 'package:studyflow_ai/core/services/ai/mock_ai_service.dart';

void main() {
  // Latency simulation off so tests do not sit through the staged delays.
  final MockAiService ai =
      MockAiService(simulateLatency: false, random: Random(42));

  final PlanRequest request = PlanRequest(
    examName: 'MDCAT 2026',
    examType: 'MDCAT',
    examDate: DateTime(2026, 9, 15),
    startDate: DateTime(2026, 8, 14),
    dailyMinutes: 180,
    intensity: StudyIntensity.balanced,
    subjects: <Subject>[
      Subject.create('Biology', difficulty: SubjectDifficulty.hard),
      Subject.create('Chemistry', accentIndex: 1),
    ],
  );

  test('reports itself as offline-capable', () {
    expect(ai.requiresNetwork, isFalse);
    expect(ai.providerLabel, isNotEmpty);
  });

  test('generates a plan and emits ordered progress events', () async {
    final List<AiProgress> events = <AiProgress>[];

    final PlanDraft draft = await ai.generatePlan(
      request,
      onProgress: events.add,
    );

    expect(draft.tasks, isNotEmpty);
    expect(draft.generatedBy, 'on-device');

    expect(events, isNotEmpty);
    expect(events.first.fraction, lessThan(events.last.fraction));
    expect(events.last.fraction, 1.0);
    for (int i = 1; i < events.length; i++) {
      expect(events[i].stage, greaterThanOrEqualTo(events[i - 1].stage));
    }
  });

  test('generates the requested number of valid questions', () async {
    final List<QuizQuestion> questions =
        await ai.generateQuiz(const QuizRequest(subject: 'Biology', count: 5));

    expect(questions, hasLength(5));
    for (final QuizQuestion q in questions) {
      expect(q.validate(), isNull, reason: 'invalid question: ${q.prompt}');
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('tops up from the shared pool for unknown subjects', () async {
    final List<QuizQuestion> questions = await ai.generateQuiz(
      const QuizRequest(subject: 'Underwater Basket Weaving', count: 5),
    );
    expect(questions, hasLength(5));
  });

  test('shuffles options so the answer is not always in one slot', () async {
    final Set<int> positions = <int>{};
    for (int i = 0; i < 8; i++) {
      final List<QuizQuestion> qs = await ai
          .generateQuiz(const QuizRequest(subject: 'Chemistry', count: 4));
      positions.addAll(qs.map((QuizQuestion q) => q.correctIndex));
    }
    expect(positions.length, greaterThan(1));
  });

  test('explains an answer', () async {
    final String text = await ai.explainAnswer(
      const ExplainRequest(
        subject: 'Biology',
        question: 'Which organelle makes ATP?',
        correctAnswer: 'Mitochondrion',
        chosenAnswer: 'Ribosome',
      ),
    );

    expect(text, contains('Mitochondrion'));
    expect(text.length, greaterThan(20));
  });
}

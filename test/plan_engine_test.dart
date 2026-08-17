import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/models/exam.dart';
import 'package:studyflow_ai/core/models/subject.dart';
import 'package:studyflow_ai/core/services/ai/ai_service.dart';
import 'package:studyflow_ai/core/services/ai/ai_validation.dart';
import 'package:studyflow_ai/core/services/ai/plan_engine.dart';

PlanRequest _request({
  int days = 20,
  int dailyMinutes = 180,
  List<Subject>? subjects,
  StudyIntensity intensity = StudyIntensity.balanced,
}) {
  final DateTime start = DateTime(2026, 1, 1);
  return PlanRequest(
    examName: 'MDCAT',
    examType: 'MDCAT',
    examDate: start.add(Duration(days: days)),
    startDate: start,
    dailyMinutes: dailyMinutes,
    intensity: intensity,
    subjects: subjects ??
        <Subject>[
          const Subject(id: 's1', name: 'Biology', difficulty: SubjectDifficulty.hard),
          const Subject(id: 's2', name: 'Chemistry'),
          const Subject(id: 's3', name: 'Physics', difficulty: SubjectDifficulty.easy),
        ],
  );
}

List<Map<String, dynamic>> _tasksOf(Map<String, dynamic> json) =>
    (json['tasks'] as List<dynamic>).cast<Map<String, dynamic>>();

void main() {
  group('PlanEngine', () {
    test('schedules every day in the window', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(_request());
      final Set<int> days = _tasksOf(json)
          .map((Map<String, dynamic> t) => t['dayOffset'] as int)
          .toSet();

      expect(days.length, 20);
      expect(days.reduce((int a, int b) => a < b ? a : b), 0);
      expect(days.reduce((int a, int b) => a > b ? a : b), 19);
    });

    test('respects the daily time budget', () {
      final Map<String, dynamic> json =
          PlanEngine.buildPlanJson(_request(dailyMinutes: 180));

      final Map<int, int> perDay = <int, int>{};
      for (final Map<String, dynamic> t in _tasksOf(json)) {
        perDay.update(
          t['dayOffset'] as int,
          (int v) => v + (t['durationMinutes'] as int),
          ifAbsent: () => t['durationMinutes'] as int,
        );
      }
      // Sunday is deliberately tapered to ~65%, so the floor is lower.
      for (final int minutes in perDay.values) {
        expect(minutes, lessThanOrEqualTo(180));
        expect(minutes, greaterThan(100));
      }
    });

    test('never overlaps two blocks on the same day', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(_request());

      final Map<int, List<Map<String, dynamic>>> byDay =
          <int, List<Map<String, dynamic>>>{};
      for (final Map<String, dynamic> t in _tasksOf(json)) {
        byDay.putIfAbsent(t['dayOffset'] as int, () => <Map<String, dynamic>>[]).add(t);
      }

      for (final List<Map<String, dynamic>> tasks in byDay.values) {
        tasks.sort((Map<String, dynamic> a, Map<String, dynamic> b) =>
            (a['startMinutes'] as int).compareTo(b['startMinutes'] as int));
        for (int i = 1; i < tasks.length; i++) {
          final int prevEnd = (tasks[i - 1]['startMinutes'] as int) +
              (tasks[i - 1]['durationMinutes'] as int);
          expect(tasks[i]['startMinutes'] as int, greaterThanOrEqualTo(prevEnd));
        }
      }
    });

    test('weights harder subjects with more time', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(_request());

      final Map<String, int> perSubject = <String, int>{};
      for (final Map<String, dynamic> t in _tasksOf(json)) {
        perSubject.update(
          t['subject'] as String,
          (int v) => v + (t['durationMinutes'] as int),
          ifAbsent: () => t['durationMinutes'] as int,
        );
      }

      // Biology is hard, Physics is easy.
      expect(perSubject['Biology']!, greaterThan(perSubject['Physics']!));
    });

    test('gives every subject at least some time', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(
        _request(
          subjects: List<Subject>.generate(
            8,
            (int i) => Subject(id: 's$i', name: 'Subject $i'),
          ),
        ),
      );
      final Set<String> covered =
          _tasksOf(json).map((Map<String, dynamic> t) => t['subject'] as String).toSet();
      expect(covered.length, 8);
    });

    test('ends the window with revision and mock tests', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(_request(days: 20));
      final List<Map<String, dynamic>> lastDay = _tasksOf(json)
          .where((Map<String, dynamic> t) => t['dayOffset'] == 19)
          .toList();

      expect(lastDay, isNotEmpty);
      expect(lastDay.every((Map<String, dynamic> t) => t['kind'] == 'mock'), isTrue);
    });

    test('handles an exam that is tomorrow without crashing', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(_request(days: 1));
      expect(_tasksOf(json), isNotEmpty);
    });

    test('caps very distant exams at the planning horizon', () {
      final Map<String, dynamic> json = PlanEngine.buildPlanJson(_request(days: 400));
      final int maxDay = _tasksOf(json)
          .map((Map<String, dynamic> t) => t['dayOffset'] as int)
          .reduce((int a, int b) => a > b ? a : b);
      expect(maxDay, lessThan(PlanEngine.maxPlannedDays));
    });

    test('produces output that passes its own validation gate', () {
      final PlanRequest request = _request();
      final PlanDraft draft = AiValidation.planFromJson(
        PlanEngine.buildPlanJson(request),
        windowDays: 21,
        knownSubjects: request.subjects.map((Subject s) => s.name).toSet(),
      );

      expect(draft.tasks, isNotEmpty);
      expect(draft.strategy, isNotEmpty);
      expect(draft.dailyGoalMinutes, greaterThan(0));
    });
  });
}

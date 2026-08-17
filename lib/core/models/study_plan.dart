import 'package:flutter/foundation.dart';

import '../utils/date_x.dart';
import '../utils/id_gen.dart';
import '../utils/json_x.dart';
import 'study_task.dart';

/// A generated schedule: every study block from today until the exam.
@immutable
class StudyPlan {
  const StudyPlan({
    required this.id,
    required this.examId,
    required this.examName,
    required this.createdAt,
    required this.dailyGoalMinutes,
    required this.strategy,
    required this.tasks,
    this.generatedBy = 'on-device',
  });

  factory StudyPlan.create({
    required String examId,
    required String examName,
    required int dailyGoalMinutes,
    required String strategy,
    required List<StudyTask> tasks,
    String generatedBy = 'on-device',
  }) {
    return StudyPlan(
      id: IdGen.next('plan'),
      examId: examId,
      examName: examName,
      createdAt: DateTime.now(),
      dailyGoalMinutes: dailyGoalMinutes,
      strategy: strategy,
      tasks: List<StudyTask>.unmodifiable(tasks),
      generatedBy: generatedBy,
    );
  }

  final String id;
  final String examId;
  final String examName;
  final DateTime createdAt;
  final int dailyGoalMinutes;

  /// One-paragraph rationale shown on the "plan ready" card.
  final String strategy;

  final List<StudyTask> tasks;

  /// `on-device` for the local engine, or the model id when a backend
  /// generated it. Surfaced in the UI so the user knows what produced this.
  final String generatedBy;

  List<StudyTask> tasksForDay(String dayKey) {
    final List<StudyTask> list =
        tasks.where((StudyTask t) => t.dayKey == dayKey).toList();
    list.sort((StudyTask a, StudyTask b) =>
        a.startMinutes.compareTo(b.startMinutes));
    return list;
  }

  List<StudyTask> get todayTasks => tasksForDay(DateX.todayKey());

  /// Distinct days covered, sorted ascending.
  List<String> get dayKeys {
    final Set<String> keys = tasks.map((StudyTask t) => t.dayKey).toSet();
    final List<String> sorted = keys.toList()..sort();
    return sorted;
  }

  int get totalMinutes =>
      tasks.fold(0, (int sum, StudyTask t) => sum + t.durationMinutes);

  int get completedMinutes => tasks
      .where((StudyTask t) => t.completed)
      .fold(0, (int sum, StudyTask t) => sum + t.durationMinutes);

  double get completion =>
      totalMinutes == 0 ? 0 : completedMinutes / totalMinutes;

  int minutesForSubject(String subjectId) => tasks
      .where((StudyTask t) => t.subjectId == subjectId)
      .fold(0, (int sum, StudyTask t) => sum + t.durationMinutes);

  int completedMinutesForSubject(String subjectId) => tasks
      .where((StudyTask t) => t.subjectId == subjectId && t.completed)
      .fold(0, (int sum, StudyTask t) => sum + t.durationMinutes);

  /// The next uncompleted block from now — powers "Continue studying".
  StudyTask? get nextTask {
    final String today = DateX.todayKey();
    final int nowMinutes = DateTime.now().hour * 60 + DateTime.now().minute;

    final List<StudyTask> pending = tasks
        .where((StudyTask t) => !t.completed && t.kind != TaskKind.rest)
        .toList()
      ..sort((StudyTask a, StudyTask b) {
        final int byDay = a.dayKey.compareTo(b.dayKey);
        return byDay != 0 ? byDay : a.startMinutes.compareTo(b.startMinutes);
      });

    if (pending.isEmpty) return null;

    for (final StudyTask t in pending) {
      // dayKey is `yyyy-MM-dd`, so lexicographic order is chronological order.
      if (t.dayKey.compareTo(today) > 0) return t;
      if (t.dayKey == today && t.startMinutes + t.durationMinutes >= nowMinutes) {
        return t;
      }
    }
    // Everything today is in the past — offer the earliest unfinished block so
    // the user can still catch up rather than seeing an empty state.
    return pending.first;
  }

  StudyPlan copyWithTasks(List<StudyTask> updated) => StudyPlan(
        id: id,
        examId: examId,
        examName: examName,
        createdAt: createdAt,
        dailyGoalMinutes: dailyGoalMinutes,
        strategy: strategy,
        tasks: List<StudyTask>.unmodifiable(updated),
        generatedBy: generatedBy,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'examId': examId,
        'examName': examName,
        'createdAt': createdAt.toIso8601String(),
        'dailyGoalMinutes': dailyGoalMinutes,
        'strategy': strategy,
        'generatedBy': generatedBy,
        'tasks': tasks.map((StudyTask t) => t.toJson()).toList(),
      };

  factory StudyPlan.fromJson(Map<String, dynamic> json) => StudyPlan(
        id: JsonX.str(json['id'], IdGen.next('plan')),
        examId: JsonX.str(json['examId']),
        examName: JsonX.str(json['examName'], 'My exam'),
        createdAt: JsonX.date(json['createdAt']) ?? DateTime.now(),
        dailyGoalMinutes: JsonX.integer(json['dailyGoalMinutes'], 180),
        strategy: JsonX.str(json['strategy']),
        generatedBy: JsonX.str(json['generatedBy'], 'on-device'),
        tasks: JsonX.mapList(json['tasks']).map(StudyTask.fromJson).toList(),
      );
}

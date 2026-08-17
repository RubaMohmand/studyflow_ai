import 'package:flutter/material.dart';

import '../utils/date_x.dart';
import '../utils/id_gen.dart';
import '../utils/json_x.dart';

enum TaskKind { focus, revision, practice, mock, rest }

extension TaskKindX on TaskKind {
  String get label => switch (this) {
        TaskKind.focus => 'Focus',
        TaskKind.revision => 'Revision',
        TaskKind.practice => 'Practice',
        TaskKind.mock => 'Mock test',
        TaskKind.rest => 'Rest',
      };

  IconData get icon => switch (this) {
        TaskKind.focus => Icons.center_focus_strong_rounded,
        TaskKind.revision => Icons.replay_rounded,
        TaskKind.practice => Icons.edit_rounded,
        TaskKind.mock => Icons.timer_rounded,
        TaskKind.rest => Icons.self_improvement_rounded,
      };

  static TaskKind parse(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'revision':
        return TaskKind.revision;
      case 'practice':
        return TaskKind.practice;
      case 'mock':
      case 'mock_test':
      case 'mocktest':
        return TaskKind.mock;
      case 'rest':
      case 'break':
        return TaskKind.rest;
      default:
        return TaskKind.focus;
    }
  }
}

/// A single scheduled study block on a specific day.
@immutable
class StudyTask {
  const StudyTask({
    required this.id,
    required this.planId,
    required this.dayKey,
    required this.subjectId,
    required this.subjectName,
    required this.topic,
    required this.startMinutes,
    required this.durationMinutes,
    required this.kind,
    required this.accentIndex,
    this.completed = false,
    this.completedAt,
    this.actualMinutes = 0,
  });

  factory StudyTask.create({
    required String planId,
    required String dayKey,
    required String subjectId,
    required String subjectName,
    required String topic,
    required int startMinutes,
    required int durationMinutes,
    required TaskKind kind,
    required int accentIndex,
  }) {
    return StudyTask(
      id: IdGen.next('task'),
      planId: planId,
      dayKey: dayKey,
      subjectId: subjectId,
      subjectName: subjectName,
      topic: topic,
      startMinutes: startMinutes,
      durationMinutes: durationMinutes,
      kind: kind,
      accentIndex: accentIndex,
    );
  }

  final String id;
  final String planId;

  /// `yyyy-MM-dd`.
  final String dayKey;

  final String subjectId;
  final String subjectName;
  final String topic;

  /// Minutes from midnight, e.g. 540 == 09:00.
  final int startMinutes;
  final int durationMinutes;

  final TaskKind kind;
  final int accentIndex;

  final bool completed;
  final DateTime? completedAt;

  /// Minutes actually recorded by the focus timer (may differ from plan).
  final int actualMinutes;

  DateTime get date => DateX.parseDayKey(dayKey);

  String get startLabel => DateX.clock(startMinutes);
  String get endLabel => DateX.clock(startMinutes + durationMinutes);
  String get durationLabel => '$durationMinutes minutes';

  bool get isToday => dayKey == DateX.todayKey();

  /// XP is proportional to planned time, with a small bonus for mock tests.
  int get xpValue {
    final int base = (durationMinutes * 1.2).round();
    return kind == TaskKind.mock ? base + 40 : base;
  }

  StudyTask copyWith({
    String? topic,
    int? startMinutes,
    int? durationMinutes,
    bool? completed,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    int? actualMinutes,
  }) {
    return StudyTask(
      id: id,
      planId: planId,
      dayKey: dayKey,
      subjectId: subjectId,
      subjectName: subjectName,
      topic: topic ?? this.topic,
      startMinutes: startMinutes ?? this.startMinutes,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      kind: kind,
      accentIndex: accentIndex,
      completed: completed ?? this.completed,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      actualMinutes: actualMinutes ?? this.actualMinutes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'planId': planId,
        'dayKey': dayKey,
        'subjectId': subjectId,
        'subjectName': subjectName,
        'topic': topic,
        'startMinutes': startMinutes,
        'durationMinutes': durationMinutes,
        'kind': kind.name,
        'accentIndex': accentIndex,
        'completed': completed,
        'completedAt': completedAt?.toIso8601String(),
        'actualMinutes': actualMinutes,
      };

  factory StudyTask.fromJson(Map<String, dynamic> json) => StudyTask(
        id: JsonX.str(json['id'], IdGen.next('task')),
        planId: JsonX.str(json['planId']),
        dayKey: JsonX.str(json['dayKey'], DateX.todayKey()),
        subjectId: JsonX.str(json['subjectId']),
        subjectName: JsonX.str(json['subjectName'], 'Study'),
        topic: JsonX.str(json['topic'], 'Review'),
        startMinutes: JsonX.integer(json['startMinutes'], 540),
        durationMinutes: JsonX.integer(json['durationMinutes'], 45),
        kind: TaskKindX.parse(JsonX.str(json['kind'])),
        accentIndex: JsonX.integer(json['accentIndex']),
        completed: JsonX.flag(json['completed']),
        completedAt: JsonX.date(json['completedAt']),
        actualMinutes: JsonX.integer(json['actualMinutes']),
      );
}

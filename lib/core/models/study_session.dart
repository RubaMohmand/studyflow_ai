import 'package:flutter/foundation.dart';

import '../utils/date_x.dart';
import '../utils/id_gen.dart';
import '../utils/json_x.dart';

/// A completed (or partially completed) focus block. This is the append-only
/// log everything on the Progress screen is derived from.
@immutable
class StudySession {
  const StudySession({
    required this.id,
    required this.startedAt,
    required this.minutes,
    required this.subjectName,
    required this.xpEarned,
    this.taskId,
    this.subjectId,
    this.topic = '',
    this.completedFully = true,
  });

  factory StudySession.create({
    required int minutes,
    required String subjectName,
    String? taskId,
    String? subjectId,
    String topic = '',
    bool completedFully = true,
    DateTime? startedAt,
  }) {
    return StudySession(
      id: IdGen.next('ses'),
      startedAt: startedAt ?? DateTime.now(),
      minutes: minutes,
      subjectName: subjectName,
      subjectId: subjectId,
      taskId: taskId,
      topic: topic,
      completedFully: completedFully,
      xpEarned: (minutes * 1.2).round() + (completedFully ? 15 : 0),
    );
  }

  final String id;
  final DateTime startedAt;
  final int minutes;
  final String subjectName;
  final String? subjectId;
  final String? taskId;
  final String topic;
  final bool completedFully;
  final int xpEarned;

  String get dayKey => DateX.dayKey(startedAt);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'minutes': minutes,
        'subjectName': subjectName,
        'subjectId': subjectId,
        'taskId': taskId,
        'topic': topic,
        'completedFully': completedFully,
        'xpEarned': xpEarned,
      };

  factory StudySession.fromJson(Map<String, dynamic> json) => StudySession(
        id: JsonX.str(json['id'], IdGen.next('ses')),
        startedAt: JsonX.date(json['startedAt']) ?? DateTime.now(),
        minutes: JsonX.integer(json['minutes']),
        subjectName: JsonX.str(json['subjectName'], 'Study'),
        subjectId: json['subjectId'] == null ? null : JsonX.str(json['subjectId']),
        taskId: json['taskId'] == null ? null : JsonX.str(json['taskId']),
        topic: JsonX.str(json['topic']),
        completedFully: JsonX.flag(json['completedFully'], true),
        xpEarned: JsonX.integer(json['xpEarned']),
      );
}

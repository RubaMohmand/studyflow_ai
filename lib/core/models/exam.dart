import 'package:flutter/foundation.dart';

import '../utils/date_x.dart';
import '../utils/id_gen.dart';
import '../utils/json_x.dart';
import 'subject.dart';

/// Study intensity chosen by the user — controls session length and how
/// aggressively the planner front-loads difficult material.
enum StudyIntensity { relaxed, balanced, intense }

extension StudyIntensityX on StudyIntensity {
  String get label => switch (this) {
        StudyIntensity.relaxed => 'Relaxed',
        StudyIntensity.balanced => 'Balanced',
        StudyIntensity.intense => 'Intense',
      };

  String get blurb => switch (this) {
        StudyIntensity.relaxed => 'Shorter sessions, more breaks',
        StudyIntensity.balanced => 'Steady pace, recommended',
        StudyIntensity.intense => 'Long blocks, exam sprint',
      };

  /// Target length of a single focus block, in minutes.
  int get blockMinutes => switch (this) {
        StudyIntensity.relaxed => 35,
        StudyIntensity.balanced => 45,
        StudyIntensity.intense => 55,
      };

  int get breakMinutes => switch (this) {
        StudyIntensity.relaxed => 15,
        StudyIntensity.balanced => 12,
        StudyIntensity.intense => 8,
      };

  static StudyIntensity parse(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'relaxed':
        return StudyIntensity.relaxed;
      case 'intense':
        return StudyIntensity.intense;
      default:
        return StudyIntensity.balanced;
    }
  }
}

/// The exam types offered during onboarding.
class ExamPresets {
  const ExamPresets._();

  static const List<String> types = <String>[
    'MDCAT',
    'ECAT',
    'FSC',
    'University',
    'IELTS',
    'CSS',
    'Other',
  ];

  /// Sensible starting subjects per exam type so a user can reach a plan in
  /// seconds instead of typing six subject names.
  static List<String> subjectsFor(String type) {
    switch (type.toUpperCase()) {
      case 'MDCAT':
        return <String>['Biology', 'Chemistry', 'Physics', 'English', 'Logical Reasoning'];
      case 'ECAT':
        return <String>['Mathematics', 'Physics', 'Chemistry', 'English'];
      case 'FSC':
        return <String>['Physics', 'Chemistry', 'Biology', 'Mathematics', 'English', 'Urdu'];
      case 'UNIVERSITY':
        return <String>['Core Module', 'Elective', 'Research Methods'];
      case 'IELTS':
        return <String>['Listening', 'Reading', 'Writing', 'Speaking'];
      case 'CSS':
        return <String>['English Essay', 'Current Affairs', 'General Science', 'Pakistan Affairs', 'Islamiat'];
      default:
        return <String>['Subject 1', 'Subject 2'];
    }
  }

  /// Typical prep window, used to prefill the date picker.
  static int defaultLeadDays(String type) {
    switch (type.toUpperCase()) {
      case 'IELTS':
        return 30;
      case 'MDCAT':
      case 'ECAT':
        return 60;
      case 'CSS':
        return 120;
      default:
        return 45;
    }
  }
}

@immutable
class Exam {
  const Exam({
    required this.id,
    required this.name,
    required this.type,
    required this.date,
    required this.subjects,
    required this.dailyMinutes,
    required this.intensity,
    required this.createdAt,
  });

  factory Exam.create({
    required String name,
    required String type,
    required DateTime date,
    required List<Subject> subjects,
    required int dailyMinutes,
    StudyIntensity intensity = StudyIntensity.balanced,
  }) {
    return Exam(
      id: IdGen.next('exam'),
      name: name.trim().isEmpty ? type : name.trim(),
      type: type,
      date: DateX.dayStart(date),
      subjects: List<Subject>.unmodifiable(subjects),
      dailyMinutes: dailyMinutes,
      intensity: intensity,
      createdAt: DateTime.now(),
    );
  }

  final String id;
  final String name;
  final String type;
  final DateTime date;
  final List<Subject> subjects;
  final int dailyMinutes;
  final StudyIntensity intensity;
  final DateTime createdAt;

  int get daysRemaining {
    final int d = DateX.daysBetween(DateTime.now(), date);
    return d < 0 ? 0 : d;
  }

  bool get isPast => DateX.daysBetween(DateTime.now(), date) < 0;

  /// How far through the prep window we are — 0 on day one, 1 on exam day.
  double get timeElapsedRatio {
    final int total = DateX.daysBetween(createdAt, date);
    if (total <= 0) return 1;
    final int done = DateX.daysBetween(createdAt, DateTime.now());
    return (done / total).clamp(0.0, 1.0);
  }

  Exam copyWith({
    String? name,
    String? type,
    DateTime? date,
    List<Subject>? subjects,
    int? dailyMinutes,
    StudyIntensity? intensity,
  }) {
    return Exam(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      date: date ?? this.date,
      subjects: subjects ?? this.subjects,
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      intensity: intensity ?? this.intensity,
      createdAt: createdAt,
    );
  }

  Subject? subjectById(String id) {
    for (final Subject s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type,
        'date': date.toIso8601String(),
        'subjects': subjects.map((Subject s) => s.toJson()).toList(),
        'dailyMinutes': dailyMinutes,
        'intensity': intensity.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Exam.fromJson(Map<String, dynamic> json) {
    final DateTime created =
        JsonX.date(json['createdAt']) ?? DateTime.now();
    return Exam(
      id: JsonX.str(json['id'], IdGen.next('exam')),
      name: JsonX.str(json['name'], 'My exam'),
      type: JsonX.str(json['type'], 'Other'),
      date: JsonX.date(json['date']) ?? DateTime.now().add(const Duration(days: 30)),
      subjects: JsonX.mapList(json['subjects']).map(Subject.fromJson).toList(),
      dailyMinutes: JsonX.integer(json['dailyMinutes'], 180),
      intensity: StudyIntensityX.parse(JsonX.str(json['intensity'])),
      createdAt: created,
    );
  }
}

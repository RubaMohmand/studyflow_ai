import 'package:flutter/material.dart';

import '../utils/id_gen.dart';
import '../utils/json_x.dart';

enum SubjectDifficulty { easy, medium, hard }

extension SubjectDifficultyX on SubjectDifficulty {
  String get label => switch (this) {
        SubjectDifficulty.easy => 'Easy',
        SubjectDifficulty.medium => 'Medium',
        SubjectDifficulty.hard => 'Hard',
      };

  /// Relative share of study time. A "hard" subject earns ~70% more of the
  /// weekly budget than an "easy" one before confidence weighting.
  double get weight => switch (this) {
        SubjectDifficulty.easy => 0.8,
        SubjectDifficulty.medium => 1.0,
        SubjectDifficulty.hard => 1.35,
      };

  static SubjectDifficulty parse(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'easy':
        return SubjectDifficulty.easy;
      case 'hard':
        return SubjectDifficulty.hard;
      default:
        return SubjectDifficulty.medium;
    }
  }
}

@immutable
class Subject {
  const Subject({
    required this.id,
    required this.name,
    this.difficulty = SubjectDifficulty.medium,
    this.accentIndex = 0,
    this.confidence = 0.35,
    this.completedTopics = 0,
    this.totalTopics = 0,
  });

  factory Subject.create(String name, {int accentIndex = 0, SubjectDifficulty difficulty = SubjectDifficulty.medium}) {
    return Subject(
      id: IdGen.next('sub'),
      name: name.trim(),
      accentIndex: accentIndex,
      difficulty: difficulty,
    );
  }

  final String id;
  final String name;
  final SubjectDifficulty difficulty;

  /// Index into the subject accent palette (see AppPalette.subjectAccents).
  final int accentIndex;

  /// Self-reported mastery, 0..1. Lower confidence pulls more study time.
  final double confidence;

  final int completedTopics;
  final int totalTopics;

  double get completion =>
      totalTopics == 0 ? 0 : (completedTopics / totalTopics).clamp(0.0, 1.0);

  /// Final scheduling weight: difficulty x (how much ground is left).
  double get schedulingWeight =>
      difficulty.weight * (1.35 - confidence.clamp(0.0, 1.0) * 0.7);

  Subject copyWith({
    String? name,
    SubjectDifficulty? difficulty,
    int? accentIndex,
    double? confidence,
    int? completedTopics,
    int? totalTopics,
  }) {
    return Subject(
      id: id,
      name: name ?? this.name,
      difficulty: difficulty ?? this.difficulty,
      accentIndex: accentIndex ?? this.accentIndex,
      confidence: confidence ?? this.confidence,
      completedTopics: completedTopics ?? this.completedTopics,
      totalTopics: totalTopics ?? this.totalTopics,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'difficulty': difficulty.name,
        'accentIndex': accentIndex,
        'confidence': confidence,
        'completedTopics': completedTopics,
        'totalTopics': totalTopics,
      };

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
        id: JsonX.str(json['id'], IdGen.next('sub')),
        name: JsonX.str(json['name'], 'Subject'),
        difficulty: SubjectDifficultyX.parse(JsonX.str(json['difficulty'])),
        accentIndex: JsonX.integer(json['accentIndex']),
        confidence: JsonX.clamp01(JsonX.real(json['confidence'], 0.35)),
        completedTopics: JsonX.integer(json['completedTopics']),
        totalTopics: JsonX.integer(json['totalTopics']),
      );

  @override
  bool operator ==(Object other) => other is Subject && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Maps a free-text subject name onto a Material icon so subject cards always
/// have a glyph without shipping an icon pack.
class SubjectIcons {
  const SubjectIcons._();

  static const Map<String, IconData> _table = <String, IconData>{
    'bio': Icons.biotech_rounded,
    'chem': Icons.science_rounded,
    'phys': Icons.bolt_rounded,
    'math': Icons.functions_rounded,
    'algebra': Icons.functions_rounded,
    'calc': Icons.functions_rounded,
    'stat': Icons.query_stats_rounded,
    'eng': Icons.menu_book_rounded,
    'lit': Icons.auto_stories_rounded,
    'urdu': Icons.translate_rounded,
    'islam': Icons.mosque_rounded,
    'hist': Icons.account_balance_rounded,
    'geo': Icons.public_rounded,
    'comp': Icons.terminal_rounded,
    'code': Icons.terminal_rounded,
    'program': Icons.terminal_rounded,
    'logic': Icons.psychology_rounded,
    'reason': Icons.psychology_rounded,
    'econ': Icons.trending_up_rounded,
    'account': Icons.receipt_long_rounded,
    'business': Icons.business_center_rounded,
    'law': Icons.gavel_rounded,
    'med': Icons.medical_services_rounded,
    'anat': Icons.favorite_rounded,
    'psych': Icons.psychology_alt_rounded,
    'art': Icons.palette_rounded,
    'music': Icons.music_note_rounded,
    'speak': Icons.record_voice_over_rounded,
    'listen': Icons.headphones_rounded,
    'writ': Icons.edit_note_rounded,
    'read': Icons.chrome_reader_mode_rounded,
    'current affair': Icons.newspaper_rounded,
    'general knowledge': Icons.lightbulb_rounded,
  };

  static IconData forName(String name) {
    final String n = name.toLowerCase();
    for (final MapEntry<String, IconData> e in _table.entries) {
      if (n.contains(e.key)) return e.value;
    }
    return Icons.school_rounded;
  }
}

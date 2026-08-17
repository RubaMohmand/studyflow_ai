import 'package:flutter/foundation.dart';

import '../utils/date_x.dart';
import '../utils/id_gen.dart';
import '../utils/json_x.dart';

@immutable
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.subject,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.topic = '',
  });

  final String id;
  final String subject;
  final String topic;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  String get correctAnswer =>
      correctIndex >= 0 && correctIndex < options.length
          ? options[correctIndex]
          : '';

  /// Structural validation. Returns null when valid, or the reason it is not.
  /// Called on every AI-produced question before it can reach the UI.
  String? validate() {
    if (prompt.trim().length < 8) return 'prompt too short';
    if (options.length < 2 || options.length > 6) return 'bad option count';
    if (options.any((String o) => o.trim().isEmpty)) return 'empty option';
    if (options.map((String o) => o.trim().toLowerCase()).toSet().length !=
        options.length) {
      return 'duplicate options';
    }
    if (correctIndex < 0 || correctIndex >= options.length) {
      return 'correctIndex out of range';
    }
    if (explanation.trim().length < 8) return 'explanation too short';
    return null;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'subject': subject,
        'topic': topic,
        'prompt': prompt,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
      };

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        id: JsonX.str(json['id'], IdGen.next('q')),
        subject: JsonX.str(json['subject'], 'General'),
        topic: JsonX.str(json['topic']),
        prompt: JsonX.str(json['prompt'] ?? json['question']),
        options: JsonX.strList(json['options'] ?? json['choices']),
        correctIndex: JsonX.integer(json['correctIndex'] ?? json['answer'], -1),
        explanation: JsonX.str(json['explanation']),
      );
}

@immutable
class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.subject,
    required this.total,
    required this.correct,
    required this.takenAt,
    required this.xpEarned,
  });

  factory QuizAttempt.create({
    required String subject,
    required int total,
    required int correct,
  }) {
    return QuizAttempt(
      id: IdGen.next('quiz'),
      subject: subject,
      total: total,
      correct: correct,
      takenAt: DateTime.now(),
      xpEarned: correct * 20 + (total > 0 && correct == total ? 50 : 0),
    );
  }

  final String id;
  final String subject;
  final int total;
  final int correct;
  final DateTime takenAt;
  final int xpEarned;

  double get accuracy => total == 0 ? 0 : correct / total;

  String get dayKey => DateX.dayKey(takenAt);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'subject': subject,
        'total': total,
        'correct': correct,
        'takenAt': takenAt.toIso8601String(),
        'xpEarned': xpEarned,
      };

  factory QuizAttempt.fromJson(Map<String, dynamic> json) => QuizAttempt(
        id: JsonX.str(json['id'], IdGen.next('quiz')),
        subject: JsonX.str(json['subject'], 'General'),
        total: JsonX.integer(json['total']),
        correct: JsonX.integer(json['correct']),
        takenAt: JsonX.date(json['takenAt']) ?? DateTime.now(),
        xpEarned: JsonX.integer(json['xpEarned']),
      );
}

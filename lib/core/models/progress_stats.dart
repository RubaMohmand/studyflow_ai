import 'package:flutter/foundation.dart';

import '../utils/date_x.dart';
import 'exam.dart';
import 'quiz.dart';
import 'study_plan.dart';
import 'study_session.dart';
import 'subject.dart';

@immutable
class SubjectProgress {
  const SubjectProgress({
    required this.subject,
    required this.plannedMinutes,
    required this.completedMinutes,
  });

  final Subject subject;
  final int plannedMinutes;
  final int completedMinutes;

  double get ratio =>
      plannedMinutes == 0 ? 0 : (completedMinutes / plannedMinutes).clamp(0.0, 1.0);
}

@immutable
class DayLoad {
  const DayLoad({required this.date, required this.minutes, required this.isToday});

  final DateTime date;
  final int minutes;
  final bool isToday;

  String get label => DateX.weekdayShort[date.weekday - 1].substring(0, 1);
}

/// Everything the Progress screen renders, computed in one place so the UI
/// stays declarative and testable.
@immutable
class ProgressStats {
  const ProgressStats({
    required this.streakDays,
    required this.longestStreak,
    required this.totalMinutes,
    required this.minutesToday,
    required this.minutesThisWeek,
    required this.readiness,
    required this.week,
    required this.subjects,
    required this.quizAccuracy,
    required this.quizzesTaken,
    required this.sessionsCount,
    required this.planCompletion,
  });

  final int streakDays;
  final int longestStreak;
  final int totalMinutes;
  final int minutesToday;
  final int minutesThisWeek;

  /// 0..1 blend of schedule adherence, quiz accuracy and time invested.
  final double readiness;

  final List<DayLoad> week;
  final List<SubjectProgress> subjects;
  final double quizAccuracy;
  final int quizzesTaken;
  final int sessionsCount;
  final double planCompletion;

  bool get isEmpty => sessionsCount == 0 && quizzesTaken == 0;

  int get peakWeekMinutes =>
      week.fold(0, (int m, DayLoad d) => d.minutes > m ? d.minutes : m);

  static ProgressStats compute({
    required Exam? exam,
    required StudyPlan? plan,
    required List<StudySession> sessions,
    required List<QuizAttempt> quizzes,
    required int streakDays,
    required int longestStreak,
  }) {
    final String todayKey = DateX.todayKey();
    final DateTime weekStart = DateX.startOfWeek(DateTime.now());

    int total = 0;
    int today = 0;
    int thisWeek = 0;
    final Map<String, int> byDay = <String, int>{};

    for (final StudySession s in sessions) {
      total += s.minutes;
      byDay[s.dayKey] = (byDay[s.dayKey] ?? 0) + s.minutes;
      if (s.dayKey == todayKey) today += s.minutes;
      if (!s.startedAt.isBefore(weekStart)) thisWeek += s.minutes;
    }

    final List<DayLoad> week = List<DayLoad>.generate(7, (int i) {
      final DateTime d = weekStart.add(Duration(days: i));
      final String key = DateX.dayKey(d);
      return DayLoad(
        date: d,
        minutes: byDay[key] ?? 0,
        isToday: key == todayKey,
      );
    });

    final List<SubjectProgress> subjectProgress = <SubjectProgress>[];
    if (exam != null) {
      for (final Subject s in exam.subjects) {
        subjectProgress.add(
          SubjectProgress(
            subject: s,
            plannedMinutes: plan?.minutesForSubject(s.id) ?? 0,
            completedMinutes: plan?.completedMinutesForSubject(s.id) ?? 0,
          ),
        );
      }
      subjectProgress.sort((SubjectProgress a, SubjectProgress b) =>
          b.ratio.compareTo(a.ratio));
    }

    int quizCorrect = 0;
    int quizTotal = 0;
    for (final QuizAttempt q in quizzes) {
      quizCorrect += q.correct;
      quizTotal += q.total;
    }
    final double accuracy = quizTotal == 0 ? 0 : quizCorrect / quizTotal;

    // Readiness: schedule adherence is the backbone (60%), quiz accuracy adds
    // evidence of retention (25%), and raw volume gives early-days signal so
    // the number is not stuck at zero in week one (15%).
    final double adherence = plan?.completion ?? 0;
    final double volume = (total / 3000).clamp(0.0, 1.0);
    final double readiness = quizTotal == 0
        ? (adherence * 0.78 + volume * 0.22).clamp(0.0, 1.0)
        : (adherence * 0.60 + accuracy * 0.25 + volume * 0.15).clamp(0.0, 1.0);

    return ProgressStats(
      streakDays: streakDays,
      longestStreak: longestStreak,
      totalMinutes: total,
      minutesToday: today,
      minutesThisWeek: thisWeek,
      readiness: readiness,
      week: week,
      subjects: subjectProgress,
      quizAccuracy: accuracy,
      quizzesTaken: quizzes.length,
      sessionsCount: sessions.length,
      planCompletion: adherence,
    );
  }

  static const ProgressStats empty = ProgressStats(
    streakDays: 0,
    longestStreak: 0,
    totalMinutes: 0,
    minutesToday: 0,
    minutesThisWeek: 0,
    readiness: 0,
    week: <DayLoad>[],
    subjects: <SubjectProgress>[],
    quizAccuracy: 0,
    quizzesTaken: 0,
    sessionsCount: 0,
    planCompletion: 0,
  );
}

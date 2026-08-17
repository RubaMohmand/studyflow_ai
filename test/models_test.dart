import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/models/exam.dart';
import 'package:studyflow_ai/core/models/progress_stats.dart';
import 'package:studyflow_ai/core/models/quiz.dart';
import 'package:studyflow_ai/core/models/study_plan.dart';
import 'package:studyflow_ai/core/models/study_session.dart';
import 'package:studyflow_ai/core/models/study_task.dart';
import 'package:studyflow_ai/core/models/subject.dart';
import 'package:studyflow_ai/core/models/user_profile.dart';
import 'package:studyflow_ai/core/utils/date_x.dart';

void main() {
  group('DateX', () {
    test('formats durations the way the dashboard shows them', () {
      expect(DateX.duration(164), '2h 44m');
      expect(DateX.duration(60), '1h');
      expect(DateX.duration(45), '45m');
      expect(DateX.duration(0), '0m');
      expect(DateX.duration(-5), '0m');
    });

    test('formats the timer with zero padding', () {
      expect(DateX.timer(1477), '24:37');
      expect(DateX.timer(0), '00:00');
      expect(DateX.timer(-10), '00:00');
    });

    test('formats clock times from minutes past midnight', () {
      expect(DateX.clock(540), '09:00');
      expect(DateX.clock(0), '00:00');
      expect(DateX.clock(1385), '23:05');
    });

    test('day keys round-trip', () {
      final DateTime d = DateTime(2026, 8, 14);
      expect(DateX.dayKey(d), '2026-08-14');
      expect(DateX.parseDayKey('2026-08-14'), d);
    });

    test('daysBetween ignores time of day', () {
      expect(
        DateX.daysBetween(DateTime(2026, 1, 1, 23), DateTime(2026, 1, 2, 1)),
        1,
      );
    });

    test('day keys sort chronologically as strings', () {
      final List<String> keys = <String>['2026-10-02', '2026-09-30', '2026-10-10']
        ..sort();
      expect(keys, <String>['2026-09-30', '2026-10-02', '2026-10-10']);
    });
  });

  group('UserProfile levelling', () {
    test('starts at level 1', () {
      const UserProfile p = UserProfile();
      expect(p.level, 1);
      expect(p.xpIntoLevel, 0);
    });

    test('levels up at the 500 XP threshold', () {
      expect(const UserProfile(xp: 499).level, 1);
      expect(const UserProfile(xp: 500).level, 2);
    });

    test('each level costs progressively more', () {
      expect(const UserProfile(xp: 500).xpForNextLevel, 700);
    });

    test('level progress stays inside 0..1', () {
      for (final int xp in <int>[0, 250, 500, 1199, 5000, 100000]) {
        final double p = UserProfile(xp: xp).levelProgress;
        expect(p, inInclusiveRange(0.0, 1.0));
      }
    });

    test('survives a JSON round-trip', () {
      const UserProfile original = UserProfile(
        name: 'Ruba',
        xp: 1234,
        streakDays: 7,
        onboardingComplete: true,
      );
      final UserProfile restored = UserProfile.fromJson(original.toJson());
      expect(restored.name, 'Ruba');
      expect(restored.xp, 1234);
      expect(restored.streakDays, 7);
      expect(restored.onboardingComplete, isTrue);
    });
  });

  group('Exam', () {
    test('never reports negative days remaining', () {
      final Exam past = Exam.create(
        name: 'Past',
        type: 'Other',
        date: DateTime.now().subtract(const Duration(days: 10)),
        subjects: <Subject>[Subject.create('Maths')],
        dailyMinutes: 120,
      );
      expect(past.daysRemaining, 0);
      expect(past.isPast, isTrue);
    });

    test('round-trips through JSON', () {
      final Exam exam = Exam.create(
        name: 'MDCAT 2026',
        type: 'MDCAT',
        date: DateTime(2026, 9, 1),
        subjects: <Subject>[Subject.create('Biology', accentIndex: 2)],
        dailyMinutes: 200,
        intensity: StudyIntensity.intense,
      );
      final Exam restored = Exam.fromJson(exam.toJson());
      expect(restored.name, 'MDCAT 2026');
      expect(restored.subjects.single.name, 'Biology');
      expect(restored.intensity, StudyIntensity.intense);
      expect(restored.dailyMinutes, 200);
    });
  });

  group('Subject', () {
    test('harder and less confident subjects get more weight', () {
      const Subject hard = Subject(
        id: 'a',
        name: 'A',
        difficulty: SubjectDifficulty.hard,
        confidence: 0.1,
      );
      const Subject easy = Subject(
        id: 'b',
        name: 'B',
        difficulty: SubjectDifficulty.easy,
        confidence: 0.9,
      );
      expect(hard.schedulingWeight, greaterThan(easy.schedulingWeight));
    });

    test('maps names onto sensible icons', () {
      expect(SubjectIcons.forName('Biology'), isNotNull);
      expect(
        SubjectIcons.forName('Organic Chemistry'),
        SubjectIcons.forName('Chemistry'),
      );
    });
  });

  group('StudyPlan', () {
    StudyPlan plan() {
      final List<StudyTask> tasks = <StudyTask>[
        StudyTask.create(
          planId: 'p1',
          dayKey: DateX.todayKey(),
          subjectId: 's1',
          subjectName: 'Biology',
          topic: 'Cells',
          startMinutes: 540,
          durationMinutes: 45,
          kind: TaskKind.focus,
          accentIndex: 0,
        ),
        StudyTask.create(
          planId: 'p1',
          dayKey: DateX.todayKey(),
          subjectId: 's2',
          subjectName: 'Physics',
          topic: 'Motion',
          startMinutes: 660,
          durationMinutes: 40,
          kind: TaskKind.focus,
          accentIndex: 1,
        ),
      ];
      return StudyPlan.create(
        examId: 'e1',
        examName: 'MDCAT',
        dailyGoalMinutes: 85,
        strategy: 'test',
        tasks: tasks,
      );
    }

    test('sums total and completed minutes', () {
      final StudyPlan p = plan();
      expect(p.totalMinutes, 85);
      expect(p.completedMinutes, 0);
      expect(p.completion, 0);
    });

    test('completion tracks toggled tasks', () {
      StudyPlan p = plan();
      final List<StudyTask> tasks = p.tasks.toList();
      tasks[0] = tasks[0].copyWith(completed: true);
      p = p.copyWithTasks(tasks);

      expect(p.completedMinutes, 45);
      expect(p.completion, closeTo(45 / 85, 0.001));
    });

    test('nextTask skips completed blocks', () {
      StudyPlan p = plan();
      final List<StudyTask> tasks = p.tasks.toList();
      tasks[0] = tasks[0].copyWith(completed: true);
      p = p.copyWithTasks(tasks);

      expect(p.nextTask?.subjectName, 'Physics');
    });

    test('nextTask is null once everything is done', () {
      StudyPlan p = plan();
      p = p.copyWithTasks(
        p.tasks.map((StudyTask t) => t.copyWith(completed: true)).toList(),
      );
      expect(p.nextTask, isNull);
    });

    test('round-trips through JSON with its tasks', () {
      final StudyPlan restored = StudyPlan.fromJson(plan().toJson());
      expect(restored.tasks, hasLength(2));
      expect(restored.totalMinutes, 85);
    });
  });

  group('ProgressStats', () {
    test('is empty with no activity', () {
      final ProgressStats stats = ProgressStats.compute(
        exam: null,
        plan: null,
        sessions: <StudySession>[],
        quizzes: <QuizAttempt>[],
        streakDays: 0,
        longestStreak: 0,
      );
      expect(stats.isEmpty, isTrue);
      expect(stats.readiness, 0);
      expect(stats.week, hasLength(7));
    });

    test('aggregates session minutes into today and the week', () {
      final ProgressStats stats = ProgressStats.compute(
        exam: null,
        plan: null,
        sessions: <StudySession>[
          StudySession.create(minutes: 45, subjectName: 'Biology'),
          StudySession.create(minutes: 30, subjectName: 'Physics'),
        ],
        quizzes: <QuizAttempt>[],
        streakDays: 3,
        longestStreak: 5,
      );
      expect(stats.totalMinutes, 75);
      expect(stats.minutesToday, 75);
      expect(stats.sessionsCount, 2);
      expect(stats.isEmpty, isFalse);
    });

    test('readiness never leaves 0..1', () {
      final ProgressStats stats = ProgressStats.compute(
        exam: null,
        plan: null,
        sessions: List<StudySession>.generate(
          200,
          (_) => StudySession.create(minutes: 120, subjectName: 'Biology'),
        ),
        quizzes: <QuizAttempt>[
          QuizAttempt.create(subject: 'Biology', total: 10, correct: 10),
        ],
        streakDays: 40,
        longestStreak: 40,
      );
      expect(stats.readiness, inInclusiveRange(0.0, 1.0));
    });
  });

  group('QuizAttempt', () {
    test('computes accuracy and rewards a perfect score', () {
      final QuizAttempt half =
          QuizAttempt.create(subject: 'Bio', total: 10, correct: 5);
      final QuizAttempt perfect =
          QuizAttempt.create(subject: 'Bio', total: 10, correct: 10);

      expect(half.accuracy, 0.5);
      expect(perfect.accuracy, 1.0);
      // Perfect scores carry a bonus beyond the per-question XP.
      expect(perfect.xpEarned, greaterThan(half.xpEarned * 2));
    });

    test('handles an empty quiz without dividing by zero', () {
      final QuizAttempt none =
          QuizAttempt.create(subject: 'Bio', total: 0, correct: 0);
      expect(none.accuracy, 0);
    });
  });
}

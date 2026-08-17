import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyflow_ai/core/models/exam.dart';
import 'package:studyflow_ai/core/models/study_plan.dart';
import 'package:studyflow_ai/core/models/study_session.dart';
import 'package:studyflow_ai/core/models/study_task.dart';
import 'package:studyflow_ai/core/models/subject.dart';
import 'package:studyflow_ai/core/models/user_profile.dart';
import 'package:studyflow_ai/core/repositories/study_repository.dart';
import 'package:studyflow_ai/core/services/ai/ai_service.dart';
import 'package:studyflow_ai/core/services/ai/mock_ai_service.dart';
import 'package:studyflow_ai/core/services/backend/sync_store.dart';
import 'package:studyflow_ai/core/services/local/local_store.dart';
import 'package:studyflow_ai/core/utils/date_x.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StudyRepository repo;
  late LocalStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store = await LocalStore.open();
    repo = StudyRepository(store: store, sync: NoopSyncStore(), uid: 'test-uid');
  });

  String dayKeyAgo(int days) =>
      DateX.dayKey(DateTime.now().subtract(Duration(days: days)));

  group('streak rules', () {
    test('first ever study day starts the streak at 1', () {
      final ({int streak, int longest, bool extended}) r =
          repo.applyStreak(const UserProfile());
      expect(r.streak, 1);
      expect(r.longest, 1);
      expect(r.extended, isTrue);
    });

    test('studying again the same day does not double-count', () {
      final UserProfile profile = UserProfile(
        streakDays: 4,
        longestStreak: 9,
        lastStudyDayKey: DateX.todayKey(),
      );
      final ({int streak, int longest, bool extended}) r =
          repo.applyStreak(profile);
      expect(r.streak, 4);
      expect(r.extended, isFalse);
    });

    test('studying the day after yesterday extends the streak', () {
      final UserProfile profile = UserProfile(
        streakDays: 4,
        longestStreak: 9,
        lastStudyDayKey: dayKeyAgo(1),
      );
      final ({int streak, int longest, bool extended}) r =
          repo.applyStreak(profile);
      expect(r.streak, 5);
      expect(r.longest, 9);
      expect(r.extended, isTrue);
    });

    test('a missed day resets the streak to 1', () {
      final UserProfile profile = UserProfile(
        streakDays: 12,
        longestStreak: 12,
        lastStudyDayKey: dayKeyAgo(3),
      );
      final ({int streak, int longest, bool extended}) r =
          repo.applyStreak(profile);
      expect(r.streak, 1);
      // The personal best is never lowered by a break.
      expect(r.longest, 12);
    });

    test('a new record raises the longest streak', () {
      final UserProfile profile = UserProfile(
        streakDays: 9,
        longestStreak: 9,
        lastStudyDayKey: dayKeyAgo(1),
      );
      expect(repo.applyStreak(profile).longest, 10);
    });

    test('reconcile keeps a streak that is still alive', () {
      expect(
        repo.reconcileStreak(
          UserProfile(streakDays: 6, lastStudyDayKey: dayKeyAgo(1)),
        ),
        6,
      );
      expect(
        repo.reconcileStreak(
          UserProfile(streakDays: 6, lastStudyDayKey: DateX.todayKey()),
        ),
        6,
      );
    });

    test('reconcile breaks a streak after a fully missed day', () {
      expect(
        repo.reconcileStreak(
          UserProfile(streakDays: 6, lastStudyDayKey: dayKeyAgo(2)),
        ),
        0,
      );
    });

    test('reconcile handles a profile that has never studied', () {
      expect(repo.reconcileStreak(const UserProfile()), 0);
    });
  });

  group('persistence', () {
    test('profile survives a save/load round-trip', () async {
      await repo.saveProfile(
        const UserProfile(name: 'Ruba', xp: 900, streakDays: 3),
      );
      final UserProfile loaded = repo.loadProfile();
      expect(loaded.name, 'Ruba');
      expect(loaded.xp, 900);
      expect(loaded.uid, 'test-uid');
    });

    test('exams upsert rather than duplicate', () async {
      final Exam exam = Exam.create(
        name: 'MDCAT',
        type: 'MDCAT',
        date: DateTime.now().add(const Duration(days: 30)),
        subjects: <Subject>[Subject.create('Biology')],
        dailyMinutes: 180,
      );
      await repo.upsertExam(exam);
      await repo.upsertExam(exam.copyWith(name: 'MDCAT 2026'));

      final List<Exam> exams = repo.loadExams();
      expect(exams, hasLength(1));
      expect(exams.single.name, 'MDCAT 2026');
    });

    test('deleting an exam also removes its plan', () async {
      final Exam exam = Exam.create(
        name: 'ECAT',
        type: 'ECAT',
        date: DateTime.now().add(const Duration(days: 20)),
        subjects: <Subject>[Subject.create('Physics')],
        dailyMinutes: 120,
      );
      await repo.upsertExam(exam);
      await repo.upsertPlan(
        StudyPlan.create(
          examId: exam.id,
          examName: exam.name,
          dailyGoalMinutes: 120,
          strategy: 's',
          tasks: const <StudyTask>[],
        ),
      );
      expect(repo.loadPlans(), hasLength(1));

      await repo.deleteExam(exam.id);
      expect(repo.loadExams(), isEmpty);
      expect(repo.loadPlans(), isEmpty);
    });

    test('sessions append and survive reload', () async {
      await repo.addSession(
        StudySession.create(minutes: 45, subjectName: 'Biology'),
      );
      await repo.addSession(
        StudySession.create(minutes: 30, subjectName: 'Physics'),
      );
      final List<StudySession> sessions = repo.loadSessions();
      expect(sessions, hasLength(2));
      expect(
        sessions.fold<int>(0, (int s, StudySession x) => s + x.minutes),
        75,
      );
    });

    test('wipe clears everything', () async {
      await repo.saveProfile(const UserProfile(name: 'Ruba', xp: 500));
      await repo.addSession(
        StudySession.create(minutes: 10, subjectName: 'Bio'),
      );
      await repo.wipeAll();

      expect(repo.loadSessions(), isEmpty);
      expect(repo.loadProfile().xp, 0);
    });

    test('corrupt stored JSON degrades to defaults instead of throwing', () async {
      await store.setString(LocalStore.kProfile, '{not valid json');
      expect(repo.loadProfile().name, 'Student');
      await store.setString(LocalStore.kExams, 'garbage');
      expect(repo.loadExams(), isEmpty);
    });
  });

  group('materialise', () {
    test('binds AI subject names back to real subject ids', () async {
      final Subject biology = Subject.create('Biology', accentIndex: 3);
      final Exam exam = Exam.create(
        name: 'MDCAT',
        type: 'MDCAT',
        date: DateTime.now().add(const Duration(days: 14)),
        subjects: <Subject>[biology],
        dailyMinutes: 120,
      );

      final PlanDraft draft = await MockAiService(simulateLatency: false)
          .generatePlan(PlanRequest.fromExam(exam));
      final StudyPlan plan = repo.materialise(exam: exam, draft: draft);

      expect(plan.tasks, isNotEmpty);
      final bool allBound = plan.tasks
          .where((StudyTask t) => t.subjectName == 'Biology')
          .every((StudyTask t) => t.subjectId == biology.id);
      expect(allBound, isTrue,
          reason: 'tasks must carry the real subject id, not an empty string');
      expect(plan.tasks.first.accentIndex, 3);
    });

    test('anchors day offsets to real calendar dates', () async {
      final Exam exam = Exam.create(
        name: 'IELTS',
        type: 'IELTS',
        date: DateTime.now().add(const Duration(days: 7)),
        subjects: <Subject>[Subject.create('Writing')],
        dailyMinutes: 90,
      );
      final PlanDraft draft = await MockAiService(simulateLatency: false)
          .generatePlan(PlanRequest.fromExam(exam));
      final StudyPlan plan = repo.materialise(exam: exam, draft: draft);

      expect(plan.dayKeys.first, DateX.todayKey());
      expect(plan.todayTasks, isNotEmpty);
    });
  });
}

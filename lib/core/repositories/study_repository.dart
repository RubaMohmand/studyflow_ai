import '../models/exam.dart';
import '../models/study_plan.dart';
import '../models/study_session.dart';
import '../models/study_task.dart';
import '../models/subject.dart';
import '../models/user_profile.dart';
import '../services/ai/ai_service.dart';
import '../services/backend/sync_store.dart';
import '../services/local/local_store.dart';
import '../utils/date_x.dart';

/// Persistence + domain rules for exams, plans, tasks and sessions.
///
/// Local-first: every mutation writes to [LocalStore] synchronously-ish and
/// then fires a best-effort mirror to [SyncStore]. A failed sync is swallowed
/// on purpose — the user's data is already safe on device.
class StudyRepository {
  StudyRepository({
    required LocalStore store,
    required SyncStore sync,
    required String uid,
  })  : _store = store,
        _sync = sync,
        _uid = uid;

  final LocalStore _store;
  final SyncStore _sync;
  final String _uid;

  Future<void> _mirror(Future<void> Function() op) async {
    try {
      await op();
    } catch (_) {
      // Offline or backend down: local data is authoritative, so carry on.
    }
  }

  // --- Profile ------------------------------------------------------------

  UserProfile loadProfile() {
    final Map<String, dynamic>? raw = _store.readMap(LocalStore.kProfile);
    if (raw == null) return UserProfile(uid: _uid);
    return UserProfile.fromJson(raw).copyWith(uid: _uid);
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _store.writeMap(LocalStore.kProfile, profile.toJson());
    await _mirror(() => _sync.saveProfile(_uid, profile));
  }

  // --- Exams --------------------------------------------------------------

  List<Exam> loadExams() =>
      _store.readList(LocalStore.kExams).map(Exam.fromJson).toList();

  Future<void> saveExams(List<Exam> exams) async {
    await _store.writeList(
      LocalStore.kExams,
      exams.map((Exam e) => e.toJson()).toList(),
    );
  }

  Future<void> upsertExam(Exam exam) async {
    final List<Exam> exams = loadExams();
    final int i = exams.indexWhere((Exam e) => e.id == exam.id);
    if (i >= 0) {
      exams[i] = exam;
    } else {
      exams.add(exam);
    }
    await saveExams(exams);
    await _mirror(() => _sync.saveExam(_uid, exam));
  }

  Future<void> deleteExam(String examId) async {
    final List<Exam> exams = loadExams()
      ..removeWhere((Exam e) => e.id == examId);
    await saveExams(exams);

    final List<StudyPlan> plans = loadPlans()
      ..removeWhere((StudyPlan p) => p.examId == examId);
    await savePlans(plans);

    await _mirror(() => _sync.deleteExam(_uid, examId));
  }

  // --- Plans --------------------------------------------------------------

  List<StudyPlan> loadPlans() =>
      _store.readList(LocalStore.kPlans).map(StudyPlan.fromJson).toList();

  Future<void> savePlans(List<StudyPlan> plans) async {
    await _store.writeList(
      LocalStore.kPlans,
      plans.map((StudyPlan p) => p.toJson()).toList(),
    );
  }

  Future<void> upsertPlan(StudyPlan plan) async {
    final List<StudyPlan> plans = loadPlans();
    // One live plan per exam — regenerating replaces the old schedule.
    plans.removeWhere(
      (StudyPlan p) => p.examId == plan.examId || p.id == plan.id,
    );
    plans.add(plan);
    await savePlans(plans);
    await _mirror(() => _sync.savePlan(_uid, plan));
  }

  Future<void> updateTask(StudyPlan plan, StudyTask task) async {
    final List<StudyTask> tasks = plan.tasks.toList();
    final int i = tasks.indexWhere((StudyTask t) => t.id == task.id);
    if (i < 0) return;
    tasks[i] = task;
    await upsertPlan(plan.copyWithTasks(tasks));
    await _mirror(
      () => _sync.updateTaskCompletion(
        _uid,
        plan.id,
        task.id,
        completed: task.completed,
      ),
    );
  }

  // --- Sessions -----------------------------------------------------------

  List<StudySession> loadSessions() => _store
      .readList(LocalStore.kSessions)
      .map(StudySession.fromJson)
      .toList();

  Future<void> addSession(StudySession session) async {
    final List<StudySession> sessions = loadSessions()..add(session);

    // Keep the on-device log bounded; older entries are already reflected in
    // the aggregate totals shown on Progress.
    if (sessions.length > 600) {
      sessions.removeRange(0, sessions.length - 600);
    }

    await _store.writeList(
      LocalStore.kSessions,
      sessions.map((StudySession s) => s.toJson()).toList(),
    );
    await _mirror(() => _sync.logSession(_uid, session));
  }

  /// Removes the auto-logged session for a task that has just been un-checked,
  /// so totals and the weekly chart stay consistent with the checkbox.
  ///
  /// Only sessions created by ticking the box are removed — a real focus-timer
  /// session records `completedFully` and represents time actually spent, so it
  /// is kept even if the task is later un-checked.
  Future<List<StudySession>> removeAutoSessionForTask(String taskId) async {
    final List<StudySession> sessions = loadSessions();
    final int index = sessions.lastIndexWhere(
      (StudySession s) => s.taskId == taskId,
    );
    if (index < 0) return sessions;

    sessions.removeAt(index);
    await _store.writeList(
      LocalStore.kSessions,
      sessions.map((StudySession s) => s.toJson()).toList(),
    );
    return sessions;
  }

  // --- Plan construction --------------------------------------------------

  /// Turns an AI [PlanDraft] into a concrete [StudyPlan] anchored to real
  /// dates and to the exam's own subject ids.
  StudyPlan materialise({
    required Exam exam,
    required PlanDraft draft,
    DateTime? startDate,
  }) {
    final DateTime start = DateX.dayStart(startDate ?? DateTime.now());

    // Name -> subject, so a draft that only knows subject names still binds to
    // the right ids (and therefore the right accent colour and progress bar).
    final Map<String, Subject> byName = <String, Subject>{
      for (final Subject s in exam.subjects) s.name.toLowerCase(): s,
    };

    final String planId = 'plan_${exam.id}_${start.millisecondsSinceEpoch}';
    final List<StudyTask> tasks = <StudyTask>[];

    for (final TaskDraft d in draft.tasks) {
      final Subject? subject = byName[d.subjectName.toLowerCase()];
      final DateTime date = start.add(Duration(days: d.dayOffset));

      tasks.add(
        StudyTask.create(
          planId: planId,
          dayKey: DateX.dayKey(date),
          subjectId: subject?.id ?? '',
          subjectName: subject?.name ?? d.subjectName,
          topic: d.topic,
          startMinutes: d.startMinutes,
          durationMinutes: d.durationMinutes,
          kind: TaskKindX.parse(d.kind),
          // Unknown subjects still get a stable colour derived from the name,
          // so the same subject looks identical everywhere in the app.
          accentIndex:
              subject?.accentIndex ?? (d.subjectName.hashCode.abs() % 8),
        ),
      );
    }

    // Constructed directly rather than via StudyPlan.create so the plan's id
    // is the same one already stamped onto every task's `planId`.
    return StudyPlan(
      id: planId,
      examId: exam.id,
      examName: exam.name,
      createdAt: DateTime.now(),
      dailyGoalMinutes: draft.dailyGoalMinutes,
      strategy: draft.strategy,
      tasks: List<StudyTask>.unmodifiable(tasks),
      generatedBy: draft.generatedBy,
    );
  }

  // --- Streak -------------------------------------------------------------

  /// Recomputes the streak after study time is recorded today.
  ///
  /// Rules: studying today extends the streak if the last study day was
  /// yesterday, starts a new one if it was longer ago, and is a no-op if the
  /// user already studied today.
  ({int streak, int longest, bool extended}) applyStreak(UserProfile profile) {
    final String today = DateX.todayKey();
    if (profile.lastStudyDayKey == today) {
      return (
        streak: profile.streakDays,
        longest: profile.longestStreak,
        extended: false,
      );
    }

    final String yesterday =
        DateX.dayKey(DateTime.now().subtract(const Duration(days: 1)));

    final int next =
        profile.lastStudyDayKey == yesterday ? profile.streakDays + 1 : 1;
    final int longest =
        next > profile.longestStreak ? next : profile.longestStreak;

    return (streak: next, longest: longest, extended: true);
  }

  /// Called at startup: if the user missed a full day, the streak is broken.
  int reconcileStreak(UserProfile profile) {
    if (profile.lastStudyDayKey.isEmpty) return 0;
    final DateTime last = DateX.parseDayKey(profile.lastStudyDayKey);
    final int gap = DateX.daysBetween(last, DateTime.now());
    return gap <= 1 ? profile.streakDays : 0;
  }

  Future<void> wipeAll() => _store.wipe();
}

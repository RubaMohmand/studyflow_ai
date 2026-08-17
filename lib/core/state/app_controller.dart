import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

import '../models/exam.dart';
import '../models/progress_stats.dart';
import '../models/quiz.dart';
import '../models/study_plan.dart';
import '../models/study_session.dart';
import '../models/study_task.dart';
import '../models/user_profile.dart';
import '../repositories/quiz_repository.dart';
import '../repositories/study_repository.dart';
import '../services/ai/ai_service.dart';
import '../services/haptics.dart';
import '../services/service_bundle.dart';
import '../services/usage_tracker.dart';
import '../utils/date_x.dart';

/// Result of a task/session mutation, so the UI can react (confetti, level-up
/// sheet) without recomputing anything itself.
@immutable
class StudyReward {
  const StudyReward({
    required this.xp,
    required this.streak,
    required this.streakExtended,
    required this.leveledUp,
    required this.newLevel,
  });

  final int xp;
  final int streak;
  final bool streakExtended;
  final bool leveledUp;
  final int newLevel;
}

/// Single source of truth for study state.
///
/// The UI reads only from here and never touches repositories or services
/// directly. Mutations are optimistic: in-memory state changes and notifies
/// first, persistence follows.
class AppController extends ChangeNotifier {
  AppController({required ServiceBundle services})
      : _services = services,
        _study = StudyRepository(
          store: services.store,
          sync: services.sync,
          uid: services.uid,
        ),
        _quizzes = QuizRepository(
          store: services.store,
          sync: services.sync,
          uid: services.uid,
        );

  final ServiceBundle _services;
  final StudyRepository _study;
  final QuizRepository _quizzes;

  bool _loading = true;
  bool _generating = false;
  String? _error;

  UserProfile _profile = const UserProfile();
  List<Exam> _exams = <Exam>[];
  List<StudyPlan> _plans = <StudyPlan>[];
  List<StudySession> _sessions = <StudySession>[];
  List<QuizAttempt> _quizAttempts = <QuizAttempt>[];

  // --- Getters ------------------------------------------------------------

  bool get isLoading => _loading;
  bool get isGenerating => _generating;
  String? get error => _error;

  UserProfile get profile => _profile;
  List<Exam> get exams => List<Exam>.unmodifiable(_exams);
  List<StudySession> get sessions => List<StudySession>.unmodifiable(_sessions);
  List<QuizAttempt> get quizAttempts =>
      List<QuizAttempt>.unmodifiable(_quizAttempts);

  ThemeMode get themeMode => _profile.themeMode;
  bool get hasOnboarded => _profile.onboardingComplete;

  AiService get ai => _services.ai;
  UsageTracker get usage => _services.usage;
  ServiceBundle get services => _services;

  Exam? get activeExam {
    if (_exams.isEmpty) return null;
    for (final Exam e in _exams) {
      if (e.id == _profile.activeExamId) return e;
    }
    return _exams.first;
  }

  StudyPlan? get activePlan {
    final Exam? exam = activeExam;
    if (exam == null) return null;
    for (final StudyPlan p in _plans) {
      if (p.examId == exam.id) return p;
    }
    return null;
  }

  bool get hasPlan => activePlan != null;

  List<StudyTask> get todayTasks => activePlan?.todayTasks ?? <StudyTask>[];

  List<StudyTask> tasksForDay(DateTime day) =>
      activePlan?.tasksForDay(DateX.dayKey(day)) ?? <StudyTask>[];

  StudyTask? get nextTask => activePlan?.nextTask;

  /// Planned minutes for today — the denominator of "2h 44m / 3h 20m".
  int get todayGoalMinutes {
    final List<StudyTask> tasks = todayTasks;
    if (tasks.isEmpty) return _profile.dailyGoalMinutes;
    return tasks.fold(0, (int s, StudyTask t) => s + t.durationMinutes);
  }

  /// Minutes actually studied today, from the session log.
  int get todayCompletedMinutes {
    final String today = DateX.todayKey();
    return _sessions
        .where((StudySession s) => s.dayKey == today)
        .fold(0, (int sum, StudySession s) => sum + s.minutes);
  }

  double get todayProgress {
    final int goal = todayGoalMinutes;
    return goal == 0 ? 0 : (todayCompletedMinutes / goal).clamp(0.0, 1.0);
  }

  /// Overall exam preparation percentage shown on the dashboard hero card.
  double get preparation => stats.readiness;

  ProgressStats get stats => ProgressStats.compute(
        exam: activeExam,
        plan: activePlan,
        sessions: _sessions,
        quizzes: _quizAttempts,
        streakDays: _profile.streakDays,
        longestStreak: _profile.longestStreak,
      );

  // --- Lifecycle ----------------------------------------------------------

  Future<void> bootstrap() async {
    _loading = true;
    notifyListeners();

    _profile = _study.loadProfile();
    _exams = _study.loadExams();
    _plans = _study.loadPlans();
    _sessions = _study.loadSessions();
    _quizAttempts = _quizzes.loadAttempts();

    Haptics.enabled = _profile.hapticsEnabled;

    // A missed day breaks the streak — reconcile before anything renders.
    final int reconciled = _study.reconcileStreak(_profile);
    if (reconciled != _profile.streakDays) {
      _profile = _profile.copyWith(streakDays: reconciled);
      await _study.saveProfile(_profile);
    }

    _loading = false;
    notifyListeners();
  }

  // --- Profile & settings -------------------------------------------------

  Future<void> updateProfile(UserProfile next) async {
    _profile = next;
    Haptics.enabled = next.hapticsEnabled;
    notifyListeners();
    await _study.saveProfile(next);
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      updateProfile(_profile.copyWith(themeMode: mode));

  Future<void> setDailyGoal(int minutes) =>
      updateProfile(_profile.copyWith(dailyGoalMinutes: minutes));

  Future<void> completeOnboarding({
    required String examType,
    required int dailyMinutes,
    String? name,
  }) =>
      updateProfile(
        _profile.copyWith(
          onboardingComplete: true,
          preferredExamType: examType,
          dailyGoalMinutes: dailyMinutes,
          name: (name == null || name.trim().isEmpty) ? null : name.trim(),
        ),
      );

  // --- Exams --------------------------------------------------------------

  bool get canAddAnotherExam =>
      _services.subscriptions.status.isPro ||
      _exams.length < FreeTier.maxActiveExams;

  Future<void> saveExam(Exam exam, {bool makeActive = true}) async {
    final int i = _exams.indexWhere((Exam e) => e.id == exam.id);
    if (i >= 0) {
      _exams[i] = exam;
    } else {
      _exams.add(exam);
    }
    if (makeActive) {
      _profile = _profile.copyWith(activeExamId: exam.id);
    }
    notifyListeners();

    await _study.upsertExam(exam);
    await _study.saveProfile(_profile);
  }

  Future<void> setActiveExam(String examId) async {
    _profile = _profile.copyWith(activeExamId: examId);
    notifyListeners();
    await _study.saveProfile(_profile);
  }

  Future<void> deleteExam(String examId) async {
    _exams.removeWhere((Exam e) => e.id == examId);
    _plans.removeWhere((StudyPlan p) => p.examId == examId);
    if (_profile.activeExamId == examId) {
      _profile = _exams.isEmpty
          ? _profile.copyWith(clearActiveExam: true)
          : _profile.copyWith(activeExamId: _exams.first.id);
    }
    notifyListeners();

    await _study.deleteExam(examId);
    await _study.saveProfile(_profile);
  }

  // --- Plan generation ----------------------------------------------------

  /// Generates and stores a plan for [exam].
  ///
  /// Throws [AiException] on unrecoverable failure so the generation screen can
  /// show a real error state rather than an empty plan.
  Future<StudyPlan> generatePlan(
    Exam exam, {
    AiProgressCallback? onProgress,
  }) async {
    _generating = true;
    _error = null;
    notifyListeners();

    try {
      final PlanDraft draft = await _services.ai.generatePlan(
        PlanRequest.fromExam(exam),
        onProgress: onProgress,
      );

      final StudyPlan plan = _study.materialise(exam: exam, draft: draft);

      _plans.removeWhere((StudyPlan p) => p.examId == exam.id);
      _plans.add(plan);
      _profile = _profile.copyWith(
        activeExamId: exam.id,
        dailyGoalMinutes: plan.dailyGoalMinutes,
      );

      await _study.upsertPlan(plan);
      await _study.saveProfile(_profile);
      await _services.usage.record(AiFeature.plan);

      return plan;
    } on AiException catch (e) {
      _error = e.message;
      rethrow;
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  // --- Tasks --------------------------------------------------------------

  /// Optimistic toggle. Awards XP and extends the streak on completion, and
  /// cleanly reverses both when a task is un-checked by mistake.
  Future<StudyReward?> toggleTask(StudyTask task) async {
    final StudyPlan? plan = activePlan;
    if (plan == null) return null;

    final bool nowComplete = !task.completed;
    final StudyTask updated = task.copyWith(
      completed: nowComplete,
      completedAt: nowComplete ? DateTime.now() : null,
      clearCompletedAt: !nowComplete,
    );

    _replaceTask(plan, updated);
    notifyListeners();

    await _study.updateTask(plan, updated);

    if (!nowComplete) {
      // Roll back the auto-logged time so totals match the checkbox, and
      // reverse the XP. The streak is deliberately left alone — the day was
      // still studied, and punishing a mis-tap feels awful.
      _sessions = await _study.removeAutoSessionForTask(task.id);
      await _awardXp(-task.xpValue);
      notifyListeners();
      return null;
    }

    await _logSessionFor(updated, minutes: updated.durationMinutes);
    return _applyReward(task.xpValue);
  }

  void _replaceTask(StudyPlan plan, StudyTask updated) {
    final List<StudyTask> tasks = plan.tasks.toList();
    final int i = tasks.indexWhere((StudyTask t) => t.id == updated.id);
    if (i < 0) return;
    tasks[i] = updated;
    final int pi = _plans.indexWhere((StudyPlan p) => p.id == plan.id);
    if (pi >= 0) _plans[pi] = plan.copyWithTasks(tasks);
  }

  /// Called by the focus timer when a session finishes (fully or early).
  Future<StudyReward> recordFocusSession({
    required int minutes,
    required String subjectName,
    String? subjectId,
    String? taskId,
    String topic = '',
    bool completedFully = true,
  }) async {
    final StudySession session = StudySession.create(
      minutes: minutes,
      subjectName: subjectName,
      subjectId: subjectId,
      taskId: taskId,
      topic: topic,
      completedFully: completedFully,
    );

    _sessions.add(session);
    notifyListeners();
    await _study.addSession(session);

    // A fully completed timer also ticks the matching planned task.
    if (completedFully && taskId != null) {
      final StudyPlan? plan = activePlan;
      if (plan != null) {
        final int i = plan.tasks.indexWhere((StudyTask t) => t.id == taskId);
        if (i >= 0 && !plan.tasks[i].completed) {
          final StudyTask done = plan.tasks[i].copyWith(
            completed: true,
            completedAt: DateTime.now(),
            actualMinutes: minutes,
          );
          _replaceTask(plan, done);
          await _study.updateTask(plan, done);
        }
      }
    }

    return _applyReward(session.xpEarned);
  }

  Future<void> _logSessionFor(StudyTask task, {required int minutes}) async {
    final StudySession session = StudySession.create(
      minutes: minutes,
      subjectName: task.subjectName,
      subjectId: task.subjectId,
      taskId: task.id,
      topic: task.topic,
    );
    _sessions.add(session);
    await _study.addSession(session);
  }

  // --- Quizzes ------------------------------------------------------------

  Future<StudyReward> recordQuizAttempt(QuizAttempt attempt) async {
    _quizAttempts.add(attempt);
    notifyListeners();
    await _quizzes.addAttempt(attempt);
    await _services.usage.record(AiFeature.quiz);
    return _applyReward(attempt.xpEarned);
  }

  Map<String, double> get quizAccuracyBySubject =>
      _quizzes.accuracyBySubject();

  // --- XP / streak --------------------------------------------------------

  Future<StudyReward> _applyReward(int xp) async {
    final int levelBefore = _profile.level;
    final ({int streak, int longest, bool extended}) streak =
        _study.applyStreak(_profile);

    _profile = _profile.copyWith(
      xp: (_profile.xp + xp).clamp(0, 1 << 30),
      streakDays: streak.streak,
      longestStreak: streak.longest,
      lastStudyDayKey: DateX.todayKey(),
    );
    notifyListeners();
    await _study.saveProfile(_profile);

    return StudyReward(
      xp: xp,
      streak: streak.streak,
      streakExtended: streak.extended,
      leveledUp: _profile.level > levelBefore,
      newLevel: _profile.level,
    );
  }

  Future<void> _awardXp(int delta) async {
    _profile = _profile.copyWith(xp: (_profile.xp + delta).clamp(0, 1 << 30));
    notifyListeners();
    await _study.saveProfile(_profile);
  }

  // --- Danger zone --------------------------------------------------------

  Future<void> resetAllData() async {
    await _study.wipeAll();
    _profile = UserProfile(uid: _services.uid);
    _exams = <Exam>[];
    _plans = <StudyPlan>[];
    _sessions = <StudySession>[];
    _quizAttempts = <QuizAttempt>[];
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';

import '../../models/exam.dart';
import '../../models/quiz.dart';
import '../../models/study_plan.dart';
import '../../models/study_session.dart';
import '../../models/user_profile.dart';

/// ---------------------------------------------------------------------------
/// Cloud persistence boundary (Firestore in production).
///
/// The app is local-first: every write lands in [LocalStore] immediately and
/// the UI updates optimistically. This interface mirrors those writes upward
/// and is allowed to fail silently — losing a sync must never lose the user's
/// study progress or block the interface.
///
/// Firestore layout (see docs/firestore.md and firestore.rules):
///
///   users/{uid}
///     profile fields, xp, streak, activeExamId, subscription mirror
///   users/{uid}/exams/{examId}
///   users/{uid}/plans/{planId}          plan doc + tasks[] subcollection
///   users/{uid}/plans/{planId}/tasks/{taskId}
///   users/{uid}/sessions/{sessionId}    append-only study log
///   users/{uid}/quizzes/{attemptId}     append-only quiz log
///   users/{uid}/meta/usage              daily AI generation counters
///
/// Everything is namespaced under the uid, so the security rule is a single
/// `request.auth.uid == uid` check — no document can be read across accounts.
/// Counters that gate paid features (AI usage, entitlements) are written by
/// the backend only; the client copy is a cache.
/// ---------------------------------------------------------------------------
abstract class SyncStore {
  bool get isConfigured;

  Future<void> saveProfile(String uid, UserProfile profile);

  Future<void> saveExam(String uid, Exam exam);

  Future<void> deleteExam(String uid, String examId);

  Future<void> savePlan(String uid, StudyPlan plan);

  /// Called on every checkbox toggle — must be cheap and failure-tolerant.
  Future<void> updateTaskCompletion(
    String uid,
    String planId,
    String taskId, {
    required bool completed,
  });

  Future<void> logSession(String uid, StudySession session);

  Future<void> logQuizAttempt(String uid, QuizAttempt attempt);

  /// Full pull used on fresh installs / re-login. Null when nothing stored.
  Future<Map<String, dynamic>?> pullSnapshot(String uid);
}

/// Default no-op implementation so the app runs with zero backend config.
///
/// It keeps the last payload it was handed, which makes it useful in tests and
/// lets the Profile screen truthfully report "Cloud sync: off".
class NoopSyncStore implements SyncStore {
  final Map<String, Object> _lastWrites = <String, Object>{};

  @visibleForTesting
  Map<String, Object> get lastWrites => _lastWrites;

  @override
  bool get isConfigured => false;

  @override
  Future<void> saveProfile(String uid, UserProfile profile) async {
    _lastWrites['profile'] = profile.toJson();
  }

  @override
  Future<void> saveExam(String uid, Exam exam) async {
    _lastWrites['exam:${exam.id}'] = exam.toJson();
  }

  @override
  Future<void> deleteExam(String uid, String examId) async {
    _lastWrites.remove('exam:$examId');
  }

  @override
  Future<void> savePlan(String uid, StudyPlan plan) async {
    _lastWrites['plan:${plan.id}'] = plan.toJson();
  }

  @override
  Future<void> updateTaskCompletion(
    String uid,
    String planId,
    String taskId, {
    required bool completed,
  }) async {}

  @override
  Future<void> logSession(String uid, StudySession session) async {
    _lastWrites['session:${session.id}'] = session.toJson();
  }

  @override
  Future<void> logQuizAttempt(String uid, QuizAttempt attempt) async {
    _lastWrites['quiz:${attempt.id}'] = attempt.toJson();
  }

  @override
  Future<Map<String, dynamic>?> pullSnapshot(String uid) async => null;
}

// ---------------------------------------------------------------------------
// TODO(production): FirestoreSyncStore
//
// 1. Add `firebase_core` and `cloud_firestore` to pubspec.yaml.
// 2. Run `flutterfire configure` and drop google-services.json into
//    android/app/ (it is gitignored — never commit it).
// 3. In main.dart, before runApp:  await Firebase.initializeApp(...);
// 4. Implement:
//
// class FirestoreSyncStore implements SyncStore {
//   final FirebaseFirestore _db = FirebaseFirestore.instance;
//
//   DocumentReference<Map<String, dynamic>> _user(String uid) =>
//       _db.collection('users').doc(uid);
//
//   @override
//   bool get isConfigured => true;
//
//   @override
//   Future<void> saveProfile(String uid, UserProfile p) =>
//       _user(uid).set(p.toJson(), SetOptions(merge: true));
//
//   @override
//   Future<void> savePlan(String uid, StudyPlan plan) async {
//     final batch = _db.batch();
//     final planRef = _user(uid).collection('plans').doc(plan.id);
//     batch.set(planRef, {...plan.toJson()..remove('tasks')});
//     for (final t in plan.tasks) {
//       batch.set(planRef.collection('tasks').doc(t.id), t.toJson());
//     }
//     await batch.commit();
//   }
//
//   @override
//   Future<void> updateTaskCompletion(uid, planId, taskId,
//           {required bool completed}) =>
//       _user(uid).collection('plans').doc(planId)
//           .collection('tasks').doc(taskId)
//           .update({'completed': completed,
//                    'completedAt': completed ? FieldValue.serverTimestamp() : null});
//   …
// }
//
// 5. Swap NoopSyncStore for FirestoreSyncStore in ServiceBundle.create().
// ---------------------------------------------------------------------------

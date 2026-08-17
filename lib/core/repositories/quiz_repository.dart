import '../models/quiz.dart';
import '../services/backend/sync_store.dart';
import '../services/local/local_store.dart';

class QuizRepository {
  QuizRepository({
    required LocalStore store,
    required SyncStore sync,
    required String uid,
  })  : _store = store,
        _sync = sync,
        _uid = uid;

  final LocalStore _store;
  final SyncStore _sync;
  final String _uid;

  List<QuizAttempt> loadAttempts() =>
      _store.readList(LocalStore.kQuizzes).map(QuizAttempt.fromJson).toList();

  Future<void> addAttempt(QuizAttempt attempt) async {
    final List<QuizAttempt> attempts = loadAttempts()..add(attempt);
    if (attempts.length > 300) {
      attempts.removeRange(0, attempts.length - 300);
    }
    await _store.writeList(
      LocalStore.kQuizzes,
      attempts.map((QuizAttempt a) => a.toJson()).toList(),
    );
    try {
      await _sync.logQuizAttempt(_uid, attempt);
    } catch (_) {
      // Best-effort mirror; the local log is authoritative.
    }
  }

  /// Accuracy per subject, used by the Progress screen to point the user at
  /// their weakest area.
  Map<String, double> accuracyBySubject() {
    final Map<String, int> correct = <String, int>{};
    final Map<String, int> total = <String, int>{};
    for (final QuizAttempt a in loadAttempts()) {
      correct[a.subject] = (correct[a.subject] ?? 0) + a.correct;
      total[a.subject] = (total[a.subject] ?? 0) + a.total;
    }
    return <String, double>{
      for (final MapEntry<String, int> e in total.entries)
        if (e.value > 0) e.key: (correct[e.key] ?? 0) / e.value,
    };
  }
}

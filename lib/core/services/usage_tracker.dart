import '../utils/date_x.dart';
import 'local/local_store.dart';

/// Free-tier limits. Pro removes all of them.
class FreeTier {
  const FreeTier._();

  /// One active exam at a time.
  static const int maxActiveExams = 1;

  /// AI plan generations per day.
  static const int planGenerationsPerDay = 2;

  /// AI quizzes per day.
  static const int quizzesPerDay = 3;

  /// AI answer explanations per day.
  static const int explanationsPerDay = 5;
}

enum AiFeature { plan, quiz, explanation }

extension AiFeatureX on AiFeature {
  String get key => name;

  int get freeDailyLimit => switch (this) {
        AiFeature.plan => FreeTier.planGenerationsPerDay,
        AiFeature.quiz => FreeTier.quizzesPerDay,
        AiFeature.explanation => FreeTier.explanationsPerDay,
      };

  String get label => switch (this) {
        AiFeature.plan => 'study plan',
        AiFeature.quiz => 'quiz',
        AiFeature.explanation => 'explanation',
      };
}

/// Tracks daily AI usage for the free tier.
///
/// NOTE: this is a client-side convenience counter that keeps the UI honest
/// and avoids pointless network calls. It is not a security boundary — the
/// serverless AI function must enforce the same limits per uid, because
/// anything client-side can be bypassed.
class UsageTracker {
  UsageTracker(this._store);

  final LocalStore _store;

  Map<String, dynamic> _load() {
    final Map<String, dynamic> raw =
        _store.readMap(LocalStore.kAiUsage) ?? <String, dynamic>{};
    // Counters reset at midnight local time.
    if (raw['day'] != DateX.todayKey()) {
      return <String, dynamic>{'day': DateX.todayKey()};
    }
    return raw;
  }

  int used(AiFeature feature) {
    final Object? v = _load()[feature.key];
    return v is int ? v : 0;
  }

  int remaining(AiFeature feature, {required bool isPro}) {
    if (isPro) return 1 << 30;
    final int left = feature.freeDailyLimit - used(feature);
    return left < 0 ? 0 : left;
  }

  bool canUse(AiFeature feature, {required bool isPro}) =>
      isPro || remaining(feature, isPro: false) > 0;

  Future<void> record(AiFeature feature) async {
    final Map<String, dynamic> data = _load();
    data['day'] = DateX.todayKey();
    data[feature.key] = used(feature) + 1;
    await _store.writeMap(LocalStore.kAiUsage, data);
  }

  /// Human-readable allowance line for the AI hub, e.g. "2 of 3 left today".
  String allowanceLabel(AiFeature feature, {required bool isPro}) {
    if (isPro) return 'Unlimited';
    final int left = remaining(feature, isPro: false);
    return '$left of ${feature.freeDailyLimit} left today';
  }
}

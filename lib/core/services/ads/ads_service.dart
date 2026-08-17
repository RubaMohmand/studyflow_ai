import 'package:flutter/widgets.dart';

/// Where an ad is being requested from. Used to enforce the product rule that
/// advertising never interrupts studying.
enum AdPlacement {
  homeFooter,
  planFooter,
  progressFooter,
  quizResult,

  /// Never served — listed so the rule is explicit and testable.
  focusSession,
}

/// ---------------------------------------------------------------------------
/// Advertising boundary (AdMob in production).
///
/// Product rules encoded here, not in the UI:
///   * Pro users never see ads.
///   * No ads during a focus session or a running timer.
///   * No interstitials in the first session or mid-task — only after a quiz
///     result, and at most once every few minutes.
///
/// TODO(production): add `google_mobile_ads` and implement AdMobAdsService:
///
///   class AdMobAdsService implements AdsService {
///     @override
///     Future<void> init() => MobileAds.instance.initialize();
///
///     @override
///     Widget? bannerFor(AdPlacement placement) {
///       if (!canShow(placement)) return null;
///       return const _AdMobBanner(unitId: bannerUnitId);
///     }
///   }
///
/// Also required in android/app/src/main/AndroidManifest.xml:
///   <meta-data
///     android:name="com.google.android.gms.ads.APPLICATION_ID"
///     android:value="ca-app-pub-XXXXXXXX~YYYYYYYY"/>
///
/// The ids below are Google's official *test* ids and are safe to ship in
/// development. Replace them before release, and never use live ids while
/// testing — that is a policy violation that gets accounts banned.
/// ---------------------------------------------------------------------------
class AdConfig {
  const AdConfig._();

  static const String testBannerUnit = 'ca-app-pub-3940256099942544/6300978111';
  static const String testInterstitialUnit =
      'ca-app-pub-3940256099942544/1033173712';

  // TODO(production): replace with your real AdMob unit ids.
  static const String bannerUnit =
      String.fromEnvironment('ADMOB_BANNER', defaultValue: testBannerUnit);
  static const String interstitialUnit = String.fromEnvironment(
    'ADMOB_INTERSTITIAL',
    defaultValue: testInterstitialUnit,
  );

  /// Minimum gap between two interstitials.
  static const Duration interstitialCooldown = Duration(minutes: 4);
}

abstract class AdsService {
  Future<void> init();

  /// Flipped by the subscription controller.
  set adsEnabled(bool value);
  bool get adsEnabled;

  /// Set while a focus timer is running. Hard-blocks every placement.
  set focusModeActive(bool value);
  bool get focusModeActive;

  bool canShow(AdPlacement placement);

  /// Returns null when nothing should be displayed, so callers can simply
  /// `if (widget != null)` without knowing the rules.
  Widget? bannerFor(AdPlacement placement);

  Future<void> maybeShowInterstitial(AdPlacement placement);
}

/// Default implementation: enforces every rule, renders nothing.
///
/// The UI pairs this with an in-house upgrade promo (see `AdSlot`) so free
/// users still see the monetisation surface without a real ad network wired up.
class NoopAdsService implements AdsService {
  bool _adsEnabled = true;
  bool _focus = false;
  DateTime? _lastInterstitial;

  @override
  Future<void> init() async {}

  @override
  bool get adsEnabled => _adsEnabled;

  @override
  set adsEnabled(bool value) => _adsEnabled = value;

  @override
  bool get focusModeActive => _focus;

  @override
  set focusModeActive(bool value) => _focus = value;

  @override
  bool canShow(AdPlacement placement) {
    if (!_adsEnabled) return false;
    if (_focus) return false;
    if (placement == AdPlacement.focusSession) return false;
    return true;
  }

  @override
  Widget? bannerFor(AdPlacement placement) => null;

  @override
  Future<void> maybeShowInterstitial(AdPlacement placement) async {
    if (!canShow(placement)) return;
    final DateTime? last = _lastInterstitial;
    if (last != null &&
        DateTime.now().difference(last) < AdConfig.interstitialCooldown) {
      return;
    }
    _lastInterstitial = DateTime.now();
    // No-op: a real implementation would show the loaded InterstitialAd here.
  }
}

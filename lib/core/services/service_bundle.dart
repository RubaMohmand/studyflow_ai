import 'ads/ads_service.dart';
import 'ai/ai_service.dart';
import 'ai/mock_ai_service.dart';
import 'ai/remote_ai_service.dart';
import 'auth/auth_service.dart';
import 'backend/sync_store.dart';
import 'local/local_store.dart';
import 'subscription/subscription_service.dart';
import 'usage_tracker.dart';

/// Composition root.
///
/// Every third-party integration is chosen here and nowhere else. Switching
/// from mocks to production is a matter of editing [create] — no feature code
/// imports Firebase, RevenueCat, AdMob or an AI vendor directly.
class ServiceBundle {
  ServiceBundle({
    required this.store,
    required this.auth,
    required this.sync,
    required this.ai,
    required this.subscriptions,
    required this.ads,
    required this.usage,
  });

  final LocalStore store;
  final AuthService auth;
  final SyncStore sync;
  final AiService ai;
  final SubscriptionService subscriptions;
  final AdsService ads;
  final UsageTracker usage;

  static Future<ServiceBundle> create() async {
    final LocalStore store = await LocalStore.open();
    await store.migrateIfNeeded();

    // --- Auth ------------------------------------------------------------
    // TODO(production): swap for FirebaseAuthService once firebase_auth is
    // added and google-services.json is in place.
    final LocalAuthService auth = LocalAuthService(store);
    final AuthUser user = await auth.restore();

    // --- Cloud persistence -------------------------------------------------
    // TODO(production): swap for FirestoreSyncStore (see sync_store.dart).
    final SyncStore sync = NoopSyncStore();

    // --- AI ----------------------------------------------------------------
    // The on-device engine is always available. When AI_ENDPOINT is provided
    // at build time we prefer the cloud provider but keep the local engine as
    // an automatic fallback, so a dropped connection never blocks a plan.
    final MockAiService onDevice = MockAiService();
    final AiService ai = AiConfig.isConfigured
        ? ResilientAiService(
            primary: RemoteAiService(
              endpoint: AiConfig.endpoint,
              tokenProvider: auth.idToken,
            ),
            fallback: onDevice,
          )
        : onDevice;

    // --- Monetisation ------------------------------------------------------
    // TODO(production): swap for RevenueCatSubscriptionService.
    final MockSubscriptionService subscriptions =
        MockSubscriptionService(store);
    await subscriptions.init(user.uid);

    // TODO(production): swap for AdMobAdsService.
    final AdsService ads = NoopAdsService()
      ..adsEnabled = !subscriptions.status.isPro;
    await ads.init();

    return ServiceBundle(
      store: store,
      auth: auth,
      sync: sync,
      ai: ai,
      subscriptions: subscriptions,
      ads: ads,
      usage: UsageTracker(store),
    );
  }

  String get uid => auth.currentUser?.uid ?? 'local';

  /// Surfaced in Profile > About so the active configuration is visible
  /// without digging through code.
  Map<String, String> get diagnostics => <String, String>{
        'AI provider': ai.providerLabel,
        'AI endpoint': AiConfig.isConfigured ? 'configured' : 'on-device only',
        'Cloud sync': sync.isConfigured ? 'on' : 'off (local only)',
        'Billing': subscriptions is MockSubscriptionService
            ? 'simulated'
            : 'store',
      };
}

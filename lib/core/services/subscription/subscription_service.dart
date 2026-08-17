import 'dart:async';

import 'package:flutter/foundation.dart';

import '../local/local_store.dart';

@immutable
class PlanOffer {
  const PlanOffer({
    required this.id,
    required this.title,
    required this.price,
    required this.period,
    this.badge,
    this.subtitle = '',
    this.highlight = false,
  });

  final String id;
  final String title;
  final String price;
  final String period;
  final String? badge;
  final String subtitle;
  final bool highlight;
}

@immutable
class SubscriptionStatus {
  const SubscriptionStatus({
    required this.isPro,
    this.productId,
    this.expiresAt,
    this.willRenew = false,
    this.source = 'none',
  });

  static const SubscriptionStatus free = SubscriptionStatus(isPro: false);

  final bool isPro;
  final String? productId;
  final DateTime? expiresAt;
  final bool willRenew;
  final String source;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'isPro': isPro,
        'productId': productId,
        'expiresAt': expiresAt?.toIso8601String(),
        'willRenew': willRenew,
        'source': source,
      };

  factory SubscriptionStatus.fromJson(Map<String, dynamic> json) =>
      SubscriptionStatus(
        isPro: json['isPro'] == true,
        productId: json['productId'] as String?,
        expiresAt: json['expiresAt'] is String
            ? DateTime.tryParse(json['expiresAt'] as String)
            : null,
        willRenew: json['willRenew'] == true,
        source: (json['source'] as String?) ?? 'none',
      );
}

class PurchaseCancelled implements Exception {
  const PurchaseCancelled();
}

class PurchaseFailed implements Exception {
  const PurchaseFailed(this.message);
  final String message;
}

/// ---------------------------------------------------------------------------
/// Subscription boundary (RevenueCat in production).
///
/// TODO(production): add `purchases_flutter` and implement:
///
///   class RevenueCatSubscriptionService implements SubscriptionService {
///     static const _apiKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');
///
///     @override
///     Future<void> init(String uid) async {
///       await Purchases.setLogLevel(LogLevel.warn);
///       await Purchases.configure(
///         PurchasesConfiguration(_apiKey)..appUserID = uid,
///       );
///       Purchases.addCustomerInfoUpdateListener(_onInfo);
///       _onInfo(await Purchases.getCustomerInfo());
///     }
///
///     void _onInfo(CustomerInfo info) {
///       final ent = info.entitlements.all['pro'];
///       _emit(SubscriptionStatus(
///         isPro: ent?.isActive ?? false,
///         productId: ent?.productIdentifier,
///         expiresAt: DateTime.tryParse(ent?.expirationDate ?? ''),
///         willRenew: ent?.willRenew ?? false,
///         source: 'revenuecat',
///       ));
///     }
///
///     @override
///     Future<bool> purchase(String packageId) async { … Purchases.purchasePackage … }
///
///     @override
///     Future<bool> restore() async { … Purchases.restorePurchases() … }
///   }
///
/// Entitlement id used throughout the app: `pro`.
/// Product ids: `studyflow_pro_monthly`, `studyflow_pro_yearly`.
///
/// IMPORTANT: treat the client entitlement as a UX hint only. Gate anything
/// that costs money (AI generations) server-side using RevenueCat webhooks
/// writing the entitlement into Firestore.
/// ---------------------------------------------------------------------------
abstract class SubscriptionService {
  Future<void> init(String uid);

  SubscriptionStatus get status;

  Stream<SubscriptionStatus> get statusChanges;

  Future<List<PlanOffer>> offers();

  /// Returns true when the purchase completed and Pro is active.
  Future<bool> purchase(String productId);

  Future<bool> restore();

  /// Debug affordance only — hidden behind a long-press in Profile so the
  /// paywall and Pro states can be reviewed without a Play Store account.
  Future<void> debugSetPro(bool value);
}

/// Local implementation used until RevenueCat keys are configured.
/// Purchases are simulated and persisted so Pro survives a restart.
class MockSubscriptionService implements SubscriptionService {
  MockSubscriptionService(this._store);

  final LocalStore _store;
  final StreamController<SubscriptionStatus> _controller =
      StreamController<SubscriptionStatus>.broadcast();

  SubscriptionStatus _status = SubscriptionStatus.free;

  static const List<PlanOffer> catalogue = <PlanOffer>[
    PlanOffer(
      id: 'studyflow_pro_monthly',
      title: 'Monthly',
      price: r'$2.99',
      period: 'per month',
      subtitle: 'Cancel anytime',
    ),
    PlanOffer(
      id: 'studyflow_pro_yearly',
      title: 'Yearly',
      price: r'$19.99',
      period: 'per year',
      badge: 'Save 44%',
      subtitle: r'Works out at $1.67 / month',
      highlight: true,
    ),
  ];

  @override
  SubscriptionStatus get status => _status;

  @override
  Stream<SubscriptionStatus> get statusChanges => _controller.stream;

  @override
  Future<void> init(String uid) async {
    final Map<String, dynamic>? stored =
        _store.readMap(LocalStore.kSubscription);
    if (stored != null) {
      final SubscriptionStatus restored = SubscriptionStatus.fromJson(stored);
      // Respect expiry so the paywall reappears like it would in production.
      final DateTime? exp = restored.expiresAt;
      _status = (exp != null && exp.isBefore(DateTime.now()))
          ? SubscriptionStatus.free
          : restored;
    }
    _controller.add(_status);
  }

  @override
  Future<List<PlanOffer>> offers() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return catalogue;
  }

  @override
  Future<bool> purchase(String productId) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    final bool yearly = productId.contains('yearly');
    await _apply(
      SubscriptionStatus(
        isPro: true,
        productId: productId,
        expiresAt: DateTime.now().add(Duration(days: yearly ? 365 : 30)),
        willRenew: true,
        source: 'mock',
      ),
    );
    return true;
  }

  @override
  Future<bool> restore() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final Map<String, dynamic>? stored =
        _store.readMap(LocalStore.kSubscription);
    if (stored == null) return false;
    final SubscriptionStatus restored = SubscriptionStatus.fromJson(stored);
    if (!restored.isPro) return false;
    await _apply(restored);
    return true;
  }

  @override
  Future<void> debugSetPro(bool value) => _apply(
        value
            ? SubscriptionStatus(
                isPro: true,
                productId: 'debug',
                expiresAt: DateTime.now().add(const Duration(days: 30)),
                source: 'debug',
              )
            : SubscriptionStatus.free,
      );

  Future<void> _apply(SubscriptionStatus next) async {
    _status = next;
    await _store.writeMap(LocalStore.kSubscription, next.toJson());
    _controller.add(next);
  }

  void dispose() => _controller.close();
}

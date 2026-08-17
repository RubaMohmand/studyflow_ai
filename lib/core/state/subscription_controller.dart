import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/ads/ads_service.dart';
import '../services/subscription/subscription_service.dart';

/// Exposes entitlement state to the UI and keeps the ads service in sync with
/// it, so "Pro removes ads" is enforced in one place.
class SubscriptionController extends ChangeNotifier {
  SubscriptionController({
    required SubscriptionService service,
    required AdsService ads,
  })  : _service = service,
        _ads = ads {
    _status = _service.status;
    _ads.adsEnabled = !_status.isPro;
    _sub = _service.statusChanges.listen(_onStatus);
  }

  final SubscriptionService _service;
  final AdsService _ads;
  StreamSubscription<SubscriptionStatus>? _sub;

  SubscriptionStatus _status = SubscriptionStatus.free;
  List<PlanOffer> _offers = MockSubscriptionService.catalogue;
  bool _busy = false;
  String? _message;

  bool get isPro => _status.isPro;
  SubscriptionStatus get status => _status;
  List<PlanOffer> get offers => _offers;
  bool get isBusy => _busy;
  String? get message => _message;

  void _onStatus(SubscriptionStatus status) {
    _status = status;
    _ads.adsEnabled = !status.isPro;
    notifyListeners();
  }

  Future<void> loadOffers() async {
    try {
      _offers = await _service.offers();
    } catch (_) {
      // Keep the built-in catalogue so the paywall never renders empty.
    }
    notifyListeners();
  }

  /// Returns true when the user is now Pro.
  Future<bool> purchase(String productId) async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      final bool ok = await _service.purchase(productId);
      _message = ok ? 'Welcome to Pro' : 'Purchase not completed';
      return ok;
    } on PurchaseCancelled {
      _message = null;
      return false;
    } on PurchaseFailed catch (e) {
      _message = e.message;
      return false;
    } catch (_) {
      _message = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> restore() async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      final bool ok = await _service.restore();
      _message = ok
          ? 'Purchases restored'
          : 'No previous purchase found for this account';
      return ok;
    } catch (_) {
      _message = 'Could not reach the store. Try again later.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> debugTogglePro() => _service.debugSetPro(!isPro);

  void clearMessage() {
    _message = null;
  }

  /// Set while the focus timer runs so no ad can appear mid-session.
  void setFocusMode(bool active) => _ads.focusModeActive = active;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

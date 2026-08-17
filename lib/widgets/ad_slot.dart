import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/ads/ads_service.dart';
import '../core/state/app_controller.dart';
import '../core/state/subscription_controller.dart';
import '../features/subscription/premium_screen.dart';
import 'premium_card.dart';

/// Renders advertising for free users, and nothing at all for Pro.
///
/// All the policy lives in [AdsService] — this widget only asks. When no ad
/// network is wired up it falls back to the in-house upgrade promo, so the
/// monetisation surface is visible and reviewable without AdMob configured.
class AdSlot extends StatelessWidget {
  const AdSlot({
    super.key,
    required this.placement,
    this.fallbackToPromo = true,
  });

  final AdPlacement placement;
  final bool fallbackToPromo;

  @override
  Widget build(BuildContext context) {
    final SubscriptionController subs = context.watch<SubscriptionController>();
    if (subs.isPro) return const SizedBox.shrink();

    final AdsService ads = context.read<AppController>().services.ads;
    if (!ads.canShow(placement)) return const SizedBox.shrink();

    final Widget? banner = ads.bannerFor(placement);
    if (banner != null) {
      return Semantics(
        label: 'Advertisement',
        child: banner,
      );
    }

    if (!fallbackToPromo) return const SizedBox.shrink();

    return UpgradePromo(
      headline: 'Studying ad-free',
      subline: 'Pro removes ads and unlocks unlimited AI.',
      onTap: () => PremiumScreen.open(context),
    );
  }
}

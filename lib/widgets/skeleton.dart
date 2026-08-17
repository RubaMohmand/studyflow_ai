import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

/// Shimmering placeholder block.
///
/// One controller drives every skeleton on a screen via [SkeletonGroup] when
/// present, otherwise each block animates itself.
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 8,
  });

  const Skeleton.circle({super.key, required double size})
      : width = size,
        height = size,
        borderRadius = size / 2;

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color base =
        p.isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05);
    final Color highlight =
        p.isDark ? Colors.white.withOpacity(0.11) : Colors.black.withOpacity(0.03);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: LinearGradient(
                begin: Alignment(-1.6 + t * 3.2, 0),
                end: Alignment(-0.6 + t * 3.2, 0),
                colors: <Color>[base, highlight, base],
                stops: const <double>[0.0, 0.5, 1.0],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Dashboard-shaped loading state, shown while the controller bootstraps.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    Widget card({required double height}) => Container(
          height: height,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: AppRadius.card,
            border: Border.all(color: p.border),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Skeleton(width: 90, height: 11),
              const Gap(AppSpacing.md),
              Skeleton(width: MediaQuery.of(context).size.width * 0.45, height: 26),
              const Gap(AppSpacing.sm),
              const Skeleton(width: 140, height: 12),
              const Spacer(),
              const Skeleton(height: 8, borderRadius: 4),
            ],
          ),
        );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.gutter(context),
        AppSpacing.md,
        AppSpacing.gutter(context),
        120,
      ),
      children: <Widget>[
        const Row(
          children: <Widget>[
            Skeleton.circle(size: 46),
            Gap.h(12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Skeleton(width: 110, height: 12),
                Gap(8),
                Skeleton(width: 70, height: 16),
              ],
            ),
          ],
        ),
        const Gap(AppSpacing.xl),
        card(height: 190),
        const Gap(AppSpacing.md),
        card(height: 150),
        const Gap(AppSpacing.md),
        card(height: 120),
      ],
    );
  }
}

/// Generic list placeholder used by Plan and Quiz.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.count = 4, this.itemHeight = 84});

  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      children: List<Widget>.generate(
        count,
        (int i) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Container(
            height: itemHeight,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: AppRadius.inner,
              border: Border.all(color: p.border),
            ),
            child: const Row(
              children: <Widget>[
                Skeleton(width: 44, height: 44, borderRadius: 14),
                Gap.h(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Skeleton(width: 120, height: 13),
                      Gap(10),
                      Skeleton(width: 80, height: 11),
                    ],
                  ),
                ),
                Skeleton(width: 60, height: 30, borderRadius: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

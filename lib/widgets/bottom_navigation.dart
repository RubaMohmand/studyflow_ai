import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

class NavDestination {
  const NavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const List<NavDestination> kNavDestinations = <NavDestination>[
  NavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  NavDestination(
    label: 'Plan',
    icon: Icons.calendar_today_outlined,
    activeIcon: Icons.calendar_month_rounded,
  ),
  NavDestination(
    label: 'AI',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome,
  ),
  NavDestination(
    label: 'Progress',
    icon: Icons.insights_outlined,
    activeIcon: Icons.insights_rounded,
  ),
  NavDestination(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
  ),
];

/// Floating glass navigation bar with a gradient pill that slides between
/// destinations, and per-icon scale/cross-fade transitions.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  static const double height = 66;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        bottomInset > 0 ? bottomInset * 0.5 + 6 : AppSpacing.sm + 4,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: p.isDark
                  ? const Color(0xFF15151D).withOpacity(0.82)
                  : Colors.white.withOpacity(0.86),
              borderRadius: BorderRadius.circular(AppRadius.xxl),
              border: Border.all(color: p.border),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: p.isDark
                      ? Colors.black.withOpacity(0.5)
                      : Colors.black.withOpacity(0.08),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                  spreadRadius: -8,
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final int count = kNavDestinations.length;
                final double itemWidth = constraints.maxWidth / count;
                const double pillInset = 8;

                return Stack(
                  children: <Widget>[
                    // Sliding gradient indicator.
                    AnimatedPositioned(
                      duration: AppDuration.medium,
                      curve: AppCurves.emphasized,
                      left: itemWidth * index + pillInset,
                      top: 8,
                      bottom: 8,
                      width: itemWidth - pillInset * 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: <Color>[
                              p.accent.withOpacity(0.26),
                              p.accentAlt.withOpacity(0.16),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppRadius.lg),
                          border: Border.all(
                            color: p.accent.withOpacity(0.30),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List<Widget>.generate(count, (int i) {
                        return Expanded(
                          child: _NavItem(
                            destination: kNavDestinations[i],
                            selected: i == index,
                            onTap: () {
                              if (i == index) return;
                              Haptics.selection();
                              onChanged(i);
                            },
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = selected ? p.accentSoft : p.textTertiary;

    return Semantics(
      selected: selected,
      button: true,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: selected ? 1 : 0),
          duration: AppDuration.medium,
          curve: AppCurves.emphasized,
          builder: (BuildContext context, double t, Widget? _) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Transform.translate(
                  offset: Offset(0, -1.5 * t),
                  child: Transform.scale(
                    scale: 1 + 0.13 * t,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Opacity(
                          opacity: 1 - t,
                          child: Icon(destination.icon, size: 21, color: color),
                        ),
                        Opacity(
                          opacity: t,
                          child: Icon(
                            destination.activeIcon,
                            size: 21,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Gap(3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w500,
                    color: Color.lerp(p.textTertiary, p.accentSoft, t),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

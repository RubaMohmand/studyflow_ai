import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../widgets/bottom_navigation.dart';
import '../ai/ai_hub_screen.dart';
import '../home/home_screen.dart';
import '../planner/daily_plan_screen.dart';
import '../profile/profile_screen.dart';
import '../progress/progress_screen.dart';

/// Lets any descendant switch tabs — e.g. Home's "View full plan" jumps to the
/// Plan tab instead of pushing a duplicate route.
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.goToTab,
    required this.currentIndex,
    required super.child,
  });

  final void Function(int index) goToTab;
  final int currentIndex;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) =>
      oldWidget.currentIndex != currentIndex;
}

class RootShell extends StatefulWidget {
  const RootShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  late int _index = widget.initialIndex;

  // IndexedStack keeps every tab alive, so scroll position, in-flight quiz
  // state and chart animations all survive a tab switch. Entry animations run
  // once, on first build of each page, which is the correct behaviour — an
  // animation that replays on every tab tap becomes noise fast.
  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    DailyPlanScreen(),
    AiHubScreen(),
    ProgressScreen(),
    ProfileScreen(),
  ];

  void _goTo(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return ShellScope(
      goToTab: _goTo,
      currentIndex: _index,
      child: Scaffold(
        backgroundColor: p.background,
        extendBody: true,
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: AppBottomNavigation(
          index: _index,
          onChanged: _goTo,
        ),
      ),
    );
  }
}

/// Bottom padding every scrollable page should reserve so content clears the
/// floating navigation bar.
double shellBottomPadding(BuildContext context) =>
    AppBottomNavigation.height + MediaQuery.of(context).padding.bottom + 26;

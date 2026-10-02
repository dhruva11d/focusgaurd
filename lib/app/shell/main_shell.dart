import 'package:flutter/material.dart';

import '../../design/floating_pill_nav.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/session_history/presentation/pages/session_history_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';

/// Personal Mode's persistent navigation shell — the actual navigation
/// *model* the reference set uses everywhere (a floating pill bottom nav
/// island), replacing what used to be a purely route-push hierarchy
/// (Home → push → History, Home → push → Settings) with real tabs.
///
/// [IndexedStack] keeps all three tabs mounted (History's scroll
/// position, any in-progress Settings edit survive switching away and
/// back), same tradeoff Flutter's own tabbed-navigation examples make.
///
/// Back-button behavior (standard Android tabbed-nav pattern, the same
/// one Gmail/most tabbed apps use): system back on a non-Focus tab
/// returns to the Focus tab first, rather than immediately exiting the
/// app — [PopScope] only *lets* the pop through (which exits the app,
/// since this route sits at the bottom of the stack) once the Focus tab
/// is already showing.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // `final`, not `const` — a per-item icon builder closure isn't a
  // constant expression, unlike the raw `IconData` this used to be.
  static final _items = [
    FloatingPillNavItem(
      icon: (size, color) =>
          Icon(Icons.self_improvement_outlined, size: size, color: color),
      label: 'Focus',
    ),
    FloatingPillNavItem(
      // A plain clock reads thinner and cleaner than `history_outlined`'s
      // clock-with-backward-arrow glyph, better matching this bar's
      // minimal, single-weight icon language.
      icon: (size, color) =>
          Icon(Icons.access_time_outlined, size: size, color: color),
      label: 'History',
    ),
    FloatingPillNavItem(
      // Slim sliders read lighter than the bulkier gear glyph — same
      // reasoning as History's swap above.
      icon: (size, color) =>
          Icon(Icons.tune_outlined, size: size, color: color),
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: [
              HomePage(onViewAllHistory: () => setState(() => _index = 1)),
              const SessionHistoryPage(),
              SettingsPage(),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: FloatingPillNav(
                items: _items,
                selectedIndex: _index,
                onSelected: (index) => setState(() => _index = index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

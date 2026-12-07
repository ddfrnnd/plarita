import 'dart:async';
import 'dart:ui';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:plarita/core/supabase/supabase_bootstrap.dart';
import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/screens/auth_screen.dart';
import 'package:plarita/screens/challenges_screen.dart';
import 'package:plarita/screens/history_screen.dart';
import 'package:plarita/screens/home_screen.dart';
import 'package:plarita/screens/profile_screen.dart';
import 'package:plarita/screens/run_tracker_screen.dart';
import 'package:plarita/services/auth_service.dart';
import 'package:plarita/state/run_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseBootstrap.initialize();
  runApp(const PlaritaApp());
}

class PlaritaApp extends StatefulWidget {
  const PlaritaApp({super.key});

  @override
  State<PlaritaApp> createState() => _PlaritaAppState();
}

class _PlaritaAppState extends State<PlaritaApp> {
  final RunStore _store = RunStore();
  final PlaritaAuthService _authService = PlaritaAuthService();
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _store.load();
    _authSub = _authService.onAuthStateChange.listen((_) {
      _store.handleAuthChanged();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final requiresSignIn =
        SupabaseBootstrap.isReady && _authService.currentUser == null;

    return MaterialApp(
      title: 'Plarita',
      debugShowCheckedModeBanner: false,
      theme: PlaritaTheme.lightTheme,
      home: requiresSignIn
          ? AuthScreen(authService: _authService)
          : AnimatedBuilder(
              animation: _store,
              builder: (context, _) => _MainShell(
                store: _store,
                authService: _authService,
              ),
            ),
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell({
    required this.store,
    required this.authService,
  });

  final RunStore store;
  final PlaritaAuthService authService;

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  static const int _runTabIndex = 2;

  int _selectedIndex = 0;
  bool _runTabInitialized = false;

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == _runTabIndex) {
        _runTabInitialized = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        store: widget.store,
        onStartRunTap: () => _selectTab(_runTabIndex),
        onSeeAllTap: () => _selectTab(3),
      ),
      ChallengesScreen(
        onJoinTap: () => _selectTab(_runTabIndex),
      ),
      if (_runTabInitialized)
        RunTrackerScreen(
          store: widget.store,
          onRunSaved: () => _selectTab(3),
          onBackTap: () => _selectTab(0),
        )
      else
        const SizedBox.shrink(),
      HistoryScreen(
        store: widget.store,
        onStartRunTap: () => _selectTab(_runTabIndex),
      ),
      ProfileScreen(
        store: widget.store,
        authService: widget.authService,
      ),
    ];

    final showNavbar = _selectedIndex != _runTabIndex;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          if (showNavbar)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _PlaritaFloatingNavbar(
                    selectedIndex: _selectedIndex,
                    onSelect: _selectTab,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaritaFloatingNavbar extends StatelessWidget {
  const _PlaritaFloatingNavbar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 70),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Material(
              color: PlaritaDS.bgGlass,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    _NavItem(
                      label: 'Home',
                      icon: FluentIcons.home_24_regular,
                      activeIcon: FluentIcons.home_24_filled,
                      selected: selectedIndex == 0,
                      onTap: () => onSelect(0),
                    ),
                    _NavItem(
                      label: 'Challenge',
                      icon: FluentIcons.trophy_24_regular,
                      activeIcon: FluentIcons.trophy_24_filled,
                      selected: selectedIndex == 1,
                      onTap: () => onSelect(1),
                    ),
                    // Center Primary Run Button
                    Expanded(
                      child: Center(
                        heightFactor: 1,
                        child: Semantics(
                          button: true,
                          label: 'Start run',
                          child: Tooltip(
                            message: 'Start run',
                            child: Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: Ink(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: PlaritaDS.fabGradient,
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => onSelect(2),
                                  child: const Icon(
                                    FluentIcons.run_24_filled,
                                    color: PlaritaDS.textOnAccent,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _NavItem(
                      label: 'Activity',
                      icon: FluentIcons.data_trending_24_regular,
                      activeIcon: FluentIcons.data_trending_24_filled,
                      selected: selectedIndex == 3,
                      onTap: () => onSelect(3),
                    ),
                    _NavItem(
                      label: 'Profile',
                      icon: FluentIcons.person_24_regular,
                      activeIcon: FluentIcons.person_24_filled,
                      selected: selectedIndex == 4,
                      onTap: () => onSelect(4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PlaritaDS.accentSolid : PlaritaDS.textSecondary;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 3,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: selected
                        ? PlaritaDS.accentSolid
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Icon(selected ? activeIcon : icon, size: 22, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

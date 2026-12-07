import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/screens/activity_detail_screen.dart';
import 'package:plarita/screens/activity_share_screen.dart';
import 'package:plarita/screens/edit_activity_screen.dart';
import 'package:plarita/screens/leaderboard_screen.dart';
import 'package:plarita/state/run_store.dart';

double _relativeLuminance(Color c) {
  double lin(double channel) => channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _contrastRatio(Color fg, Color bg) {
  final l1 = _relativeLuminance(fg);
  final l2 = _relativeLuminance(bg);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('PlaritaDS semantic color pairs meet WCAG 2.2 AA thresholds', () {
    // Text pairs (>= 4.5:1)
    final textPairs = <(String, Color, Color)>[
      ('textPrimary on bgPage', PlaritaDS.textPrimary, PlaritaDS.bgPage),
      ('textPrimary on bgSubtle', PlaritaDS.textPrimary, PlaritaDS.bgSubtle),
      ('textSecondary on bgPage', PlaritaDS.textSecondary, PlaritaDS.bgPage),
      ('textSecondary on bgSubtle', PlaritaDS.textSecondary, PlaritaDS.bgSubtle),
      ('textMuted on bgPage', PlaritaDS.textMuted, PlaritaDS.bgPage),
      ('textMuted on bgSubtle', PlaritaDS.textMuted, PlaritaDS.bgSubtle),
      ('accentText on bgPage', PlaritaDS.accentText, PlaritaDS.bgPage),
      ('accentText on bgSubtle', PlaritaDS.accentText, PlaritaDS.bgSubtle),
      ('accentText on accentSubtle', PlaritaDS.accentText, PlaritaDS.accentSubtle),
      ('textOnAccent on accentSolid', PlaritaDS.textOnAccent, PlaritaDS.accentSolid),
      ('textOnAccent on accentDeep', PlaritaDS.textOnAccent, PlaritaDS.accentDeep),
      ('textOnAccent on controlPrimaryBg', PlaritaDS.textOnAccent, PlaritaDS.controlPrimaryBg),
      ('textOnAccent on controlFinishBg', PlaritaDS.textOnAccent, PlaritaDS.controlFinishBg),
      ('textOnAccent on controlLockBg', PlaritaDS.textOnAccent, PlaritaDS.controlLockBg),
      ('textOnAccent on dangerSolid', PlaritaDS.textOnAccent, PlaritaDS.dangerSolid),
      ('successText on bgPage', PlaritaDS.successText, PlaritaDS.bgPage),
      ('successText on bgSubtle', PlaritaDS.successText, PlaritaDS.bgSubtle),
      ('warningText on bgPage', PlaritaDS.warningText, PlaritaDS.bgPage),
      ('emberText on bgSubtle', PlaritaDS.emberText, PlaritaDS.bgSubtle),
      ('dangerText on bgPage', PlaritaDS.dangerText, PlaritaDS.bgPage),
      ('textSecondary on pausedSurface', PlaritaDS.textSecondary, PlaritaDS.pausedSurface),
      ('textPrimary on currentSplitSurface', PlaritaDS.textPrimary, PlaritaDS.currentSplitSurface),
    ];

    for (final (name, fg, bg) in textPairs) {
      final ratio = _contrastRatio(fg, bg);
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: '$name measured ${ratio.toStringAsFixed(2)}:1 (requires >= 4.5:1)',
      );
    }

    // Non-text graphical / UI accent pairs (>= 3.0:1)
    expect(_contrastRatio(PlaritaDS.accentGraphic, PlaritaDS.bgPage), greaterThanOrEqualTo(3.0));
    expect(_contrastRatio(PlaritaDS.accentGraphic, PlaritaDS.bgSubtle), greaterThanOrEqualTo(3.0));
  });

  testWidgets('Secondary screens render cleanly under PlaritaTheme.lightTheme', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = RunStore();
    final sampleRun = store.runs.first;

    // Leaderboard
    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: const LeaderboardScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('Top Runners'), findsOneWidget);

    // Edit Activity
    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: EditActivityScreen(run: sampleRun),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Edit Activity'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);

    // Activity Share
    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: ActivityShareScreen(
          run: sampleRun,
          category: 'Running',
          dateLabel: 'Mon, Nov 24 · 06:30 AM',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Preview'), findsOneWidget);

    // Activity Detail
    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: ActivityDetailScreen(
          run: sampleRun,
          store: store,
          category: 'Running',
          categoryIcon: Icons.directions_run_rounded,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(sampleRun.title), findsOneWidget);
  });
}

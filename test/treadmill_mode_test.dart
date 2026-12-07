import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/screens/run_tracker_screen.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/widgets/run/pre_run_sheets.dart';
import 'package:plarita/widgets/run/run_countdown_overlay.dart';
import 'package:plarita/widgets/run/treadmill_tracker_view.dart';

void main() {
  testWidgets(
    'Treadmill mode covers all 5 Figma flows: Pre-Run, Countdown, Active, Locked, Paused & Finish',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = RunStore();
      final initialRunCount = store.runs.length;
      var savedTriggered = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: PlaritaTheme.lightTheme,
          home: RunTrackerScreen(
            store: store,
            initialActivity: RunActivityOption.treadmill,
            onRunSaved: () => savedTriggered = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Pre-Run — Treadmill · Default (Figma 12375:9637)
      expect(find.text('Treadmill'), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('Steps'), findsOneWidget);
      expect(find.byTooltip('Start treadmill workout'), findsOneWidget);

      // Verify activity switcher opens sheet and shows Outdoor / Indoor options
      await tester.tap(find.text('Treadmill'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Outdoor'), findsOneWidget);
      expect(find.text('Indoor'), findsOneWidget);
      // Select Treadmill again to dismiss sheet
      await tester.tap(find.text('Treadmill').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 2. Countdown — Treadmill (Figma 12577:5543)
      await tester.tap(find.byTooltip('Start treadmill workout'));
      await tester.pump();
      expect(find.byType(RunCountdownOverlay), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Get Ready!'), findsOneWidget);
      expect(find.text('Lari kamu akan segera dimulai'), findsOneWidget);

      // Advance through 3 -> 2 -> 1 -> GO -> Active
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('2'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('1'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('GO'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 700));

      // 3. Active — Treadmill (Figma 12850:7469)
      expect(find.byType(RunCountdownOverlay), findsNothing);
      expect(find.text('TIME'), findsOneWidget);
      expect(find.text('Steps'), findsOneWidget);
      expect(find.byTooltip('Pause treadmill workout'), findsOneWidget);
      expect(find.byTooltip('Lock screen'), findsOneWidget);

      // Advance 6 seconds so time and steps increment live
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('00:06'), findsOneWidget);
      expect(find.text('0'), findsNothing);

      // 4. Active — Treadmill · Locked (Figma 12850:7524)
      await tester.tap(find.byTooltip('Lock screen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byTooltip('Pause treadmill workout'), findsNothing);
      expect(find.byTooltip('Hold to unlock treadmill screen'), findsOneWidget);

      // Hold unlock button for 850ms to unlock back to Active
      final unlockFinder = find.byTooltip('Hold to unlock treadmill screen');
      final unlockGesture = await tester.startGesture(
        tester.getCenter(unlockFinder),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));
      await unlockGesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byTooltip('Pause treadmill workout'), findsOneWidget);

      // 5. Paused — Treadmill (Figma 12850:7344)
      await tester.tap(find.byTooltip('Pause treadmill workout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('PAUSED'), findsOneWidget);
      expect(find.byTooltip('Resume treadmill workout'), findsOneWidget);
      expect(find.byTooltip('Hold to finish treadmill workout'), findsOneWidget);

      // Resume works cleanly
      await tester.tap(find.byTooltip('Resume treadmill workout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('PAUSED'), findsNothing);
      expect(find.byTooltip('Pause treadmill workout'), findsOneWidget);

      // Pause again and Hold to Finish -> saves indoor Treadmill RunSession
      await tester.tap(find.byTooltip('Pause treadmill workout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final finishFinder = find.byTooltip('Hold to finish treadmill workout');
      final finishGesture = await tester.startGesture(
        tester.getCenter(finishFinder),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));
      await finishGesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(store.runs.length, initialRunCount + 1);
      expect(store.runs.first.activityType, 'Treadmill');
      expect(store.runs.first.isIndoor, isTrue);
      expect(find.text('Run Completed!'), findsOneWidget);

      await tester.tap(find.text('View Activity'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(savedTriggered, isTrue);
    },
  );

  testWidgets(
    'TreadmillTrackerView renders cleanly at narrow 320x640 width and 2x text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final state in TreadmillViewState.values) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MaterialApp(
              theme: PlaritaTheme.lightTheme,
              home: Scaffold(
                body: TreadmillTrackerView(
                  viewState: state,
                  timeText: '18:42',
                  steps: 800,
                  onBackTap: () {},
                  onActivityTap: () {},
                  onSettingsTap: () {},
                  onStartTap: () {},
                  onPauseTap: () {},
                  onResumeTap: () {},
                  onLockTap: () {},
                  onUnlockConfirmed: () async {},
                  onFinishConfirmed: () async {},
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        expect(find.text('Treadmill'), findsOneWidget);
        expect(find.text('18:42'), findsOneWidget);
        expect(find.text('800'), findsOneWidget);
      }
    },
  );
}

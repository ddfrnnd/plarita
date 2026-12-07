import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plarita/main.dart';
import 'package:plarita/screens/rewards_screen.dart';

void main() {
  testWidgets('PlaritaApp renders home dashboard with compact bottom navbar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PlaritaApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Good Morning!'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Featured Challenges'), findsOneWidget);

    // Ensure floating navbar stays compact at the bottom (not covering screen)
    final navbarMaterial = find.ancestor(
      of: find.text('Home'),
      matching: find.byType(ClipRRect),
    );
    final navbarRect = tester.getRect(navbarMaterial.first);
    expect(navbarRect.height, lessThan(95));
    expect(navbarRect.top, greaterThan(650));

    // Switch across all main tabs and verify no layout overflow
    await tester.tap(find.text('Challenge'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('All Challenges'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Personal Records'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Morning Run GBK'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Weekly Distance Goal'), findsOneWidget);
  });

  testWidgets('RewardsScreen renders cleanly at narrow width and 2x text scale', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(2.0),
        ),
        child: MaterialApp(home: RewardsScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Rewards'), findsOneWidget);
    expect(find.text('Available Rewards'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plarita/core/map/plarita_map_tiles.dart';
import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/main.dart';
import 'package:plarita/screens/run_tracker_screen.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/widgets/run/pre_run_sheets.dart';

void main() {
  test('PlaritaMapTiles uses DisabledMapCachingProvider and mutable headers', () {
    final provider = PlaritaMapTiles.createTileProvider();
    addTearDown(provider.dispose);

    expect(provider.cachingProvider, isA<DisabledMapCachingProvider>());
    expect(provider.headers['User-Agent'], contains('com.plarita.plarita'));

    // TileLayer calls headers.putIfAbsent(...) during construction; verify map is mutable.
    expect(
      () => provider.headers.putIfAbsent('X-Test', () => 'ok'),
      returnsNormally,
    );
  });

  test('MapTileFailoverController progresses through failover sources and resets on retry', () {
    final controller = MapTileFailoverController();
    addTearDown(controller.dispose);

    expect(controller.style, RunMapStyle.standard);
    expect(controller.currentSource.id, 'maptiler-bright');
    expect(controller.allSourcesFailed, isFalse);

    // 2 errors below threshold (3) should not switch source yet.
    for (var i = 0; i < 2; i++) {
      controller.recordTileError(
        style: RunMapStyle.standard,
        sourceIndex: 0,
        reloadVersion: 0,
      );
    }
    expect(controller.sourceIndex, 0);

    // 3rd error switches to Carto Voyager.
    controller.recordTileError(
      style: RunMapStyle.standard,
      sourceIndex: 0,
      reloadVersion: 0,
    );
    expect(controller.sourceIndex, 1);
    expect(controller.currentSource.id, 'carto-voyager');

    // Stale errors from sourceIndex 0 must be ignored.
    for (var i = 0; i < 5; i++) {
      controller.recordTileError(
        style: RunMapStyle.standard,
        sourceIndex: 0,
        reloadVersion: 0,
      );
    }
    expect(controller.sourceIndex, 1);

    // 3 errors on Carto switch to OSM.
    for (var i = 0; i < 3; i++) {
      controller.recordTileError(
        style: RunMapStyle.standard,
        sourceIndex: 1,
        reloadVersion: 0,
      );
    }
    expect(controller.sourceIndex, 2);
    expect(controller.currentSource.id, 'osm-standard');
    expect(controller.allSourcesFailed, isFalse);

    // 3 errors on OSM mark allSourcesFailed = true.
    for (var i = 0; i < 3; i++) {
      controller.recordTileError(
        style: RunMapStyle.standard,
        sourceIndex: 2,
        reloadVersion: 0,
      );
    }
    expect(controller.allSourcesFailed, isTrue);

    // Retry resets to primary source and increments reloadVersion.
    controller.retry();
    expect(controller.sourceIndex, 0);
    expect(controller.allSourcesFailed, isFalse);
    expect(controller.reloadVersion, 1);
    expect(controller.currentSource.id, 'maptiler-bright');

    // Satellite failover: MapTiler Hybrid -> Esri World Imagery -> allSourcesFailed.
    controller.setStyle(RunMapStyle.satellite);
    expect(controller.currentSource.id, 'maptiler-hybrid');
    for (var i = 0; i < 3; i++) {
      controller.recordTileError(
        style: RunMapStyle.satellite,
        sourceIndex: 0,
        reloadVersion: 1,
      );
    }
    expect(controller.currentSource.id, 'esri-imagery');
    for (var i = 0; i < 3; i++) {
      controller.recordTileError(
        style: RunMapStyle.satellite,
        sourceIndex: 1,
        reloadVersion: 1,
      );
    }
    expect(controller.allSourcesFailed, isTrue);
  });

  testWidgets('PlaritaMapRetryBanner appears on failure and retries on tap', (
    WidgetTester tester,
  ) async {
    final controller = MapTileFailoverController(errorThreshold: 1);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: Scaffold(
          body: Center(child: PlaritaMapRetryBanner(controller: controller)),
        ),
      ),
    );

    expect(find.text('Map unavailable · Tap to retry'), findsNothing);

    // Exhaust all 3 standard sources (threshold = 1 each).
    controller.recordTileError(style: RunMapStyle.standard, sourceIndex: 0, reloadVersion: 0);
    controller.recordTileError(style: RunMapStyle.standard, sourceIndex: 1, reloadVersion: 0);
    controller.recordTileError(style: RunMapStyle.standard, sourceIndex: 2, reloadVersion: 0);
    await tester.pump();

    expect(find.text('Map unavailable · Tap to retry'), findsOneWidget);

    await tester.tap(find.text('Map unavailable · Tap to retry'));
    await tester.pump();

    expect(controller.allSourcesFailed, isFalse);
    expect(controller.sourceIndex, 0);
    expect(controller.reloadVersion, 1);
    expect(find.text('Map unavailable · Tap to retry'), findsNothing);
  });

  testWidgets('PlaritaApp lazily mounts RunTrackerScreen when opening Run tab', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PlaritaApp());
    await tester.pump(const Duration(milliseconds: 250));

    // Not mounted offstage while user is on Home.
    expect(find.byType(RunTrackerScreen), findsNothing);
    expect(find.byType(FlutterMap), findsNothing);

    // Opening Run tab mounts RunTrackerScreen with FlutterMap + PlaritaTileLayer.
    await tester.tap(find.byTooltip('Start run'));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(RunTrackerScreen), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(PlaritaTileLayer), findsOneWidget);
    expect(find.text('GPS'), findsOneWidget);
    expect(find.text('SIM'), findsNothing);
  });

  testWidgets('RunTrackerScreen remounts map cleanly after switching Treadmill -> Running', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = RunStore();

    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: RunTrackerScreen(
          store: store,
          onRunSaved: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(FlutterMap), findsOneWidget);

    // Switch to Treadmill (unmounts FlutterMap & disposes its TileProvider).
    await tester.tap(find.text('Running'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Treadmill'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FlutterMap), findsNothing);

    // Switch back to Running (mounts a fresh PlaritaTileLayer with new NetworkTileProvider).
    await tester.tap(find.text('Treadmill'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Running'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(PlaritaTileLayer), findsOneWidget);
    expect(find.text('GPS'), findsOneWidget);
    expect(find.text('SIM'), findsNothing);
  });
}

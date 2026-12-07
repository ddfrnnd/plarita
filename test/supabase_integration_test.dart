import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plarita/core/supabase/supabase_bootstrap.dart';
import 'package:plarita/core/supabase/supabase_config.dart';
import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/screens/auth_screen.dart';
import 'package:plarita/screens/profile_screen.dart';
import 'package:plarita/services/auth_service.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/utils/uuid_v4.dart';

void main() {
  test('generateUuidV4 creates valid RFC-4122 v4 UUIDs', () {
    final a = generateUuidV4();
    final b = generateUuidV4();

    expect(isValidUuid(a), isTrue);
    expect(isValidUuid(b), isTrue);
    expect(a, isNot(equals(b)));
    expect(isValidUuid('run-1'), isFalse);
  });

  test('RunSession round-trips cleanly through Supabase map format', () {
    final id = generateUuidV4();
    final original = RunSession(
      id: id,
      title: 'Treadmill • Evening Pace',
      dateISO: '2026-12-08T01:30:00.000Z',
      distanceKm: 5.25,
      durationSec: 1620,
      calories: 326,
      elevationGainM: 0,
      activityType: 'Treadmill',
      isIndoor: true,
      steps: 6410,
      photoUrl: 'https://example.supabase.co/storage/v1/object/public/activity-photos/u1/p.jpg',
      routePoints: const [
        RoutePoint(latitude: -6.9735, longitude: 110.4148, altitude: 12.5, timestampMs: 1000),
      ],
    );

    final row = original.toSupabaseMap('user-uuid-123');
    expect(row['user_id'], 'user-uuid-123');
    expect(row['activity_type'], 'Treadmill');
    expect(row['is_indoor'], isTrue);
    expect(row['steps'], 6410);

    final restored = RunSession.fromSupabaseMap(row);
    expect(restored.id, original.id);
    expect(restored.title, original.title);
    expect(restored.dateISO, original.dateISO);
    expect(restored.distanceKm, original.distanceKm);
    expect(restored.durationSec, original.durationSec);
    expect(restored.calories, original.calories);
    expect(restored.elevationGainM, original.elevationGainM);
    expect(restored.activityType, 'Treadmill');
    expect(restored.isIndoor, isTrue);
    expect(restored.steps, 6410);
    expect(restored.photoUrl, original.photoUrl);
    expect(restored.routePoints, hasLength(1));
    expect(restored.routePoints.first.altitude, 12.5);
  });

  test('SupabaseConfig and Bootstrap safely stay offline without dart-defines', () async {
    expect(SupabaseConfig.isConfigured, isFalse);
    final ok = await SupabaseBootstrap.initialize();
    expect(ok, isFalse);
    expect(SupabaseBootstrap.isReady, isFalse);

    final auth = PlaritaAuthService();
    expect(auth.isAvailable, isFalse);
    await expectLater(
      () => auth.signInWithEmail(email: 'a@b.com', password: 'secret'),
      throwsA(isA<AuthFailure>()),
    );
  });

  testWidgets('AuthScreen renders Sign In, Sign Up, and Google Sign-In cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlaritaTheme.lightTheme,
        home: AuthScreen(authService: PlaritaAuthService()),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Runner Name'), findsNothing);

    // Switch to Sign Up tab
    await tester.tap(find.text('Sign Up'));
    await tester.pump();

    expect(find.text('Create Plarita Account'), findsOneWidget);
    expect(find.text('Runner Name'), findsOneWidget);

    // Submitting empty form triggers validation
    await tester.ensureVisible(find.text('Create Account'));
    await tester.pump();
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Enter at least 2 characters'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('ProfileScreen opens AuthScreen from Sync with Supabase card', (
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
        home: ProfileScreen(store: store),
      ),
    );
    await tester.pump();

    expect(find.text('Sync with Supabase'), findsOneWidget);
    await tester.tap(find.text('Sign In / Create Account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });
}

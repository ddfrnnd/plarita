import 'package:flutter_test/flutter_test.dart';

import 'package:plarita/models/run_session.dart';
import 'package:plarita/utils/run_analytics.dart';

RunSession _makeRun({
  required String id,
  required DateTime date,
  required double distanceKm,
  int durationSec = 1800,
  int calories = 300,
  String title = 'Morning Run',
  String activityType = 'Running',
  bool isIndoor = false,
}) {
  return RunSession(
    id: id,
    title: title,
    dateISO: date.toIso8601String(),
    distanceKm: distanceKm,
    durationSec: durationSec,
    calories: calories,
    elevationGainM: 10,
    routePoints: const [],
    activityType: activityType,
    isIndoor: isIndoor,
  );
}

void main() {
  group('RunSession serialization', () {
    test('preserves activityType and isIndoor and infers legacy JSON', () {
      final session = _makeRun(
        id: 'r1',
        date: DateTime(2026, 11, 24, 7, 30),
        distanceKm: 4.5,
        title: 'Treadmill • Morning Run',
        activityType: 'Treadmill',
        isIndoor: true,
      );
      final roundTrip = RunSession.fromJson(session.toJson());
      expect(roundTrip.activityType, 'Treadmill');
      expect(roundTrip.isIndoor, isTrue);

      final legacy = RunSession.fromJson({
        'id': 'legacy-1',
        'title': 'Indoor Treadmill 3K',
        'dateISO': DateTime(2026, 11, 20).toIso8601String(),
        'distanceKm': 3.0,
        'durationSec': 1000,
        'calories': 186,
        'elevationGainM': 0,
        'routePoints': const <dynamic>[],
      });
      expect(legacy.activityType, 'Treadmill');
      expect(legacy.isIndoor, isTrue);
    });
  });

  group('Streaks', () {
    test('counts consecutive calendar days and ignores duplicate same-day runs', () {
      // Tuesday 24 Nov 2026
      final now = DateTime(2026, 11, 24, 15, 0);
      final runs = [
        _makeRun(id: '1', date: DateTime(2026, 11, 23, 7, 0), distanceKm: 5),
        _makeRun(id: '2', date: DateTime(2026, 11, 23, 18, 0), distanceKm: 3),
        _makeRun(id: '3', date: DateTime(2026, 11, 22, 8, 0), distanceKm: 4),
        // gap on 21 Nov
        _makeRun(id: '4', date: DateTime(2026, 11, 20, 6, 0), distanceKm: 6),
        _makeRun(id: '5', date: DateTime(2026, 11, 19, 6, 0), distanceKm: 5),
        _makeRun(id: '6', date: DateTime(2026, 11, 18, 6, 0), distanceKm: 4),
      ];

      expect(hasRunOnDate(runs, now), isFalse);
      expect(computeCurrentStreakDays(runs, now: now), 2);
      expect(computeLongestStreakDays(runs), 3);

      // Broken streak when latest run was 2+ days ago
      final oldRuns = [
        _makeRun(id: 'old', date: DateTime(2026, 11, 20, 6, 0), distanceKm: 5),
      ];
      expect(computeCurrentStreakDays(oldRuns, now: now), 0);
    });
  });

  group('WeeklySummary', () {
    test('computes real this-week vs last-week totals split by indoor/outdoor', () {
      // Tuesday 24 Nov 2026 -> current week Mon 23 Nov .. Sun 29 Nov
      // previous week Mon 16 Nov .. Sun 22 Nov
      final now = DateTime(2026, 11, 24, 15, 0);
      final runs = [
        _makeRun(
          id: 'this-out',
          date: DateTime(2026, 11, 23, 7, 0),
          distanceKm: 8.0,
          durationSec: 2400, // 5'00"/km
          calories: 496,
        ),
        _makeRun(
          id: 'this-in',
          date: DateTime(2026, 11, 24, 9, 0),
          distanceKm: 3.5,
          durationSec: 1200,
          calories: 217,
          activityType: 'Treadmill',
          isIndoor: true,
        ),
        _makeRun(
          id: 'prev-out',
          date: DateTime(2026, 11, 19, 7, 0),
          distanceKm: 5.0,
          durationSec: 1800, // 6'00"/km
          calories: 310,
        ),
      ];

      final outdoor = computeWeeklySummary(runs, isOutdoor: true, now: now);
      expect(outdoor.totalKm, closeTo(8.0, 0.001));
      expect(outdoor.totalCalories, 496);
      expect(outdoor.kmDelta.text, '3.0');
      expect(outdoor.kmDelta.trend, MetricTrend.up);
      expect(outdoor.caloriesDelta.text, '186');
      expect(outdoor.caloriesDelta.trend, MetricTrend.up);
      expect(outdoor.durationDelta.text, '10m');
      expect(outdoor.durationDelta.trend, MetricTrend.up);
      // Pace improved from 360s/km to 300s/km (+17%)
      expect(outdoor.paceDelta.text, '17%');
      expect(outdoor.paceDelta.trend, MetricTrend.up);

      final indoor = computeWeeklySummary(runs, isOutdoor: false, now: now);
      expect(indoor.totalKm, closeTo(3.5, 0.001));
      expect(indoor.totalCalories, 217);
      expect(indoor.kmDelta.text, '3.5');
      expect(indoor.kmDelta.trend, MetricTrend.up);
    });
  });

  group('PeriodStats', () {
    final now = DateTime(2026, 11, 24, 15, 0);
    final runs = [
      _makeRun(
        id: 'd1',
        date: DateTime(2026, 11, 24, 6, 30), // 04.00-08.00 bucket, Tue
        distanceKm: 5.0,
        calories: 310,
        activityType: 'Running',
      ),
      _makeRun(
        id: 'd2',
        date: DateTime(2026, 11, 24, 17, 15), // 16.00-20.00 bucket, Tue
        distanceKm: 4.0,
        calories: 248,
        activityType: 'Cycling',
      ),
      _makeRun(
        id: 'prev-day',
        date: DateTime(2026, 11, 23, 8, 0), // Mon
        distanceKm: 6.0,
        calories: 372,
        activityType: 'Running',
      ),
      _makeRun(
        id: 'oct',
        date: DateTime(2026, 10, 10, 7, 0), // Q4, W2 of Oct
        distanceKm: 10.0,
        calories: 620,
        activityType: 'Running',
      ),
    ];

    test('aggregates Day hourly buckets and filters by activity category', () {
      final allDay = computePeriodStats(
        runs,
        period: AnalyticsPeriod.day,
        dateOffset: 0,
        activityFilter: 'All Activities',
        now: now,
      );
      expect(allDay.totalKm, closeTo(9.0, 0.001));
      expect(allDay.activityCount, 2);
      expect(allDay.buckets[1].value, closeTo(5.0, 0.001)); // 04.00
      expect(allDay.buckets[4].value, closeTo(4.0, 0.001)); // 16.00
      expect(allDay.distanceDelta.text, '3.0');
      expect(allDay.distanceDelta.trend, MetricTrend.up);

      final runningOnly = computePeriodStats(
        runs,
        period: AnalyticsPeriod.day,
        dateOffset: 0,
        activityFilter: 'Running',
        now: now,
      );
      expect(runningOnly.totalKm, closeTo(5.0, 0.001));
      expect(runningOnly.activityCount, 1);
      expect(runningOnly.distanceDelta.text, '1.0');
      expect(runningOnly.distanceDelta.trend, MetricTrend.down);
    });

    test('aggregates Week, Month, Year buckets and handles dateOffset', () {
      final week = computePeriodStats(
        runs,
        period: AnalyticsPeriod.week,
        dateOffset: 0,
        activityFilter: 'All Activities',
        now: now,
      );
      expect(week.buckets.length, 7);
      expect(week.buckets[0].value, closeTo(6.0, 0.001)); // Mon
      expect(week.buckets[1].value, closeTo(9.0, 0.001)); // Tue
      expect(week.comparisonLabel, 'vs last week');

      final prevMonth = computePeriodStats(
        runs,
        period: AnalyticsPeriod.month,
        dateOffset: -1,
        activityFilter: 'All Activities',
        now: now,
      );
      expect(prevMonth.dateLabel, 'October 2026');
      expect(prevMonth.totalKm, closeTo(10.0, 0.001));
      expect(prevMonth.buckets[1].value, closeTo(10.0, 0.001)); // W2

      final year = computePeriodStats(
        runs,
        period: AnalyticsPeriod.year,
        dateOffset: 0,
        activityFilter: 'All Activities',
        now: now,
      );
      expect(year.dateLabel, '2026');
      expect(year.buckets[3].value, closeTo(25.0, 0.001)); // Q4

      final weekActivities = computePeriodStats(
        runs,
        period: AnalyticsPeriod.week,
        dateOffset: 0,
        activityFilter: 'All Activities',
        metric: AnalyticsMetric.activities,
        now: now,
      );
      expect(weekActivities.buckets[0].value, 1.0); // Mon: 1 run
      expect(weekActivities.buckets[1].value, 2.0); // Tue: 2 runs

      final weekCalories = computePeriodStats(
        runs,
        period: AnalyticsPeriod.week,
        dateOffset: 0,
        activityFilter: 'All Activities',
        metric: AnalyticsMetric.calories,
        now: now,
      );
      expect(weekCalories.buckets[1].value, 558.0); // Tue: 310 + 248 kcal
    });
  });
}

import 'package:plarita/models/run_session.dart';
import 'package:plarita/utils/run_formatters.dart';

enum MetricTrend { up, down, flat }

class MetricDelta {
  const MetricDelta({
    required this.text,
    required this.trend,
  });

  final String text;
  final MetricTrend trend;
}

enum AnalyticsPeriod { day, week, month, year }

enum AnalyticsMetric { distance, activities, calories, avgPace }

class ChartBucket {
  const ChartBucket({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

class WeeklySummary {
  const WeeklySummary({
    required this.totalKm,
    required this.totalDurationSec,
    required this.totalCalories,
    required this.avgPaceText,
    required this.kmDelta,
    required this.caloriesDelta,
    required this.durationDelta,
    required this.paceDelta,
  });

  final double totalKm;
  final int totalDurationSec;
  final int totalCalories;
  final String avgPaceText;
  final MetricDelta kmDelta;
  final MetricDelta caloriesDelta;
  final MetricDelta durationDelta;
  final MetricDelta paceDelta;
}

class PeriodStats {
  const PeriodStats({
    required this.dateLabel,
    required this.comparisonLabel,
    required this.buckets,
    required this.totalKm,
    required this.activityCount,
    required this.totalDurationSec,
    required this.totalCalories,
    required this.avgPaceText,
    required this.distanceDelta,
    required this.activitiesDelta,
    required this.caloriesDelta,
    required this.paceDelta,
  });

  final String dateLabel;
  final String comparisonLabel;
  final List<ChartBucket> buckets;
  final double totalKm;
  final int activityCount;
  final int totalDurationSec;
  final int totalCalories;
  final String avgPaceText;
  final MetricDelta distanceDelta;
  final MetricDelta activitiesDelta;
  final MetricDelta caloriesDelta;
  final MetricDelta paceDelta;
}

const List<String> _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Resolves a normalized activity category (`Running`, `Treadmill`, `Cycling`, `Walking`).
String inferActivityCategory(RunSession run) {
  final raw = run.activityType.trim().toLowerCase();
  if (raw == 'cycling') return 'Cycling';
  if (raw == 'treadmill') return 'Treadmill';
  if (raw == 'walking') return 'Walking';

  final lowerTitle = run.title.toLowerCase();
  if (lowerTitle.contains('cycling') ||
      lowerTitle.contains('sepeda') ||
      lowerTitle.contains('bike')) {
    return 'Cycling';
  }
  if (run.isIndoor ||
      lowerTitle.contains('treadmill') ||
      lowerTitle.contains('indoor')) {
    return 'Treadmill';
  }
  if (lowerTitle.contains('walk') || lowerTitle.contains('jalan')) {
    return 'Walking';
  }
  return 'Running';
}

bool isIndoorSession(RunSession run) =>
    run.isIndoor || inferActivityCategory(run) == 'Treadmill';

DateTime? _parseLocalDate(String dateISO) =>
    DateTime.tryParse(dateISO)?.toLocal();

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

DateTime _startOfWeek(DateTime dt) {
  final day = _dateOnly(dt);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

/// Returns whether at least one session occurred on [date]'s local calendar day.
bool hasRunOnDate(List<RunSession> runs, DateTime date) {
  final target = _dateOnly(date);
  for (final run in runs) {
    final dt = _parseLocalDate(run.dateISO);
    if (dt != null && _dateOnly(dt) == target) return true;
  }
  return false;
}

/// Counts consecutive calendar days with at least one activity, anchored at
/// today (or yesterday if the user hasn't logged today's run yet).
int computeCurrentStreakDays(List<RunSession> runs, {DateTime? now}) {
  final days = <DateTime>{};
  for (final run in runs) {
    final dt = _parseLocalDate(run.dateISO);
    if (dt != null) days.add(_dateOnly(dt));
  }
  if (days.isEmpty) return 0;

  final today = _dateOnly(now ?? DateTime.now());
  final yesterday = today.subtract(const Duration(days: 1));

  DateTime cursor;
  if (days.contains(today)) {
    cursor = today;
  } else if (days.contains(yesterday)) {
    cursor = yesterday;
  } else {
    return 0;
  }

  var streak = 0;
  while (days.contains(cursor)) {
    streak += 1;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Computes the all-time longest consecutive-day streak across [runs].
int computeLongestStreakDays(List<RunSession> runs) {
  final uniqueDays = <DateTime>{};
  for (final run in runs) {
    final dt = _parseLocalDate(run.dateISO);
    if (dt != null) uniqueDays.add(_dateOnly(dt));
  }
  if (uniqueDays.isEmpty) return 0;

  final sorted = uniqueDays.toList()..sort();
  var best = 1;
  var current = 1;

  for (var i = 1; i < sorted.length; i++) {
    final diffDays = sorted[i].difference(sorted[i - 1]).inDays;
    if (diffDays == 1) {
      current += 1;
      if (current > best) best = current;
    } else if (diffDays > 1) {
      current = 1;
    }
  }
  return best;
}

List<RunSession> _runsInRange(
  List<RunSession> runs,
  DateTime startInclusive,
  DateTime endExclusive,
) {
  return runs.where((run) {
    final dt = _parseLocalDate(run.dateISO);
    if (dt == null) return false;
    return !dt.isBefore(startInclusive) && dt.isBefore(endExclusive);
  }).toList();
}

double? _avgPaceSecPerKm(double distanceKm, int durationSec) {
  if (distanceKm < 0.02 || durationSec <= 0) return null;
  final secPerKm = durationSec / distanceKm;
  if (secPerKm > 3600) return null;
  return secPerKm;
}

MetricDelta _formatDoubleDelta(double diff, {int fractionDigits = 1}) {
  final rounded = double.parse(diff.toStringAsFixed(fractionDigits));
  if (rounded == 0) {
    return MetricDelta(
      text: 0.0.toStringAsFixed(fractionDigits),
      trend: MetricTrend.flat,
    );
  }
  return MetricDelta(
    text: rounded.abs().toStringAsFixed(fractionDigits),
    trend: rounded > 0 ? MetricTrend.up : MetricTrend.down,
  );
}

MetricDelta _formatIntDelta(int diff, {String suffix = ''}) {
  if (diff == 0) {
    return MetricDelta(text: '0$suffix', trend: MetricTrend.flat);
  }
  return MetricDelta(
    text: '${diff.abs()}$suffix',
    trend: diff > 0 ? MetricTrend.up : MetricTrend.down,
  );
}

MetricDelta _formatPercentDelta(double current, double previous) {
  if (current == 0 && previous == 0) {
    return const MetricDelta(text: '0%', trend: MetricTrend.flat);
  }
  if (previous <= 0) {
    return const MetricDelta(text: '100%', trend: MetricTrend.up);
  }
  final pct = (((current - previous) / previous) * 100).round();
  if (pct == 0) {
    return const MetricDelta(text: '0%', trend: MetricTrend.flat);
  }
  return MetricDelta(
    text: '${pct.abs()}%',
    trend: pct > 0 ? MetricTrend.up : MetricTrend.down,
  );
}

/// For running pace, fewer seconds per km is faster (an improvement = `up`).
MetricDelta _formatPacePercentDelta(double? currentSecPerKm, double? prevSecPerKm) {
  if (currentSecPerKm == null || prevSecPerKm == null || prevSecPerKm <= 0) {
    return const MetricDelta(text: '0%', trend: MetricTrend.flat);
  }
  final improvementPct =
      (((prevSecPerKm - currentSecPerKm) / prevSecPerKm) * 100).round();
  if (improvementPct == 0) {
    return const MetricDelta(text: '0%', trend: MetricTrend.flat);
  }
  return MetricDelta(
    text: '${improvementPct.abs()}%',
    trend: improvementPct > 0 ? MetricTrend.up : MetricTrend.down,
  );
}

/// Computes current Monday–Sunday weekly stats vs previous week, filtered by
/// indoor/outdoor mode.
WeeklySummary computeWeeklySummary(
  List<RunSession> runs, {
  required bool isOutdoor,
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  final thisWeekStart = _startOfWeek(refNow);
  final nextWeekStart = thisWeekStart.add(const Duration(days: 7));
  final prevWeekStart = thisWeekStart.subtract(const Duration(days: 7));

  final envRuns = runs.where((r) => isIndoorSession(r) != isOutdoor).toList();
  final currentRuns = _runsInRange(envRuns, thisWeekStart, nextWeekStart);
  final prevRuns = _runsInRange(envRuns, prevWeekStart, thisWeekStart);

  final currKm = currentRuns.fold<double>(0.0, (s, r) => s + r.distanceKm);
  final currSec = currentRuns.fold<int>(0, (s, r) => s + r.durationSec);
  final currKcal = currentRuns.fold<int>(0, (s, r) => s + r.calories);
  final currPace = _avgPaceSecPerKm(currKm, currSec);

  final prevKm = prevRuns.fold<double>(0.0, (s, r) => s + r.distanceKm);
  final prevSec = prevRuns.fold<int>(0, (s, r) => s + r.durationSec);
  final prevKcal = prevRuns.fold<int>(0, (s, r) => s + r.calories);
  final prevPace = _avgPaceSecPerKm(prevKm, prevSec);

  final avgPaceText = currPace != null
      ? '${formatPace(currKm, currSec)} /km'
      : '-:- /km';

  return WeeklySummary(
    totalKm: currKm,
    totalDurationSec: currSec,
    totalCalories: currKcal,
    avgPaceText: avgPaceText,
    kmDelta: _formatDoubleDelta(currKm - prevKm, fractionDigits: 1),
    caloriesDelta: _formatIntDelta(currKcal - prevKcal),
    durationDelta: _formatIntDelta(
      (currSec ~/ 60) - (prevSec ~/ 60),
      suffix: 'm',
    ),
    paceDelta: _formatPacePercentDelta(currPace, prevPace),
  );
}

/// Computes real period-filtered totals, bar chart buckets, and previous-period
/// comparisons for the Activity Progress screen.
PeriodStats computePeriodStats(
  List<RunSession> runs, {
  required AnalyticsPeriod period,
  required int dateOffset,
  required String activityFilter,
  AnalyticsMetric metric = AnalyticsMetric.distance,
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();

  final filteredByActivity = activityFilter == 'All Activities'
      ? runs
      : runs
          .where(
            (r) =>
                inferActivityCategory(r).toLowerCase() ==
                activityFilter.toLowerCase(),
          )
          .toList();

  late DateTime start;
  late DateTime end;
  late DateTime prevStart;
  late DateTime prevEnd;
  late String dateLabel;
  late String comparisonLabel;

  switch (period) {
    case AnalyticsPeriod.day:
      start = _dateOnly(refNow).add(Duration(days: dateOffset));
      end = start.add(const Duration(days: 1));
      prevStart = start.subtract(const Duration(days: 1));
      prevEnd = start;
      dateLabel = '${start.day} ${_fullMonths[start.month - 1]} ${start.year}';
      comparisonLabel = 'vs last day';
    case AnalyticsPeriod.week:
      start = _startOfWeek(refNow).add(Duration(days: dateOffset * 7));
      end = start.add(const Duration(days: 7));
      prevStart = start.subtract(const Duration(days: 7));
      prevEnd = start;
      final weekEndDisplay = end.subtract(const Duration(days: 1));
      if (start.month == weekEndDisplay.month) {
        dateLabel =
            '${start.day} – ${weekEndDisplay.day} ${_shortMonths[start.month - 1]}';
      } else {
        dateLabel =
            '${start.day} ${_shortMonths[start.month - 1]} – ${weekEndDisplay.day} ${_shortMonths[weekEndDisplay.month - 1]}';
      }
      comparisonLabel = 'vs last week';
    case AnalyticsPeriod.month:
      start = DateTime(refNow.year, refNow.month + dateOffset, 1);
      end = DateTime(start.year, start.month + 1, 1);
      prevStart = DateTime(start.year, start.month - 1, 1);
      prevEnd = start;
      dateLabel = '${_fullMonths[start.month - 1]} ${start.year}';
      comparisonLabel = 'vs last month';
    case AnalyticsPeriod.year:
      start = DateTime(refNow.year + dateOffset, 1, 1);
      end = DateTime(start.year + 1, 1, 1);
      prevStart = DateTime(start.year - 1, 1, 1);
      prevEnd = start;
      dateLabel = '${start.year}';
      comparisonLabel = 'vs last year';
  }

  final periodRuns = _runsInRange(filteredByActivity, start, end);
  final prevRuns = _runsInRange(filteredByActivity, prevStart, prevEnd);

  final currKm = periodRuns.fold<double>(0.0, (s, r) => s + r.distanceKm);
  final currSec = periodRuns.fold<int>(0, (s, r) => s + r.durationSec);
  final currKcal = periodRuns.fold<int>(0, (s, r) => s + r.calories);
  final currPace = _avgPaceSecPerKm(currKm, currSec);

  final prevKm = prevRuns.fold<double>(0.0, (s, r) => s + r.distanceKm);
  final prevSec = prevRuns.fold<int>(0, (s, r) => s + r.durationSec);
  final prevKcal = prevRuns.fold<int>(0, (s, r) => s + r.calories);
  final prevPace = _avgPaceSecPerKm(prevKm, prevSec);

  final buckets = _buildBuckets(period, periodRuns, metric);
  final avgPaceText =
      currPace != null ? formatPace(currKm, currSec) : '--:--';

  return PeriodStats(
    dateLabel: dateLabel,
    comparisonLabel: comparisonLabel,
    buckets: buckets,
    totalKm: currKm,
    activityCount: periodRuns.length,
    totalDurationSec: currSec,
    totalCalories: currKcal,
    avgPaceText: avgPaceText,
    distanceDelta: _formatDoubleDelta(currKm - prevKm, fractionDigits: 1),
    activitiesDelta: _formatIntDelta(periodRuns.length - prevRuns.length),
    caloriesDelta: _formatPercentDelta(currKcal.toDouble(), prevKcal.toDouble()),
    paceDelta: _formatPacePercentDelta(currPace, prevPace),
  );
}

List<ChartBucket> _buildBuckets(
  AnalyticsPeriod period,
  List<RunSession> periodRuns,
  AnalyticsMetric metric,
) {
  final labels = switch (period) {
    AnalyticsPeriod.day => const [
        '00.00',
        '04.00',
        '08.00',
        '12.00',
        '16.00',
        '20.00',
      ],
    AnalyticsPeriod.week => const [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun',
      ],
    AnalyticsPeriod.month => const ['W1', 'W2', 'W3', 'W4'],
    AnalyticsPeriod.year => const ['Q1', 'Q2', 'Q3', 'Q4'],
  };

  final count = labels.length;
  final bucketKm = List<double>.filled(count, 0.0);
  final bucketSec = List<int>.filled(count, 0);
  final bucketKcal = List<double>.filled(count, 0.0);
  final bucketRuns = List<double>.filled(count, 0.0);

  for (final run in periodRuns) {
    final dt = _parseLocalDate(run.dateISO);
    if (dt == null) continue;
    final idx = switch (period) {
      AnalyticsPeriod.day => (dt.hour ~/ 4).clamp(0, 5),
      AnalyticsPeriod.week => (dt.weekday - DateTime.monday).clamp(0, 6),
      AnalyticsPeriod.month => ((dt.day - 1) ~/ 7).clamp(0, 3),
      AnalyticsPeriod.year => ((dt.month - 1) ~/ 3).clamp(0, 3),
    };
    bucketKm[idx] += run.distanceKm;
    bucketSec[idx] += run.durationSec;
    bucketKcal[idx] += run.calories;
    bucketRuns[idx] += 1.0;
  }

  return [
    for (var i = 0; i < count; i++)
      ChartBucket(
        label: labels[i],
        value: switch (metric) {
          AnalyticsMetric.distance => bucketKm[i],
          AnalyticsMetric.activities => bucketRuns[i],
          AnalyticsMetric.calories => bucketKcal[i],
          AnalyticsMetric.avgPace =>
            (bucketKm[i] >= 0.02 && bucketSec[i] > 0)
                ? bucketKm[i] / (bucketSec[i] / 3600.0)
                : 0.0,
        },
      ),
  ];
}

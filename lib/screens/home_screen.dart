import 'dart:math' as math;
import 'dart:ui';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/screens/leaderboard_screen.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/utils/run_analytics.dart';
import 'package:plarita/utils/run_formatters.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onStartRunTap,
    required this.onSeeAllTap,
  });

  final RunStore store;
  final VoidCallback onStartRunTap;
  final VoidCallback onSeeAllTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _headerTop = PlaritaDS.accentDeep;
  static const Color _brandBlue = PlaritaDS.accentText;
  static const Color _inkPrimary = PlaritaDS.textPrimary;
  static const Color _inkSecondary = PlaritaDS.textSecondary;
  static const Color _metricOuterBg = PlaritaDS.bgSubtle;
  static const Color _trendGreen = PlaritaDS.successText;

  bool _isOutdoor = true;

  String _formatFullDuration(int totalSeconds) {
    final safe = math.max(0, totalSeconds);
    final h = (safe ~/ 3600).toString().padLeft(2, '0');
    final m = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final runs = widget.store.runs;
    final weekly = computeWeeklySummary(
      runs,
      isOutdoor: _isOutdoor,
      now: now,
    );
    final streakDays = computeCurrentStreakDays(runs, now: now);
    final ranToday = hasRunOnDate(runs, now);
    final lastRun = runs.isNotEmpty ? runs.first : null;

    return Scaffold(
      backgroundColor: _headerTop,
      body: CustomScrollView(
        slivers: [
          // Top Dark Blue Gradient Header + Streak Glass Card
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: PlaritaDS.heroHeaderGradient,
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    children: [
                      // Greeting + Avatar + Action Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.18),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.35),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    FluentIcons.person_24_filled,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Good Morning!',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                      Text(
                                        widget.store.runnerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _HeaderGlassButton(
                                label: 'Leaderboard',
                                icon: FluentIcons.trophy_24_regular,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LeaderboardScreen(),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 12),
                              _HeaderGlassButton(
                                label: 'Notifications',
                                icon: FluentIcons.alert_24_regular,
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('No new notifications'),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Streak Glass Banner
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  child: const Icon(
                                    FluentIcons.fire_24_filled,
                                    color: PlaritaDS.coinBright,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$streakDays-day streak',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        streakDays > 0
                                            ? (ranToday
                                                ? 'Great job! You kept your streak going today.'
                                                : 'Run today to keep your streak alive!')
                                            : 'Start a run today to kick off your streak!',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // White Rounded Main Content Sheet
          SliverFillRemaining(
            hasScrollBody: false,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // "This week" + Indoor/Outdoor Toggle
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        const Text(
                          'This week',
                          style: TextStyle(
                            color: _inkPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: _metricOuterBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _SegmentPill(
                                label: 'Indoor',
                                selected: !_isOutdoor,
                                onTap: () => setState(() => _isOutdoor = false),
                              ),
                              const SizedBox(width: 4),
                              _SegmentPill(
                                label: 'Outdoor',
                                selected: _isOutdoor,
                                onTap: () => setState(() => _isOutdoor = true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2x2 Weekly Metrics Grid
                  Row(
                    children: [
                      Expanded(
                        child: _WeeklyMetricTile(
                          icon: FluentIcons.compass_northwest_24_regular,
                          iconColor: PlaritaDS.metricDistance,
                          title: 'Total Distance',
                          value: weekly.totalKm.toStringAsFixed(1),
                          unit: 'km',
                          delta: weekly.kmDelta,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _WeeklyMetricTile(
                          icon: FluentIcons.fire_24_regular,
                          iconColor: PlaritaDS.metricCalories,
                          title: 'Calories',
                          value: '${weekly.totalCalories}',
                          unit: 'kcal',
                          delta: weekly.caloriesDelta,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _WeeklyMetricTile(
                          icon: FluentIcons.flash_24_regular,
                          iconColor: PlaritaDS.metricPace,
                          title: 'Avg Pace',
                          value: weekly.avgPaceText,
                          unit: '',
                          delta: weekly.paceDelta,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _WeeklyMetricTile(
                          icon: FluentIcons.clock_24_regular,
                          iconColor: PlaritaDS.metricDuration,
                          title: 'Duration',
                          value: _formatFullDuration(weekly.totalDurationSec),
                          unit: '',
                          delta: weekly.durationDelta,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Featured Challenges
                  const Text(
                    'Featured Challenges',
                    style: TextStyle(
                      color: _inkPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    button: true,
                    label:
                        'Kota Lama Heritage 5K challenge, plus 5,000 PlaCoins, 3 days left',
                    child: Material(
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      color: _headerTop,
                      child: InkWell(
                        onTap: widget.onStartRunTap,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: double.infinity,
                            minHeight: 170,
                          ),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: Image.asset(
                                  'assets/images/KotaLama.jpg',
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                      stops: const [0.21, 0.79],
                                      colors: [
                                        Colors.black.withValues(alpha: 0.12),
                                        Colors.black.withValues(alpha: 0.88),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.18),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'On-Location',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Kota Lama Heritage 5K',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Complete a 5 km morning run in Kota Lama.',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.86,
                                            ),
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        const Wrap(
                                          spacing: 12,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  FluentIcons
                                                      .coin_multiple_20_filled,
                                                  size: 15,
                                                  color: PlaritaLightColors
                                                      .coinGoldBright,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  '+ 5,000',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    fontFeatures: [
                                                      FontFeature
                                                          .tabularFigures(),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '3 days left',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                              ),
                                            ),
                                            Text(
                                              '1.2 km away',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Last Activity Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Last Activity',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _inkPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onSeeAllTap,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(50, 30),
                        ),
                        child: const Text(
                          'View All',
                          style: TextStyle(
                            color: _brandBlue,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Last Activity Run Card
                  if (lastRun != null)
                    _LastActivityCard(run: lastRun)
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _metricOuterBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'No runs recorded yet',
                            style: TextStyle(
                              color: _inkPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Start your first run to track distance, pace, and calories.',
                            style: TextStyle(
                              color: _inkSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: widget.onStartRunTap,
                            style: FilledButton.styleFrom(
                              backgroundColor: PlaritaLightColors.brand,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Start a run'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderGlassButton extends StatelessWidget {
  const _HeaderGlassButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: Material(
              color: Colors.white.withValues(alpha: 0.08),
              shape: CircleBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        elevation: selected ? 1 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              label,
              style: const TextStyle(
                color: PlaritaLightColors.inkPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeeklyMetricTile extends StatelessWidget {
  const _WeeklyMetricTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.unit,
    required this.delta,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String unit;
  final MetricDelta delta;

  @override
  Widget build(BuildContext context) {
    final deltaColor = switch (delta.trend) {
      MetricTrend.up => _HomeScreenState._trendGreen,
      MetricTrend.down => PlaritaLightColors.danger,
      MetricTrend.flat => PlaritaLightColors.inkSecondary,
    };
    final deltaIcon = switch (delta.trend) {
      MetricTrend.up => FluentIcons.arrow_up_12_filled,
      MetricTrend.down => FluentIcons.arrow_down_12_filled,
      MetricTrend.flat => FluentIcons.subtract_12_filled,
    };

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: PlaritaDS.bgSubtle,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
            child: Row(
              children: [
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: PlaritaDS.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PlaritaDS.bgSurface,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: value,
                        style: const TextStyle(
                          color: PlaritaDS.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (unit.isNotEmpty)
                        TextSpan(
                          text: ' $unit',
                          style: const TextStyle(
                            color: PlaritaDS.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      deltaIcon,
                      size: 12,
                      color: deltaColor,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      delta.text,
                      style: TextStyle(
                        color: deltaColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Flexible(
                      child: Text(
                        'vs last week',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: PlaritaLightColors.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LastActivityCard extends StatelessWidget {
  const _LastActivityCard({required this.run});

  final RunSession run;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Route Map Preview
              Container(
                width: 148,
                height: 92,
                decoration: BoxDecoration(
                  color: PlaritaDS.bgMuted,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: CustomPaint(
                  painter: _PreviewMapPainter(run.routePoints),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 92),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            FluentIcons.run_24_filled,
                            size: 14,
                            color: PlaritaLightColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            inferActivityCategory(run),
                            style: const TextStyle(
                              color: PlaritaLightColors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        run.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PlaritaLightColors.inkPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRunDate(run.dateISO),
                        style: const TextStyle(
                          color: PlaritaLightColors.inkSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: _RunDetailCol(
                    value: run.distanceKm.toStringAsFixed(2),
                    label: 'Distance (km)',
                  ),
                ),
                Expanded(
                  child: _RunDetailCol(
                    value: formatDuration(run.durationSec),
                    label: 'Duration',
                  ),
                ),
                Expanded(
                  child: _RunDetailCol(
                    value: formatPace(run.distanceKm, run.durationSec),
                    label: 'Avg Pace',
                  ),
                ),
                Expanded(
                  child: _RunDetailCol(
                    value: '${run.calories}',
                    label: 'Calories',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RunDetailCol extends StatelessWidget {
  const _RunDetailCol({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: PlaritaLightColors.inkPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: PlaritaLightColors.inkSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _PreviewMapPainter extends CustomPainter {
  _PreviewMapPainter(this.points);

  final List<RoutePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final streetPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.55),
      streetPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.45, 0),
      Offset(size.width * 0.65, size.height),
      streetPaint,
    );

    final routePaint = Paint()
      ..color = PlaritaDS.accentGraphic
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    if (points.length < 2) {
      path.moveTo(18, size.height - 20);
      path.lineTo(48, 28);
      path.lineTo(95, 42);
      path.lineTo(size.width - 20, 22);
      canvas.drawPath(path, routePaint);
      return;
    }

    const pad = 12.0;
    final lats = points.map((p) => p.latitude);
    final lons = points.map((p) => p.longitude);
    final minLat = lats.reduce(math.min);
    final maxLat = lats.reduce(math.max);
    final minLon = lons.reduce(math.min);
    final maxLon = lons.reduce(math.max);
    final latSpan = (maxLat - minLat) == 0 ? 0.001 : (maxLat - minLat);
    final lonSpan = (maxLon - minLon) == 0 ? 0.001 : (maxLon - minLon);

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final x =
          pad + ((p.longitude - minLon) / lonSpan) * (size.width - pad * 2);
      final y = size.height -
          pad -
          ((p.latitude - minLat) / latSpan) * (size.height - pad * 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant _PreviewMapPainter oldDelegate) =>
      oldDelegate.points != points;
}

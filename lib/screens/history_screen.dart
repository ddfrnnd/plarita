import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/screens/activity_detail_screen.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/utils/run_analytics.dart';
import 'package:plarita/utils/run_formatters.dart';

enum _ActivityTab { progress, history }

enum _ProgressMetric { distance, activities, calories, avgPace }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.store,
    this.onStartRunTap,
  });

  final RunStore store;
  final VoidCallback? onStartRunTap;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const Color _brandBlue = PlaritaDS.accentSolid;
  static const Color _accentBlue = PlaritaDS.accentText;
  static const Color _inkPrimary = PlaritaDS.textPrimary;
  static const Color _inkSecondary = PlaritaDS.textSecondary;
  static const Color _surfaceLight = PlaritaDS.bgSubtle;
  static const Color _trendGreen = PlaritaDS.successText;

  static const List<String> _historyFilterChips = [
    'All',
    'Running',
    'Treadmill',
    'Cycling',
    'Walking',
  ];

  static const List<String> _progressFilterOptions = [
    'All Activities',
    'Running',
    'Treadmill',
    'Walking',
    'Cycling',
  ];

  final TextEditingController _searchController = TextEditingController();
  _ActivityTab _activeTab = _ActivityTab.progress;
  AnalyticsPeriod _period = AnalyticsPeriod.day;
  _ProgressMetric _selectedMetric = _ProgressMetric.distance;
  String _activityFilter = 'All Activities';
  String _historyChipFilter = 'All';
  String _searchQuery = '';
  int _dateOffset = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _inferActivityCategory(RunSession run) => inferActivityCategory(run);

  IconData _categoryIcon(String category) => switch (category) {
        'Cycling' => Icons.directions_bike_rounded,
        'Walking' => Icons.directions_walk_rounded,
        'Treadmill' => Icons.directions_run_rounded,
        _ => FluentIcons.run_20_filled,
      };

  String _formatHistoryDateTime(String dateISO) {
    final dt = DateTime.tryParse(dateISO)?.toLocal() ?? DateTime.now();
    const months = [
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
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $hour12:$minute $period';
  }

  List<RunSession> get _historyFilteredRuns {
    final query = _searchQuery.trim().toLowerCase();
    return widget.store.runs.where((run) {
      final category = _inferActivityCategory(run);
      if (_historyChipFilter != 'All' && category != _historyChipFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = '${run.title} $category'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  void _openActivityDetail(RunSession run) {
    final category = _inferActivityCategory(run);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ActivityDetailScreen(
          run: run,
          store: widget.store,
          category: category,
          categoryIcon: _categoryIcon(category),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final analyticsMetric = switch (_selectedMetric) {
      _ProgressMetric.distance => AnalyticsMetric.distance,
      _ProgressMetric.activities => AnalyticsMetric.activities,
      _ProgressMetric.calories => AnalyticsMetric.calories,
      _ProgressMetric.avgPace => AnalyticsMetric.avgPace,
    };
    final periodStats = computePeriodStats(
      widget.store.runs,
      period: _period,
      dateOffset: _dateOffset,
      activityFilter: _activityFilter,
      metric: analyticsMetric,
    );

    final longestRun = widget.store.runs.fold<double>(
      0.0,
      (max, r) => r.distanceKm > max ? r.distanceKm : max,
    );
    final longestStreak = computeLongestStreakDays(widget.store.runs);
    String bestPace = "--'--\"";
    double bestSecPerKm = double.infinity;
    for (final r in widget.store.runs) {
      if (r.distanceKm >= 0.1) {
        final secPerKm = r.durationSec / r.distanceKm;
        if (secPerKm < bestSecPerKm) {
          bestSecPerKm = secPerKm;
          bestPace = formatPace(r.distanceKm, r.durationSec);
        }
      }
    }

    final columns = periodStats.buckets;
    final maxBarVal = columns.fold<double>(
      0.0,
      (max, c) => c.value > max ? c.value : max,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            // Top App Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Activity',
                  style: TextStyle(
                    color: _inkPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  tooltip: 'Activity notifications',
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No new activity notifications'),
                      ),
                    );
                  },
                  icon: const Icon(
                    FluentIcons.alert_24_regular,
                    color: _inkPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Progress / History Tabs
            Row(
              children: [
                _TopTabButton(
                  label: 'Progress',
                  selected: _activeTab == _ActivityTab.progress,
                  onTap: () =>
                      setState(() => _activeTab = _ActivityTab.progress),
                ),
                const SizedBox(width: 10),
                _TopTabButton(
                  label: 'History',
                  selected: _activeTab == _ActivityTab.history,
                  onTap: () =>
                      setState(() => _activeTab = _ActivityTab.history),
                ),
              ],
            ),
            const SizedBox(height: 22),

            if (_activeTab == _ActivityTab.progress) ...[
              // Stats + All Activities Dropdown
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Stats',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _inkPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Anchored Activity Filter Dropdown (Figma 13333:5662)
                  PopupMenuButton<String>(
                    tooltip: 'Filter activities',
                    offset: const Offset(0, 44),
                    color: Colors.white,
                    elevation: 6,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: PlaritaLightColors.border),
                    ),
                    onSelected: (value) {
                      HapticFeedback.selectionClick();
                      setState(() => _activityFilter = value);
                    },
                    itemBuilder: (_) {
                      final items = <PopupMenuEntry<String>>[];
                      for (var i = 0; i < _progressFilterOptions.length; i++) {
                        final opt = _progressFilterOptions[i];
                        final selected = opt == _activityFilter;
                        if (i > 0) {
                          items.add(const PopupMenuDivider(height: 1));
                        }
                        items.add(
                          PopupMenuItem<String>(
                            value: opt,
                            padding: EdgeInsets.zero,
                            height: 40,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              color: selected
                                  ? PlaritaDS.accentMuted
                                  : PlaritaDS.bgSurface,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    opt,
                                    style: const TextStyle(
                                      color: PlaritaDS.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(
                                      FluentIcons.chevron_down_16_regular,
                                      size: 16,
                                      color: PlaritaDS.textPrimary,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                      return items;
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _surfaceLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _activityFilter,
                            style: const TextStyle(
                              color: _inkPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            FluentIcons.chevron_down_16_regular,
                            size: 16,
                            color: _inkPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Time Period Filter (Day / Week / Month / Year)
              Container(
                height: 42,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _surfaceLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _PeriodChip(
                      label: 'Day',
                      selected: _period == AnalyticsPeriod.day,
                      onTap: () => setState(() {
                        _period = AnalyticsPeriod.day;
                        _dateOffset = 0;
                      }),
                    ),
                    _PeriodChip(
                      label: 'Week',
                      selected: _period == AnalyticsPeriod.week,
                      onTap: () => setState(() {
                        _period = AnalyticsPeriod.week;
                        _dateOffset = 0;
                      }),
                    ),
                    _PeriodChip(
                      label: 'Month',
                      selected: _period == AnalyticsPeriod.month,
                      onTap: () => setState(() {
                        _period = AnalyticsPeriod.month;
                        _dateOffset = 0;
                      }),
                    ),
                    _PeriodChip(
                      label: 'Year',
                      selected: _period == AnalyticsPeriod.year,
                      onTap: () => setState(() {
                        _period = AnalyticsPeriod.year;
                        _dateOffset = 0;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Main Stats + Bar Chart Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: PlaritaDS.bgSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: PlaritaDS.borderSubtle),
                  boxShadow: PlaritaDS.cardShadow,
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                switch (_selectedMetric) {
                                  _ProgressMetric.distance => 'Total Distance',
                                  _ProgressMetric.activities => 'Activities',
                                  _ProgressMetric.calories => 'Calories',
                                  _ProgressMetric.avgPace => 'Avg Pace',
                                },
                                style: const TextStyle(
                                  color: _inkSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                switch (_selectedMetric) {
                                  _ProgressMetric.distance =>
                                    '${periodStats.totalKm.toStringAsFixed(1)} km',
                                  _ProgressMetric.activities =>
                                    '${periodStats.activityCount}',
                                  _ProgressMetric.calories =>
                                    '${periodStats.totalCalories} kcal',
                                  _ProgressMetric.avgPace =>
                                    '${periodStats.avgPaceText} /km',
                                },
                                style: const TextStyle(
                                  color: _inkPrimary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Previous period',
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    setState(() => _dateOffset -= 1),
                                icon: const Icon(
                                  FluentIcons.chevron_left_16_regular,
                                  size: 16,
                                  color: _inkPrimary,
                                ),
                              ),
                              Text(
                                periodStats.dateLabel,
                                style: const TextStyle(
                                  color: _inkPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Next period',
                                visualDensity: VisualDensity.compact,
                                onPressed: _dateOffset >= 0
                                    ? null
                                    : () => setState(() => _dateOffset += 1),
                                icon: Icon(
                                  FluentIcons.chevron_right_16_regular,
                                  size: 16,
                                  color: _dateOffset >= 0
                                      ? _inkSecondary.withValues(alpha: 0.4)
                                      : _inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Bar Chart Columns
                    SizedBox(
                      height: 156,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: columns.map((col) {
                          final ratio = (col.value <= 0 || maxBarVal <= 0)
                              ? 0.0
                              : (col.value / maxBarVal).clamp(0.14, 1.0);
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: ratio <= 0
                                        ? Container(
                                            width: 24,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              color: PlaritaLightColors
                                                  .surfaceSubtle,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                          )
                                        : FractionallySizedBox(
                                            heightFactor: ratio,
                                            child: Container(
                                              width: 28,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                gradient: const LinearGradient(
                                                  begin: Alignment.bottomCenter,
                                                  end: Alignment.topCenter,
                                                  colors: [
                                                    _brandBlue,
                                                    _accentBlue,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  col.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _inkSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Horizontal Metric Cards Strip (selectable to switch chart metric)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _HorizontalMetricCard(
                            icon: FluentIcons.compass_northwest_24_regular,
                            iconColor: PlaritaDS.metricDistance,
                            title: 'Total Distance',
                            value:
                                '${periodStats.totalKm.toStringAsFixed(1)} km',
                            delta: periodStats.distanceDelta,
                            comparisonLabel: periodStats.comparisonLabel,
                            selected:
                                _selectedMetric == _ProgressMetric.distance,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () =>
                                    _selectedMetric = _ProgressMetric.distance,
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          _HorizontalMetricCard(
                            icon: FluentIcons.run_24_regular,
                            iconColor: PlaritaDS.metricActivities,
                            title: 'Activities',
                            value: '${periodStats.activityCount}',
                            delta: periodStats.activitiesDelta,
                            comparisonLabel: periodStats.comparisonLabel,
                            selected:
                                _selectedMetric == _ProgressMetric.activities,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _selectedMetric =
                                    _ProgressMetric.activities,
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          _HorizontalMetricCard(
                            icon: FluentIcons.fire_24_regular,
                            iconColor: PlaritaDS.metricCalories,
                            title: 'Calories',
                            value: '${periodStats.totalCalories} kcal',
                            delta: periodStats.caloriesDelta,
                            comparisonLabel: periodStats.comparisonLabel,
                            selected:
                                _selectedMetric == _ProgressMetric.calories,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () =>
                                    _selectedMetric = _ProgressMetric.calories,
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          _HorizontalMetricCard(
                            icon: FluentIcons.flash_24_regular,
                            iconColor: PlaritaDS.metricPace,
                            title: 'Avg Pace',
                            value: '${periodStats.avgPaceText} /km',
                            delta: periodStats.paceDelta,
                            comparisonLabel: periodStats.comparisonLabel,
                            selected:
                                _selectedMetric == _ProgressMetric.avgPace,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () =>
                                    _selectedMetric = _ProgressMetric.avgPace,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Personal Records
              const Text(
                'Personal Records',
                style: TextStyle(
                  color: _inkPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              _RecordRowCard(
                icon: FluentIcons.compass_northwest_24_regular,
                iconColor: PlaritaDS.metricDistance,
                label: 'Longest Distance',
                value: longestRun.toStringAsFixed(1),
                unit: 'km',
              ),
              const SizedBox(height: 8),
              _RecordRowCard(
                icon: FluentIcons.fire_24_filled,
                iconColor: PlaritaDS.metricCalories,
                label: 'Longest Streak',
                value: '$longestStreak',
                unit: longestStreak == 1 ? 'day' : 'days',
              ),
              const SizedBox(height: 8),
              _RecordRowCard(
                icon: FluentIcons.flash_24_regular,
                iconColor: PlaritaDS.metricPace,
                label: 'Best Pace',
                value: bestPace,
                unit: '/km',
              ),
            ] else ...[
              // History Tab (Figma 13098:6451 - Activity / History — All Activities)
              // Search Activities Input (Figma 13098:6745)
              Container(
                decoration: BoxDecoration(
                  color: _surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  style: const TextStyle(
                    color: _inkPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search activities...',
                    hintStyle: const TextStyle(
                      color: PlaritaDS.textMuted,
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                    prefixIcon: const Icon(
                      FluentIcons.search_20_regular,
                      size: 18,
                      color: _inkPrimary,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(
                              FluentIcons.dismiss_16_regular,
                              size: 16,
                              color: PlaritaDS.textMuted,
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Filter Chips Row (Figma 13098:6767)
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _historyFilterChips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final chip = _historyFilterChips[index];
                    final selected = _historyChipFilter == chip;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _historyChipFilter = chip);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? _brandBlue : PlaritaDS.bgSurface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: selected
                                ? _brandBlue
                                : PlaritaDS.borderDefault,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.14),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          chip,
                          style: TextStyle(
                            color: selected
                                ? PlaritaDS.textOnAccent
                                : _inkPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 22 / 14,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Activity History Run Cards / Empty / Search No-Results States
              if (widget.store.runs.isEmpty)
                // Empty State (Figma 13584:20811)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 48,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: const BoxDecoration(
                          color: PlaritaDS.accentMuted,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          FluentIcons.run_24_regular,
                          size: 44,
                          color: PlaritaDS.accentText,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'No activities yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _inkPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your journey starts here. Record your first activity and find it here when you finish.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _inkSecondary,
                          fontSize: 13,
                          height: 20 / 13,
                        ),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton(
                        onPressed: widget.onStartRunTap,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _inkPrimary,
                          side: const BorderSide(color: PlaritaDS.borderStrong),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Start Activity',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (_historyFilteredRuns.isEmpty)
                // Search / Filter No Results State (Figma 13584:21006)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _searchQuery.trim().isNotEmpty
                          ? '0 results for “${_searchQuery.trim()}”'
                          : '0 results for “$_historyChipFilter”',
                      style: const TextStyle(
                        color: _inkSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 44),
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: const BoxDecoration(
                              color: PlaritaDS.accentSubtle,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              FluentIcons.search_24_regular,
                              size: 38,
                              color: PlaritaDS.accentText,
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'No matching activities',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _inkPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              _searchQuery.trim().isNotEmpty
                                  ? 'No activities match "${_searchQuery.trim()}". Try a different keyword or clear your search to view your activities.'
                                  : 'No $_historyChipFilter activities recorded yet. Try another category or clear filters.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _inkSecondary,
                                fontSize: 13,
                                height: 20 / 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _historyChipFilter = 'All';
                                _searchQuery = '';
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _inkPrimary,
                              side: const BorderSide(
                                color: PlaritaDS.borderStrong,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                ..._historyFilteredRuns.map((run) {
                  final category = _inferActivityCategory(run);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _ActivityHistoryCard(
                      run: run,
                      category: category,
                      categoryIcon: _categoryIcon(category),
                      dateTimeText: _formatHistoryDateTime(run.dateISO),
                      onTap: () => _openActivityDetail(run),
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopTabButton extends StatelessWidget {
  const _TopTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? PlaritaDS.accentSolid
                          : PlaritaDS.textSecondary,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      height: 22 / 14,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: selected ? PlaritaDS.tabIndicatorGradient : null,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(2),
                    ),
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

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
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
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? _HistoryScreenState._inkPrimary
                      : _HistoryScreenState._inkSecondary,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HorizontalMetricCard extends StatelessWidget {
  const _HorizontalMetricCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.delta,
    required this.comparisonLabel,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final MetricDelta delta;
  final String comparisonLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final deltaColor = switch (delta.trend) {
      MetricTrend.up => _HistoryScreenState._trendGreen,
      MetricTrend.down => PlaritaLightColors.danger,
      MetricTrend.flat => _HistoryScreenState._inkSecondary,
    };
    final deltaIcon = switch (delta.trend) {
      MetricTrend.up => FluentIcons.arrow_up_12_filled,
      MetricTrend.down => FluentIcons.arrow_down_12_filled,
      MetricTrend.flat => FluentIcons.subtract_12_filled,
    };

    return GestureDetector(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 144, minHeight: 108),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 152,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? Colors.white : _HistoryScreenState._surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? PlaritaDS.accentText : PlaritaDS.borderSubtle,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 17, color: iconColor),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _HistoryScreenState._inkPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _HistoryScreenState._inkPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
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
                  Flexible(
                    child: Text(
                      comparisonLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _HistoryScreenState._inkSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordRowCard extends StatelessWidget {
  const _RecordRowCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _HistoryScreenState._surfaceLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PlaritaLightColors.surfaceSubtle),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, size: 22, color: iconColor),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: _HistoryScreenState._inkPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: _HistoryScreenState._inkPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: const TextStyle(
                    color: _HistoryScreenState._inkSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityHistoryCard extends StatelessWidget {
  const _ActivityHistoryCard({
    required this.run,
    required this.category,
    required this.categoryIcon,
    required this.dateTimeText,
    required this.onTap,
  });

  final RunSession run;
  final String category;
  final IconData categoryIcon;
  final String dateTimeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: PlaritaLightColors.surfaceSubtle,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Top Row: Route Map Preview + Activity Info
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      'assets/images/route_map_preview.png',
                      width: 158,
                      height: 116,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                categoryIcon,
                                size: 13,
                                color: PlaritaDS.accentText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                category,
                                style: const TextStyle(
                                  color: PlaritaDS.accentText,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  height: 14 / 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            run.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PlaritaDS.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 22 / 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            dateTimeText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PlaritaDS.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              height: 14 / 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Bottom 4-Column Metrics Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _ActivityMetricColumn(
                      value: '${run.distanceKm.toStringAsFixed(2)} km',
                      label: 'Distance',
                    ),
                    _ActivityMetricColumn(
                      value: formatDuration(run.durationSec),
                      label: 'Duration',
                    ),
                    _ActivityMetricColumn(
                      value: formatPace(run.distanceKm, run.durationSec),
                      label: 'Avg Pace',
                    ),
                    _ActivityMetricColumn(
                      value: '${run.calories} kcal',
                      label: 'Calories',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityMetricColumn extends StatelessWidget {
  const _ActivityMetricColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PlaritaDS.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 22 / 16,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PlaritaDS.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w400,
              height: 14 / 10,
            ),
          ),
        ],
      ),
    );
  }
}

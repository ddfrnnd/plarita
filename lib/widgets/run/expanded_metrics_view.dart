import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

import 'package:plarita/core/theme/plarita_theme.dart';

class SplitEntry {
  const SplitEntry({
    required this.km,
    required this.paceText,
    required this.deltaText,
    this.isCurrent = false,
  });

  final int km;
  final String paceText;
  final String deltaText;
  final bool isCurrent;
}

/// Full-screen expanded metrics + splits view matching Figma nodes
/// 13848:15447 (Metrics Expanded) and 13848:15655 (Splits).
class ExpandedMetricsView extends StatefulWidget {
  const ExpandedMetricsView({
    super.key,
    required this.durationText,
    required this.distanceKm,
    required this.paceText,
    required this.calories,
    required this.splits,
    required this.onCollapse,
    required this.bottomAction,
  });

  final String durationText;
  final double distanceKm;
  final String paceText;
  final int calories;
  final List<SplitEntry> splits;
  final VoidCallback onCollapse;
  final Widget bottomAction;

  @override
  State<ExpandedMetricsView> createState() => _ExpandedMetricsViewState();
}

class _ExpandedMetricsViewState extends State<ExpandedMetricsView> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                children: [
                  _MetricsExpandedPage(
                    durationText: widget.durationText,
                    distanceKm: widget.distanceKm,
                    paceText: widget.paceText,
                    calories: widget.calories,
                    onCollapse: widget.onCollapse,
                  ),
                  _SplitsPage(
                    splits: widget.splits,
                    onCollapse: widget.onCollapse,
                  ),
                ],
              ),
            ),

            // Pagination Dots
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PageDot(
                    label: 'Show metrics page',
                    active: _pageIndex == 0,
                    onTap: () => _goToPage(0),
                  ),
                  _PageDot(
                    label: 'Show splits page',
                    active: _pageIndex == 1,
                    onTap: () => _goToPage(1),
                  ),
                ],
              ),
            ),

            // Persistent Bottom CTA (Start Run / Active Controls)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: widget.bottomAction,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricsExpandedPage extends StatelessWidget {
  const _MetricsExpandedPage({
    required this.durationText,
    required this.distanceKm,
    required this.paceText,
    required this.calories,
    required this.onCollapse,
  });

  final String durationText;
  final double distanceKm;
  final String paceText;
  final int calories;
  final VoidCallback onCollapse;

  static const Color _inkPrimary = PlaritaLightColors.inkPrimary;
  static const Color _inkSecondary = PlaritaLightColors.inkSecondary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Duration block with top-right collapse icon
          SizedBox(
            width: double.infinity,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Column(
                  children: [
                    Text(
                      durationText,
                      style: const TextStyle(
                        color: _inkPrimary,
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        height: 64 / 48,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Duration',
                      style: TextStyle(
                        color: _inkSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 22 / 14,
                      ),
                    ),
                  ],
                ),
                Positioned(
                  top: 18,
                  right: 4,
                  child: IconButton(
                    onPressed: onCollapse,
                    tooltip: 'Back to map',
                    icon: const Icon(
                      FluentIcons.arrow_minimize_24_regular,
                      size: 24,
                      color: _inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(flex: 2),

          // Primary Distance block
          Column(
            children: [
              Text(
                distanceKm.toStringAsFixed(2),
                style: const TextStyle(
                  color: _inkPrimary,
                  fontSize: 64,
                  fontWeight: FontWeight.w700,
                  height: 64 / 64,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Distance (km)',
                style: TextStyle(
                  color: _inkSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 22 / 14,
                ),
              ),
            ],
          ),

          const Spacer(flex: 2),

          // Secondary Metrics Row: Avg Pace & Calories
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  Text(
                    paceText,
                    style: const TextStyle(
                      color: _inkPrimary,
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      height: 48 / 40,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Avg Pace (/km)',
                    style: TextStyle(
                      color: _inkSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 22 / 14,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  Text(
                    '$calories',
                    style: const TextStyle(
                      color: _inkPrimary,
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      height: 48 / 40,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Calories (kcal)',
                    style: TextStyle(
                      color: _inkSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 22 / 14,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

class _SplitsPage extends StatelessWidget {
  const _SplitsPage({
    required this.splits,
    required this.onCollapse,
  });

  final List<SplitEntry> splits;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final rows = splits.isEmpty
        ? const [
            SplitEntry(
              km: 1,
              paceText: '0:00',
              deltaText: '-0:00',
              isCurrent: true,
            ),
          ]
        : splits;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Splits',
                  style: TextStyle(
                    color: PlaritaDS.textPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    height: 40 / 32,
                  ),
                ),
                IconButton(
                  onPressed: onCollapse,
                  tooltip: 'Back to map',
                  icon: const Icon(
                    FluentIcons.arrow_minimize_24_regular,
                    size: 24,
                    color: PlaritaDS.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Column Headers
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text(
                    'KM',
                    style: TextStyle(
                      color: PlaritaDS.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 22 / 16,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Pace',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: PlaritaDS.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 22 / 16,
                    ),
                  ),
                ),
                SizedBox(
                  width: 80,
                  child: Text(
                    '+/-',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: PlaritaDS.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 22 / 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Splits List
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final split = rows[index];
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: split.isCurrent
                        ? PlaritaDS.currentSplitSurface
                        : PlaritaDS.bgSubtle,
                    border: split.isCurrent
                        ? const BorderDirectional(
                            start: BorderSide(
                              color: PlaritaDS.accentText,
                              width: 2.5,
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80,
                        child: Text(
                          '${split.km}',
                          style: const TextStyle(
                            color: PlaritaDS.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            height: 22 / 16,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          split.paceText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: PlaritaDS.textPrimary,
                            fontSize: 40,
                            fontWeight: FontWeight.w600,
                            height: 48 / 40,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 80,
                        child: Text(
                          split.deltaText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: PlaritaDS.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 22 / 16,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PageDot extends StatelessWidget {
  const _PageDot({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? PlaritaLightColors.brand
                        : PlaritaLightColors.pageDotInactive,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

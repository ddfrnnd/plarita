import 'dart:math' as math;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/utils/run_formatters.dart';

/// Share activity preview screen with 3 swipeable card templates matching
/// Figma nodes 13686:11047 (Preview 1), 13686:12507 (Preview 2), and
/// 13686:12692 (Preview 3).
class ActivityShareScreen extends StatefulWidget {
  const ActivityShareScreen({
    super.key,
    required this.run,
    required this.category,
    required this.dateLabel,
    this.locationLabel = 'Simpang Lima, Semarang',
  });

  final RunSession run;
  final String category;
  final String dateLabel;
  final String locationLabel;

  @override
  State<ActivityShareScreen> createState() => _ActivityShareScreenState();
}

class _ActivityShareScreenState extends State<ActivityShareScreen> {
  static const Color _inkPrimary = PlaritaDS.textPrimary;
  static const Color _inkSecondary = PlaritaDS.textSecondary;

  final PageController _pageController = PageController(viewportFraction: 0.9);
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _formatColonPace(double distanceKm, int durationSec) {
    if (distanceKm < 0.02 || durationSec <= 0) return '--:-- /km';
    final secPerKm = durationSec / distanceKm;
    if (secPerKm > 3600) return '--:-- /km';
    final mins = secPerKm ~/ 60;
    final secs = (secPerKm % 60).floor();
    return '$mins:${secs.toString().padLeft(2, '0')} /km';
  }

  void _triggerShareAction(String target) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: PlaritaLightColors.brand,
          content: Text(
            target == 'Unduh'
                ? 'Share card saved to gallery!'
                : 'Ready to share via $target',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final distText = widget.run.distanceKm.toStringAsFixed(1);
    final paceText = _formatColonPace(
      widget.run.distanceKm,
      widget.run.durationSec,
    );
    final durText = formatDuration(widget.run.durationSec);
    final calText = '${widget.run.calories}';
    final elevText = '${widget.run.elevationGainM} m';
    final categoryTag = widget.category.toUpperCase();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top App Bar (Figma 13686:11050)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(
                        FluentIcons.chevron_left_24_regular,
                        size: 20,
                        color: _inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Preview',
                    style: TextStyle(
                      color: _inkPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 22 / 16,
                    ),
                  ),
                ],
              ),
            ),

            // 3-Template Share Card Carousel
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: _ShareTemplateLightCard(
                      categoryTag: categoryTag,
                      title: widget.run.title,
                      dateLabel: widget.dateLabel,
                      locationLabel: widget.locationLabel,
                      distanceText: distText,
                      paceText: paceText,
                      durationText: durText,
                      caloriesText: calText,
                      elevationText: elevText,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: _ShareTemplateMapOverlayCard(
                      categoryTag: categoryTag,
                      title: widget.run.title,
                      dateLabel: widget.dateLabel,
                      distanceText: distText,
                      paceText: paceText,
                      durationText: durText,
                      caloriesText: calText,
                      elevationText: elevText,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: _ShareTemplateRunnerPhotoCard(
                      categoryTag: categoryTag,
                      title: widget.run.title,
                      dateLabel: widget.dateLabel,
                      locationLabel: widget.locationLabel,
                      distanceText: distText,
                      paceText: paceText,
                      durationText: durText,
                      caloriesText: calText,
                      elevationText: elevText,
                      routePoints: widget.run.routePoints,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Carousel Pagination Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                final active = _pageIndex == index;
                return GestureDetector(
                  onTap: () => _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 22 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active
                          ? PlaritaDS.accentSolid
                          : PlaritaDS.dotInactive,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),

            // Bottom Share Action Sheet (Figma 13686:11786)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _ShareTargetButton(
                          label: 'Unduh',
                          icon: const Icon(
                            FluentIcons.arrow_download_24_regular,
                            size: 22,
                            color: _inkPrimary,
                          ),
                          onTap: () => _triggerShareAction('Unduh'),
                        ),
                      ),
                      Expanded(
                        child: _ShareTargetButton(
                          label: 'Instagram',
                          icon: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              gradient: const LinearGradient(
                                begin: Alignment.bottomLeft,
                                end: Alignment.topRight,
                                colors: [
                                  Color(0xFFFEDA75),
                                  Color(0xFFD62976),
                                  Color(0xFF4F5BD5),
                                ],
                              ),
                            ),
                            child: const Icon(
                              FluentIcons.camera_20_regular,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                          onTap: () => _triggerShareAction('Instagram'),
                        ),
                      ),
                      Expanded(
                        child: _ShareTargetButton(
                          label: 'WhatsApp',
                          icon: const Icon(
                            FluentIcons.chat_24_filled,
                            size: 24,
                            color: Color(0xFF25D366),
                          ),
                          onTap: () => _triggerShareAction('WhatsApp'),
                        ),
                      ),
                      Expanded(
                        child: _ShareTargetButton(
                          label: 'Others',
                          icon: const Icon(
                            FluentIcons.more_vertical_24_filled,
                            size: 22,
                            color: _inkPrimary,
                          ),
                          onTap: () => _triggerShareAction('Others'),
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
    );
  }
}

/// Template 1: Clean White Card with Route Map Preview (Figma 13686:11047)
class _ShareTemplateLightCard extends StatelessWidget {
  const _ShareTemplateLightCard({
    required this.categoryTag,
    required this.title,
    required this.dateLabel,
    required this.locationLabel,
    required this.distanceText,
    required this.paceText,
    required this.durationText,
    required this.caloriesText,
    required this.elevationText,
  });

  final String categoryTag;
  final String title;
  final String dateLabel;
  final String locationLabel;
  final String distanceText;
  final String paceText;
  final String durationText;
  final String caloriesText;
  final String elevationText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PlaritaLightColors.surfaceSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(
                FluentIcons.run_24_filled,
                size: 26,
                color: _ActivityShareScreenState._inkPrimary,
              ),
              Text(
                categoryTag,
                style: const TextStyle(
                  color: _ActivityShareScreenState._inkSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PlaritaLightColors.borderSubtle),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/route_map_preview.png',
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    FluentIcons.location_16_regular,
                    size: 14,
                    color: PlaritaDS.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    locationLabel,
                    style: const TextStyle(
                      color: PlaritaDS.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ActivityShareScreenState._inkPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 24 / 18,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dateLabel,
                style: const TextStyle(
                  color: PlaritaDS.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    distanceText,
                    style: const TextStyle(
                      color: _ActivityShareScreenState._inkPrimary,
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'km',
                    style: TextStyle(
                      color: _ActivityShareScreenState._inkPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Distance',
                style: TextStyle(
                  color: _ActivityShareScreenState._inkSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ShareMiniStat(
                    value: paceText,
                    label: 'Avg Pace',
                    darkText: true,
                  ),
                  const SizedBox(height: 10),
                  _ShareMiniStat(
                    value: caloriesText,
                    label: 'Calories',
                    darkText: true,
                  ),
                ],
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                width: 1,
                height: 76,
                color: PlaritaLightColors.borderSubtle,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ShareMiniStat(
                    value: durationText,
                    label: 'Duration',
                    darkText: true,
                  ),
                  const SizedBox(height: 10),
                  _ShareMiniStat(
                    value: elevationText,
                    label: 'Elev Gain',
                    darkText: true,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Template 2: Full-Bleed Grayscale Map with Bottom Dark Overlay (Figma 13686:12507)
class _ShareTemplateMapOverlayCard extends StatelessWidget {
  const _ShareTemplateMapOverlayCard({
    required this.categoryTag,
    required this.title,
    required this.dateLabel,
    required this.distanceText,
    required this.paceText,
    required this.durationText,
    required this.caloriesText,
    required this.elevationText,
  });

  final String categoryTag;
  final String title;
  final String dateLabel;
  final String distanceText;
  final String paceText;
  final String durationText;
  final String caloriesText;
  final String elevationText;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/share_map_bg.png', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.39, 1.0],
                colors: [Color(0x00000000), Color(0xB3000000)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(
                      FluentIcons.run_24_filled,
                      size: 26,
                      color: _ActivityShareScreenState._inkPrimary,
                    ),
                    Text(
                      categoryTag,
                      style: const TextStyle(
                        color: _ActivityShareScreenState._inkPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 24 / 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  distanceText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    height: 1.0,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'km',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Distance',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          width: 1,
                          height: 76,
                          color: Colors.white70,
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _ShareMiniStat(
                                      value: paceText,
                                      label: 'Avg Pace',
                                      darkText: false,
                                    ),
                                    const SizedBox(height: 10),
                                    _ShareMiniStat(
                                      value: caloriesText,
                                      label: 'Calories',
                                      darkText: false,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _ShareMiniStat(
                                      value: durationText,
                                      label: 'Duration',
                                      darkText: false,
                                    ),
                                    const SizedBox(height: 10),
                                    _ShareMiniStat(
                                      value: elevationText,
                                      label: 'Elev Gain',
                                      darkText: false,
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
    );
  }
}

/// Template 3: Full-Bleed Runner Photo + White Route Outline (Figma 13686:12692)
class _ShareTemplateRunnerPhotoCard extends StatelessWidget {
  const _ShareTemplateRunnerPhotoCard({
    required this.categoryTag,
    required this.title,
    required this.dateLabel,
    required this.locationLabel,
    required this.distanceText,
    required this.paceText,
    required this.durationText,
    required this.caloriesText,
    required this.elevationText,
    required this.routePoints,
  });

  final String categoryTag;
  final String title;
  final String dateLabel;
  final String locationLabel;
  final String distanceText;
  final String paceText;
  final String durationText;
  final String caloriesText;
  final String elevationText;
  final List<RoutePoint> routePoints;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/share_runner_bg.png', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.43, 1.0],
                colors: [Color(0x00000000), Color(0xF5000000)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(
                      FluentIcons.run_24_filled,
                      size: 26,
                      color: Colors.white,
                    ),
                    Text(
                      categoryTag,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          distanceText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'km',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Distance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 24 / 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ShareMiniStat(
                              value: paceText,
                              label: 'Avg Pace',
                              darkText: false,
                            ),
                            const SizedBox(height: 10),
                            _ShareMiniStat(
                              value: caloriesText,
                              label: 'Calories',
                              darkText: false,
                            ),
                          ],
                        ),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          width: 1,
                          height: 76,
                          color: Colors.white70,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ShareMiniStat(
                              value: durationText,
                              label: 'Duration',
                              darkText: false,
                            ),
                            const SizedBox(height: 10),
                            _ShareMiniStat(
                              value: elevationText,
                              label: 'Elev Gain',
                              darkText: false,
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: [
                              SizedBox(
                                height: 58,
                                width: double.infinity,
                                child: CustomPaint(
                                  painter: _WhiteRouteOutlinePainter(
                                    routePoints,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    FluentIcons.location_16_regular,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      locationLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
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

class _ShareMiniStat extends StatelessWidget {
  const _ShareMiniStat({
    required this.value,
    required this.label,
    required this.darkText,
  });

  final String value;
  final String label;
  final bool darkText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: darkText
                ? _ActivityShareScreenState._inkPrimary
                : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: darkText
                ? _ActivityShareScreenState._inkSecondary
                : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _ShareTargetButton extends StatelessWidget {
  const _ShareTargetButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: PlaritaDS.bgSubtle,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ActivityShareScreenState._inkPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 18 / 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _WhiteRouteOutlinePainter extends CustomPainter {
  _WhiteRouteOutlinePainter(this.points);

  final List<RoutePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (points.length < 3) {
      path.moveTo(size.width * 0.08, size.height * 0.22);
      path.lineTo(size.width * 0.42, size.height * 0.12);
      path.lineTo(size.width * 0.92, size.height * 0.30);
      path.lineTo(size.width * 0.92, size.height * 0.88);
      path.lineTo(size.width * 0.46, size.height * 0.56);
      path.lineTo(size.width * 0.46, size.height * 0.88);
      path.lineTo(size.width * 0.26, size.height * 0.88);
      path.close();
      canvas.drawPath(path, paint);
      return;
    }

    const pad = 6.0;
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
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WhiteRouteOutlinePainter oldDelegate) =>
      oldDelegate.points != points;
}

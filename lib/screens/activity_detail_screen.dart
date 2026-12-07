import 'dart:math' as math;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import 'package:plarita/core/map/plarita_map_tiles.dart';
import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/screens/activity_share_screen.dart';
import 'package:plarita/screens/edit_activity_screen.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/utils/run_formatters.dart';
import 'package:plarita/widgets/run/pre_run_sheets.dart';

enum _DetailMenuAction { mapStyle, editActivity, deleteActivity }

class _DetailSplitRow {
  const _DetailSplitRow({
    required this.kmLabel,
    required this.paceText,
    required this.deltaText,
    this.deltaSeconds = 0,
  });

  final String kmLabel;
  final String paceText;
  final String deltaText;
  final int deltaSeconds;
}

/// Full Activity Detail screen matching Figma nodes:
/// - 12456:3190 (Standard Map)
/// - 13481:6452 (Expanded sheet with Elevation & Pace Splits)
/// - 12463:3631 (Satellite Map)
/// - 13336:5728 (Action Menu — Map Style, Edit Activity, Delete Activity)
/// - 13666:9013 (Map Style Sheet)
/// - 13584:21552 (Delete Confirmation Modal)
class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({
    super.key,
    required this.run,
    required this.store,
    required this.category,
    required this.categoryIcon,
  });

  final RunSession run;
  final RunStore store;
  final String category;
  final IconData categoryIcon;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  static const Color _inkPrimary = PlaritaDS.textPrimary;
  static const Color _inkSecondary = PlaritaDS.textSecondary;
  static const Color _inkMeta = PlaritaDS.textMuted;
  static const Color _inkDark = PlaritaDS.textPrimary;
  static const Color _dangerRed = PlaritaDS.dangerText;

  static const List<LatLng> _fallbackSimpangLimaRoute = [
    LatLng(-6.9739, 110.4126),
    LatLng(-6.9718, 110.4146),
    LatLng(-6.9726, 110.4178),
    LatLng(-6.9756, 110.4178),
    LatLng(-6.9742, 110.4149),
    LatLng(-6.9756, 110.4148),
    LatLng(-6.9756, 110.4136),
    LatLng(-6.9739, 110.4126),
  ];

  final MapTileFailoverController _tileController = MapTileFailoverController();

  late RunSession _run;
  RunMapStyle _mapStyle = RunMapStyle.standard;
  String? _photoAsset = 'assets/images/activity_running_photo.png';

  @override
  void initState() {
    super.initState();
    _run = widget.run;
  }

  @override
  void dispose() {
    _tileController.dispose();
    super.dispose();
  }

  List<LatLng> get _routeLatLngs {
    if (_run.routePoints.length >= 2) {
      return _run.routePoints
          .map((p) => LatLng(p.latitude, p.longitude))
          .toList();
    }
    return _fallbackSimpangLimaRoute;
  }

  LatLng get _mapCenter {
    final pts = _routeLatLngs;
    final avgLat =
        pts.fold<double>(0, (sum, p) => sum + p.latitude) / pts.length;
    final avgLng =
        pts.fold<double>(0, (sum, p) => sum + p.longitude) / pts.length;
    // Slight southern offset so route sits nicely above the bottom sheet
    return LatLng(avgLat - 0.0012, avgLng);
  }

  String _formatDetailDate(String dateISO) {
    final dt = DateTime.tryParse(dateISO)?.toLocal() ?? DateTime.now();
    const weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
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
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hStr = h12.toString().padLeft(2, '0');
    final mStr = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${weekdays[dt.weekday % 7]}, ${months[dt.month - 1]} ${dt.day} · $hStr:$mStr $period';
  }

  String _formatColonPace(double distanceKm, int durationSec) {
    if (distanceKm < 0.02 || durationSec <= 0) return '--:--';
    final secPerKm = durationSec / distanceKm;
    if (secPerKm > 3600) return '--:--';
    final mins = secPerKm ~/ 60;
    final secs = (secPerKm % 60).floor();
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  String _formatSecAsPace(int sec) {
    final safe = math.max(120, sec);
    final m = safe ~/ 60;
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  List<_DetailSplitRow> _buildSplits() {
    final dist = _run.distanceKm;
    final avgSec = dist >= 0.1 && _run.durationSec > 0
        ? (_run.durationSec / dist).round()
        : 311;
    final fullKms = math.max(1, dist.floor());
    final remainder = dist - dist.floor();

    const offsets = [7, 1, -2, 7, 5, -1, 0, -3, -5, 2];
    final rows = <_DetailSplitRow>[];
    int? prevSec;

    for (var km = 1; km <= fullKms; km++) {
      final splitSec = avgSec + offsets[(km - 1) % offsets.length];
      final diff = prevSec == null ? 0 : splitSec - prevSec;
      final deltaText = prevSec == null
          ? '–'
          : '${diff > 0 ? '+' : '-'}0:${diff.abs().toString().padLeft(2, '0')}';
      rows.add(
        _DetailSplitRow(
          kmLabel: '$km',
          paceText: _formatSecAsPace(splitSec),
          deltaText: deltaText,
          deltaSeconds: prevSec == null ? 0 : diff,
        ),
      );
      prevSec = splitSec;
    }

    if (remainder >= 0.05) {
      final splitSec = math.max(180, avgSec - 20);
      final diff = prevSec == null ? 0 : splitSec - prevSec;
      rows.add(
        _DetailSplitRow(
          kmLabel: remainder.toStringAsFixed(1),
          paceText: _formatSecAsPace(splitSec),
          deltaText:
              '${diff > 0 ? '+' : '-'}0:${diff.abs().toString().padLeft(2, '0')}',
          deltaSeconds: diff,
        ),
      );
    }
    return rows;
  }

  Future<void> _openEditActivity() async {
    final result = await Navigator.of(context).push<EditActivityResult>(
      MaterialPageRoute(
        builder: (_) => EditActivityScreen(
          run: _run,
          initialPhotoAsset: _photoAsset,
        ),
      ),
    );
    if (result == null || !mounted) return;
    await widget.store.updateRun(result.updatedRun);
    if (!mounted) return;
    setState(() {
      _run = result.updatedRun;
      _photoAsset = result.photoAsset;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity updated')),
    );
  }

  Future<void> _confirmDeleteActivity() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: PlaritaDS.bgOverlay,
      builder: (ctx) {
        return Dialog(
          backgroundColor: PlaritaDS.bgSurface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Delete Activity?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _inkPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 28 / 20,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '“${_run.title}” will be permanently removed from your activity history. This action cannot be undone.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _inkSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 24 / 14,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _inkPrimary,
                          side: const BorderSide(color: PlaritaDS.borderStrong),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: PlaritaDS.dangerSolid,
                          foregroundColor: PlaritaDS.textOnAccent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Delete Activity',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true && mounted) {
      HapticFeedback.heavyImpact();
      await widget.store.deleteRun(_run.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _openSharePreview() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ActivityShareScreen(
          run: _run,
          category: widget.category,
          dateLabel: _formatDetailDate(_run.dateISO),
        ),
      ),
    );
  }

  void _onMenuSelected(_DetailMenuAction action) {
    HapticFeedback.selectionClick();
    switch (action) {
      case _DetailMenuAction.mapStyle:
        showMapStyleSheet(
          context,
          selected: _mapStyle,
          onSelected: (style) {
            setState(() => _mapStyle = style);
            _tileController.setStyle(style);
          },
        );
      case _DetailMenuAction.editActivity:
        _openEditActivity();
      case _DetailMenuAction.deleteActivity:
        _confirmDeleteActivity();
    }
  }

  @override
  Widget build(BuildContext context) {
    final splits = _buildSplits();
    final paceText = _formatColonPace(_run.distanceKm, _run.durationSec);
    final durationText = formatDuration(_run.durationSec);
    final dateText = _formatDetailDate(_run.dateISO);
    final distStep = _run.distanceKm / 5;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. Interactive Route Map
          Positioned.fill(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _mapCenter,
                initialZoom: 15.8,
                minZoom: 3,
                maxZoom: 20,
                backgroundColor: PlaritaDS.bgMuted,
              ),
              children: [
                PlaritaTileLayer(
                  controller: _tileController,
                  maxZoom: 20,
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routeLatLngs,
                      strokeWidth: 5,
                      color: PlaritaLightColors.accentBright,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Top Floating Action Controls (Back, Share, More Menu)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CircleMapAction(
                        tooltip: 'Back',
                        icon: FluentIcons.chevron_left_24_regular,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      Row(
                        children: [
                          _CircleMapAction(
                            tooltip: 'Share activity',
                            icon: FluentIcons.share_24_regular,
                            onTap: _openSharePreview,
                          ),
                          const SizedBox(width: 16),
                          // Action Menu (Figma 13336:5728)
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: PopupMenuButton<_DetailMenuAction>(
                              tooltip: 'More options',
                              onSelected: _onMenuSelected,
                              offset: const Offset(0, 56),
                              color: Colors.white,
                              elevation: 6,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              icon: const Icon(
                                FluentIcons.more_vertical_24_regular,
                                size: 22,
                                color: _inkPrimary,
                              ),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: _DetailMenuAction.mapStyle,
                                  child: Text(
                                    'Map Style',
                                    style: TextStyle(
                                      color: _inkPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: _DetailMenuAction.editActivity,
                                  child: Text(
                                    'Edit Activity',
                                    style: TextStyle(
                                      color: _inkPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: _DetailMenuAction.deleteActivity,
                                  child: Text(
                                    'Delete Activity',
                                    style: TextStyle(
                                      color: _dangerRed,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PlaritaMapRetryBanner(controller: _tileController),
                ],
              ),
            ),
          ),

          // 3. Floating Activity Photo Thumbnail (bottom-right above sheet)
          if (_photoAsset != null)
            Positioned(
              right: 20,
              bottom: MediaQuery.sizeOf(context).height * 0.43 + 12,
              child: GestureDetector(
                onTap: _openEditActivity,
                child: Container(
                  width: 85,
                  height: 82,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(_photoAsset!, fit: BoxFit.cover),
                  ),
                ),
              ),
            ),

          // 4. Draggable Activity Detail Sheet (Figma 12456:3613 & 13481:6452)
          DraggableScrollableSheet(
            initialChildSize: 0.43,
            minChildSize: 0.36,
            maxChildSize: 0.92,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 126,
                        height: 3,
                        decoration: BoxDecoration(
                          color: PlaritaDS.sheetHandle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Activity Meta + Title
                    Row(
                      children: [
                        Icon(
                          widget.categoryIcon,
                          size: 14,
                          color: PlaritaDS.accentText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          widget.category,
                          style: const TextStyle(
                            color: PlaritaDS.accentText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 18 / 12,
                          ),
                        ),
                        const Text(
                          ' · ',
                          style: TextStyle(color: _inkMeta, fontSize: 12),
                        ),
                        Flexible(
                          child: Text(
                            dateText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _inkMeta,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              height: 18 / 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _run.title,
                      style: const TextStyle(
                        color: _inkPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        height: 28 / 20,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 2x3 Key Metrics Grid (Figma 13884:14069)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          _DetailMetricCell(
                            value: _run.distanceKm.toStringAsFixed(1),
                            label: 'Distance (km)',
                          ),
                          _DetailMetricCell(
                            value: paceText,
                            label: 'Avg Pace (/km)',
                          ),
                          _DetailMetricCell(
                            value: durationText,
                            label: 'Duration',
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 1,
                      color: PlaritaLightColors.surfaceSubtle,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          _DetailMetricCell(
                            value: '${_run.calories}',
                            label: 'Calories (kcal)',
                          ),
                          const _DetailMetricCell(
                            value: '—',
                            label: 'Avg HR',
                          ),
                          _DetailMetricCell(
                            value: '${_run.elevationGainM} m',
                            label: 'Elev Gain',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Elevation Section (Figma 13591:21881)
                    const Text(
                      'Elevation',
                      style: TextStyle(
                        color: _inkDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 22 / 16,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 120,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _ElevationChartPainter(
                          maxGainM: math.max(40, _run.elevationGainM),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (i) {
                        final km = distStep * i;
                        return Text(
                          '${km == 0 ? '0' : km.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            color: _inkSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),

                    // Pace Splits Section (Figma 12456:3285)
                    const Text(
                      'Pace Splits',
                      style: TextStyle(
                        color: _inkPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 22 / 16,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 9),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: PlaritaLightColors.surfaceSubtle,
                          ),
                        ),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 82,
                            child: Text(
                              'KM',
                              style: TextStyle(
                                color: _inkSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'PACE',
                              style: TextStyle(
                                color: _inkSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '+/-',
                            style: TextStyle(
                              color: _inkSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...List.generate(splits.length, (index) {
                      final split = splits[index];
                      final deltaColor = split.deltaSeconds < 0
                          ? PlaritaDS.successText
                          : split.deltaSeconds > 0
                              ? PlaritaDS.dangerText
                              : _inkSecondary;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          border: index == 0
                              ? null
                              : const Border(
                                  top: BorderSide(
                                    color: PlaritaLightColors.surfaceSubtle,
                                  ),
                                ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 82,
                              child: Text(
                                split.kmLabel,
                                style: const TextStyle(
                                  color: _inkPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: split.paceText,
                                      style: const TextStyle(
                                        color: PlaritaDS.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const TextSpan(
                                      text: '/km',
                                      style: TextStyle(
                                        color: _inkSecondary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Text(
                              split.deltaText,
                              style: TextStyle(
                                color: deltaColor,
                                fontSize: 14.5,
                                fontWeight: split.deltaSeconds == 0
                                    ? FontWeight.w400
                                    : FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CircleMapAction extends StatelessWidget {
  const _CircleMapAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.14),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 22, color: PlaritaDS.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _DetailMetricCell extends StatelessWidget {
  const _DetailMetricCell({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PlaritaDS.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 32 / 24,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: PlaritaDS.textSecondary,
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

/// Smooth elevation area chart matching Figma node 13591:21890.
class _ElevationChartPainter extends CustomPainter {
  _ElevationChartPainter({required this.maxGainM});

  final int maxGainM;

  @override
  void paint(Canvas canvas, Size size) {
    final topLabel = ((maxGainM / 40).ceil() * 40).clamp(120, 400);
    final midLabel = (topLabel * 2 / 3).round();
    final lowLabel = (topLabel / 3).round();
    final guides = [
      (y: size.height * 0.16, label: '$topLabel m'),
      (y: size.height * 0.54, label: '$midLabel m'),
      (y: size.height * 0.94, label: '$lowLabel m'),
    ];

    final guidePaint = Paint()
      ..color = PlaritaDS.accentDeep.withValues(alpha: 0.16)
      ..strokeWidth = 1;

    for (final g in guides) {
      canvas.drawLine(Offset(0, g.y), Offset(size.width, g.y), guidePaint);
      final tp = TextPainter(
        text: TextSpan(
          text: g.label,
          style: const TextStyle(
            color: PlaritaDS.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w400,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, g.y - tp.height - 3));
    }

    // Smooth elevation curve
    final points = [
      Offset(0, size.height * 0.72),
      Offset(size.width * 0.16, size.height * 0.58),
      Offset(size.width * 0.34, size.height * 0.72),
      Offset(size.width * 0.48, size.height * 0.44),
      Offset(size.width * 0.62, size.height * 0.58),
      Offset(size.width * 0.72, size.height * 0.24),
      Offset(size.width * 0.86, size.height * 0.38),
      Offset(size.width, size.height * 0.34),
    ];

    final strokePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      strokePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(strokePath)
      ..lineTo(size.width, size.height * 0.94)
      ..lineTo(0, size.height * 0.94)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          PlaritaDS.accentGraphic.withValues(alpha: 0.28),
          PlaritaDS.accentGraphic.withValues(alpha: 0.05),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = PlaritaDS.accentGraphic
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(strokePath, linePaint);

    // End dot
    canvas.drawCircle(
      points.last,
      4,
      Paint()..color = PlaritaDS.accentGraphic,
    );
  }

  @override
  bool shouldRepaint(covariant _ElevationChartPainter oldDelegate) =>
      oldDelegate.maxGainM != maxGainM;
}

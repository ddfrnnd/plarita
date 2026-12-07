import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/utils/run_formatters.dart';

class RunHistoryCard extends StatelessWidget {
  const RunHistoryCard({
    super.key,
    required this.run,
    this.onDelete,
  });

  final RunSession run;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PlaritaDS.bgSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PlaritaDS.borderDefault),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 44,
                decoration: BoxDecoration(
                  color: PlaritaDS.bgSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PlaritaDS.borderSubtle),
                ),
                child: CustomPaint(
                  painter: _MiniRoutePainter(run.routePoints),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      run.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PlaritaDS.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatRunDate(run.dateISO),
                      style: const TextStyle(
                        color: PlaritaDS.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: PlaritaDS.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: PlaritaDS.bgSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _MetricCol(
                  value: run.distanceKm.toStringAsFixed(2),
                  label: 'km',
                ),
                const _VerticalDivider(),
                _MetricCol(
                  value: formatPace(run.distanceKm, run.durationSec),
                  label: 'pace',
                ),
                const _VerticalDivider(),
                _MetricCol(
                  value: formatDuration(run.durationSec),
                  label: 'durasi',
                ),
                const _VerticalDivider(),
                _MetricCol(
                  value: '${run.calories}',
                  label: 'kkal',
                  leadingIcon: Icons.local_fire_department_rounded,
                  leadingColor: PlaritaDS.metricCalories,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol({
    required this.value,
    required this.label,
    this.leadingIcon,
    this.leadingColor,
  });

  final String value;
  final String label;
  final IconData? leadingIcon;
  final Color? leadingColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 13, color: leadingColor),
                const SizedBox(width: 2),
              ],
              Text(
                value,
                style: const TextStyle(
                  color: PlaritaDS.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: PlaritaDS.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      color: PlaritaDS.borderDefault,
    );
  }
}

class _MiniRoutePainter extends CustomPainter {
  _MiniRoutePainter(this.points);

  final List<RoutePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PlaritaDS.accentGraphic
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const pad = 7.0;
    final path = Path();

    if (points.length < 2) {
      path.moveTo(8, size.height - 10);
      path.lineTo(22, 16);
      path.lineTo(38, 24);
      path.lineTo(size.width - 8, 10);
      canvas.drawPath(path, paint);
      return;
    }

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
  bool shouldRepaint(covariant _MiniRoutePainter oldDelegate) =>
      oldDelegate.points != points;
}

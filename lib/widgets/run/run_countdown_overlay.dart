import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/widgets/run/pre_run_sheets.dart';

/// Full-screen 3 -> 2 -> 1 -> GO countdown overlay matching Figma nodes:
/// - Outdoor: 13848:15529 through 13848:16719
/// - Treadmill: 12577:5543 (Run / Countdown — Treadmill)
class RunCountdownOverlay extends StatefulWidget {
  const RunCountdownOverlay({
    super.key,
    required this.activity,
    required this.onComplete,
  });

  final RunActivityOption activity;
  final VoidCallback onComplete;

  @override
  State<RunCountdownOverlay> createState() => _RunCountdownOverlayState();
}

class _RunCountdownOverlayState extends State<RunCountdownOverlay>
    with SingleTickerProviderStateMixin {
  static const List<String> _steps = ['3', '2', '1', 'GO'];

  late final AnimationController _ringController;
  int _stepIndex = 0;
  Timer? _finishTimer;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..addStatusListener(_onRingStatus);

    HapticFeedback.mediumImpact();
    _ringController.forward(from: 0);
  }

  void _onRingStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;

    if (_stepIndex < _steps.length - 1) {
      setState(() => _stepIndex += 1);
      final isGo = _stepIndex == _steps.length - 1;
      if (isGo) {
        HapticFeedback.heavyImpact();
        _finishTimer = Timer(const Duration(milliseconds: 650), () {
          if (mounted) widget.onComplete();
        });
      } else {
        HapticFeedback.mediumImpact();
        _ringController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _finishTimer?.cancel();
    _ringController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _steps[_stepIndex];
    final isGo = _stepIndex == _steps.length - 1;
    final isTreadmill = widget.activity.isIndoor;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final numberStyle = isTreadmill
        ? TextStyle(
            color: PlaritaDS.textPrimary,
            fontSize: isGo ? 80 : 96,
            fontWeight: FontWeight.w800,
            letterSpacing: isGo ? -2.0 : -4.8,
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          )
        : TextStyle(
            color: PlaritaDS.textPrimary,
            fontSize: isGo ? 80 : 92,
            fontWeight: FontWeight.w800,
            letterSpacing: -2.0,
            height: 1.0,
            fontFeatures: const [FontFeature.tabularFigures()],
          );

    return Stack(
      children: [
        // Background: pure white for Treadmill (Figma 12577:5543),
        // 4-sided white vignette over the live map for Outdoor.
        if (isTreadmill)
          const Positioned.fill(
            child: ColoredBox(color: Colors.white),
          )
        else
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xF7FFFFFF),
                          Color(0x66FFFFFF),
                          Color(0xFAFFFFFF),
                        ],
                        stops: [0.0, 0.45, 0.85],
                      ),
                    ),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xEEFFFFFF),
                          Color(0x00FFFFFF),
                          Color(0x00FFFFFF),
                          Color(0xEEFFFFFF),
                        ],
                        stops: [0.0, 0.25, 0.75, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Foreground Content
        SafeArea(
          child: SizedBox.expand(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
              if (!isTreadmill) ...[
                const SizedBox(height: 16),
                // Top centered activity indicator (outdoor only)
                SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.activity.icon,
                        size: 20,
                        color: PlaritaLightColors.accent,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.activity.label,
                        style: const TextStyle(
                          color: PlaritaLightColors.accent,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 22 / 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              Spacer(flex: isTreadmill ? 3 : 2),

              // Central Circular Progress Ring + Number
              Semantics(
                liveRegion: true,
                label: 'Countdown $label',
                child: SizedBox(
                  width: 224,
                  height: 224,
                  child: AnimatedBuilder(
                    animation: _ringController,
                    builder: (context, child) {
                      final sweepFraction = (isGo || reduceMotion)
                          ? 1.0
                          : 1.0 -
                              Curves.easeInOut.transform(_ringController.value);
                      return CustomPaint(
                        painter: _CountdownRingPainter(
                          progress: sweepFraction,
                          isGo: isGo,
                          isTreadmill: isTreadmill,
                        ),
                        child: child,
                      );
                    },
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: reduceMotion
                            ? const Duration(milliseconds: 120)
                            : const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) {
                          if (reduceMotion) {
                            return FadeTransition(opacity: anim, child: child);
                          }
                          return FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.88, end: 1.0)
                                  .animate(
                                CurvedAnimation(
                                  parent: anim,
                                  curve: Curves.easeOut,
                                ),
                              ),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          label,
                          key: ValueKey(label),
                          style: numberStyle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // Countdown Labels (hidden on GO, reserving space to keep ring steady)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 62),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AnimatedOpacity(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    opacity: isGo ? 0.0 : 1.0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Get Ready!',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: PlaritaDS.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            height: 32 / 24,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isTreadmill
                              ? 'Lari kamu akan segera dimulai'
                              : 'Your run is about to begin',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: PlaritaDS.textMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 22 / 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Spacer(flex: 3),
            ],
          ),
          ),
        ),
      ],
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  _CountdownRingPainter({
    required this.progress,
    required this.isGo,
    required this.isTreadmill,
  });

  final double progress;
  final bool isGo;
  final bool isTreadmill;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = isTreadmill ? 12.0 : 11.0;
    final radius = (size.width - strokeWidth) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle sky tint inside ring
    canvas.drawCircle(
      center,
      radius - strokeWidth / 2,
      Paint()
        ..color = isTreadmill
            ? PlaritaDS.accentSubtle
            : PlaritaDS.accentSubtle.withValues(alpha: 0.8),
    );

    // Background track
    final trackPaint = Paint()
      ..color = PlaritaDS.borderDefault
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    // Active progress arc
    final arcPaint = Paint()
      ..color = isGo ? PlaritaDS.accentText : PlaritaDS.accentSolid
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isGo != isGo ||
      oldDelegate.isTreadmill != isTreadmill;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';

/// Smoothly animates numeric values (distance, calories) as they update.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.fractionDigits = 2,
    required this.style,
  });

  final double value;
  final int fractionDigits;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 350);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedVal, _) {
        final text = fractionDigits == 0
            ? animatedVal.round().toString()
            : animatedVal.toStringAsFixed(fractionDigits);
        return Text(text, style: style);
      },
    );
  }
}

/// Animated liquid wave progress bar for run goal completion.
class LiquidProgress extends StatefulWidget {
  const LiquidProgress({
    super.key,
    required this.progress,
    this.height = 14,
    this.color = PlaritaDS.accentGraphic,
    this.backgroundColor = PlaritaDS.borderSubtle,
  });

  final double progress;
  final double height;
  final Color color;
  final Color backgroundColor;

  @override
  State<LiquidProgress> createState() => _LiquidProgressState();
}

class _LiquidProgressState extends State<LiquidProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _waveController.stop();
    } else if (!_waveController.isAnimating) {
      _waveController.repeat();
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clamped = widget.progress.clamp(0.0, 1.0);
    return Semantics(
      label: 'Run goal progress',
      value: '${(clamped * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: _reduceMotion
              ? CustomPaint(
                  painter: _LiquidWavePainter(
                    progress: clamped,
                    phase: 0,
                    animateWave: false,
                    color: widget.color,
                    backgroundColor: widget.backgroundColor,
                  ),
                )
              : AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _LiquidWavePainter(
                        progress: clamped,
                        phase: _waveController.value * 2 * math.pi,
                        animateWave: true,
                        color: widget.color,
                        backgroundColor: widget.backgroundColor,
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  _LiquidWavePainter({
    required this.progress,
    required this.phase,
    required this.animateWave,
    required this.color,
    required this.backgroundColor,
  });

  final double progress;
  final double phase;
  final bool animateWave;
  final Color color;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    if (progress <= 0) return;

    final fillWidth = size.width * progress;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [PlaritaDS.accentSolid, color],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    if (!animateWave) {
      canvas.drawRect(Rect.fromLTWH(0, 0, fillWidth, size.height), paint);
      return;
    }

    final path = Path()..moveTo(0, 0);
    for (var y = 0.0; y <= size.height; y += 2) {
      final waveOffset = math.sin((y / size.height) * 2 * math.pi + phase) * 3.0;
      path.lineTo((fillWidth + waveOffset).clamp(0.0, size.width), y);
    }
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.animateWave != animateWave;
}

/// Subtle pulsing glow highlight around active controls (e.g. Pause button).
class PulseHighlight extends StatefulWidget {
  const PulseHighlight({
    super.key,
    required this.child,
    this.color = PlaritaDS.accentGraphic,
  });

  final Widget child;
  final Color color;

  @override
  State<PulseHighlight> createState() => _PulseHighlightState();
}

class _PulseHighlightState extends State<PulseHighlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glow = 0.12 + (_controller.value * 0.22);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: glow),
                blurRadius: 14 + (_controller.value * 8),
                spreadRadius: 1 + (_controller.value * 2),
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Hold-to-confirm button with keyboard-accessible confirmation fallback.
class HoldToConfirmButton extends StatefulWidget {
  const HoldToConfirmButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onConfirmed,
    this.color = PlaritaDS.controlFinishBg,
    this.fillColor,
    this.borderColor,
    this.borderWidth = 0,
    this.height = 70,
    this.fontSize = 16,
    this.holdDuration = const Duration(milliseconds: 750),
  });

  final String label;
  final IconData icon;
  final Future<void> Function() onConfirmed;
  final Color color;
  final Color? fillColor;
  final Color? borderColor;
  final double borderWidth;
  final double height;
  final double fontSize;
  final Duration holdDuration;

  @override
  State<HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<HoldToConfirmButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdController;
  bool _loading = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    )..addStatusListener((status) async {
        if (status == AnimationStatus.completed && !_loading) {
          await _runConfirmation();
        }
      });
  }

  Future<void> _runConfirmation() async {
    if (_loading) return;
    setState(() => _loading = true);
    HapticFeedback.heavyImpact();
    await widget.onConfirmed();
    if (mounted) {
      setState(() => _loading = false);
      _holdController.reset();
    }
  }

  Future<void> _promptKeyboardConfirm() async {
    if (_loading || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${widget.label}?'),
        content: const Text('Confirm to complete this action.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(widget.label),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _runConfirmation();
    }
  }

  @override
  void dispose() {
    _holdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      hint: 'Hold, or activate with keyboard to confirm',
      child: FocusableActionDetector(
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _promptKeyboardConfirm();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTapDown: (_) {
            if (_loading) return;
            HapticFeedback.selectionClick();
            _holdController.forward();
          },
          onTapUp: (_) {
            if (_loading) return;
            if (_holdController.status != AnimationStatus.completed) {
              _holdController.reverse();
            }
          },
          onTapCancel: () {
            if (_loading) return;
            _holdController.reverse();
          },
          child: AnimatedBuilder(
            animation: _holdController,
            builder: (context, _) {
              return ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: widget.height,
                ),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(999),
                    border: _focused
                        ? Border.all(
                            color: PlaritaLightColors.inkPrimary,
                            width: 3,
                          )
                        : (widget.borderColor != null && widget.borderWidth > 0
                            ? Border.all(
                                color: widget.borderColor!,
                                width: widget.borderWidth,
                              )
                            : null),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FractionallySizedBox(
                            widthFactor: _holdController.value,
                            heightFactor: 1,
                            child: Container(
                              color: widget.fillColor ??
                                  Colors.black.withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(widget.icon,
                                      color: Colors.white, size: 22),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      widget.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: widget.fontSize,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Animated success burst + checkmark dialog when a run finishes.
class SuccessBurstDialog extends StatefulWidget {
  const SuccessBurstDialog({
    super.key,
    required this.distanceKm,
    required this.durationText,
  });

  final double distanceKm;
  final String durationText;

  @override
  State<SuccessBurstDialog> createState() => _SuccessBurstDialogState();
}

class _SuccessBurstDialogState extends State<SuccessBurstDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: PlaritaLightColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 110,
              height: 110,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _SuccessBurstPainter(_controller.value),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Run Completed!',
              style: TextStyle(
                color: PlaritaLightColors.inkPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.distanceKm.toStringAsFixed(2)} km • ${widget.durationText}',
              style: const TextStyle(
                color: PlaritaLightColors.inkSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: PlaritaLightColors.brand,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text(
                  'View Activity',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessBurstPainter extends CustomPainter {
  _SuccessBurstPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Burst particles
    final burstProgress = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final particleAlpha = (1.0 - burstProgress).clamp(0.0, 1.0);
    if (particleAlpha > 0) {
      const count = 10;
      for (var i = 0; i < count; i++) {
        final angle = (i / count) * 2 * math.pi;
        final radius = 24 + (burstProgress * 30);
        final pos = Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        );
        final dotPaint = Paint()
          ..color = (i.isEven
                  ? PlaritaLightColors.accentBright
                  : PlaritaLightColors.success)
              .withValues(alpha: particleAlpha);
        canvas.drawCircle(pos, 3.5 * (1.0 - burstProgress * 0.4), dotPaint);
      }
    }

    // Center green circle
    final circleScale = Curves.easeOutCubic.transform((t * 1.4).clamp(0.0, 1.0));
    canvas.drawCircle(
      center,
      30 * circleScale,
      Paint()..color = PlaritaLightColors.success,
    );

    // Animated Checkmark
    final checkT = ((t - 0.25) / 0.55).clamp(0.0, 1.0);
    if (checkT > 0) {
      final p1 = Offset(center.dx - 12, center.dy + 1);
      final p2 = Offset(center.dx - 3, center.dy + 10);
      final p3 = Offset(center.dx + 14, center.dy - 9);

      final path = Path()..moveTo(p1.dx, p1.dy);
      if (checkT < 0.45) {
        final seg = checkT / 0.45;
        path.lineTo(
          p1.dx + (p2.dx - p1.dx) * seg,
          p1.dy + (p2.dy - p1.dy) * seg,
        );
      } else {
        path.lineTo(p2.dx, p2.dy);
        final seg = (checkT - 0.45) / 0.55;
        path.lineTo(
          p2.dx + (p3.dx - p2.dx) * seg,
          p2.dy + (p3.dy - p2.dy) * seg,
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SuccessBurstPainter oldDelegate) =>
      oldDelegate.t != t;
}

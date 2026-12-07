import 'dart:math' as math;
import 'dart:ui';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';

enum TreadmillViewState { preRun, active, paused, locked }

/// Dedicated indoor Treadmill tracker UI implementing Figma designs:
/// - 12375:9637 (Run / Pre-Run — Treadmill · Default)
/// - 12850:7469 (Run / Active — Treadmill)
/// - 12850:7344 (Run / Paused — Treadmill)
/// - 12850:7524 (Run / Active — Treadmill · Locked)
class TreadmillTrackerView extends StatelessWidget {
  const TreadmillTrackerView({
    super.key,
    required this.viewState,
    required this.timeText,
    required this.steps,
    required this.onBackTap,
    required this.onActivityTap,
    required this.onSettingsTap,
    required this.onStartTap,
    required this.onPauseTap,
    required this.onResumeTap,
    required this.onLockTap,
    required this.onUnlockConfirmed,
    required this.onFinishConfirmed,
  });

  static const String treadmillIconAsset = 'assets/icons/treadmill_outline.png';

  static const Color _primaryAction = PlaritaDS.controlPrimaryBg;
  static const Color _accentText = PlaritaDS.accentText;
  static const Color _borderNeutral = PlaritaDS.borderDefault;
  static const Color _numberInk = PlaritaDS.textPrimary;
  static const Color _labelInk = PlaritaDS.textSecondary;
  static const Color _finishCore = PlaritaDS.controlFinishBg;
  static const Color _finishRing = PlaritaDS.controlFinishRing;
  static const Color _lockedCore = PlaritaDS.controlLockBg;
  static const Color _lockedRing = PlaritaDS.controlLockRing;

  final TreadmillViewState viewState;
  final String timeText;
  final int steps;
  final VoidCallback onBackTap;
  final VoidCallback onActivityTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onStartTap;
  final VoidCallback onPauseTap;
  final VoidCallback onResumeTap;
  final VoidCallback onLockTap;
  final Future<void> Function() onUnlockConfirmed;
  final Future<void> Function() onFinishConfirmed;

  void _showHoldHint(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isPreRun = viewState == TreadmillViewState.preRun;
    final isPaused = viewState == TreadmillViewState.paused;
    final isLocked = viewState == TreadmillViewState.locked;

    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // 1. Top Header Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: isPreRun
                  ? _PreRunTreadmillHeader(
                      onBackTap: onBackTap,
                      onActivityTap: onActivityTap,
                      onSettingsTap: onSettingsTap,
                    )
                  : IgnorePointer(
                      ignoring: isLocked,
                      child: _ActiveTreadmillHeader(
                        onMinimizeTap: onBackTap,
                        onSettingsTap: onSettingsTap,
                      ),
                    ),
            ),

            // 2. Center Metrics & 3D Treadmill Perspective Handrails
            Expanded(
              child: _TreadmillMetricsStage(
                isPreRun: isPreRun,
                isPaused: isPaused,
                timeText: timeText,
                steps: steps,
              ),
            ),

            // 3. Bottom Action Controls Row
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                8,
                24,
                isPreRun ? 34 : 24,
              ),
              child: _buildActionControls(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionControls(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? const Duration(milliseconds: 100)
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        if (reduceMotion) {
          return FadeTransition(opacity: animation, child: child);
        }
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: switch (viewState) {
        TreadmillViewState.preRun => Center(
            key: const ValueKey('treadmill-controls-prerun'),
            child: _PrimaryCircleActionButton(
              size: 104,
              backgroundColor: _primaryAction,
              shadowColor: PlaritaDS.controlPrimaryShadow,
              icon: FluentIcons.play_24_filled,
              iconSize: 28,
              label: 'Start treadmill workout',
              onTap: onStartTap,
            ),
          ),
        TreadmillViewState.active => SizedBox(
            key: const ValueKey('treadmill-controls-active'),
            width: double.infinity,
            height: 88,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final lockRightInset =
                    constraints.maxWidth > 340 ? 16.0 : 0.0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    _PrimaryCircleActionButton(
                      size: 80,
                      backgroundColor: _primaryAction,
                      shadowColor: PlaritaDS.controlPrimaryShadow,
                      icon: FluentIcons.pause_24_filled,
                      iconSize: 26,
                      label: 'Pause treadmill workout',
                      onTap: onPauseTap,
                    ),
                    PositionedDirectional(
                      end: lockRightInset,
                      child: _LockOutlineButton(
                        onTap: onLockTap,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        TreadmillViewState.paused => LayoutBuilder(
            key: const ValueKey('treadmill-controls-paused'),
            builder: (context, constraints) {
              final gap = math.min(
                75.0,
                math.max(24.0, constraints.maxWidth - 200),
              );
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PrimaryCircleActionButton(
                    size: 80,
                    backgroundColor: _primaryAction,
                    shadowColor: PlaritaDS.controlPrimaryShadow,
                    icon: FluentIcons.play_24_filled,
                    iconSize: 26,
                    label: 'Resume treadmill workout',
                    onTap: onResumeTap,
                  ),
                  SizedBox(width: gap),
                  _CircularHoldActionButton(
                    outerSize: 88,
                    borderWidth: 8,
                    coreColor: _finishCore,
                    ringColor: _finishRing,
                    shadowColor: PlaritaDS.controlFinishShadow,
                    icon: FluentIcons.stop_24_filled,
                    iconSize: 26,
                    label: 'Hold to finish treadmill workout',
                    confirmTitle: 'Finish Workout?',
                    confirmButtonText: 'Finish',
                    onConfirmed: onFinishConfirmed,
                    onShortTap: () => _showHoldHint(
                      context,
                      'Hold the stop button to finish your workout',
                    ),
                  ),
                ],
              );
            },
          ),
        TreadmillViewState.locked => Center(
            key: const ValueKey('treadmill-controls-locked'),
            child: _CircularHoldActionButton(
              outerSize: 92,
              borderWidth: 8,
              coreColor: _lockedCore,
              ringColor: _lockedRing,
              shadowColor: PlaritaDS.controlLockShadow,
              icon: FluentIcons.lock_closed_24_regular,
              iconSize: 26,
              label: 'Hold to unlock treadmill screen',
              confirmTitle: 'Unlock Screen?',
              confirmButtonText: 'Unlock',
              onConfirmed: onUnlockConfirmed,
              onShortTap: () => _showHoldHint(
                context,
                'Hold the lock button to unlock screen',
              ),
            ),
          ),
      },
    );
  }
}

/// Top header for Pre-Run Treadmill (Figma 13274:15595):
/// Separate circular Back button, center outlined Treadmill switcher pill,
/// and circular Settings button.
class _PreRunTreadmillHeader extends StatelessWidget {
  const _PreRunTreadmillHeader({
    required this.onBackTap,
    required this.onActivityTap,
    required this.onSettingsTap,
  });

  final VoidCallback onBackTap;
  final VoidCallback onActivityTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _OutlinedHeaderCircleButton(
          label: 'Back to home',
          icon: FluentIcons.chevron_left_24_regular,
          onTap: onBackTap,
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Semantics(
              button: true,
              label: 'Select activity, currently Treadmill',
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onActivityTap,
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: TreadmillTrackerView._borderNeutral,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          TreadmillTrackerView.treadmillIconAsset,
                          width: 24,
                          height: 24,
                          color: TreadmillTrackerView._accentText,
                          colorBlendMode: BlendMode.srcIn,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 12),
                        const Flexible(
                          child: Text(
                            'Treadmill',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: TreadmillTrackerView._accentText,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 22 / 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          FluentIcons.chevron_down_20_regular,
                          size: 18,
                          color: TreadmillTrackerView._numberInk,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        _OutlinedHeaderCircleButton(
          label: 'Treadmill settings',
          icon: FluentIcons.settings_24_regular,
          onTap: onSettingsTap,
        ),
      ],
    );
  }
}

class _OutlinedHeaderCircleButton extends StatelessWidget {
  const _OutlinedHeaderCircleButton({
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
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: TreadmillTrackerView._borderNeutral,
                  width: 1,
                ),
              ),
              child: Icon(
                icon,
                size: 22,
                color: TreadmillTrackerView._numberInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top glass header pill for Active / Paused / Locked Treadmill
/// (Figma 13274:15695, 13274:15883, 13274:15896).
class _ActiveTreadmillHeader extends StatelessWidget {
  const _ActiveTreadmillHeader({
    required this.onMinimizeTap,
    required this.onSettingsTap,
  });

  final VoidCallback onMinimizeTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: PlaritaDS.bgGlassStrong,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(
                color: TreadmillTrackerView._borderNeutral,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _GlassInnerCircleButton(
                  label: 'Minimize treadmill tracker',
                  icon: FluentIcons.chevron_down_24_regular,
                  onTap: onMinimizeTap,
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          TreadmillTrackerView.treadmillIconAsset,
                          width: 24,
                          height: 24,
                          color: TreadmillTrackerView._accentText,
                          colorBlendMode: BlendMode.srcIn,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'Treadmill',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: TreadmillTrackerView._accentText,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 22 / 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _GlassInnerCircleButton(
                  label: 'Treadmill settings',
                  icon: FluentIcons.settings_24_regular,
                  onTap: onSettingsTap,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassInnerCircleButton extends StatelessWidget {
  const _GlassInnerCircleButton({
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
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.white.withValues(alpha: 0.95),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  icon,
                  size: 24,
                  color: TreadmillTrackerView._numberInk,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Center stage combining optional PAUSED banner, Time metric,
/// perspective treadmill side handrails, and Steps metric.
class _TreadmillMetricsStage extends StatelessWidget {
  const _TreadmillMetricsStage({
    required this.isPreRun,
    required this.isPaused,
    required this.timeText,
    required this.steps,
  });

  final bool isPreRun;
  final bool isPaused;
  final String timeText;
  final int steps;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availH = constraints.maxHeight;
        final compact = availH < 460;
        final railHeight = math.min(
          256.0,
          math.max(130.0, availH - (isPaused ? 220.0 : 155.0)),
        );
        final pausedGap = compact ? 14.0 : 28.0;
        final timeToRailsGap = compact ? 8.0 : 12.0;

        return SizedBox(
          width: double.infinity,
          height: availH,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isPaused) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'PAUSED',
                      style: TextStyle(
                        color: TreadmillTrackerView._accentText,
                        fontSize: compact ? 36 : 48,
                        fontWeight: FontWeight.w700,
                        height: 64 / 48,
                        letterSpacing: -0.0115,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: pausedGap),
              ],

              // Time Metric Block
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        timeText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TreadmillTrackerView._numberInk,
                          fontSize: compact ? 52 : 64,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          letterSpacing: -0.0154,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isPreRun ? 'Time' : 'TIME',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: TreadmillTrackerView._labelInk,
                        fontSize: 14,
                        fontWeight:
                            isPreRun ? FontWeight.w400 : FontWeight.w700,
                        height: isPreRun ? 24 / 14 : 22 / 14,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: timeToRailsGap),

              // 3D Treadmill Perspective Handrails framing the Steps Metric
              SizedBox(
                width: double.infinity,
                height: railHeight,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _TreadmillHandrail(
                                height: railHeight,
                                skewDegrees: -12,
                              ),
                              _TreadmillHandrail(
                                height: railHeight,
                                skewDegrees: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 92),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$steps',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: TreadmillTrackerView._numberInk,
                                fontSize: compact ? 52 : 64,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                letterSpacing: -0.0154,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Steps',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: TreadmillTrackerView._labelInk,
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              height: 24 / 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Angled silver/slate perspective treadmill handrail support matching Figma
/// 12808:20162 / 12808:20163.
class _TreadmillHandrail extends StatelessWidget {
  const _TreadmillHandrail({
    required this.height,
    required this.skewDegrees,
  });

  final double height;
  final double skewDegrees;

  @override
  Widget build(BuildContext context) {
    final radians = skewDegrees * math.pi / 180.0;
    final horizontalSpan = 10.0 + height * math.tan(radians.abs());

    return SizedBox(
      width: horizontalSpan,
      height: height,
      child: Center(
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.skewX(radians),
          child: Opacity(
            opacity: 0.90,
            child: Container(
              width: 10,
              height: height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9999),
                gradient: PlaritaDS.railGradient,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryCircleActionButton extends StatefulWidget {
  const _PrimaryCircleActionButton({
    required this.size,
    required this.backgroundColor,
    required this.shadowColor,
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.onTap,
  });

  final double size;
  final Color backgroundColor;
  final Color shadowColor;
  final IconData icon;
  final double iconSize;
  final String label;
  final VoidCallback onTap;

  @override
  State<_PrimaryCircleActionButton> createState() =>
      _PrimaryCircleActionButtonState();
}

class _PrimaryCircleActionButtonState
    extends State<_PrimaryCircleActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: Listener(
          onPointerDown: (_) => setState(() => _pressed = true),
          onPointerUp: (_) => setState(() => _pressed = false),
          onPointerCancel: (_) => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: (_pressed && !reduceMotion) ? 0.94 : 1.0,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.shadowColor,
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: widget.backgroundColor,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: widget.onTap,
                  child: Center(
                    child: Icon(
                      widget.icon,
                      size: widget.iconSize,
                      color: Colors.white,
                    ),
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

class _LockOutlineButton extends StatelessWidget {
  const _LockOutlineButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Lock screen',
      child: Tooltip(
        message: 'Lock screen',
        child: Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Material(
            color: PlaritaDS.bgSurface,
            shape: const CircleBorder(
              side: BorderSide(color: PlaritaDS.borderDefault, width: 1),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: const Center(
                child: Icon(
                  FluentIcons.lock_closed_24_regular,
                  size: 24,
                  color: TreadmillTrackerView._numberInk,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular hold-to-confirm button with an animated radial ring progress arc,
/// used for Stop/Finish (Paused) and Unlock (Locked) in Treadmill mode.
class _CircularHoldActionButton extends StatefulWidget {
  const _CircularHoldActionButton({
    required this.outerSize,
    required this.borderWidth,
    required this.coreColor,
    required this.ringColor,
    required this.shadowColor,
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.confirmTitle,
    required this.confirmButtonText,
    required this.onConfirmed,
    this.onShortTap,
  });

  final double outerSize;
  final double borderWidth;
  final Color coreColor;
  final Color ringColor;
  final Color shadowColor;
  final IconData icon;
  final double iconSize;
  final String label;
  final String confirmTitle;
  final String confirmButtonText;
  final Future<void> Function() onConfirmed;
  final VoidCallback? onShortTap;

  @override
  State<_CircularHoldActionButton> createState() =>
      _CircularHoldActionButtonState();
}

class _CircularHoldActionButtonState extends State<_CircularHoldActionButton>
    with SingleTickerProviderStateMixin {
  static const Duration _holdDuration = Duration(milliseconds: 750);

  late final AnimationController _holdController;
  bool _loading = false;
  bool _focused = false;
  bool _holding = false;
  bool _confirmedOnCurrentPress = false;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: _holdDuration,
    )..addStatusListener((status) async {
        if (status == AnimationStatus.completed && !_loading) {
          await _runConfirmation();
        }
      });
  }

  Future<void> _runConfirmation() async {
    if (_loading) return;
    _confirmedOnCurrentPress = true;
    setState(() {
      _loading = true;
      _holding = false;
    });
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
        title: Text(widget.confirmTitle),
        content: const Text('Confirm to complete this action.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(widget.confirmButtonText),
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.label,
      hint: 'Hold, or activate with keyboard to confirm',
      child: Tooltip(
        message: widget.label,
        triggerMode: TooltipTriggerMode.manual,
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
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) {
              if (_loading) return;
              _confirmedOnCurrentPress = false;
              HapticFeedback.selectionClick();
              setState(() => _holding = true);
              _holdController.forward();
            },
            onPointerUp: (_) {
              if (_loading) return;
              final completed = _confirmedOnCurrentPress ||
                  _holdController.status == AnimationStatus.completed;
              setState(() => _holding = false);
              if (!completed) {
                if (_holdController.value < 0.35) {
                  widget.onShortTap?.call();
                }
                _holdController.reverse();
              }
            },
            onPointerCancel: (_) {
              if (_loading) return;
              setState(() => _holding = false);
              _holdController.reverse();
            },
            child: AnimatedScale(
              scale: (_holding && !reduceMotion) ? 0.95 : 1.0,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: AnimatedBuilder(
                animation: _holdController,
                builder: (context, child) {
                  return Container(
                    width: widget.outerSize,
                    height: widget.outerSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: widget.shadowColor,
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: CustomPaint(
                      painter: _CircularHoldPainter(
                        progress: _holdController.value,
                        borderWidth: widget.borderWidth,
                        coreColor: widget.coreColor,
                        ringColor: widget.ringColor,
                        focused: _focused,
                      ),
                      child: child,
                    ),
                  );
                },
                child: Center(
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          widget.icon,
                          size: widget.iconSize,
                          color: Colors.white,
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

class _CircularHoldPainter extends CustomPainter {
  const _CircularHoldPainter({
    required this.progress,
    required this.borderWidth,
    required this.coreColor,
    required this.ringColor,
    required this.focused,
  });

  final double progress;
  final double borderWidth;
  final Color coreColor;
  final Color ringColor;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final coreRadius = outerRadius - borderWidth;

    // Outer translucent/thick border ring
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()..color = ringColor,
    );

    // Core button circle
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()..color = coreColor,
    );

    // Animated hold progress arc sweeping along the thick outer ring
    if (progress > 0) {
      final arcRadius = outerRadius - borderWidth / 2;
      final rect = Rect.fromCircle(center: center, radius: arcRadius);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth * 0.55
          ..strokeCap = StrokeCap.round,
      );
    }

    // Keyboard focus outline
    if (focused) {
      canvas.drawCircle(
        center,
        outerRadius - 1.5,
        Paint()
          ..color = PlaritaLightColors.inkPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircularHoldPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.coreColor != coreColor ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.focused != focused;
}

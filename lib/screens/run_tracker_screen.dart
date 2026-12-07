import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:plarita/core/map/plarita_map_tiles.dart';
import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/utils/run_formatters.dart';
import 'package:plarita/utils/uuid_v4.dart';
import 'package:plarita/widgets/micro_interactions.dart';
import 'package:plarita/widgets/run/expanded_metrics_view.dart';
import 'package:plarita/widgets/run/pre_run_sheets.dart';
import 'package:plarita/widgets/run/run_countdown_overlay.dart';
import 'package:plarita/widgets/run/treadmill_tracker_view.dart';

enum _RunStatus { idle, countdown, running, paused }

enum _GpsStatus { ready, serviceDisabled, permissionDenied }

class RunTrackerScreen extends StatefulWidget {
  const RunTrackerScreen({
    super.key,
    required this.store,
    required this.onRunSaved,
    this.onBackTap,
    this.initialActivity = RunActivityOption.running,
  });

  final RunStore store;
  final VoidCallback onRunSaved;
  final VoidCallback? onBackTap;
  final RunActivityOption initialActivity;

  @override
  State<RunTrackerScreen> createState() => _RunTrackerScreenState();
}

class _RunTrackerScreenState extends State<RunTrackerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const Color _brandBlue = PlaritaDS.accentSolid;
  static const Color _accentBlue = PlaritaDS.accentText;
  static const Color _gpsGreen = PlaritaDS.successText;
  static const Color _inkDark = PlaritaDS.textPrimary;
  static const Color _inkMuted = PlaritaDS.textSecondary;
  static const Color _cardBg = PlaritaDS.bgSubtle;
  static const Color _borderNeutral = PlaritaDS.borderDefault;

  // Default initial coordinate (Semarang Poncol area, matching Figma map)
  static const LatLng _defaultLatLng = LatLng(-6.9735, 110.4148);

  final MapController _mapController = MapController();
  final MapTileFailoverController _tileController = MapTileFailoverController();
  late final AnimationController _pulseController;

  bool _mapReady = false;
  LatLng? _pendingCenter;

  _RunStatus _status = _RunStatus.idle;
  RunMapStyle _mapStyle = RunMapStyle.standard;
  RunActivityOption _activity = RunActivityOption.running;
  double? _goalKm;
  bool _metricsExpanded = false;
  bool _isLocked = false;

  LatLng _currentLocation = _defaultLatLng;
  int _elapsedSec = 0;
  int _steps = 0;
  double _stepAccumulator = 0.0;
  double _distanceKm = 0.0;
  int _elevationGainM = 0;
  bool _isSimulating = false;
  _GpsStatus _gpsStatus = _GpsStatus.ready;
  final List<RoutePoint> _routePoints = [];
  final List<LatLng> _polylinePoints = [];
  final List<int> _completedSplitSec = [];
  int _lastSplitElapsedSec = 0;

  Timer? _timer;
  StreamSubscription<Position>? _positionSub;
  RoutePoint? _lastPoint;

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activity = widget.initialActivity;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _initInitialPosition();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_activity.isIndoor) {
      _initInitialPosition();
      if (_status == _RunStatus.running && _isSimulating) {
        _startLocationTracking();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _pulseController.stop();
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _timer?.cancel();
    _positionSub?.cancel();
    _tileController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _moveMapSafely(LatLng target, {double? zoom}) {
    if (!_mapReady || _activity.isIndoor) {
      _pendingCenter = target;
      return;
    }
    try {
      _mapController.move(target, zoom ?? _mapController.camera.zoom);
    } catch (_) {
      _pendingCenter = target;
    }
  }

  Future<void> _handleGpsPillTap() async {
    HapticFeedback.selectionClick();
    try {
      if (_gpsStatus == _GpsStatus.serviceDisabled) {
        await Geolocator.openLocationSettings();
        return;
      }
      if (_gpsStatus == _GpsStatus.permissionDenied) {
        final perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.deniedForever) {
          await Geolocator.openAppSettings();
          return;
        }
      }
      await _initInitialPosition();
      if (_status == _RunStatus.running && _isSimulating) {
        await _startLocationTracking();
      }
    } catch (_) {
      // Ignore on unsupported platforms (e.g. desktop/tests).
    }
  }

  Future<void> _initInitialPosition() async {
    if (_activity.isIndoor) return;
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _gpsStatus = _GpsStatus.serviceDisabled);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gpsStatus = _GpsStatus.permissionDenied);
        return;
      }

      if (mounted) setState(() => _gpsStatus = _GpsStatus.ready);

      // Use last known position immediately so the map centers right away indoors.
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        final quickLatLng = LatLng(lastKnown.latitude, lastKnown.longitude);
        setState(() => _currentLocation = quickLatLng);
        _moveMapSafely(quickLatLng, zoom: 16.2);
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted) return;
      final latLng = LatLng(pos.latitude, pos.longitude);
      setState(() => _currentLocation = latLng);
      _moveMapSafely(latLng, zoom: 16.2);
    } catch (_) {
      // Keep default or last-known location if GPS is unavailable or times out.
    }
  }

  Future<void> _startLocationTracking() async {
    if (_activity.isIndoor) {
      if (mounted) setState(() => _isSimulating = true);
      return;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _gpsStatus = _GpsStatus.serviceDisabled;
            _isSimulating = true;
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _gpsStatus = _GpsStatus.permissionDenied;
            _isSimulating = true;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _gpsStatus = _GpsStatus.ready;
          _isSimulating = false;
        });
      }
      await _positionSub?.cancel();

      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 5,
        ),
      ).listen(
        (pos) {
          final next = RoutePoint(
            latitude: pos.latitude,
            longitude: pos.longitude,
            altitude: pos.altitude,
            timestampMs: DateTime.now().millisecondsSinceEpoch,
          );
          final latLng = LatLng(pos.latitude, pos.longitude);

          if (_lastPoint != null) {
            final deltaKm = haversineDistanceKm(
              _lastPoint!.latitude,
              _lastPoint!.longitude,
              next.latitude,
              next.longitude,
            );
            if (deltaKm > 0.002 && deltaKm < 0.2) {
              setState(() {
                _distanceKm += deltaKm;
                _recordSplitIfNeeded();
              });
            }
            if (next.altitude != null &&
                _lastPoint!.altitude != null &&
                next.altitude! > _lastPoint!.altitude!) {
              setState(() {
                _elevationGainM +=
                    (next.altitude! - _lastPoint!.altitude!).round();
              });
            }
          }
          _lastPoint = next;
          setState(() {
            _currentLocation = latLng;
            _routePoints.add(next);
            _polylinePoints.add(latLng);
          });
          _moveMapSafely(latLng);
        },
        onError: (_) {
          // Keep session alive if GPS stream momentarily drops.
        },
      );
    } catch (_) {
      if (mounted) setState(() => _isSimulating = true);
    }
  }

  void _recordSplitIfNeeded() {
    final completedKms = _distanceKm.floor();
    while (_completedSplitSec.length < completedKms) {
      final splitDur = math.max(1, _elapsedSec - _lastSplitElapsedSec);
      _completedSplitSec.add(splitDur);
      _lastSplitElapsedSec = _elapsedSec;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSec += 1;
        if (_isSimulating) {
          if (_activity.isIndoor) {
            // Indoor treadmill cadence (~165 spm = 2.75 steps/sec, ~0.82m stride)
            _stepAccumulator += 2.75;
            final deltaSteps = _stepAccumulator.floor();
            _stepAccumulator -= deltaSteps;
            _steps += deltaSteps;
            _distanceKm += deltaSteps * 0.00082;
          } else {
            _distanceKm += 0.0032;
          }
          _recordSplitIfNeeded();
        }
      });
    });
  }

  void _beginCountdown() {
    HapticFeedback.mediumImpact();
    setState(() {
      _metricsExpanded = false;
      _status = _RunStatus.countdown;
    });
  }

  Future<void> _onCountdownComplete() async {
    setState(() => _status = _RunStatus.running);
    _startTimer();
    await _startLocationTracking();
  }

  void _handlePause() {
    HapticFeedback.mediumImpact();
    _timer?.cancel();
    _positionSub?.cancel();
    setState(() {
      _isLocked = false;
      _status = _RunStatus.paused;
    });
  }

  void _handleLock() {
    HapticFeedback.mediumImpact();
    setState(() => _isLocked = true);
  }

  Future<void> _handleUnlock() async {
    HapticFeedback.mediumImpact();
    if (mounted) {
      setState(() => _isLocked = false);
    }
  }

  Future<void> _handleResume() async {
    HapticFeedback.mediumImpact();
    setState(() => _status = _RunStatus.running);
    _startTimer();
    await _startLocationTracking();
  }

  Future<void> _handleFinish() async {
    HapticFeedback.heavyImpact();
    _timer?.cancel();
    await _positionSub?.cancel();

    final finalDist = double.parse(_distanceKm.toStringAsFixed(2));
    final finalSec = _elapsedSec;

    if (finalSec < 5 && finalDist < 0.01 && _steps == 0) {
      _resetState();
      return;
    }

    await widget.store.addRun(
      RunSession(
        id: generateUuidV4(),
        title: '${_activity.label} • ${getDefaultRouteTitle()}',
        dateISO: DateTime.now().toIso8601String(),
        distanceKm: finalDist,
        durationSec: finalSec,
        calories: estimateCalories(finalDist),
        elevationGainM: _elevationGainM,
        routePoints: List.of(_routePoints),
        activityType: _activity.label,
        isIndoor: _activity.isIndoor,
        steps: _steps,
      ),
    );

    _resetState();

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SuccessBurstDialog(
        distanceKm: finalDist,
        durationText: formatDuration(finalSec),
      ),
    );
    if (!mounted) return;
    widget.onRunSaved();
  }

  void _resetState() {
    setState(() {
      _status = _RunStatus.idle;
      _metricsExpanded = false;
      _isLocked = false;
      _elapsedSec = 0;
      _steps = 0;
      _stepAccumulator = 0.0;
      _distanceKm = 0.0;
      _elevationGainM = 0;
      _isSimulating = false;
      _routePoints.clear();
      _polylinePoints.clear();
      _completedSplitSec.clear();
      _lastSplitElapsedSec = 0;
      _lastPoint = null;
    });
  }

  void _showGoalPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        const goals = [3.0, 5.0, 10.0, 15.0, 21.1];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 107,
                    height: 4,
                    decoration: BoxDecoration(
                      color: PlaritaDS.sheetHandle,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Set Run Goal',
                  style: TextStyle(
                    color: _inkDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ...goals.map((km) {
                      final selected = _goalKm == km;
                      return ChoiceChip(
                        label: Text(
                          '${km.toStringAsFixed(km == 21.1 ? 1 : 0)} km',
                        ),
                        selected: selected,
                        selectedColor: _brandBlue,
                        backgroundColor: _cardBg,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : _inkDark,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _goalKm = km);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                    if (_goalKm != null)
                      ActionChip(
                        label: const Text('Clear'),
                        onPressed: () {
                          setState(() => _goalKm = null);
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatFullDuration(int totalSeconds) {
    final safe = math.max(0, totalSeconds);
    final h = (safe ~/ 3600).toString().padLeft(2, '0');
    final m = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _formatTreadmillDuration(int totalSeconds) {
    final safe = math.max(0, totalSeconds);
    final h = safe ~/ 3600;
    final m = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }

  void _openActivitySelector() {
    HapticFeedback.selectionClick();
    showSelectActivitySheet(
      context,
      selected: _activity,
      onSelected: (option) {
        final switchingMapMount = option.isIndoor != _activity.isIndoor;
        setState(() {
          _activity = option;
          _metricsExpanded = false;
          if (switchingMapMount) {
            _mapReady = false;
            if (!option.isIndoor) {
              _isSimulating = false;
            }
          }
        });
        if (switchingMapMount && !option.isIndoor) {
          _initInitialPosition();
        }
      },
    );
  }

  void _showSettingsToast() {
    final message = _activity.isIndoor
        ? 'Audio cues & treadmill step tracking active'
        : 'Audio cues & auto-pause active';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatSimplePace(double distKm, int sec) {
    if (distKm < 0.02 || sec <= 0) return '--:--';
    final secPerKm = sec / distKm;
    if (secPerKm > 3600) return '--:--';
    final mins = secPerKm ~/ 60;
    final rem = (secPerKm % 60).floor();
    return "$mins'${rem.toString().padLeft(2, '0')}\"";
  }

  String _formatSplitSeconds(int sec) {
    final safe = math.max(0, sec);
    final m = safe ~/ 60;
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  List<SplitEntry> _buildSplits() {
    if (_elapsedSec == 0 && _completedSplitSec.isEmpty) {
      return const [
        SplitEntry(
          km: 1,
          paceText: '0:00',
          deltaText: '-0:00',
          isCurrent: true,
        ),
      ];
    }

    final avgSecPerKm =
        _distanceKm >= 0.05 ? (_elapsedSec / _distanceKm).round() : 0;
    final list = <SplitEntry>[];

    for (var i = 0; i < _completedSplitSec.length; i++) {
      final splitSec = _completedSplitSec[i];
      final diff = avgSecPerKm > 0 ? splitSec - avgSecPerKm : 0;
      final sign = diff >= 0 ? '+' : '-';
      list.add(
        SplitEntry(
          km: i + 1,
          paceText: _formatSplitSeconds(splitSec),
          deltaText: '$sign${_formatSplitSeconds(diff.abs())}',
        ),
      );
    }

    // Active / in-progress km split
    final currentKm = _completedSplitSec.length + 1;
    final currentSplitElapsed = math.max(0, _elapsedSec - _lastSplitElapsedSec);
    final currentKmDist = _distanceKm - _completedSplitSec.length;
    final estSec = currentKmDist >= 0.02
        ? (currentSplitElapsed / currentKmDist).round()
        : currentSplitElapsed;
    final diff = avgSecPerKm > 0 ? estSec - avgSecPerKm : 0;
    final sign = diff > 0 ? '+' : '-';

    list.add(
      SplitEntry(
        km: currentKm,
        paceText: _formatSplitSeconds(estSec),
        deltaText: '$sign${_formatSplitSeconds(diff.abs())}',
        isCurrent: true,
      ),
    );
    return list;
  }

  Widget _buildPrimaryActionButton() {
    return AnimatedSwitcher(
      duration: _reduceMotion
          ? const Duration(milliseconds: 120)
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, anim) {
        if (_reduceMotion) {
          return FadeTransition(opacity: anim, child: child);
        }
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
            child: child,
          ),
        );
      },
      child: _status == _RunStatus.idle
          ? _BouncyTap(
              key: const ValueKey('btn-idle'),
              child: SizedBox(
                width: double.infinity,
                height: 70,
                child: FilledButton(
                  onPressed: _beginCountdown,
                  style: FilledButton.styleFrom(
                    backgroundColor: _brandBlue,
                    foregroundColor: Colors.white,
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(36),
                    ),
                  ),
                  child: const Text(
                    'Start Run',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 28 / 20,
                    ),
                  ),
                ),
              ),
            )
          : _status == _RunStatus.running
              ? (_isLocked
                  ? HoldToConfirmButton(
                      key: const ValueKey('btn-locked'),
                      label: 'Hold to Unlock',
                      icon: FluentIcons.lock_closed_24_regular,
                      color: PlaritaLightColors.lockFill,
                      borderColor: PlaritaLightColors.lockBorder,
                      borderWidth: 4,
                      height: 70,
                      fontSize: 16,
                      onConfirmed: _handleUnlock,
                    )
                  : Row(
                      key: const ValueKey('btn-running'),
                      children: [
                        Expanded(
                          child: _BouncyTap(
                            enabled: !_isLocked,
                            child: SizedBox(
                              height: 70,
                              child: FilledButton.icon(
                                onPressed: _handlePause,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _brandBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 1,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(36),
                                  ),
                                ),
                                icon: const Icon(
                                  FluentIcons.pause_24_filled,
                                  size: 20,
                                ),
                                label: const Text(
                                  'Pause',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        _BouncyTap(
                          child: Semantics(
                            button: true,
                            label: 'Lock screen',
                            child: Tooltip(
                              message: 'Lock screen',
                              child: Material(
                                color: PlaritaLightColors.lockFill,
                                shape: const CircleBorder(),
                                elevation: 1,
                                shadowColor:
                                    Colors.black.withValues(alpha: 0.14),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _handleLock,
                                  child: const SizedBox(
                                    width: 70,
                                    height: 70,
                                    child: Icon(
                                      FluentIcons.lock_closed_24_regular,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ))
              : Row(
                  key: const ValueKey('btn-paused'),
                  children: [
                    Expanded(
                      child: _BouncyTap(
                        child: SizedBox(
                          height: 70,
                          child: FilledButton.icon(
                            onPressed: _handleResume,
                            style: FilledButton.styleFrom(
                              backgroundColor: _brandBlue,
                              foregroundColor: Colors.white,
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(36),
                              ),
                            ),
                            icon: const Icon(
                              FluentIcons.play_24_filled,
                              size: 20,
                            ),
                            label: const Text(
                              'Resume',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: HoldToConfirmButton(
                        label: 'Hold to Finish',
                        icon: FluentIcons.stop_24_filled,
                        color: PlaritaLightColors.finishFill,
                        borderColor: PlaritaLightColors.finishBorder,
                        borderWidth: 4,
                        height: 70,
                        fontSize: 16,
                        onConfirmed: _handleFinish,
                      ),
                    ),
                  ],
                ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCountdown = _status == _RunStatus.countdown;

    // Dedicated Indoor Treadmill Mode (Figma 12375:9637, 12577:5543,
    // 12850:7469, 12850:7344, 12850:7524)
    if (_activity.isIndoor) {
      final treadmillState = switch (_status) {
        _RunStatus.idle => TreadmillViewState.preRun,
        _RunStatus.paused => TreadmillViewState.paused,
        _RunStatus.countdown || _RunStatus.running =>
          _isLocked ? TreadmillViewState.locked : TreadmillViewState.active,
      };

      return Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Positioned.fill(
              child: TreadmillTrackerView(
                viewState: treadmillState,
                timeText: _formatTreadmillDuration(_elapsedSec),
                steps: _steps,
                onBackTap: () => widget.onBackTap?.call(),
                onActivityTap: _openActivitySelector,
                onSettingsTap: _showSettingsToast,
                onStartTap: _beginCountdown,
                onPauseTap: _handlePause,
                onResumeTap: _handleResume,
                onLockTap: _handleLock,
                onUnlockConfirmed: _handleUnlock,
                onFinishConfirmed: _handleFinish,
              ),
            ),
            if (isCountdown)
              Positioned.fill(
                child: RunCountdownOverlay(
                  activity: _activity,
                  onComplete: _onCountdownComplete,
                ),
              ),
          ],
        ),
      );
    }

    final calories = estimateCalories(_distanceKm);
    final pace = _formatSimplePace(_distanceKm, _elapsedSec);
    final durationText = _formatFullDuration(_elapsedSec);
    final isActiveSession =
        _status == _RunStatus.running || _status == _RunStatus.paused;
    final isPaused = _status == _RunStatus.paused;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. Real Interactive Map
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation,
                initialZoom: 16.2,
                minZoom: 3,
                maxZoom: 19,
                backgroundColor: PlaritaDS.bgMuted,
                onMapReady: () {
                  _mapReady = true;
                  final pending = _pendingCenter;
                  if (pending != null) {
                    _pendingCenter = null;
                    _mapController.move(pending, 16.2);
                  }
                },
              ),
              children: [
                PlaritaTileLayer(
                  controller: _tileController,
                  maxZoom: 20,
                ),
                if (_polylinePoints.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _polylinePoints,
                        strokeWidth: 5,
                        color: _brandBlue,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation,
                      width: 72,
                      height: 72,
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final t = Curves.easeOut.transform(
                            _pulseController.value,
                          );
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.scale(
                                scale: 0.45 + (t * 0.55),
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: PlaritaDS.accentGraphic.withValues(
                                      alpha: (1.0 - t) * 0.25,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: PlaritaDS.accentGraphic.withValues(
                                    alpha: 0.16,
                                  ),
                                ),
                              ),
                              child!,
                            ],
                          );
                        },
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _brandBlue,
                            border: Border.all(
                              color: PlaritaDS.accentSubtle,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: PlaritaDS.accentGraphic
                                    .withValues(alpha: 0.38),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Bottom Map Fade Gradient (matches Figma linear-gradient 70% -> 92% white)
          if (!isCountdown)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0xFFFFFFFF),
                      ],
                      stops: [0.0, 0.70, 0.92],
                    ),
                  ),
                ),
              ),
            ),

          // 3. Top Overlay Controls (hidden during countdown)
          if (!isCountdown)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // Top Glass App Bar Strip (Pre-Run: 13702:8257 | Active: 13702:7773 | Paused: 13707:8516)
                    IgnorePointer(
                      ignoring: _isLocked,
                      child: _OuterGlassRing(
                        borderRadius: 9999,
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _InnerWhiteCircleButton(
                              size: 48,
                              label: isActiveSession
                                  ? 'Minimize run tracker'
                                  : 'Back to home',
                              icon: isActiveSession
                                  ? FluentIcons.chevron_down_24_regular
                                  : FluentIcons.chevron_left_24_regular,
                              onTap: () {
                                if (widget.onBackTap != null) {
                                  widget.onBackTap!();
                                }
                              },
                            ),
                            if (!isActiveSession)
                              Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                elevation: 2,
                                shadowColor:
                                    Colors.black.withValues(alpha: 0.1),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: _openActivitySelector,
                                  child: Container(
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _activity.icon,
                                          size: 19,
                                          color: _accentBlue,
                                        ),
                                        const SizedBox(width: 16),
                                        Text(
                                          _activity.label,
                                          style: const TextStyle(
                                            color: _accentBlue,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            height: 22 / 16,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        const Icon(
                                          FluentIcons.chevron_down_20_regular,
                                          size: 18,
                                          color: _inkDark,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else if (isPaused)
                              const Text(
                                'PAUSED',
                                style: TextStyle(
                                  color: _accentBlue,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  height: 22 / 16,
                                ),
                              )
                            else
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _activity.icon,
                                    size: 20,
                                    color: _accentBlue,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _activity.label.toUpperCase(),
                                    style: const TextStyle(
                                      color: _accentBlue,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      height: 22 / 16,
                                    ),
                                  ),
                                ],
                              ),
                            _InnerWhiteCircleButton(
                              size: 48,
                              label: 'Run settings',
                              icon: FluentIcons.settings_24_regular,
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Audio cues & auto-pause active'),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Left: GPS + 10K Challenge Badge | Right: Map Layer + Recenter
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // GPS Indicator Pill (Figma 13702:8268)
                            Builder(
                              builder: (context) {
                                final isWarning =
                                    _gpsStatus != _GpsStatus.ready;
                                final gpsLabel = switch (_gpsStatus) {
                                  _GpsStatus.ready => 'GPS',
                                  _GpsStatus.serviceDisabled => 'GPS Off',
                                  _GpsStatus.permissionDenied => 'No GPS',
                                };
                                final gpsColor = isWarning
                                    ? PlaritaDS.warningText
                                    : _gpsGreen;
                                return Semantics(
                                  button: true,
                                  label: isWarning
                                      ? '$gpsLabel, tap to enable location'
                                      : 'GPS active',
                                  child: Material(
                                    color: PlaritaDS.bgSurface,
                                    borderRadius: BorderRadius.circular(9999),
                                    elevation: 2,
                                    shadowColor:
                                        Colors.black.withValues(alpha: 0.12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(9999),
                                      onTap: _handleGpsPillTap,
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(
                                          10,
                                          8,
                                          12,
                                          8,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(9999),
                                          border: Border.all(
                                            color: _borderNeutral,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              FluentIcons
                                                  .cellular_data_1_24_filled,
                                              size: 14,
                                              color: gpsColor,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              gpsLabel,
                                              style: TextStyle(
                                                color: gpsColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                height: 22 / 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),

                            // Active Challenge Badge (Pre-Run only, Figma 13702:8337)
                            if (!isActiveSession) ...[
                              const SizedBox(height: 16),
                              Semantics(
                                button: true,
                                label: 'Active challenges',
                                child: Tooltip(
                                  message: 'Active challenges',
                                  child: _OuterGlassRing(
                                    borderRadius: 9999,
                                    padding: const EdgeInsets.all(6.5),
                                    child: Material(
                                      color:
                                          Colors.white.withValues(alpha: 0.95),
                                      shape: const CircleBorder(),
                                      elevation: 2,
                                      shadowColor:
                                          Colors.black.withValues(alpha: 0.1),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          showActiveChallengesSheet(
                                            context,
                                            onSelect: (challenge) {
                                              setState(
                                                () =>
                                                    _goalKm = challenge.targetKm,
                                              );
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Tracking "${challenge.title}" (${challenge.targetKm.toStringAsFixed(0)} km goal)',
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(9.5),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(26),
                                            child: Image.asset(
                                              'assets/images/challenge_10k_badge.png',
                                              width: 48,
                                              height: 48,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),

                        // Right Map Controls (Layer -> Map Style Sheet, GPS -> Recenter)
                        IgnorePointer(
                          ignoring: _isLocked,
                          child: _OuterGlassRing(
                            borderRadius: 9999,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              children: [
                                _InnerWhiteCircleButton(
                                  size: 40,
                                  label: 'Change map style',
                                  icon: FluentIcons.layer_24_regular,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    showMapStyleSheet(
                                      context,
                                      selected: _mapStyle,
                                      onSelected: (style) {
                                        setState(() => _mapStyle = style);
                                        _tileController.setStyle(style);
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 16),
                                _InnerWhiteCircleButton(
                                  size: 40,
                                  label: 'Recenter map on current location',
                                  icon: FluentIcons.my_location_24_regular,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    _moveMapSafely(_currentLocation, zoom: 16.2);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: PlaritaMapRetryBanner(controller: _tileController),
                    ),
                  ],
                ),
              ),
            ),

          // 4. Bottom Controls & Metrics Sheet (hidden during countdown)
          if (!isCountdown)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Set Goal Double-Glass Pill (Pre-Run only, Figma 13702:8216)
                      if (!isActiveSession) ...[
                        _OuterGlassRing(
                          borderRadius: 9999,
                          padding: const EdgeInsets.all(8),
                          child: Material(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(9999),
                            elevation: 2,
                            shadowColor: Colors.black.withValues(alpha: 0.1),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(9999),
                              onTap: _showGoalPicker,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      FluentIcons.target_arrow_24_regular,
                                      size: 22,
                                      color: _accentBlue,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _goalKm == null
                                          ? 'Set Goal'
                                          : 'Goal: ${_goalKm!.toStringAsFixed(1)} km',
                                      style: const TextStyle(
                                        color: _accentBlue,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        height: 22 / 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Section - BottomMetricsSheet (Figma 13702:8235 / 13841:8361 / 13841:8380)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Primary Stat (Distance — warm #FEE5D4 when Paused)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isPaused
                                    ? PlaritaDS.pausedSurface
                                    : _cardBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Column(
                                    children: [
                                      AnimatedCounter(
                                        value: _distanceKm,
                                        fractionDigits: 2,
                                        style: const TextStyle(
                                          color: _inkDark,
                                          fontSize: 32,
                                          fontWeight: FontWeight.w700,
                                          height: 40 / 32,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Distance (km)',
                                        style: TextStyle(
                                          color: _inkMuted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          height: 18 / 12,
                                        ),
                                      ),
                                      if (_goalKm != null) ...[
                                        const SizedBox(height: 8),
                                        LiquidProgress(
                                          progress: _distanceKm / _goalKm!,
                                          height: 8,
                                        ),
                                      ],
                                    ],
                                  ),
                                  PositionedDirectional(
                                    top: 0,
                                    end: 0,
                                    child: IconButton(
                                      tooltip: 'Expand metrics',
                                      onPressed: _isLocked
                                          ? null
                                          : () {
                                              HapticFeedback.selectionClick();
                                              setState(
                                                () => _metricsExpanded = true,
                                              );
                                            },
                                      icon: Icon(
                                        FluentIcons.arrow_maximize_24_regular,
                                        size: 22,
                                        color: _isLocked
                                            ? _inkMuted.withValues(alpha: 0.4)
                                            : _inkDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // 3-Column Metrics Row
                            Row(
                              children: [
                                _SheetMetricCard(
                                  value: pace,
                                  label: 'Pace (/km)',
                                  valueFontSize: 24,
                                ),
                                const SizedBox(width: 8),
                                _SheetMetricCard(
                                  value: durationText,
                                  label: 'Duration',
                                  valueFontSize: 20,
                                ),
                                const SizedBox(width: 8),
                                _SheetMetricCard(
                                  value: '$calories',
                                  label: 'Calories (kcal)',
                                  valueFontSize: 24,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Primary Action Button(s)
                      _buildPrimaryActionButton(),
                    ],
                  ),
                ),
              ),
            ),

          // 5. Full-Screen Expanded Metrics & Splits Overlay (Figma 13848:15447 & 13848:15655)
          if (_metricsExpanded && !isCountdown)
            Positioned.fill(
              child: ExpandedMetricsView(
                durationText: durationText,
                distanceKm: _distanceKm,
                paceText: pace,
                calories: calories,
                splits: _buildSplits(),
                onCollapse: () {
                  HapticFeedback.selectionClick();
                  setState(() => _metricsExpanded = false);
                },
                bottomAction: _buildPrimaryActionButton(),
              ),
            ),

          // 6. Full-Screen 3 -> 2 -> 1 -> GO Countdown Overlay (Figma 13848:15529..13848:16719)
          if (isCountdown)
            Positioned.fill(
              child: RunCountdownOverlay(
                activity: _activity,
                onComplete: _onCountdownComplete,
              ),
            ),
        ],
      ),
    );
  }
}

class _OuterGlassRing extends StatelessWidget {
  const _OuterGlassRing({
    required this.child,
    required this.borderRadius,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: PlaritaDS.borderDefault,
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _InnerWhiteCircleButton extends StatelessWidget {
  const _InnerWhiteCircleButton({
    required this.size,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final double size;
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
          color: Colors.white.withValues(alpha: 0.95),
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.1),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                color: PlaritaLightColors.inkPrimary,
                size: size >= 46 ? 24 : 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BouncyTap extends StatefulWidget {
  const _BouncyTap({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<_BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<_BouncyTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: widget.enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && widget.enabled && !reduceMotion) ? 0.96 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _SheetMetricCard extends StatelessWidget {
  const _SheetMetricCard({
    required this.value,
    required this.label,
    required this.valueFontSize,
  });

  final String value;
  final String label;
  final double valueFontSize;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: PlaritaLightColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: PlaritaLightColors.inkPrimary,
                fontSize: valueFontSize,
                fontWeight: FontWeight.w700,
                height: 30 / valueFontSize,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PlaritaLightColors.inkSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 18 / 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:plarita/core/supabase/supabase_bootstrap.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/services/plarita_repository.dart';
import 'package:plarita/utils/uuid_v4.dart';

class RunStore extends ChangeNotifier {
  RunStore({PlaritaRepository? repository})
      : _repository = repository ?? PlaritaRepository();

  static const _runsKey = 'plarita_runs_v1';
  static const _goalKey = 'plarita_weekly_goal_v1';
  static const _nameKey = 'plarita_runner_name_v1';

  final PlaritaRepository _repository;

  String _runnerName = 'Plarita Runner';
  String? _avatarUrl;
  int _weeklyGoalKm = 25;
  int _placoins = 10000;
  List<RunSession> _runs = _sampleRuns();

  bool _isSyncing = false;
  String? _lastSyncError;

  PlaritaRepository get repository => _repository;
  String get runnerName => _runnerName;
  String? get avatarUrl => _avatarUrl;
  int get weeklyGoalKm => _weeklyGoalKm;
  int get placoins => _placoins;
  List<RunSession> get runs => List.unmodifiable(_runs);

  bool get isCloudConfigured => SupabaseBootstrap.isReady;
  bool get isSignedIn => SupabaseBootstrap.currentUser != null;
  String? get userEmail => SupabaseBootstrap.currentUser?.email;
  bool get isSyncing => _isSyncing;
  String? get lastSyncError => _lastSyncError;

  double get totalDistanceKm =>
      _runs.fold(0.0, (sum, item) => sum + item.distanceKm);

  int get totalDurationSec =>
      _runs.fold(0, (sum, item) => sum + item.durationSec);

  int get totalCalories => _runs.fold(0, (sum, item) => sum + item.calories);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _runnerName = prefs.getString(_nameKey) ?? _runnerName;
      _weeklyGoalKm = prefs.getInt(_goalKey) ?? _weeklyGoalKm;
      final rawRuns = prefs.getString(_runsKey);
      if (rawRuns != null) {
        final decoded = jsonDecode(rawRuns) as List<dynamic>;
        _runs = decoded
            .map((e) => RunSession.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      notifyListeners();
    } catch (_) {
      // Fallback to in-memory defaults if preferences fail.
    }

    if (_repository.isReady) {
      await syncWithCloud();
    }
  }

  /// Pulls the authenticated user's profile and run history from Supabase.
  Future<void> syncWithCloud() async {
    if (!_repository.isReady || _isSyncing) return;

    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final profile = await _repository.fetchProfile();
      if (profile != null) {
        _runnerName = profile.displayName;
        _avatarUrl = profile.avatarUrl;
        _weeklyGoalKm = profile.weeklyGoalKm;
        _placoins = profile.placoins;
      }

      final remoteRuns = await _repository.fetchRuns();
      _runs = remoteRuns;
      await _persistProfileLocal();
      await _persistRuns();
    } catch (error) {
      _lastSyncError = error.toString();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Refreshes local/cloud state after a sign-in or sign-out event.
  Future<void> handleAuthChanged() async {
    if (_repository.isReady) {
      await syncWithCloud();
    } else {
      _avatarUrl = null;
      _lastSyncError = null;
      notifyListeners();
    }
  }

  void updatePlacoinsLocal(int nextBalance) {
    _placoins = math.max(0, nextBalance);
    notifyListeners();
  }

  Future<void> updateRunnerName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _runnerName = trimmed;
    notifyListeners();
    await _persistProfileLocal();

    if (_repository.isReady) {
      try {
        await _repository.updateProfile(displayName: trimmed);
      } catch (e) {
        _lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> setWeeklyGoalKm(int goalKm) async {
    _weeklyGoalKm = math.max(5, math.min(150, goalKm));
    notifyListeners();
    await _persistProfileLocal();

    if (_repository.isReady) {
      try {
        await _repository.updateProfile(weeklyGoalKm: _weeklyGoalKm);
      } catch (e) {
        _lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> addRun(RunSession run) async {
    final normalized =
        isValidUuid(run.id) ? run : run.copyWith(id: generateUuidV4());
    _runs = [normalized, ..._runs];
    notifyListeners();
    await _persistRuns();

    if (_repository.isReady) {
      try {
        final saved = await _repository.upsertRun(normalized);
        _runs = _runs
            .map((item) => item.id == normalized.id ? saved : item)
            .toList();
        // Refresh profile to pick up any PlaCoins awarded by challenge triggers.
        final profile = await _repository.fetchProfile();
        if (profile != null) {
          _placoins = profile.placoins;
        }
        await _persistRuns();
        notifyListeners();
      } catch (e) {
        _lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> updateRun(RunSession updated) async {
    _runs = _runs.map((item) => item.id == updated.id ? updated : item).toList();
    notifyListeners();
    await _persistRuns();

    if (_repository.isReady) {
      try {
        await _repository.upsertRun(updated);
      } catch (e) {
        _lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> deleteRun(String id) async {
    _runs = _runs.where((item) => item.id != id).toList();
    notifyListeners();
    await _persistRuns();

    if (_repository.isReady) {
      try {
        await _repository.deleteRun(id);
      } catch (e) {
        _lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> insertRun(int index, RunSession run) async {
    final safeIndex = index.clamp(0, _runs.length);
    final updated = List<RunSession>.of(_runs)..insert(safeIndex, run);
    _runs = updated;
    notifyListeners();
    await _persistRuns();

    if (_repository.isReady) {
      try {
        await _repository.upsertRun(run);
      } catch (e) {
        _lastSyncError = e.toString();
        notifyListeners();
      }
    }
  }

  Future<void> _persistProfileLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_nameKey, _runnerName);
      await prefs.setInt(_goalKey, _weeklyGoalKm);
    } catch (_) {
      // Ignore storage failures in test environments.
    }
  }

  Future<void> _persistRuns() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_runs.map((r) => r.toJson()).toList());
      await prefs.setString(_runsKey, encoded);
    } catch (_) {
      // Ignore storage failures in test environments.
    }
  }

  static List<RunSession> _sampleRuns() {
    final now = DateTime.now();
    return [
      RunSession(
        id: 'run-1',
        title: 'Morning Run GBK',
        dateISO: now.subtract(const Duration(days: 1)).toIso8601String(),
        distanceKm: 6.42,
        durationSec: 2085,
        calories: 398,
        elevationGainM: 28,
        routePoints: const [
          RoutePoint(latitude: -6.2185, longitude: 106.8018, timestampMs: 1),
          RoutePoint(latitude: -6.2172, longitude: 106.8035, timestampMs: 2),
          RoutePoint(latitude: -6.2155, longitude: 106.8042, timestampMs: 3),
          RoutePoint(latitude: -6.2148, longitude: 106.8019, timestampMs: 4),
          RoutePoint(latitude: -6.2169, longitude: 106.8005, timestampMs: 5),
          RoutePoint(latitude: -6.2185, longitude: 106.8018, timestampMs: 6),
        ],
      ),
      RunSession(
        id: 'run-2',
        title: 'Afternoon Tempo Run',
        dateISO: now.subtract(const Duration(days: 3)).toIso8601String(),
        distanceKm: 5.10,
        durationSec: 1510,
        calories: 316,
        elevationGainM: 18,
        routePoints: const [
          RoutePoint(latitude: -6.221, longitude: 106.808, timestampMs: 1),
          RoutePoint(latitude: -6.219, longitude: 106.811, timestampMs: 2),
          RoutePoint(latitude: -6.217, longitude: 106.810, timestampMs: 3),
          RoutePoint(latitude: -6.220, longitude: 106.807, timestampMs: 4),
        ],
      ),
      RunSession(
        id: 'run-3',
        title: 'Easy Recovery 4K',
        dateISO: now.subtract(const Duration(days: 5)).toIso8601String(),
        distanceKm: 4.05,
        durationSec: 1460,
        calories: 251,
        elevationGainM: 12,
        routePoints: const [
          RoutePoint(latitude: -6.225, longitude: 106.802, timestampMs: 1),
          RoutePoint(latitude: -6.223, longitude: 106.804, timestampMs: 2),
          RoutePoint(latitude: -6.222, longitude: 106.806, timestampMs: 3),
          RoutePoint(latitude: -6.224, longitude: 106.805, timestampMs: 4),
        ],
      ),
    ];
  }
}

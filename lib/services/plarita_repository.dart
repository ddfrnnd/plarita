import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:plarita/core/supabase/supabase_bootstrap.dart';
import 'package:plarita/models/run_session.dart';
import 'package:plarita/utils/uuid_v4.dart';

@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.weeklyGoalKm,
    required this.placoins,
    this.avatarUrl,
  });

  final String id;
  final String displayName;
  final int weeklyGoalKm;
  final int placoins;
  final String? avatarUrl;

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as String,
        displayName: (map['display_name'] as String?) ?? 'Plarita Runner',
        weeklyGoalKm: (map['weekly_goal_km'] as num?)?.toInt() ?? 25,
        placoins: (map['placoins'] as num?)?.toInt() ?? 0,
        avatarUrl: map['avatar_url'] as String?,
      );
}

@immutable
class ChallengeRecord {
  const ChallengeRecord({
    required this.id,
    required this.slug,
    required this.category,
    required this.featuredBadge,
    required this.title,
    required this.subtitle,
    required this.targetKm,
    required this.rewardCoins,
    required this.endsAt,
    this.locationLabel,
    this.imageUrl,
    this.isJoined = false,
    this.isCompleted = false,
    this.progressKm = 0.0,
  });

  final String id;
  final String slug;
  final String category;
  final String featuredBadge;
  final String title;
  final String subtitle;
  final double targetKm;
  final int rewardCoins;
  final DateTime endsAt;
  final String? locationLabel;
  final String? imageUrl;
  final bool isJoined;
  final bool isCompleted;
  final double progressKm;
}

@immutable
class LeaderboardRecord {
  const LeaderboardRecord({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.distanceKm,
    required this.totalRunners,
    required this.isCurrentUser,
    this.avatarUrl,
  });

  final int rank;
  final String userId;
  final String displayName;
  final double distanceKm;
  final int totalRunners;
  final bool isCurrentUser;
  final String? avatarUrl;

  factory LeaderboardRecord.fromMap(Map<String, dynamic> map) =>
      LeaderboardRecord(
        rank: (map['rank'] as num).toInt(),
        userId: map['user_id'] as String,
        displayName: (map['display_name'] as String?) ?? 'Runner',
        avatarUrl: map['avatar_url'] as String?,
        distanceKm: (map['distance_km'] as num).toDouble(),
        totalRunners: (map['total_runners'] as num).toInt(),
        isCurrentUser: (map['is_current_user'] as bool?) ?? false,
      );
}

@immutable
class RewardRecord {
  const RewardRecord({
    required this.id,
    required this.slug,
    required this.category,
    required this.merchant,
    required this.title,
    required this.costCoins,
    this.imageUrl,
    this.stock,
  });

  final String id;
  final String slug;
  final String category;
  final String merchant;
  final String title;
  final int costCoins;
  final String? imageUrl;
  final int? stock;

  factory RewardRecord.fromMap(Map<String, dynamic> map) => RewardRecord(
        id: map['id'] as String,
        slug: (map['slug'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'Food & Beverage',
        merchant: (map['merchant'] as String?) ?? '',
        title: (map['title'] as String?) ?? '',
        costCoins: (map['cost_coins'] as num).toInt(),
        imageUrl: map['image_url'] as String?,
        stock: (map['stock'] as num?)?.toInt(),
      );
}

@immutable
class CoinTransactionRecord {
  const CoinTransactionRecord({
    required this.id,
    required this.title,
    required this.delta,
    required this.sourceType,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int delta;
  final String sourceType;
  final DateTime createdAt;

  factory CoinTransactionRecord.fromMap(Map<String, dynamic> map) =>
      CoinTransactionRecord(
        id: map['id'] as String,
        title: (map['title'] as String?) ?? '',
        delta: (map['delta'] as num).toInt(),
        sourceType: (map['source_type'] as String?) ?? 'bonus',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '')
                ?.toLocal() ??
            DateTime.now(),
      );
}

@immutable
class RedeemRewardResult {
  const RedeemRewardResult({
    required this.redemptionId,
    required this.voucherCode,
    required this.remainingCoins,
    required this.rewardTitle,
  });

  final String redemptionId;
  final String voucherCode;
  final int remainingCoins;
  final String rewardTitle;

  factory RedeemRewardResult.fromMap(Map<String, dynamic> map) =>
      RedeemRewardResult(
        redemptionId: map['redemption_id'] as String,
        voucherCode: map['voucher_code'] as String,
        remainingCoins: (map['remaining_coins'] as num).toInt(),
        rewardTitle: map['reward_title'] as String,
      );
}

/// Typed Supabase data repository for Plarita.
class PlaritaRepository {
  PlaritaRepository({SupabaseClient? client}) : _overrideClient = client;

  final SupabaseClient? _overrideClient;

  SupabaseClient? get _client =>
      _overrideClient ?? SupabaseBootstrap.clientOrNull;

  String? get _userId => _client?.auth.currentUser?.id;

  bool get isReady => _client != null && _userId != null;

  // ---------------------------------------------------------------------------
  // Profiles
  // ---------------------------------------------------------------------------
  Future<UserProfile?> fetchProfile() async {
    final client = _client;
    final uid = _userId;
    if (client == null || uid == null) return null;

    final row = await client
        .from('profiles')
        .select('id, display_name, avatar_url, weekly_goal_km, placoins')
        .eq('id', uid)
        .maybeSingle();

    if (row == null) return null;
    return UserProfile.fromMap(row);
  }

  Future<void> updateProfile({
    String? displayName,
    int? weeklyGoalKm,
    String? avatarUrl,
  }) async {
    final client = _client;
    final uid = _userId;
    if (client == null || uid == null) return;

    final payload = <String, dynamic>{};
    if (displayName != null) payload['display_name'] = displayName.trim();
    if (weeklyGoalKm != null) payload['weekly_goal_km'] = weeklyGoalKm;
    if (avatarUrl != null) payload['avatar_url'] = avatarUrl;
    if (payload.isEmpty) return;

    await client.from('profiles').update(payload).eq('id', uid);
  }

  // ---------------------------------------------------------------------------
  // Run Sessions
  // ---------------------------------------------------------------------------
  Future<List<RunSession>> fetchRuns() async {
    final client = _client;
    final uid = _userId;
    if (client == null || uid == null) return const [];

    final rows = await client
        .from('run_sessions')
        .select()
        .eq('user_id', uid)
        .order('started_at', ascending: false);

    return (rows as List<dynamic>)
        .map((e) => RunSession.fromSupabaseMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<RunSession> upsertRun(RunSession run) async {
    final client = _client;
    final uid = _userId;
    if (client == null || uid == null) return run;

    final normalized = isValidUuid(run.id) ? run : run.copyWith(id: generateUuidV4());
    final row = await client
        .from('run_sessions')
        .upsert(normalized.toSupabaseMap(uid), onConflict: 'id')
        .select()
        .single();

    return RunSession.fromSupabaseMap(row);
  }

  Future<void> deleteRun(String id) async {
    final client = _client;
    final uid = _userId;
    if (client == null || uid == null || !isValidUuid(id)) return;

    await client
        .from('run_sessions')
        .delete()
        .eq('id', id)
        .eq('user_id', uid);
  }

  // ---------------------------------------------------------------------------
  // Challenges
  // ---------------------------------------------------------------------------
  Future<List<ChallengeRecord>> fetchChallenges() async {
    final client = _client;
    if (client == null) return const [];

    final challengeRows = await client
        .from('challenges')
        .select()
        .eq('is_active', true)
        .order('ends_at', ascending: true);

    final uid = _userId;
    final progressByChallengeId = <String, Map<String, dynamic>>{};
    if (uid != null) {
      final userRows = await client
          .from('user_challenges')
          .select('challenge_id, progress_km, status')
          .eq('user_id', uid);
      for (final raw in userRows as List<dynamic>) {
        final map = raw as Map<String, dynamic>;
        progressByChallengeId[map['challenge_id'] as String] = map;
      }
    }

    return (challengeRows as List<dynamic>).map((raw) {
      final map = raw as Map<String, dynamic>;
      final id = map['id'] as String;
      final joined = progressByChallengeId[id];
      return ChallengeRecord(
        id: id,
        slug: (map['slug'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'Virtual',
        featuredBadge: (map['featured_badge'] as String?) ?? 'Virtual',
        title: (map['title'] as String?) ?? '',
        subtitle: (map['subtitle'] as String?) ?? '',
        targetKm: (map['target_km'] as num).toDouble(),
        rewardCoins: (map['reward_coins'] as num?)?.toInt() ?? 0,
        endsAt: DateTime.tryParse((map['ends_at'] as String?) ?? '')?.toLocal() ??
            DateTime.now().add(const Duration(days: 7)),
        locationLabel: map['location_label'] as String?,
        imageUrl: map['image_url'] as String?,
        isJoined: joined != null,
        isCompleted: joined?['status'] == 'completed',
        progressKm: (joined?['progress_km'] as num?)?.toDouble() ?? 0.0,
      );
    }).toList();
  }

  Future<void> joinChallenge(String challengeId) async {
    final client = _client;
    if (client == null || _userId == null || !isValidUuid(challengeId)) return;

    await client.rpc(
      'join_challenge',
      params: {'p_challenge_id': challengeId},
    );
  }

  // ---------------------------------------------------------------------------
  // Leaderboard
  // ---------------------------------------------------------------------------
  Future<List<LeaderboardRecord>> fetchLeaderboard({
    required String period,
    int limit = 50,
  }) async {
    final client = _client;
    if (client == null) return const [];

    final rows = await client.rpc(
      'get_leaderboard',
      params: {'p_period': period, 'p_limit': limit},
    );

    return (rows as List<dynamic>)
        .map((e) => LeaderboardRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Rewards & PlaCoins
  // ---------------------------------------------------------------------------
  Future<List<RewardRecord>> fetchRewards() async {
    final client = _client;
    if (client == null) return const [];

    final rows = await client
        .from('rewards')
        .select()
        .eq('is_active', true)
        .order('cost_coins', ascending: true);

    return (rows as List<dynamic>)
        .map((e) => RewardRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CoinTransactionRecord>> fetchCoinHistory({int limit = 30}) async {
    final client = _client;
    final uid = _userId;
    if (client == null || uid == null) return const [];

    final rows = await client
        .from('coin_transactions')
        .select('id, title, delta, source_type, created_at')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(limit);

    return (rows as List<dynamic>)
        .map((e) => CoinTransactionRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<RedeemRewardResult> redeemReward(String rewardId) async {
    final client = _client;
    if (client == null || _userId == null) {
      throw StateError('Sign in required to redeem rewards.');
    }

    final result = await client.rpc(
      'redeem_reward',
      params: {'p_reward_id': rewardId},
    );
    return RedeemRewardResult.fromMap(
      Map<String, dynamic>.from(result as Map),
    );
  }
}

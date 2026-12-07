import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/services/plarita_repository.dart';

enum _LeaderboardPeriod {
  thisWeek('This Week'),
  thisMonth('This Month'),
  allTime('All Time');

  const _LeaderboardPeriod(this.label);

  final String label;
}

class _RunnerRankEntry {
  const _RunnerRankEntry({
    required this.rank,
    required this.name,
    required this.distanceKm,
    this.isCurrentUser = false,
  });

  final int rank;
  final String name;
  final double distanceKm;
  final bool isCurrentUser;
}

class _PeriodLeaderboardData {
  const _PeriodLeaderboardData({
    required this.totalRunners,
    required this.runners,
  });

  final int totalRunners;
  final List<_RunnerRankEntry> runners;
}

/// Leaderboard rankings screen matching Figma node 13241:7412
/// ("Home / Community — Leaderboard Rankings").
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  static const String _avatarAsset = 'assets/images/leaderboard_avatar.png';
  static const Color _inkHeading = PlaritaDS.textPrimary;
  static const Color _inkSlateDark = PlaritaDS.textPrimary;
  static const Color _inkRank = PlaritaDS.textPrimary;
  static const Color _inkMuted = PlaritaDS.textSecondary;
  static const Color _inkSubtle = PlaritaDS.textMuted;
  static const Color _primaryBlue = PlaritaDS.accentText;
  static const Color _primaryDeep = PlaritaDS.accentDeep;

  static const Map<_LeaderboardPeriod, _PeriodLeaderboardData> _periodData = {
    _LeaderboardPeriod.thisWeek: _PeriodLeaderboardData(
      totalRunners: 24,
      runners: [
        _RunnerRankEntry(rank: 1, name: 'Maya Sari', distanceKm: 142.5),
        _RunnerRankEntry(rank: 2, name: 'Raka Pratama', distanceKm: 118.8),
        _RunnerRankEntry(rank: 3, name: 'Dimas Arya', distanceKm: 96.4),
        _RunnerRankEntry(rank: 4, name: 'Nadia Putri', distanceKm: 82.1),
        _RunnerRankEntry(rank: 5, name: 'Bima Santoso', distanceKm: 74.6),
        _RunnerRankEntry(rank: 6, name: 'Alya Rahman', distanceKm: 63.8),
        _RunnerRankEntry(
          rank: 7,
          name: 'You',
          distanceKm: 56.2,
          isCurrentUser: true,
        ),
        _RunnerRankEntry(rank: 8, name: 'Farhan Ilham', distanceKm: 49.7),
      ],
    ),
    _LeaderboardPeriod.thisMonth: _PeriodLeaderboardData(
      totalRunners: 48,
      runners: [
        _RunnerRankEntry(rank: 1, name: 'Raka Pratama', distanceKm: 312.4),
        _RunnerRankEntry(rank: 2, name: 'Maya Sari', distanceKm: 298.0),
        _RunnerRankEntry(rank: 3, name: 'Nadia Putri', distanceKm: 245.6),
        _RunnerRankEntry(rank: 4, name: 'Dimas Arya', distanceKm: 221.3),
        _RunnerRankEntry(
          rank: 5,
          name: 'You',
          distanceKm: 194.8,
          isCurrentUser: true,
        ),
        _RunnerRankEntry(rank: 6, name: 'Bima Santoso', distanceKm: 182.0),
        _RunnerRankEntry(rank: 7, name: 'Alya Rahman', distanceKm: 168.5),
        _RunnerRankEntry(rank: 8, name: 'Farhan Ilham', distanceKm: 151.2),
      ],
    ),
    _LeaderboardPeriod.allTime: _PeriodLeaderboardData(
      totalRunners: 120,
      runners: [
        _RunnerRankEntry(rank: 1, name: 'Maya Sari', distanceKm: 1284.5),
        _RunnerRankEntry(rank: 2, name: 'Dimas Arya', distanceKm: 1140.2),
        _RunnerRankEntry(rank: 3, name: 'Raka Pratama', distanceKm: 1028.9),
        _RunnerRankEntry(rank: 4, name: 'Bima Santoso', distanceKm: 892.4),
        _RunnerRankEntry(rank: 5, name: 'Nadia Putri', distanceKm: 814.0),
        _RunnerRankEntry(
          rank: 6,
          name: 'You',
          distanceKm: 742.6,
          isCurrentUser: true,
        ),
        _RunnerRankEntry(rank: 7, name: 'Alya Rahman', distanceKm: 689.1),
        _RunnerRankEntry(rank: 8, name: 'Farhan Ilham', distanceKm: 612.8),
      ],
    ),
  };

  final PlaritaRepository _repository = PlaritaRepository();
  final Map<_LeaderboardPeriod, _PeriodLeaderboardData> _livePeriodData = {};
  _LeaderboardPeriod _period = _LeaderboardPeriod.thisWeek;
  final GlobalKey _currentUserCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadRemoteLeaderboards();
  }

  Future<void> _loadRemoteLeaderboards() async {
    if (!_repository.isReady) return;
    const periodKeys = {
      _LeaderboardPeriod.thisWeek: 'this_week',
      _LeaderboardPeriod.thisMonth: 'this_month',
      _LeaderboardPeriod.allTime: 'all_time',
    };

    for (final entry in periodKeys.entries) {
      try {
        final rows = await _repository.fetchLeaderboard(period: entry.value);
        if (!mounted || rows.length < 3) continue;
        setState(() {
          _livePeriodData[entry.key] = _PeriodLeaderboardData(
            totalRunners: rows.first.totalRunners,
            runners: rows
                .map(
                  (r) => _RunnerRankEntry(
                    rank: r.rank,
                    name: r.isCurrentUser ? 'You' : r.displayName,
                    distanceKm: r.distanceKm,
                    isCurrentUser: r.isCurrentUser,
                  ),
                )
                .toList(),
          );
        });
      } catch (_) {
        // Keep fallback leaderboard data when offline.
      }
    }
  }

  void _scrollToCurrentUser() {
    HapticFeedback.selectionClick();
    final ctx = _currentUserCardKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.4,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _livePeriodData[_period] ?? _periodData[_period]!;
    final rank1 = data.runners[0];
    final rank2 = data.runners[1];
    final rank3 = data.runners[2];
    final otherRunners = data.runners.sublist(3);
    final currentUser = data.runners.firstWhere(
      (r) => r.isCurrentUser,
      orElse: () => data.runners.last,
    );

    return Scaffold(
      backgroundColor: PlaritaLightColors.surface,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                // Top App Bar (Figma 13569:18018)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              FluentIcons.chevron_left_24_regular,
                              size: 20,
                              color: _inkHeading,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Leaderboard',
                        style: TextStyle(
                          color: _inkHeading,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 22 / 16,
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable Content
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 124),
                    children: [
                      // Period Segmented Control (Figma 13579:20680)
                      Container(
                        height: 42,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: PlaritaLightColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: _LeaderboardPeriod.values.map((period) {
                            final selected = _period == period;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  if (_period == period) return;
                                  HapticFeedback.selectionClick();
                                  setState(() => _period = period);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: selected
                                        ? [
                                            BoxShadow(
                                              color: PlaritaDS.textPrimary
                                                  .withValues(alpha: 0.05),
                                              blurRadius: 2,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    period.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _inkHeading,
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      height: 18 / 12,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Top Runners Podium Section (Figma 13241:7425)
                      const Text(
                        'Top Runners',
                        style: TextStyle(
                          color: _inkHeading,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 22 / 16,
                        ),
                      ),
                      const SizedBox(height: 54),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: _PodiumCard(
                              entry: rank2,
                              avatarAsset: _avatarAsset,
                              isFirst: false,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _PodiumCard(
                              entry: rank1,
                              avatarAsset: _avatarAsset,
                              isFirst: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _PodiumCard(
                              entry: rank3,
                              avatarAsset: _avatarAsset,
                              isFirst: false,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // All Rankings Header (Figma 13241:7470)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'All Rankings',
                            style: TextStyle(
                              color: _inkHeading,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 22 / 16,
                            ),
                          ),
                          Text(
                            '${data.totalRunners} runners',
                            style: const TextStyle(
                              color: _inkSubtle,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              height: 18 / 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Rankings List (Ranks 4+)
                      ...List.generate(otherRunners.length, (index) {
                        final entry = otherRunners[index];
                        return Padding(
                          key: entry.isCurrentUser ? _currentUserCardKey : null,
                          padding: EdgeInsets.only(
                            bottom: index == otherRunners.length - 1 ? 0 : 10,
                          ),
                          child: _RankingRowCard(
                            entry: entry,
                            avatarAsset: _avatarAsset,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),

            // Sticky Bottom Current User Rank Bar (Figma 13271:12583)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    stops: const [0.0, 0.55, 1.0],
                    colors: [
                      Colors.white,
                      Colors.white.withValues(alpha: 0.95),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: Material(
                      color: PlaritaDS.accentSubtle,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _scrollToCurrentUser,
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: PlaritaDS.accentBorder,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: PlaritaDS.accentDeep
                                    .withValues(alpha: 0.06),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              ClipOval(
                                child: Image.asset(
                                  _avatarAsset,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Your rank',
                                    style: TextStyle(
                                      color: _inkSubtle,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      height: 14 / 11,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '#${currentUser.rank} · ${currentUser.distanceKm.toStringAsFixed(1)} km',
                                    style: const TextStyle(
                                      color: _primaryBlue,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.35,
                                      height: 21 / 14,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.entry,
    required this.avatarAsset,
    required this.isFirst,
  });

  final _RunnerRankEntry entry;
  final String avatarAsset;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final avatarSize = isFirst ? 60.0 : 52.0;
    final badgeBg = isFirst ? PlaritaDS.accentMuted : PlaritaDS.bgMuted;
    final badgeText = isFirst ? PlaritaDS.accentSolid : PlaritaDS.textSecondary;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Card Container
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            8,
            isFirst ? 47 : 39,
            8,
            isFirst ? 20 : 16,
          ),
          decoration: BoxDecoration(
            color: PlaritaLightColors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                entry.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _LeaderboardScreenState._inkSlateDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 18 / 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${entry.distanceKm.toStringAsFixed(1)} km',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _LeaderboardScreenState._primaryBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 18 / 12,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),

        // Crown + Avatar + Rank Badge
        Positioned(
          top: isFirst ? -52 : -28,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isFirst) ...[
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CustomPaint(painter: _CrownPainter()),
                ),
                const SizedBox(height: 4),
              ],
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  ClipOval(
                    child: Image.asset(
                      avatarAsset,
                      width: avatarSize,
                      height: avatarSize,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    bottom: -10,
                    child: Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        '${entry.rank}',
                        style: TextStyle(
                          color: badgeText,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankingRowCard extends StatelessWidget {
  const _RankingRowCard({
    required this.entry,
    required this.avatarAsset,
  });

  final _RunnerRankEntry entry;
  final String avatarAsset;

  @override
  Widget build(BuildContext context) {
    final highlighted = entry.isCurrentUser;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: highlighted ? PlaritaDS.accentSubtle : PlaritaDS.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? PlaritaDS.accentBorder : PlaritaDS.borderSubtle,
        ),
        boxShadow: [
          BoxShadow(
            color: highlighted
                ? PlaritaDS.accentSolid.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.02),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text(
              '${entry.rank}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: highlighted
                    ? _LeaderboardScreenState._primaryBlue
                    : _LeaderboardScreenState._inkRank,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 20 / 14,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 14),
          ClipOval(
            child: Image.asset(
              avatarAsset,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: highlighted
                        ? _LeaderboardScreenState._primaryDeep
                        : _LeaderboardScreenState._inkSlateDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 22 / 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.distanceKm.toStringAsFixed(1)} km',
                  style: TextStyle(
                    color: highlighted
                        ? _LeaderboardScreenState._primaryBlue
                        : _LeaderboardScreenState._inkMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 18 / 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp golden 3-point crown matching Figma's Rank 1 podium crown icon.
class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PlaritaLightColors.coinGold
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.14, h * 0.72)
      ..lineTo(w * 0.10, h * 0.28)
      ..lineTo(w * 0.34, h * 0.50)
      ..lineTo(w * 0.50, h * 0.18)
      ..lineTo(w * 0.66, h * 0.50)
      ..lineTo(w * 0.90, h * 0.28)
      ..lineTo(w * 0.86, h * 0.72)
      ..close();

    canvas.drawPath(path, paint);

    // Base bar of crown
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.78, w * 0.72, h * 0.11),
      const Radius.circular(2),
    );
    canvas.drawRRect(baseRect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/screens/rewards_screen.dart';
import 'package:plarita/services/plarita_repository.dart';

enum _ChallengeTab { discover, active, history }

class _ChallengeData {
  const _ChallengeData({
    required this.id,
    required this.category,
    required this.featuredBadge,
    required this.title,
    required this.subtitle,
    required this.points,
    required this.daysLeft,
    this.distanceAway,
    this.imageAsset,
    required this.gradientColors,
    this.isCompleted = false,
  });

  final String id;
  final String category; // On-Route, Virtual, Walking
  final String featuredBadge;
  final String title;
  final String subtitle;
  final String points;
  final String daysLeft;
  final String? distanceAway;
  final String? imageAsset;
  final List<Color> gradientColors;
  final bool isCompleted;
}

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key, required this.onJoinTap});

  final VoidCallback onJoinTap;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  static const Color _brandBlue = PlaritaDS.accentSolid;
  static const Color _inkPrimary = PlaritaDS.textPrimary;
  static const Color _inkSecondary = PlaritaDS.textSecondary;
  static const Color _chipBorder = PlaritaDS.borderDefault;
  static const Color _surfaceLight = PlaritaDS.bgSubtle;

  _ChallengeTab _activeTab = _ChallengeTab.discover;
  String _selectedFilter = 'All';

  final PlaritaRepository _repository = PlaritaRepository();
  final Set<String> _joinedIds = {'c-1'};
  late List<_ChallengeData> _challenges;

  static const List<_ChallengeData> _defaultChallenges = [
    _ChallengeData(
      id: 'c-1',
      category: 'On-Route',
      featuredBadge: 'On-Location',
      title: 'Kota Lama Heritage 5K',
      subtitle: 'Complete a 5 km morning run in Kota Lama.',
      points: '+ 5,000',
      daysLeft: '3 days left',
      distanceAway: '· 1.2 km away',
      imageAsset: 'assets/images/KotaLama.jpg',
      gradientColors: [PlaritaDS.accentDeep, PlaritaDS.accentNight],
    ),
    _ChallengeData(
      id: 'c-2',
      category: 'On-Route',
      featuredBadge: 'On-Location',
      title: 'Simpang Lima Loop 5K',
      subtitle: 'Complete a 5 km morning run in Simpang Lima.',
      points: '+ 5,000',
      daysLeft: '3 days left',
      distanceAway: '· 1.2 km away',
      gradientColors: [PlaritaDS.accentSolid, PlaritaDS.accentDeep],
    ),
    _ChallengeData(
      id: 'c-3',
      category: 'Virtual',
      featuredBadge: 'Virtual',
      title: 'Semarang Virtual 10K',
      subtitle: 'Run 10 km anywhere, anytime this month.',
      points: '+ 5,000',
      daysLeft: '3 days left',
      gradientColors: [PlaritaDS.accentText, PlaritaDS.accentDeep],
    ),
    _ChallengeData(
      id: 'c-4',
      category: 'Walking',
      featuredBadge: 'Walking',
      title: 'Tugu Muda Evening Walk 3K',
      subtitle: 'Take a relaxing 3 km evening walk around Tugu Muda.',
      points: '+ 2,500',
      daysLeft: '5 days left',
      distanceAway: '· 0.8 km away',
      gradientColors: [PlaritaDS.successSolid, PlaritaDS.accentDeep],
      isCompleted: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _challenges = List.of(_defaultChallenges);
    _loadRemoteChallenges();
  }

  Future<void> _loadRemoteChallenges() async {
    if (!_repository.isReady) return;
    try {
      final remote = await _repository.fetchChallenges();
      if (!mounted || remote.isEmpty) return;

      String formatPoints(int coins) {
        final s = coins.toString();
        final buf = StringBuffer();
        for (var i = 0; i < s.length; i++) {
          final posFromEnd = s.length - i;
          if (i > 0 && posFromEnd % 3 == 0) buf.write(',');
          buf.write(s[i]);
        }
        return '+ $buf';
      }

      final mapped = remote.map((c) {
        final remainingDays = c.endsAt.difference(DateTime.now()).inDays;
        final daysLabel = remainingDays <= 0
            ? 'Ends today'
            : '$remainingDays ${remainingDays == 1 ? 'day' : 'days'} left';
        final gradient = switch (c.category) {
          'Walking' => [PlaritaDS.successSolid, PlaritaDS.accentDeep],
          'Virtual' => [PlaritaDS.accentText, PlaritaDS.accentDeep],
          _ => [PlaritaDS.accentDeep, PlaritaDS.accentNight],
        };
        return _ChallengeData(
          id: c.id,
          category: c.category,
          featuredBadge: c.featuredBadge,
          title: c.title,
          subtitle: c.subtitle,
          points: formatPoints(c.rewardCoins),
          daysLeft: daysLabel,
          distanceAway: c.locationLabel != null ? '· ${c.locationLabel}' : null,
          imageAsset: c.slug == 'kota-lama-heritage-5k'
              ? 'assets/images/KotaLama.jpg'
              : null,
          gradientColors: gradient,
          isCompleted: c.isCompleted,
        );
      }).toList();

      setState(() {
        _challenges = mapped;
        _joinedIds
          ..clear()
          ..addAll(remote.where((c) => c.isJoined).map((c) => c.id));
      });
    } catch (_) {
      // Keep default challenges when offline or backend unreachable.
    }
  }

  List<_ChallengeData> get _filteredChallenges {
    Iterable<_ChallengeData> base = _challenges;
    if (_activeTab == _ChallengeTab.active) {
      base = base.where((c) => _joinedIds.contains(c.id) && !c.isCompleted);
    } else if (_activeTab == _ChallengeTab.history) {
      base = base.where((c) => c.isCompleted);
    }

    if (_selectedFilter != 'All') {
      base = base.where((c) => c.category == _selectedFilter);
    }
    return base.toList();
  }

  void _showChallengeDetail(_ChallengeData item) {
    final alreadyJoined = _joinedIds.contains(item.id);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: PlaritaLightColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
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
                      color: PlaritaLightColors.handle,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _surfaceLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.category,
                        style: const TextStyle(
                          color: _inkPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close challenge details',
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        FluentIcons.dismiss_24_regular,
                        size: 22,
                        color: _inkSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: const TextStyle(
                    color: _inkPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    color: _inkSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          FluentIcons.coin_multiple_20_filled,
                          size: 16,
                          color: PlaritaLightColors.coinGold,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${item.points} PlaCoins',
                          style: const TextStyle(
                            color: _inkPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      item.daysLeft,
                      style: const TextStyle(
                        color: _inkSecondary,
                        fontSize: 13,
                      ),
                    ),
                    if (item.distanceAway != null)
                      Text(
                        item.distanceAway!.replaceFirst('· ', ''),
                        style: const TextStyle(
                          color: _inkSecondary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _onChallengePressed(item);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _brandBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      alreadyJoined ? 'Start Run' : 'Join & Start Run',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onChallengePressed(_ChallengeData item) {
    final alreadyJoined = _joinedIds.contains(item.id);
    if (!alreadyJoined) {
      setState(() => _joinedIds.add(item.id));
      if (_repository.isReady) {
        _repository.joinChallenge(item.id).catchError((_) {});
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _brandBlue,
          content: Text(
            'Joined "${item.title}". Ready to start running.',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
    widget.onJoinTap();
  }

  @override
  Widget build(BuildContext context) {
    final listItems = _filteredChallenges;

    return Scaffold(
      backgroundColor: PlaritaDS.bgPage,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            // Top App Bar (Challenges + 10,000 Points Badge)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Challenges',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _inkPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: '10,000 PlaCoins, view rewards',
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: Colors.black.withValues(alpha: 0.08),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RewardsScreen(),
                            ),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                FluentIcons.coin_multiple_20_filled,
                                size: 18,
                                color: PlaritaLightColors.coinGold,
                              ),
                              SizedBox(width: 8),
                              Text(
                                '10,000',
                                style: TextStyle(
                                  color: _inkPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(
                                FluentIcons.chevron_right_16_regular,
                                size: 16,
                                color: _inkPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: Colors.black.withValues(alpha: 0.04),
            ),
            const SizedBox(height: 16),

            // 3 Tabs: Discover / Active / History
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _ChallengeTopTab(
                    label: 'Discover',
                    selected: _activeTab == _ChallengeTab.discover,
                    onTap: () =>
                        setState(() => _activeTab = _ChallengeTab.discover),
                  ),
                  const SizedBox(width: 8),
                  _ChallengeTopTab(
                    label: 'Active',
                    selected: _activeTab == _ChallengeTab.active,
                    onTap: () =>
                        setState(() => _activeTab = _ChallengeTab.active),
                  ),
                  const SizedBox(width: 8),
                  _ChallengeTopTab(
                    label: 'History',
                    selected: _activeTab == _ChallengeTab.history,
                    onTap: () =>
                        setState(() => _activeTab = _ChallengeTab.history),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Featured Challenges (shown on Discover)
            if (_activeTab == _ChallengeTab.discover) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Featured Challenges',
                  style: TextStyle(
                    color: _inkPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(2, (idx) {
                    final item = _challenges[idx];
                    return Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: idx == 1 ? 0 : 12,
                      ),
                      child: SizedBox(
                        width: MediaQuery.sizeOf(context).width - 52,
                        child: _FeaturedChallengeCard(
                          item: item,
                          onTap: () => _showChallengeDetail(item),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // All Challenges Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                switch (_activeTab) {
                  _ChallengeTab.discover => 'All Challenges',
                  _ChallengeTab.active => 'Active Challenges',
                  _ChallengeTab.history => 'Completed Challenges',
                },
                style: const TextStyle(
                  color: _inkPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Filter Chips: All, On-Route, Virtual, Walking
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'On-Route', 'Virtual', 'Walking'].map((f) {
                  final selected = _selectedFilter == f;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: '$f challenges',
                      child: Material(
                        color: selected ? _brandBlue : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(23),
                          side: selected
                              ? BorderSide.none
                              : const BorderSide(color: _chipBorder),
                        ),
                        elevation: selected ? 1 : 0,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(23),
                          onTap: () => setState(() => _selectedFilter = f),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                            child: Text(
                              f,
                              style: TextStyle(
                                color: selected ? Colors.white : _inkPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Challenge List Cards
            if (listItems.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _surfaceLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _selectedFilter == 'All'
                            ? 'No challenges here yet.'
                            : 'No $_selectedFilter challenges found.',
                        style: const TextStyle(
                          color: _inkSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_selectedFilter != 'All')
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _selectedFilter = 'All'),
                          child: const Text('Clear filter'),
                        )
                      else if (_activeTab != _ChallengeTab.discover)
                        FilledButton(
                          onPressed: () => setState(
                            () => _activeTab = _ChallengeTab.discover,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _brandBlue,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Explore challenges'),
                        ),
                    ],
                  ),
                ),
              )
            else
              ...listItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _ChallengeListCard(
                    item: item,
                    onTap: () => _showChallengeDetail(item),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChallengeTopTab extends StatelessWidget {
  const _ChallengeTopTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? _ChallengesScreenState._brandBlue
                          : _ChallengesScreenState._inkSecondary,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 2,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(2),
                      ),
                      gradient: selected
                          ? PlaritaDS.tabIndicatorGradient
                          : null,
                    ),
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

class _FeaturedChallengeCard extends StatelessWidget {
  const _FeaturedChallengeCard({required this.item, required this.onTap});

  final _ChallengeData item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${item.title}, ${item.points} PlaCoins, ${item.daysLeft}',
      child: Material(
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        color: item.gradientColors.first,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 170,
            ),
            child: Stack(
              children: [
                if (item.imageAsset == null)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: item.gradientColors,
                        ),
                      ),
                    ),
                  )
                else ...[
                  Positioned.fill(
                    child: Image.asset(item.imageAsset!, fit: BoxFit.cover),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          stops: const [0.21, 0.79],
                          colors: [
                            Colors.black.withValues(alpha: 0.12),
                            Colors.black.withValues(alpha: 0.88),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.featuredBadge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.86),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    FluentIcons.coin_multiple_20_filled,
                                    size: 14,
                                    color: PlaritaLightColors.coinGoldBright,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.points,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                item.daysLeft,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              if (item.distanceAway != null)
                                Text(
                                  item.distanceAway!.replaceFirst('· ', ''),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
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
          ),
        ),
      ),
    );
  }
}

class _ChallengeListCard extends StatelessWidget {
  const _ChallengeListCard({required this.item, required this.onTap});

  final _ChallengeData item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${item.title}, ${item.category}, ${item.points} PlaCoins',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 7,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail 117x118 (concentric: inner 16 + padding 8 = outer 24)
                  Container(
                    width: 117,
                    height: 118,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: item.imageAsset == null
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: item.gradientColors,
                            )
                          : null,
                    ),
                    child: item.imageAsset != null
                        ? Image.asset(item.imageAsset!, fit: BoxFit.cover)
                        : Center(
                            child: Icon(
                              item.category == 'Virtual'
                                  ? FluentIcons.trophy_24_filled
                                  : FluentIcons.run_24_filled,
                              size: 38,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),

                  // Right Details
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 118),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _ChallengesScreenState._surfaceLight,
                                  borderRadius: BorderRadius.circular(33),
                                ),
                                child: Text(
                                  item.category,
                                  style: const TextStyle(
                                    color: _ChallengesScreenState._inkPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _ChallengesScreenState._inkPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _ChallengesScreenState._inkSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    FluentIcons.coin_multiple_20_filled,
                                    size: 14,
                                    color: PlaritaLightColors.coinGold,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.points,
                                    style: const TextStyle(
                                      color: _ChallengesScreenState._inkPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                item.daysLeft,
                                style: const TextStyle(
                                  color: _ChallengesScreenState._inkPrimary,
                                  fontSize: 12,
                                ),
                              ),
                              if (item.distanceAway != null)
                                Text(
                                  item.distanceAway!,
                                  style: const TextStyle(
                                    color: _ChallengesScreenState._inkPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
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

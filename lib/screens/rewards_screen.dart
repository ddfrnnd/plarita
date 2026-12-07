import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/services/plarita_repository.dart';
import 'package:plarita/state/run_store.dart';

class _RewardItem {
  const _RewardItem({
    required this.id,
    required this.category,
    required this.title,
    required this.costCoins,
    required this.imageAsset,
    required this.merchant,
  });

  final String id;
  final String category;
  final String title;
  final int costCoins;
  final String imageAsset;
  final String merchant;
}

class _CoinHistoryItem {
  const _CoinHistoryItem({
    required this.title,
    required this.dateLabel,
    required this.delta,
  });

  final String title;
  final String dateLabel;
  final int delta;
}

/// Rewards overview screen matching Figma node 13815:8047
/// ("Profile / Rewards — Overview").
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({
    super.key,
    this.initialCoins = 10000,
    this.store,
  });

  final int initialCoins;
  final RunStore? store;

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  static const Color _brandBlue = PlaritaLightColors.brand;
  static const Color _inkPrimary = PlaritaLightColors.inkPrimary;
  static const Color _inkSecondary = PlaritaLightColors.inkSecondary;
  static const Color _borderNeutral = PlaritaLightColors.border;
  static const Color _badgeBg = PlaritaLightColors.surfaceMuted;
  static const Color _successGreen = PlaritaLightColors.success;
  static const Color _coinGold = PlaritaLightColors.coinGold;

  static const List<String> _filters = [
    'All',
    'Food & Beverage',
    'Fashion',
  ];

  final PlaritaRepository _repository = PlaritaRepository();
  late List<_RewardItem> _rewards;

  static const List<_RewardItem> _defaultRewards = [
    _RewardItem(
      id: 'rw-1',
      category: 'Food & Beverage',
      title: 'Mie Gacoan - Free Udang Keju',
      costCoins: 4000,
      imageAsset: 'assets/images/reward_mie_gacoan.png',
      merchant: 'Mie Gacoan',
    ),
    _RewardItem(
      id: 'rw-2',
      category: 'Food & Beverage',
      title: 'Kopi Kenangan - 35% Off',
      costCoins: 4000,
      imageAsset: 'assets/images/reward_kopi_kenangan.png',
      merchant: 'Kopi Kenangan',
    ),
    _RewardItem(
      id: 'rw-3',
      category: 'Food & Beverage',
      title: 'Mie Gacoan - Free Udang Keju',
      costCoins: 4000,
      imageAsset: 'assets/images/reward_mie_gacoan.png',
      merchant: 'Mie Gacoan',
    ),
    _RewardItem(
      id: 'rw-4',
      category: 'Food & Beverage',
      title: 'Kopi Kenangan - 35% Off',
      costCoins: 4000,
      imageAsset: 'assets/images/reward_kopi_kenangan.png',
      merchant: 'Kopi Kenangan',
    ),
    _RewardItem(
      id: 'rw-5',
      category: 'Food & Beverage',
      title: 'Mie Gacoan - Free Udang Keju',
      costCoins: 4000,
      imageAsset: 'assets/images/reward_mie_gacoan.png',
      merchant: 'Mie Gacoan',
    ),
    _RewardItem(
      id: 'rw-6',
      category: 'Food & Beverage',
      title: 'Kopi Kenangan - 35% Off',
      costCoins: 4000,
      imageAsset: 'assets/images/reward_kopi_kenangan.png',
      merchant: 'Kopi Kenangan',
    ),
  ];

  late int _coins;
  String _selectedFilter = 'All';
  final List<_RewardItem> _redeemedVouchers = [];
  final List<_CoinHistoryItem> _history = [
    const _CoinHistoryItem(
      title: 'Kota Lama Heritage 5K',
      dateLabel: 'Today • 07:15 AM',
      delta: 5000,
    ),
    const _CoinHistoryItem(
      title: 'Weekly Streak Bonus',
      dateLabel: 'Yesterday • 06:42 AM',
      delta: 2500,
    ),
    const _CoinHistoryItem(
      title: 'Simpang Lima Loop 5K',
      dateLabel: 'Sep 18 • 05:30 PM',
      delta: 2500,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _coins = widget.store?.placoins ?? widget.initialCoins;
    _rewards = List.of(_defaultRewards);
    _loadRemoteRewards();
  }

  Future<void> _loadRemoteRewards() async {
    if (!_repository.isReady) return;
    try {
      final profile = await _repository.fetchProfile();
      final remoteRewards = await _repository.fetchRewards();
      final remoteHistory = await _repository.fetchCoinHistory();
      if (!mounted) return;

      setState(() {
        if (profile != null) {
          _coins = profile.placoins;
          widget.store?.updatePlacoinsLocal(profile.placoins);
        }
        if (remoteRewards.isNotEmpty) {
          _rewards = remoteRewards
              .map(
                (r) => _RewardItem(
                  id: r.id,
                  category: r.category,
                  title: r.title,
                  costCoins: r.costCoins,
                  imageAsset: r.merchant.toLowerCase().contains('kopi')
                      ? 'assets/images/reward_kopi_kenangan.png'
                      : 'assets/images/reward_mie_gacoan.png',
                  merchant: r.merchant,
                ),
              )
              .toList();
        }
        if (remoteHistory.isNotEmpty) {
          _history
            ..clear()
            ..addAll(
              remoteHistory.map(
                (tx) => _CoinHistoryItem(
                  title: tx.title,
                  dateLabel:
                      '${tx.createdAt.day}/${tx.createdAt.month}/${tx.createdAt.year}',
                  delta: tx.delta,
                ),
              ),
            );
        }
      });
    } catch (_) {
      // Keep local sample rewards/history when offline.
    }
  }

  List<_RewardItem> get _filteredRewards {
    if (_selectedFilter == 'All') return _rewards;
    return _rewards.where((r) => r.category == _selectedFilter).toList();
  }

  String _formatCoins(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      if (i > 0 && posFromEnd % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _showRedeemSheet(_RewardItem item) {
    final canAfford = _coins >= item.costCoins;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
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
                      color: PlaritaDS.sheetHandle,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    item.imageAsset,
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _badgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.category,
                    style: const TextStyle(
                      color: _inkSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(
                    color: _inkPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      FluentIcons.coin_multiple_20_filled,
                      size: 18,
                      color: _coinGold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatCoins(item.costCoins),
                      style: const TextStyle(
                        color: _successGreen,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'PlaCoins',
                      style: TextStyle(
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
                    onPressed: canAfford
                        ? () async {
                            HapticFeedback.mediumImpact();
                            String message =
                                'Voucher "${item.title}" redeemed!';
                            if (_repository.isReady) {
                              try {
                                final result =
                                    await _repository.redeemReward(item.id);
                                if (!mounted) return;
                                setState(() {
                                  _coins = result.remainingCoins;
                                  _redeemedVouchers.insert(0, item);
                                  _history.insert(
                                    0,
                                    _CoinHistoryItem(
                                      title: 'Redeemed: ${item.title}',
                                      dateLabel: 'Just now',
                                      delta: -item.costCoins,
                                    ),
                                  );
                                });
                                widget.store?.updatePlacoinsLocal(
                                  result.remainingCoins,
                                );
                                message =
                                    'Redeemed! Code: ${result.voucherCode}';
                              } catch (e) {
                                if (!mounted) return;
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: PlaritaDS.dangerSolid,
                                    content: Text(
                                      'Could not redeem reward: $e',
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                );
                                return;
                              }
                            } else {
                              setState(() {
                                _coins -= item.costCoins;
                                _redeemedVouchers.insert(0, item);
                                _history.insert(
                                  0,
                                  _CoinHistoryItem(
                                    title: 'Redeemed: ${item.title}',
                                    dateLabel: 'Just now',
                                    delta: -item.costCoins,
                                  ),
                                );
                              });
                              widget.store?.updatePlacoinsLocal(_coins);
                            }

                            if (!mounted) return;
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: _brandBlue,
                                content: Text(
                                  message,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            );
                          }
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: _brandBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      canAfford ? 'Redeem Reward' : 'Not Enough PlaCoins',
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

  void _showHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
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
                      color: PlaritaDS.sheetHandle,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'PlaCoins History',
                  style: TextStyle(
                    color: _inkPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ..._history.take(5).map((entry) {
                  final positive = entry.delta >= 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _badgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _inkPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.dateLabel,
                                  style: const TextStyle(
                                    color: _inkSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${positive ? '+' : '-'}${_formatCoins(entry.delta.abs())}',
                            style: TextStyle(
                              color: positive
                                  ? _successGreen
                                  : PlaritaLightColors.danger,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showHowToEarnSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        const tips = [
          ('Complete Daily Runs', 'Earn +100 PlaCoins for every 1 km you run.'),
          ('Join Challenges', 'Finish On-Route & Virtual challenges for up to +5,000 PlaCoins.'),
          ('Keep Your Streak', 'Run consistently each week to unlock bonus streaks.'),
        ];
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
                      color: PlaritaDS.sheetHandle,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'How to Earn PlaCoins',
                  style: TextStyle(
                    color: _inkPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...tips.map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _badgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tip.$1,
                            style: const TextStyle(
                              color: _inkPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tip.$2,
                            style: const TextStyle(
                              color: _inkSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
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

  void _showMyVouchersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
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
                      color: PlaritaDS.sheetHandle,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'My Vouchers (${_redeemedVouchers.length})',
                  style: const TextStyle(
                    color: _inkPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (_redeemedVouchers.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _badgeBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'No vouchers redeemed yet. Tap any reward card to redeem with your PlaCoins.',
                      style: TextStyle(color: _inkSecondary, fontSize: 13),
                    ),
                  )
                else
                  ..._redeemedVouchers.take(4).map(
                        (v) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _badgeBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    v.imageAsset,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v.title,
                                        style: const TextStyle(
                                          color: _inkPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Ready to use',
                                        style: TextStyle(
                                          color: _successGreen,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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

  @override
  Widget build(BuildContext context) {
    final items = _filteredRewards;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar (Figma 13815:8050)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        FluentIcons.chevron_left_24_regular,
                        size: 22,
                        color: _inkPrimary,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Rewards',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _inkPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 22 / 16,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'My vouchers',
                      onPressed: _showMyVouchersSheet,
                      icon: const Icon(
                        FluentIcons.ticket_diagonal_24_regular,
                        size: 22,
                        color: _inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Scrollable Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  // Your PlaCoins Hero Card (Figma 13815:8051)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/rewards_banner_bg.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your PlaCoins',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  height: 22 / 14,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(
                                    FluentIcons.coin_multiple_24_regular,
                                    size: 26,
                                    color: _coinGold,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        _formatCoins(_coins),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 32,
                                          fontWeight: FontWeight.w600,
                                          height: 40 / 32,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _HeroGlassAction(
                                      label: 'PlaCoins History',
                                      onTap: _showHistorySheet,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _HeroGlassAction(
                                      label: 'How to Earn',
                                      onTap: _showHowToEarnSheet,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Available Rewards Header (Figma 13815:8062)
                  const Text(
                    'Available Rewards',
                    style: TextStyle(
                      color: _inkPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 22 / 16,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Filter Chips (Figma 13815:8214)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_filters.length, (index) {
                        final filter = _filters[index];
                        final selected = _selectedFilter == filter;
                        return Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: index == _filters.length - 1 ? 0 : 8,
                          ),
                          child: Semantics(
                            button: true,
                            selected: selected,
                            label: '$filter rewards',
                            child: Material(
                              color: selected ? _brandBlue : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(23),
                                side: selected
                                    ? BorderSide.none
                                    : const BorderSide(color: _borderNeutral),
                              ),
                              elevation: selected ? 1 : 0,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(23),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedFilter = filter);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    filter,
                                    style: TextStyle(
                                      color:
                                          selected ? Colors.white : _inkPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      height: 18 / 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2-Column Rewards Grid (intrinsic row height for 200% text scaling)
                  if (items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _badgeBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'No rewards available in $_selectedFilter yet.',
                            style: const TextStyle(
                              color: _inkSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () =>
                                setState(() => _selectedFilter = 'All'),
                            child: const Text('Show all rewards'),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (var i = 0; i < items.length; i += 2)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i + 2 < items.length ? 8 : 0,
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: _RewardCard(
                                      item: items[i],
                                      formattedCost:
                                          _formatCoins(items[i].costCoins),
                                      onTap: () => _showRedeemSheet(items[i]),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: i + 1 < items.length
                                        ? _RewardCard(
                                            item: items[i + 1],
                                            formattedCost: _formatCoins(
                                              items[i + 1].costCoins,
                                            ),
                                            onTap: () =>
                                                _showRedeemSheet(items[i + 1]),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroGlassAction extends StatelessWidget {
  const _HeroGlassAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 22 / 14,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  FluentIcons.chevron_right_20_regular,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.item,
    required this.formattedCost,
    required this.onTap,
  });

  final _RewardItem item;
  final String formattedCost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${item.title}, $formattedCost PlaCoins',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Image.asset(
                      item.imageAsset,
                      height: 106,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: PlaritaLightColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: PlaritaLightColors.inkSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    height: 16 / 12,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: PlaritaLightColors.inkPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  height: 20 / 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Icon(
                                FluentIcons.coin_multiple_20_regular,
                                size: 18,
                                color: PlaritaLightColors.coinGold,
                              ),
                              Text(
                                formattedCost,
                                style: const TextStyle(
                                  color: PlaritaLightColors.success,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  height: 18 / 12,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const Text(
                                'PlaCoins',
                                style: TextStyle(
                                  color: PlaritaLightColors.inkPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  height: 16 / 12,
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

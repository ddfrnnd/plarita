import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/screens/auth_screen.dart';
import 'package:plarita/screens/rewards_screen.dart';
import 'package:plarita/services/auth_service.dart';
import 'package:plarita/state/run_store.dart';
import 'package:plarita/utils/run_formatters.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    this.authService,
  });

  final RunStore store;
  final PlaritaAuthService? authService;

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

  @override
  Widget build(BuildContext context) {
    final runs = store.runs;
    final longestRun = runs.fold<double>(
      0.0,
      (max, r) => r.distanceKm > max ? r.distanceKm : max,
    );

    String fastestPace = "--'--\"";
    double bestSecPerKm = double.infinity;
    for (final r in runs) {
      if (r.distanceKm >= 0.1) {
        final secPerKm = r.durationSec / r.distanceKm;
        if (secPerKm < bestSecPerKm) {
          bestSecPerKm = secPerKm;
          fastestPace = formatPace(r.distanceKm, r.durationSec);
        }
      }
    }

    return Scaffold(
      backgroundColor: PlaritaLightColors.surfacePage,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            const Text(
              'Profile',
              style: TextStyle(
                color: PlaritaLightColors.inkPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),

            // Runner Identity Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: PlaritaLightColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: PlaritaLightColors.borderSubtle),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: PlaritaDS.heroHeaderGradient,
                    ),
                    child: const Icon(
                      FluentIcons.person_24_filled,
                      size: 28,
                      color: PlaritaDS.textOnAccent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.runnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PlaritaLightColors.inkPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Plarita Runner • ${runs.length} ${runs.length == 1 ? 'Run' : 'Runs'} Completed',
                          style: const TextStyle(
                            color: PlaritaLightColors.inkSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Account & Cloud Sync Card
            _AccountSyncCard(
              store: store,
              authService: authService ?? PlaritaAuthService(),
            ),
            const SizedBox(height: 16),

            // Rewards & PlaCoins Quick Entry
            Semantics(
              button: true,
              label:
                  'Rewards and PlaCoins, ${_formatCoins(store.placoins)} PlaCoins, redeem vouchers',
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: const BoxDecoration(
                    gradient: PlaritaDS.heroHeaderGradient,
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => RewardsScreen(
                            initialCoins: store.placoins,
                            store: store,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            FluentIcons.coin_multiple_24_filled,
                            color: PlaritaDS.coinBright,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Rewards & PlaCoins',
                                  style: TextStyle(
                                    color: PlaritaDS.textOnDark,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_formatCoins(store.placoins)} PlaCoins • Redeem vouchers',
                                  style: const TextStyle(
                                    color: PlaritaDS.textOnDarkMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            FluentIcons.chevron_right_24_regular,
                            color: PlaritaDS.textOnDark,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Weekly Goal Config
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: PlaritaLightColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: PlaritaLightColors.borderSubtle),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              FluentIcons.target_arrow_24_regular,
                              size: 20,
                              color: PlaritaLightColors.accent,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Weekly Distance Goal',
                                style: TextStyle(
                                  color: PlaritaLightColors.inkPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${store.weeklyGoalKm} km',
                        style: const TextStyle(
                          color: PlaritaLightColors.brand,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Adjust your weekly distance target to stay consistent.',
                    style: TextStyle(
                      color: PlaritaLightColors.inkSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              store.setWeeklyGoalKm(store.weeklyGoalKm - 5),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: PlaritaLightColors.inkPrimary,
                            backgroundColor: PlaritaLightColors.surfaceMuted,
                            side: const BorderSide(
                              color: PlaritaLightColors.border,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            FluentIcons.subtract_20_regular,
                            size: 18,
                          ),
                          label: const Text(
                            '5 km',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              store.setWeeklyGoalKm(store.weeklyGoalKm + 5),
                          style: FilledButton.styleFrom(
                            backgroundColor: PlaritaLightColors.brand,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            FluentIcons.add_20_regular,
                            size: 18,
                          ),
                          label: const Text(
                            '5 km',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Personal Records',
              style: TextStyle(
                color: PlaritaLightColors.inkPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _RecordCard(
                  icon: FluentIcons.trophy_24_regular,
                  iconColor: PlaritaDS.metricDistance,
                  value: '${longestRun.toStringAsFixed(2)} km',
                  label: 'Longest Run',
                ),
                const SizedBox(width: 10),
                _RecordCard(
                  icon: FluentIcons.flash_24_regular,
                  iconColor: PlaritaDS.metricPace,
                  value: fastestPace,
                  label: 'Best Pace',
                ),
                const SizedBox(width: 10),
                _RecordCard(
                  icon: FluentIcons.fire_24_regular,
                  iconColor: PlaritaDS.metricCalories,
                  value: '${store.totalCalories}',
                  label: 'Total kcal',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSyncCard extends StatelessWidget {
  const _AccountSyncCard({
    required this.store,
    required this.authService,
  });

  final RunStore store;
  final PlaritaAuthService authService;

  @override
  Widget build(BuildContext context) {
    final signedIn = store.isSignedIn;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PlaritaDS.bgSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PlaritaDS.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                signedIn
                    ? FluentIcons.cloud_checkmark_24_regular
                    : FluentIcons.cloud_off_24_regular,
                size: 20,
                color: signedIn ? PlaritaDS.successText : PlaritaDS.accentText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  signedIn ? 'Cloud Sync Active' : 'Sync with Supabase',
                  style: const TextStyle(
                    color: PlaritaDS.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (store.isSyncing)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            signedIn
                ? 'Signed in as ${store.userEmail ?? store.runnerName}'
                : 'Sign in with Google or Email to back up runs, routes, and PlaCoins.',
            style: const TextStyle(
              color: PlaritaDS.textSecondary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          if (signedIn)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: store.isSyncing ? null : store.syncWithCloud,
                    icon: const Icon(
                      FluentIcons.arrow_sync_20_regular,
                      size: 16,
                    ),
                    label: const Text('Sync Now'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await authService.signOut();
                      await store.handleAuthChanged();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PlaritaDS.dangerText,
                      side: const BorderSide(color: PlaritaDS.borderDefault),
                    ),
                    icon: const Icon(
                      FluentIcons.sign_out_20_regular,
                      size: 16,
                    ),
                    label: const Text('Sign Out'),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AuthScreen(
                        authService: authService,
                        showCloseButton: true,
                      ),
                    ),
                  );
                },
                icon: const Icon(FluentIcons.person_add_20_regular, size: 18),
                label: const Text('Sign In / Create Account'),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: PlaritaLightColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: PlaritaLightColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PlaritaLightColors.inkPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

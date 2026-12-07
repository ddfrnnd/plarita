import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';

enum RunMapStyle { standard, satellite }

enum RunActivityOption {
  cycling(label: 'Cycling', isIndoor: false),
  walking(label: 'Walking', isIndoor: false),
  running(label: 'Running', isIndoor: false),
  treadmill(label: 'Treadmill', isIndoor: true);

  const RunActivityOption({required this.label, required this.isIndoor});

  final String label;
  final bool isIndoor;

  IconData get icon => switch (this) {
        RunActivityOption.cycling => Icons.directions_bike_rounded,
        RunActivityOption.walking => Icons.directions_walk_rounded,
        RunActivityOption.running => Icons.directions_run_rounded,
        RunActivityOption.treadmill => Icons.fitness_center_rounded,
      };
}

class ActiveChallengeItem {
  const ActiveChallengeItem({
    required this.id,
    required this.title,
    required this.currentKm,
    required this.targetKm,
    required this.imageAsset,
  });

  final String id;
  final String title;
  final double currentKm;
  final double targetKm;
  final String imageAsset;

  double get progress => targetKm <= 0 ? 0 : (currentKm / targetKm).clamp(0.0, 1.0);
  int get percent => (progress * 100).round();
}

const List<ActiveChallengeItem> kDefaultActiveChallenges = [
  ActiveChallengeItem(
    id: 'sunset-5k-1',
    title: '5K Sunset Run',
    currentKm: 3.2,
    targetKm: 5.0,
    imageAsset: 'assets/images/challenge_10k_badge.png',
  ),
  ActiveChallengeItem(
    id: 'sunset-5k-2',
    title: '5K Sunset Run',
    currentKm: 3.2,
    targetKm: 5.0,
    imageAsset: 'assets/images/challenge_10k_badge.png',
  ),
  ActiveChallengeItem(
    id: 'sunset-5k-3',
    title: '5K Sunset Run',
    currentKm: 3.2,
    targetKm: 5.0,
    imageAsset: 'assets/images/challenge_10k_badge.png',
  ),
];

/// Modal bottom sheet matching Figma node 13845:13867 (Active Challenge Sheet).
Future<void> showActiveChallengesSheet(
  BuildContext context, {
  List<ActiveChallengeItem> challenges = kDefaultActiveChallenges,
  ValueChanged<ActiveChallengeItem>? onSelect,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return _ActiveChallengesSheetContent(
        challenges: challenges,
        onSelect: (item) {
          Navigator.of(ctx).pop();
          onSelect?.call(item);
        },
      );
    },
  );
}

class _ActiveChallengesSheetContent extends StatelessWidget {
  const _ActiveChallengesSheetContent({
    required this.challenges,
    required this.onSelect,
  });

  final List<ActiveChallengeItem> challenges;
  final ValueChanged<ActiveChallengeItem> onSelect;

  static const Color _textPrimary = PlaritaDS.textPrimary;
  static const Color _textSecondary = PlaritaDS.textSecondary;
  static const Color _accentBlue = PlaritaDS.accentText;
  static const Color _progressFill = PlaritaDS.accentSolid;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: PlaritaDS.bgSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: PlaritaDS.borderDefault),
          left: BorderSide(color: PlaritaDS.borderDefault),
          right: BorderSide(color: PlaritaDS.borderDefault),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 107,
                height: 4,
                decoration: BoxDecoration(
                  color: PlaritaDS.sheetHandle,
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active Challenges',
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            height: 22 / 16,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Track your progress and keep working toward your goals.',
                          style: TextStyle(
                            color: _textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            height: 18 / 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    tooltip: 'Close active challenges',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      FluentIcons.dismiss_24_regular,
                      size: 22,
                      color: _textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Challenge cards
              ...List.generate(challenges.length, (index) {
                final item = challenges[index];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == challenges.length - 1 ? 0 : 16,
                  ),
                  child: Material(
                    color: PlaritaLightColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelect(item);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                item.imageAsset,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      height: 22 / 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            height: 22 / 14,
                                          ),
                                          children: [
                                            TextSpan(
                                              text:
                                                  '${item.currentKm.toStringAsFixed(1)} km',
                                              style: const TextStyle(
                                                color: _accentBlue,
                                              ),
                                            ),
                                            TextSpan(
                                              text:
                                                  ' / ${item.targetKm.toStringAsFixed(item.targetKm == item.targetKm.roundToDouble() ? 0 : 1)} km',
                                              style: const TextStyle(
                                                color: _textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${item.percent}%',
                                        style: const TextStyle(
                                          color: _textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          height: 18 / 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(9999),
                                    child: Container(
                                      height: 8,
                                      width: double.infinity,
                                      color: PlaritaDS.bgMuted,
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: item.progress,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: _progressFill,
                                            borderRadius:
                                                BorderRadius.circular(9999),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(
                              FluentIcons.chevron_right_20_regular,
                              size: 18,
                              color: _textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal bottom sheet matching Figma node 13853:17140 (Map Style Sheet).
Future<void> showMapStyleSheet(
  BuildContext context, {
  required RunMapStyle selected,
  required ValueChanged<RunMapStyle> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _MapStyleSheetContent(
        selected: selected,
        onSelected: (style) {
          HapticFeedback.selectionClick();
          onSelected(style);
          Navigator.of(ctx).pop();
        },
      );
    },
  );
}

class _MapStyleSheetContent extends StatelessWidget {
  const _MapStyleSheetContent({
    required this.selected,
    required this.onSelected,
  });

  final RunMapStyle selected;
  final ValueChanged<RunMapStyle> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 107,
                height: 4,
                decoration: BoxDecoration(
                  color: PlaritaDS.sheetHandle,
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Map Style',
                          style: TextStyle(
                            color: PlaritaDS.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            height: 22 / 16,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Choose how your route map is displayed.',
                          style: TextStyle(
                            color: PlaritaDS.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            height: 18 / 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    tooltip: 'Close map style',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      FluentIcons.dismiss_24_regular,
                      size: 22,
                      color: PlaritaLightColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2-Column Map Previews
              Row(
                children: [
                  Expanded(
                    child: _MapStyleCard(
                      label: 'Standard',
                      assetPath: 'assets/images/map_style_standard.png',
                      isSelected: selected == RunMapStyle.standard,
                      onTap: () => onSelected(RunMapStyle.standard),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _MapStyleCard(
                      label: 'Satellite',
                      assetPath: 'assets/images/map_style_satellite.png',
                      isSelected: selected == RunMapStyle.satellite,
                      onTap: () => onSelected(RunMapStyle.satellite),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapStyleCard extends StatelessWidget {
  const _MapStyleCard({
    required this.label,
    required this.assetPath,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String assetPath;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label map style',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  height: 112,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: isSelected
                          ? PlaritaLightColors.accent
                          : Colors.transparent,
                      width: 2.3,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10.7),
                    child: Image.asset(
                      assetPath,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: PlaritaLightColors.inkPrimary,
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    height: 24 / 16,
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

/// Modal bottom sheet matching Figma node 13858:13252 (Select Activities Sheet).
Future<void> showSelectActivitySheet(
  BuildContext context, {
  required RunActivityOption selected,
  required ValueChanged<RunActivityOption> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _SelectActivitySheetContent(
        selected: selected,
        onSelected: (option) {
          HapticFeedback.selectionClick();
          onSelected(option);
          Navigator.of(ctx).pop();
        },
      );
    },
  );
}

class _SelectActivitySheetContent extends StatelessWidget {
  const _SelectActivitySheetContent({
    required this.selected,
    required this.onSelected,
  });

  final RunActivityOption selected;
  final ValueChanged<RunActivityOption> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: PlaritaDS.bgSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: PlaritaDS.borderDefault),
          left: BorderSide(color: PlaritaDS.borderDefault),
          right: BorderSide(color: PlaritaDS.borderDefault),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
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

              // Outdoor Section
              const Text(
                'Outdoor',
                style: TextStyle(
                  color: PlaritaDS.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 22 / 16,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ActivityTile(
                      option: RunActivityOption.cycling,
                      selected: selected == RunActivityOption.cycling,
                      onTap: () => onSelected(RunActivityOption.cycling),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActivityTile(
                      option: RunActivityOption.walking,
                      selected: selected == RunActivityOption.walking,
                      onTap: () => onSelected(RunActivityOption.walking),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ActivityTile(
                      option: RunActivityOption.running,
                      selected: selected == RunActivityOption.running,
                      onTap: () => onSelected(RunActivityOption.running),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: SizedBox.shrink()),
                ],
              ),
              const SizedBox(height: 16),

              // Indoor Section
              const Text(
                'Indoor',
                style: TextStyle(
                  color: PlaritaLightColors.inkPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 22 / 16,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: _ActivityTile(
                  option: RunActivityOption.treadmill,
                  selected: selected == RunActivityOption.treadmill,
                  onTap: () => onSelected(RunActivityOption.treadmill),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final RunActivityOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected ? PlaritaDS.accentSolid : PlaritaDS.bgSubtle;
    final borderColor =
        selected ? PlaritaDS.accentText : PlaritaDS.borderSubtle;
    final fgColor = selected ? PlaritaDS.textOnAccent : PlaritaDS.textPrimary;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (option == RunActivityOption.treadmill)
                Image.asset(
                  'assets/icons/treadmill_outline.png',
                  width: 28,
                  height: 28,
                  color: fgColor,
                  colorBlendMode: BlendMode.srcIn,
                  fit: BoxFit.contain,
                )
              else
                Icon(option.icon, size: 28, color: fgColor),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 22 / 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

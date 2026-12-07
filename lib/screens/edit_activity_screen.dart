import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/models/run_session.dart';

class EditActivityResult {
  const EditActivityResult({
    required this.updatedRun,
    required this.photoAsset,
  });

  final RunSession updatedRun;
  final String? photoAsset;
}

/// Full-screen Edit Activity form matching Figma node 13584:21401
/// ("Activity / Edit — Activity details").
class EditActivityScreen extends StatefulWidget {
  const EditActivityScreen({
    super.key,
    required this.run,
    this.initialPhotoAsset = 'assets/images/activity_running_photo.png',
  });

  final RunSession run;
  final String? initialPhotoAsset;

  @override
  State<EditActivityScreen> createState() => _EditActivityScreenState();
}

class _EditActivityScreenState extends State<EditActivityScreen> {
  static const Color _inkPrimary = PlaritaDS.textPrimary;
  static const Color _inkSecondary = PlaritaDS.textSecondary;
  static const Color _outlineBorder = PlaritaDS.borderStrong;
  static const Color _dangerRed = PlaritaDS.dangerText;

  static const List<String> _availablePhotos = [
    'assets/images/activity_running_photo.png',
    'assets/images/KotaLama.jpg',
    'assets/images/share_runner_bg.png',
  ];

  late final TextEditingController _nameController;
  String? _photoAsset;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.run.title);
    _photoAsset = widget.initialPhotoAsset;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _cyclePhoto() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_photoAsset == null) {
        _photoAsset = _availablePhotos.first;
      } else {
        final idx = _availablePhotos.indexOf(_photoAsset!);
        _photoAsset = _availablePhotos[(idx + 1) % _availablePhotos.length];
      }
    });
  }

  void _removePhoto() {
    HapticFeedback.selectionClick();
    setState(() => _photoAsset = null);
  }

  void _saveChanges() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity name cannot be empty')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final updated = RunSession(
      id: widget.run.id,
      title: trimmed,
      dateISO: widget.run.dateISO,
      distanceKm: widget.run.distanceKm,
      durationSec: widget.run.durationSec,
      calories: widget.run.calories,
      elevationGainM: widget.run.elevationGainM,
      routePoints: widget.run.routePoints,
    );
    Navigator.of(context).pop(
      EditActivityResult(updatedRun: updated, photoAsset: _photoAsset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photoCount = _photoAsset == null ? 0 : 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar (Figma 13584:21411)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(
                        FluentIcons.chevron_left_24_regular,
                        size: 20,
                        color: _inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Edit Activity',
                    style: TextStyle(
                      color: _inkPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      height: 32 / 20,
                    ),
                  ),
                ],
              ),
            ),

            // Form Body (Figma 13584:21439)
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                children: [
                  // Activity name field
                  const Text(
                    'Activity name',
                    style: TextStyle(
                      color: _inkPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 22 / 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(
                      color: _inkPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      height: 24 / 14,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: PlaritaDS.borderDefault,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: PlaritaDS.accentText,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Activity photo field
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Activity photo',
                        style: TextStyle(
                          color: _inkPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 22 / 14,
                        ),
                      ),
                      Text(
                        '$photoCount ${photoCount == 1 ? 'photo' : 'photos'}',
                        style: const TextStyle(
                          color: _inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          height: 18 / 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_photoAsset != null) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            _photoAsset!,
                            width: 112,
                            height: 108,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton(
                              onPressed: _cyclePhoto,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _inkPrimary,
                                side: const BorderSide(color: _outlineBorder),
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Change Photo',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: _removePhoto,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  'Remove Photo',
                                  style: TextStyle(
                                    color: _dangerRed,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    height: 22 / 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Add / Upload photo button square (Figma 13884:14041)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _cyclePhoto,
                        child: Container(
                          width: 112,
                          height: 110,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: PlaritaLightColors.border,
                            ),
                          ),
                          child: const Icon(
                            FluentIcons.camera_24_regular,
                            size: 24,
                            color: PlaritaDS.textDisabled,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Save / Cancel Actions (Figma 13584:21519)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton(
                      onPressed: _saveChanges,
                      style: FilledButton.styleFrom(
                        backgroundColor: PlaritaDS.accentSolid,
                        foregroundColor: PlaritaDS.textOnAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _inkPrimary,
                        side: const BorderSide(color: _outlineBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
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
  }
}

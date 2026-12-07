import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:plarita/core/theme/plarita_tokens.dart';

export 'package:plarita/core/theme/plarita_tokens.dart';

/// Backwards-compatible aliases forwarding to [PlaritaDS] semantic tokens.
class PlaritaLightColors {
  PlaritaLightColors._();

  static const Color brand = PlaritaDS.accentSolid;
  static const Color brandDark = PlaritaDS.accentDeep;
  static const Color brandMid = PlaritaDS.accentSolid;
  static const Color accent = PlaritaDS.accentText;
  static const Color accentBright = PlaritaDS.accentGraphic;

  static const Color inkPrimary = PlaritaDS.textPrimary;
  static const Color inkSecondary = PlaritaDS.textSecondary;

  static const Color surface = PlaritaDS.bgSurface;
  static const Color surfacePage = PlaritaDS.bgPage;
  static const Color surfaceMuted = PlaritaDS.bgSubtle;
  static const Color surfaceSubtle = PlaritaDS.bgMuted;

  static const Color border = PlaritaDS.borderDefault;
  static const Color borderSubtle = PlaritaDS.borderSubtle;
  static const Color handle = PlaritaDS.sheetHandle;

  static const Color success = PlaritaDS.successSolid;
  static const Color warning = PlaritaDS.warningText;
  static const Color calories = PlaritaDS.emberText;
  static const Color danger = PlaritaDS.dangerSolid;

  static const Color finishFill = PlaritaDS.controlFinishBg;
  static const Color finishBorder = PlaritaDS.controlFinishRing;
  static const Color lockFill = PlaritaDS.controlLockBg;
  static const Color lockBorder = PlaritaDS.controlLockRing;

  static const Color pausedTint = PlaritaDS.pausedSurface;
  static const Color currentSplitTint = PlaritaDS.currentSplitSurface;
  static const Color pageDotInactive = PlaritaDS.dotInactive;
  static const Color coinGold = PlaritaDS.coinSolid;
  static const Color coinGoldBright = PlaritaDS.coinBright;
}

class PlaritaTheme {
  PlaritaTheme._();

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: PlaritaDS.bgPage,
      colorScheme: const ColorScheme.light(
        primary: PlaritaDS.accentSolid,
        onPrimary: PlaritaDS.textOnAccent,
        primaryContainer: PlaritaDS.accentMuted,
        onPrimaryContainer: PlaritaDS.accentDeep,
        secondary: PlaritaDS.accentText,
        onSecondary: PlaritaDS.textOnAccent,
        secondaryContainer: PlaritaDS.accentSubtle,
        onSecondaryContainer: PlaritaDS.accentDeep,
        surface: PlaritaDS.bgSurface,
        onSurface: PlaritaDS.textPrimary,
        surfaceContainerLowest: PlaritaDS.bgSurface,
        surfaceContainerLow: PlaritaDS.bgSubtle,
        surfaceContainer: PlaritaDS.bgMuted,
        outline: PlaritaDS.borderDefault,
        outlineVariant: PlaritaDS.borderSubtle,
        error: PlaritaDS.dangerSolid,
        onError: PlaritaDS.textOnAccent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: PlaritaDS.bgPage,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: PlaritaDS.textPrimary,
      ),
      dividerTheme: const DividerThemeData(
        color: PlaritaDS.separator,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: PlaritaDS.accentSolid,
          foregroundColor: PlaritaDS.textOnAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: PlaritaDS.textPrimary,
          side: const BorderSide(color: PlaritaDS.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: PlaritaDS.accentText,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: PlaritaDS.accentDeep,
        contentTextStyle: TextStyle(
          color: PlaritaDS.textOnAccent,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PlaritaDS.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PlaritaDS.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PlaritaDS.bgSurface,
        hintStyle: const TextStyle(color: PlaritaDS.textMuted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PlaritaDS.borderDefault),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PlaritaDS.accentText, width: 1.5),
        ),
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
        bodyColor: PlaritaDS.textPrimary,
        displayColor: PlaritaDS.textPrimary,
      ),
      primaryTextTheme: GoogleFonts.manropeTextTheme(base.primaryTextTheme),
    );
  }
}

import 'package:flutter/material.dart';

/// Tier 1 — Primitive Color Palette (never used directly in screens/widgets).
///
/// Anchored to Plarita's two reference experiences:
/// - Home Screen (Ocean Navy hero gradient `#003B66` -> `#00518C`, clean white canvas)
/// - Run & Treadmill Screens (Ocean Blue actions, cool slate neutrals, semantic workout states)
class PlaritaPalette {
  PlaritaPalette._();

  // Brand Ramp — Plarita Ocean (OKLCH hue ~236°–249°)
  static const Color ocean50 = Color(0xFFF0F8FE);
  static const Color ocean100 = Color(0xFFDCF0FD);
  static const Color ocean200 = Color(0xFFB6DFFA);
  static const Color ocean300 = Color(0xFF7BC4F2);
  static const Color ocean500 = Color(0xFF0284C7);
  static const Color ocean600 = Color(0xFF0369A1);
  static const Color ocean700 = Color(0xFF00518C);
  static const Color ocean800 = Color(0xFF003B66);
  static const Color ocean900 = Color(0xFF002747);

  // Cool Neutral Ramp — Slate tinted subtly toward Ocean hue (~248°–260°)
  static const Color neutral0 = Color(0xFFFFFFFF);
  static const Color neutral50 = Color(0xFFF8FAFC);
  static const Color neutral100 = Color(0xFFF1F5F9);
  static const Color neutral200 = Color(0xFFDCE4E9);
  static const Color neutral300 = Color(0xFFCBD5E1);
  static const Color neutral400 = Color(0xFF94A3B8);
  static const Color neutral500 = Color(0xFF64748B);
  static const Color neutral600 = Color(0xFF475569);
  static const Color neutral700 = Color(0xFF334155);
  static const Color neutral800 = Color(0xFF1E293B);
  static const Color neutral900 = Color(0xFF111827);

  // Status Ramp — Success (Emerald, hue ~166°)
  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald200 = Color(0xFFA7F3D0);
  static const Color emerald600 = Color(0xFF047857);

  // Status Ramp — Warning / PlaCoins Gold (Amber, hue ~49°–92°)
  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber200 = Color(0xFFFDE68A);
  static const Color amber400 = Color(0xFFFACC15);
  static const Color amber500 = Color(0xFFF59E0B);
  static const Color amber700 = Color(0xFFB45309);

  // Status Ramp — Energy / Paused / Finish Workout (Ember Orange, hue ~38°–48°)
  static const Color ember50 = Color(0xFFFFF7ED);
  static const Color ember100 = Color(0xFFFEE5D4);
  static const Color ember400 = Color(0xFFF97316);
  static const Color ember600 = Color(0xFFC2410C);

  // Status Ramp — Danger / Destructive (Crimson, hue ~27°)
  static const Color crimson50 = Color(0xFFFEF2F2);
  static const Color crimson200 = Color(0xFFFECACA);
  static const Color crimson600 = Color(0xFFDC2626);
}

/// Tier 2 — Semantic Color Tokens (the ONLY color tier screens/widgets use).
///
/// Every foreground/background text pair is verified to pass WCAG 2.2 AA (>= 4.5:1):
/// - `textPrimary` on `bgPage`: 17.74:1 | on `bgSubtle`: 16.96:1
/// - `textSecondary` on `bgPage`: 7.58:1 | on `bgSubtle`: 7.24:1
/// - `textMuted` on `bgPage`: 4.76:1 | on `bgSubtle`: 4.55:1
/// - `accentText` on `bgPage`: 5.93:1 | on `bgSubtle`: 5.67:1
/// - `textOnAccent` on `accentSolid`: 8.22:1 | on `accentDeep`: 11.55:1
/// - `textOnAccent` on `controlFinishBg`: 5.18:1 | on `controlLockBg`: 7.58:1
/// - `successText` on `bgPage`: 5.48:1 | `warningText`: 5.02:1 | `dangerText`: 4.83:1
class PlaritaDS {
  PlaritaDS._();

  // --- Surfaces ---
  static const Color bgPage = PlaritaPalette.neutral0;
  static const Color bgSurface = PlaritaPalette.neutral0;
  static const Color bgSubtle = PlaritaPalette.neutral50;
  static const Color bgMuted = PlaritaPalette.neutral100;
  static const Color bgGlass = Color(0xEBFFFFFF);
  static const Color bgGlassStrong = Color(0xFAFFFFFF);
  static const Color bgOverlay = Color(0x660F172A);

  // --- Text ---
  static const Color textPrimary = PlaritaPalette.neutral900;
  static const Color textSecondary = PlaritaPalette.neutral600;
  static const Color textMuted = PlaritaPalette.neutral500;
  static const Color textDisabled = PlaritaPalette.neutral400;
  static const Color textOnAccent = PlaritaPalette.neutral0;
  static const Color textOnDark = PlaritaPalette.neutral0;
  static const Color textOnDarkMuted = Color(0xCCFFFFFF);

  // --- Borders & Separators ---
  static const Color borderSubtle = PlaritaPalette.neutral100;
  static const Color borderDefault = PlaritaPalette.neutral200;
  static const Color borderStrong = PlaritaPalette.neutral300;
  static const Color separator = PlaritaPalette.neutral100;
  static const Color sheetHandle = PlaritaPalette.neutral300;
  static const Color dotInactive = PlaritaPalette.neutral300;

  // --- Accent (Plarita Ocean Brand) ---
  static const Color accentSubtle = PlaritaPalette.ocean50;
  static const Color accentMuted = PlaritaPalette.ocean100;
  static const Color accentBorder = PlaritaPalette.ocean200;
  static const Color accentGraphic = PlaritaPalette.ocean500; // non-text strokes/icons
  static const Color accentText = PlaritaPalette.ocean600; // AA text/links/tabs
  static const Color accentSolid = PlaritaPalette.ocean700; // primary CTA fills
  static const Color accentDeep = PlaritaPalette.ocean800; // hero header top
  static const Color accentNight = PlaritaPalette.ocean900; // dark banner stop

  // --- Status ---
  static const Color successSubtle = PlaritaPalette.emerald50;
  static const Color successBorder = PlaritaPalette.emerald200;
  static const Color successSolid = PlaritaPalette.emerald600;
  static const Color successText = PlaritaPalette.emerald600;

  static const Color warningSubtle = PlaritaPalette.amber50;
  static const Color warningBorder = PlaritaPalette.amber200;
  static const Color warningGraphic = PlaritaPalette.amber500;
  static const Color warningText = PlaritaPalette.amber700;

  static const Color coinBright = PlaritaPalette.amber400;
  static const Color coinSolid = PlaritaPalette.amber500;

  static const Color emberSubtle = PlaritaPalette.ember100;
  static const Color emberGraphic = PlaritaPalette.ember400;
  static const Color emberSolid = PlaritaPalette.ember600;
  static const Color emberText = PlaritaPalette.ember600;

  static const Color dangerSubtle = PlaritaPalette.crimson50;
  static const Color dangerBorder = PlaritaPalette.crimson200;
  static const Color dangerSolid = PlaritaPalette.crimson600;
  static const Color dangerText = PlaritaPalette.crimson600;

  // --- Unified Run & Treadmill Controls ---
  static const Color controlPrimaryBg = PlaritaPalette.ocean700;
  static const Color controlPrimaryShadow = Color(0x4D00518C);
  static const Color controlFinishBg = PlaritaPalette.ember600;
  static const Color controlFinishRing = PlaritaPalette.ember400;
  static const Color controlFinishShadow = Color(0x33C2410C);
  static const Color controlLockBg = PlaritaPalette.neutral600;
  static const Color controlLockRing = PlaritaPalette.neutral400;
  static const Color controlLockShadow = Color(0x2E475569);
  static const Color pausedSurface = PlaritaPalette.ember100;
  static const Color currentSplitSurface = PlaritaPalette.ocean100;

  // --- Metric Icon Accents (Shared across Home, Activity & Profile) ---
  static const Color metricDistance = PlaritaPalette.ocean500;
  static const Color metricCalories = PlaritaPalette.ember400;
  static const Color metricPace = PlaritaPalette.amber500;
  static const Color metricDuration = PlaritaPalette.ocean700;
  static const Color metricActivities = PlaritaPalette.ocean700;

  // --- Shared Brand Gradients ---
  static const LinearGradient heroHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentDeep, accentSolid],
  );

  static const LinearGradient fabGradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [accentDeep, accentText],
  );

  static const LinearGradient chartBarGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [accentSolid, accentText],
  );

  static const LinearGradient tabIndicatorGradient = LinearGradient(
    colors: [accentDeep, accentText],
  );

  static const LinearGradient railGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      PlaritaPalette.neutral100,
      PlaritaPalette.neutral200,
      PlaritaPalette.neutral300,
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // --- Shared Elevation Shadows ---
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: PlaritaPalette.neutral900.withValues(alpha: 0.04),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> floatingShadow = [
    BoxShadow(
      color: PlaritaPalette.neutral900.withValues(alpha: 0.10),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> sheetShadow = [
    BoxShadow(
      color: PlaritaPalette.neutral900.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, -4),
    ),
  ];
}

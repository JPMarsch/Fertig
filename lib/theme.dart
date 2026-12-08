import 'package:flutter/material.dart';

import 'models/goal.dart';
import 'state/app_state.dart';

/// Minimalistische Farbwelt: Schwarz, Weiß, Grautöne – und genau ein Akzent.
class AppColors {
  /// Der einzige Akzent der App. Hier ändern, um die ganze App umzufärben.
  static const accent = Color(0xFFFF5A1F);

  static const black = Color(0xFF0A0A0A);
  static const white = Colors.white;

  /// Gedämpfte Töne für Kategorien – erscheinen nur als kleine Punkte.
  static const goalPalette = [
    Color(0xFF7D8F7A), // Salbei
    Color(0xFF6F7F96), // Schiefer
    Color(0xFFB59A6A), // Sand
    Color(0xFFB0705A), // Ton
    Color(0xFF8C7393), // Pflaume
    Color(0xFF5F8A8B), // Petrol
    Color(0xFF9A9A9A), // Stein
  ];

  static Color forGoal(String id) {
    var h = 0;
    for (final c in id.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return goalPalette[h % goalPalette.length];
  }
}

/// Farbe eines Ziels (nur für kleine Kategorie-Punkte).
Color goalColor(AppState state, Goal goal) {
  final c = state.categoryOf(goal);
  return c != null ? Color(c.colorValue) : AppColors.forGoal(goal.id);
}

/// Kurzer Zugriff auf die wenigen Töne der App.
extension Tones on BuildContext {
  ColorScheme get _s => Theme.of(this).colorScheme;

  /// Haupttext / Vordergrund (Schwarz bzw. Weiß).
  Color get ink => _s.onSurface;

  /// Sekundärer Text.
  Color get muted => _s.onSurfaceVariant;

  /// Flächen (Karten, Felder).
  Color get fill => _s.surfaceContainer;

  /// Feine Linien und leere Spuren.
  Color get line => _s.outlineVariant;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? const Color(0xFFF5F5F5) : AppColors.black;
  final bg = dark ? Colors.black : Colors.white;

  final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent, brightness: brightness)
      .copyWith(
    primary: ink,
    onPrimary: bg,
    secondary: AppColors.accent,
    onSecondary: Colors.white,
    tertiary: AppColors.accent,
    error: AppColors.accent,
    surface: bg,
    onSurface: ink,
    onSurfaceVariant: dark ? const Color(0xFF8A8A8A) : const Color(0xFF8E8E8E),
    surfaceContainerLowest: bg,
    surfaceContainerLow: bg,
    surfaceContainer: dark ? const Color(0xFF151515) : const Color(0xFFF5F5F3),
    surfaceContainerHigh: dark ? const Color(0xFF1C1C1C) : const Color(0xFFECECEC),
    surfaceContainerHighest: dark ? const Color(0xFF242424) : const Color(0xFFE4E4E4),
    outline: dark ? const Color(0xFF4A4A4A) : const Color(0xFFC4C4C4),
    outlineVariant: dark ? const Color(0xFF2A2A2A) : const Color(0xFFE7E7E4),
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  TextStyle? t(TextStyle? s, FontWeight w, double ls) =>
      s?.copyWith(fontWeight: w, letterSpacing: ls, color: ink);
  final text = base.textTheme.copyWith(
    displayLarge: t(base.textTheme.displayLarge, FontWeight.w700, -3),
    displayMedium: t(base.textTheme.displayMedium, FontWeight.w700, -2.5),
    displaySmall: t(base.textTheme.displaySmall, FontWeight.w700, -1.5),
    headlineMedium: t(base.textTheme.headlineMedium, FontWeight.w700, -1),
    headlineSmall: t(base.textTheme.headlineSmall, FontWeight.w700, -0.6),
    titleLarge: t(base.textTheme.titleLarge, FontWeight.w600, -0.4),
    titleMedium: t(base.textTheme.titleMedium, FontWeight.w500, -0.2),
    titleSmall: t(base.textTheme.titleSmall, FontWeight.w500, -0.1),
    bodyLarge: t(base.textTheme.bodyLarge, FontWeight.w400, -0.2),
    bodyMedium: t(base.textTheme.bodyMedium, FontWeight.w400, -0.1),
    labelLarge: t(base.textTheme.labelLarge, FontWeight.w600, 0),
    labelMedium: t(base.textTheme.labelMedium, FontWeight.w500, 0),
  );

  final r16 = BorderRadius.circular(16);
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: ink.withValues(alpha: 0.04),
    iconTheme: IconThemeData(color: ink, size: 22),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainer,
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: r16),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      iconColor: ink,
      subtitleTextStyle: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: ink,
      foregroundColor: bg,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: const CircleBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: ink,
        foregroundColor: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: ink,
        side: BorderSide(color: scheme.outlineVariant, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: ink, textStyle: text.labelLarge),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      floatingLabelStyle: TextStyle(color: ink),
      border: OutlineInputBorder(borderRadius: r16, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: r16,
        borderSide: BorderSide(color: ink, width: 1),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.outline,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: ink,
      linearTrackColor: scheme.outlineVariant,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: ink,
      contentTextStyle: TextStyle(color: bg, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 0.5, space: 1),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: scheme.onSurfaceVariant,
      collapsedIconColor: scheme.onSurfaceVariant,
    ),
  );
}

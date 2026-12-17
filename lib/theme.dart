import 'package:flutter/material.dart';

import 'data/phrases.dart';

/// Design tokens. Warm and friendly: soft peach backgrounds, a terracotta
/// patient colour and a sage-green nurse colour. Every text/background pair
/// still meets WCAG AA (4.5:1) or better.
abstract final class Palette {
  static const background = Color(0xFFFFF6EE);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF33231B);
  static const inkMuted = Color(0xFF725E53);
  static const outline = Color(0xFFF1DFD1);

  static const primary = Color(0xFFB9472B);
  static const primaryDark = Color(0xFF8F331C);
  static const primarySoft = Color(0xFFFFE6DA);

  static const nurse = Color(0xFF2E6B4F);
  static const nurseSoft = Color(0xFFE2F2E7);

  static const urgent = Color(0xFFC0263A);
  static const urgentSoft = Color(0xFFFFE3E6);

  /// Sunny highlight for friendly touches.
  static const sun = Color(0xFFFFC960);
}

/// Each kind of need has its own colour, always paired with an icon and a
/// label so colour is never the only cue.
extension NeedToneStyle on NeedTone {
  Color get color => switch (this) {
    NeedTone.pain => const Color(0xFFB4441C),
    NeedTone.body => const Color(0xFF8A3F9E),
    NeedTone.comfort => const Color(0xFF2B6A9E),
    NeedTone.care => const Color(0xFF2E7550),
    NeedTone.urgent => Palette.urgent,
  };

  Color get soft => switch (this) {
    NeedTone.pain => const Color(0xFFFFE4D6),
    NeedTone.body => const Color(0xFFF6E6FA),
    NeedTone.comfort => const Color(0xFFE1EEFB),
    NeedTone.care => const Color(0xFFE0F3E6),
    NeedTone.urgent => Palette.urgentSoft,
  };
}

abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class Radii {
  static const tile = 28.0;
  static const card = 30.0;
  static const button = 22.0;
}

/// Pain colours from calm green to deep red, for the 1–10 scale.
Color painColor(int level) => Color.lerp(
  level <= 5 ? const Color(0xFF15803D) : const Color(0xFFCA8A04),
  level <= 5 ? const Color(0xFFCA8A04) : const Color(0xFFB91C1C),
  level <= 5 ? (level - 1) / 4 : (level - 5) / 5,
)!;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.primary,
    primary: Palette.primary,
    surface: Palette.surface,
    error: Palette.urgent,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: 'Nunito');
  final text = base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.background,
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w900),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -0.2),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.45, fontWeight: FontWeight.w500),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.45, fontWeight: FontWeight.w500),
      bodySmall: text.bodySmall?.copyWith(fontWeight: FontWeight.w500),
      labelMedium: text.labelMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.background,
      foregroundColor: Palette.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Palette.primarySoft,
      indicatorShape: const StadiumBorder(),
      elevation: 0,
      height: 76,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? Palette.primaryDark : Palette.inkMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 26,
          color: states.contains(WidgetState.selected) ? Palette.primaryDark : Palette.inkMuted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(fontFamily: 'Nunito', fontSize: 17, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.outline, width: 1.5),
        textStyle: const TextStyle(fontFamily: 'Nunito', fontSize: 17, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Palette.surface,
      showDragHandle: true,
      dragHandleColor: Palette.outline,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 16)),
    ),
  );
}

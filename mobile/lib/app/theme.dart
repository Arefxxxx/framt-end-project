import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

abstract final class InkTokens {
  static const brand = Color(0xff234eb5),
      canvas = Color(0xfff7f8fa),
      ink = Color(0xff17212e),
      muted = Color(0xff59677a),
      edge = Color(0xffdde2e9);
  static ThemeData theme(bool dark) {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(
      primary: dark ? const Color(0xffa9c4ff) : brand,
      onPrimary: dark ? const Color(0xff101820) : Colors.white,
      surface: dark ? const Color(0xff181c23) : Colors.white,
      onSurface: dark ? const Color(0xfff0f3f7) : ink,
      surfaceContainerLow:
          dark ? const Color(0xff20252e) : const Color(0xfff2f4f7),
      surfaceContainerHighest:
          dark ? const Color(0xff2a303a) : const Color(0xffeaeff4),
      outline: dark ? const Color(0xff8996a7) : const Color(0xff788597),
      onPrimaryContainer: dark ? const Color(0xffa9c4ff) : brand,
      onSurfaceVariant: dark ? const Color(0xffc3cbd6) : muted,
      outlineVariant: dark ? const Color(0xff343d49) : edge,
      primaryContainer:
          dark ? const Color(0xff202e49) : const Color(0xffeaf0ff),
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      fontFamily: 'Vazirmatn',
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: dark ? const Color(0xff8996a7) : const Color(0xff788597),
      ),
    );
    return base.copyWith(
      hoverColor: scheme.surfaceContainerHighest,
      focusColor: scheme.primary.withValues(alpha: .13),
      scaffoldBackgroundColor: dark ? const Color(0xff101318) : canvas,
      dividerColor: scheme.outlineVariant,
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 0,
        elevation: 0,
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontFeatures: [FontFeature.tabularFigures()],
          fontSize: 28,
          height: 1.43,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 20,
          height: 1.5,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontFeatures: [FontFeature.tabularFigures()],
          fontSize: 14,
          height: 1.55,
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: scheme.surface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 44),
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

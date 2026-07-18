/**
 * @file app_theme.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tema Material Design 3 do aplicativo
 * @motivation Reproduzir o design system do PWA com cores explícitas, sem depender do modo escuro do SO.
 */

import 'package:flutter/material.dart';

import '../design_system/talk_to_you_colors.dart';

/// Fábrica de temas Material Design 3 do TalkToYou.
abstract final class TalkToYouAppTheme {
  /// Tema claro oficial, alinhado ao PWA.
  static ThemeData light() {
    return _baseTheme(_lightColorScheme);
  }

  /// Tema escuro mantido apenas para testes; o app usa sempre o tema claro.
  static ThemeData dark() {
    return _baseTheme(_lightColorScheme);
  }

  static const _lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: TalkToYouColors.primary,
    onPrimary: Colors.white,
    primaryContainer: TalkToYouColors.softBlue,
    onPrimaryContainer: TalkToYouColors.primaryDark,
    secondary: TalkToYouColors.primaryDark,
    onSecondary: Colors.white,
    surface: TalkToYouColors.cardBackground,
    onSurface: TalkToYouColors.text,
    onSurfaceVariant: TalkToYouColors.mutedText,
    surfaceContainerHighest: TalkToYouColors.softBlue,
    error: TalkToYouColors.danger,
    onError: Colors.white,
    outline: TalkToYouColors.border,
    outlineVariant: TalkToYouColors.softBorder,
    shadow: Color(0x1A000000),
    scrim: Color(0x66000000),
    inverseSurface: TalkToYouColors.text,
    onInverseSurface: Colors.white,
    inversePrimary: TalkToYouColors.softBlue,
    tertiary: TalkToYouColors.primary,
    onTertiary: Colors.white,
  );

  static ThemeData _baseTheme(ColorScheme colorScheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: TalkToYouColors.background,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 2,
        shadowColor: Color(0x0D000000),
        backgroundColor: TalkToYouColors.cardBackground,
        foregroundColor: TalkToYouColors.primary,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: TalkToYouColors.cardBackground,
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: TalkToYouColors.softBorder),
        ),
      ),
      dividerColor: TalkToYouColors.softBorder,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: TalkToYouColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: TalkToYouColors.primary,
        ),
      ),
      iconTheme: const IconThemeData(color: TalkToYouColors.mutedText),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TalkToYouColors.cardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TalkToYouColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TalkToYouColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: TalkToYouColors.primary,
            width: 2,
          ),
        ),
      ),
    );
  }
}

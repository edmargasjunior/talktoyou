/**
 * @file talk_to_you_colors.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tokens de cor espelhando as variáveis CSS do PWA (`:root`)
 * @motivation Preservar identidade visual e contraste do TalkToYou original no app nativo.
 */

import 'package:flutter/material.dart';

/// Paleta oficial do TalkToYou, mapeada a partir de `css/style.css`.
abstract final class TalkToYouColors {
  /// `--primary`
  static const primary = Color(0xFF2196F3);

  /// `--primary-dark`
  static const primaryDark = Color(0xFF1565C0);

  /// `--bg` e `background_color` do manifest.json
  static const background = Color(0xFFF0F2F5);

  /// `--text`
  static const text = Color(0xFF333333);

  /// `--muted-text`
  static const mutedText = Color(0xFF666666);

  /// `--danger`
  static const danger = Color(0xFFEF5350);

  /// `--border`
  static const border = Color(0xFFDDDDDD);

  /// `--soft-border`
  static const softBorder = Color(0xFFEEEEEE);

  /// `--card-bg`
  static const cardBackground = Color(0xFFFFFFFF);

  /// `--soft-blue`
  static const softBlue = Color(0xFFE3F2FD);

  /// Fundo inicial da splash do PWA (`#splash-screen`).
  static const splashStart = Color(0xFF000000);

  /// `theme_color` do manifest.json
  static const themeColor = primary;
}

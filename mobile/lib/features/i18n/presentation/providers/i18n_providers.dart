/**
 * @file i18n_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers de internacionalização da interface
 * @motivation Expor strings traduzidas e resolução de rótulos conforme idioma persistido.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/domain/value_objects/language_code.dart';
import '../../../board/domain/usecases/resolve_item_label.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/app_strings_catalog.dart';
import '../../domain/entities/app_strings.dart';

/// Provider do resolvedor de rótulos de item.
final resolveItemLabelProvider = Provider<ResolveItemLabel>((ref) {
  return ResolveItemLabel();
});

/// Provider das strings da interface no idioma atual.
final appStringsProvider = Provider<AppStrings>((ref) {
  final language =
      ref.watch(settingsControllerProvider).value?.language ??
      LanguageCode.ptBr;

  return AppStringsCatalog.of(language);
});

/// Provider do idioma atual do aplicativo.
final currentLanguageProvider = Provider<LanguageCode>((ref) {
  return ref.watch(settingsControllerProvider).value?.language ??
      LanguageCode.ptBr;
});

/// Extensão para acessar strings traduzidas em widgets Consumer.
extension I18nRef on WidgetRef {
  /// Strings da interface no idioma atual.
  AppStrings get strings => read(appStringsProvider);
}

/// Converte [LanguageCode] para [Locale] do Flutter.
extension LanguageCodeLocale on LanguageCode {
  /// Locale BCP 47 compatível com MaterialApp.
  Locale get locale {
    return switch (this) {
      LanguageCode.ptBr => const Locale('pt', 'BR'),
      LanguageCode.enUs => const Locale('en', 'US'),
      LanguageCode.esEs => const Locale('es', 'ES'),
    };
  }
}

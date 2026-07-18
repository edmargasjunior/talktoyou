/**
 * @file support_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers de conteúdo auxiliar e exportação imprimível
 * @motivation Centralizar injeção de dependência da Sprint 10.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../board/presentation/providers/board_providers.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/board_print_export_service.dart';
import '../../data/support_content_catalog.dart';

/// Provider do serviço de exportação imprimível.
final boardPrintExportServiceProvider = Provider<BoardPrintExportService>((
  ref,
) {
  return BoardPrintExportService();
});

/// Provider do documento imprimível da prancha atual.
final boardPrintDocumentProvider = FutureProvider<BoardPrintDocument>((
  ref,
) async {
  final items = await ref.watch(boardItemsProvider.future);
  final language =
      ref.watch(settingsControllerProvider).value?.language ??
      const AppSettings().language;

  return ref
      .watch(boardPrintExportServiceProvider)
      .buildDocument(items, language: language);
});

/// Provider do conteúdo de ajuda no idioma atual.
final helpContentProvider = Provider<SupportContent>((ref) {
  final language =
      ref.watch(settingsControllerProvider).value?.language ??
      const AppSettings().language;

  return SupportContentCatalog.help(language);
});

/// Provider do conteúdo de privacidade no idioma atual.
final privacyContentProvider = Provider<SupportContent>((ref) {
  final language =
      ref.watch(settingsControllerProvider).value?.language ??
      const AppSettings().language;

  return SupportContentCatalog.privacy(language);
});

/// Provider do conteúdo de apoio/PIX no idioma atual.
final donationContentProvider = Provider<SupportContent>((ref) {
  final language =
      ref.watch(settingsControllerProvider).value?.language ??
      const AppSettings().language;

  return SupportContentCatalog.donation(language);
});

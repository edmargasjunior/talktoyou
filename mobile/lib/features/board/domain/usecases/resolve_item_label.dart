/**
 * @file resolve_item_label.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description caso de uso para resolver o rótulo exibido/falado de um item
 * @motivation Unificar a regra do PWA: customLabels > tradução oficial > label base.
 */

import '../../../../shared/domain/value_objects/language_code.dart';
import '../../../i18n/data/official_card_translations.dart';
import '../entities/board_item.dart';

/// Resolve o rótulo de um item para exibição e fala.
///
/// Prioridade herdada do PWA:
/// 1. `customLabels` do idioma solicitado (se não vazio);
/// 2. tradução oficial via `systemKey` (somente itens oficiais);
/// 3. `label` base persistido.
class ResolveItemLabel {
  /// Retorna o rótulo resolvido para o idioma informado.
  String call(BoardItem item, {LanguageCode language = LanguageCode.ptBr}) {
    final custom = item.customLabels[language.value];

    if (custom != null && custom.trim().isNotEmpty) {
      return custom.trim();
    }

    if (item.isSystem) {
      final official = OfficialCardTranslations.translate(
        item.systemKey,
        language,
      );

      if (official != null && official.trim().isNotEmpty) {
        return official.trim();
      }
    }

    return item.label.trim();
  }
}

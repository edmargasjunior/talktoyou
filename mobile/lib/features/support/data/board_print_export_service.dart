/**
 * @file board_print_export_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description serviço substituível de exportação imprimível da prancha
 * @motivation Reproduzir a lógica do PDF do PWA (uma página por pasta) sem acoplar o domínio a plugins de PDF/impressão.
 */

import '../../../shared/domain/value_objects/language_code.dart';
import '../../board/domain/entities/board_item.dart';
import '../../board/domain/usecases/resolve_item_label.dart';

/// Documento imprimível da prancha.
class BoardPrintDocument {
  /// Cria o documento.
  const BoardPrintDocument({
    required this.language,
    required this.generatedAt,
    required this.pages,
  });

  /// Idioma usado nos rótulos.
  final LanguageCode language;

  /// Data de geração.
  final DateTime generatedAt;

  /// Páginas, uma por pasta.
  final List<BoardPrintPage> pages;

  /// Representação textual que funciona como alternativa mobile ao PDF nativo.
  String toPlainText() {
    final buffer = StringBuffer()
      ..writeln('TalkToYou - Prancha (${language.value})')
      ..writeln('Gerado em: ${generatedAt.toUtc().toIso8601String()}')
      ..writeln();

    for (final page in pages) {
      buffer
        ..writeln('## ${page.title}')
        ..writeln();

      if (page.cards.isEmpty) {
        buffer.writeln('- (sem cards)');
      } else {
        for (final card in page.cards) {
          buffer.writeln('- ${card.label}');
        }
      }

      buffer.writeln();
    }

    return buffer.toString().trimRight();
  }
}

/// Página imprimível de uma pasta.
class BoardPrintPage {
  /// Cria uma página.
  const BoardPrintPage({
    required this.folderId,
    required this.title,
    required this.cards,
  });

  /// Id da pasta.
  final int folderId;

  /// Título traduzido da pasta.
  final String title;

  /// Cards filhos diretos da pasta.
  final List<BoardPrintCard> cards;
}

/// Card imprimível.
class BoardPrintCard {
  /// Cria um card imprimível.
  const BoardPrintCard({
    required this.itemId,
    required this.label,
    required this.type,
  });

  /// Id do item.
  final int itemId;

  /// Rótulo traduzido/resolvido.
  final String label;

  /// Tipo serializado.
  final String type;
}

/// Serviço puro para montar documento imprimível.
class BoardPrintExportService {
  /// Cria o serviço.
  BoardPrintExportService({ResolveItemLabel? resolveItemLabel})
    : _resolveItemLabel = resolveItemLabel ?? ResolveItemLabel();

  final ResolveItemLabel _resolveItemLabel;

  /// Gera documento com uma página por pasta, como no PDF do PWA.
  BoardPrintDocument buildDocument(
    List<BoardItem> items, {
    required LanguageCode language,
    DateTime? generatedAt,
  }) {
    final folders = items.where((item) => item.isFolder).toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    final pages = <BoardPrintPage>[];

    for (final folder in folders) {
      final cards =
          items
              .where((item) => item.parentId == folder.id && !item.isFolder)
              .toList()
            ..sort((a, b) => a.id.compareTo(b.id));

      pages.add(
        BoardPrintPage(
          folderId: folder.id,
          title: _resolveItemLabel(folder, language: language),
          cards: [
            for (final card in cards)
              BoardPrintCard(
                itemId: card.id,
                label: _resolveItemLabel(card, language: language),
                type: card.type.serializedName,
              ),
          ],
        ),
      );
    }

    return BoardPrintDocument(
      language: language,
      generatedAt: generatedAt ?? DateTime.now(),
      pages: pages,
    );
  }
}

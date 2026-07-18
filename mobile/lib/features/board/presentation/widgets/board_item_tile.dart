/**
 * @file board_item_tile.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description card visual da prancha mobile
 * @motivation Representar pastas, cards e telefone/emergência com Material Design 3 e acessibilidade, sem copiar CSS do PWA.
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/seed/placeholder_image_factory.dart';
import '../../domain/entities/board_item.dart';

/// Tile visual de item da prancha.
class BoardItemTile extends StatelessWidget {
  /// Cria um card clicável da prancha.
  const BoardItemTile({
    required this.item,
    required this.displayLabel,
    required this.onTap,
    required this.openFolderHint,
    required this.selectCardHint,
    required this.customImageLabel,
    super.key,
  });

  /// Item de domínio exibido.
  final BoardItem item;

  /// Rótulo resolvido para o idioma atual.
  final String displayLabel;

  /// Ação de toque.
  final VoidCallback onTap;

  /// Semântica para abrir pasta.
  final String openFolderHint;

  /// Semântica para selecionar card.
  final String selectCardHint;

  /// Semântica para imagem personalizada.
  final String customImageLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final borderColor = item.isEmergencyPhone
        ? colorScheme.error
        : colorScheme.primary;

    return Semantics(
      button: true,
      label: displayLabel,
      hint: item.isFolder ? openFolderHint : selectCardHint,
      child: Card(
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor, width: 6)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Center(
                        child: _ItemVisual(
                          item: item,
                          customImageLabel: customImageLabel,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _ItemBadge(item: item),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Text(
                    displayLabel.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemVisual extends StatelessWidget {
  const _ItemVisual({required this.item, required this.customImageLabel});

  final BoardItem item;
  final String customImageLabel;

  @override
  Widget build(BuildContext context) {
    final image = item.image?.trim();

    if (image != null &&
        image.isNotEmpty &&
        PlaceholderImageFactory.isUserPhoto(image)) {
      final bytes = _decodeImageBytes(image);
      if (bytes != null) {
        return Semantics(
          label: customImageLabel,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) => _emojiFallback(),
            ),
          ),
        );
      }
    }

    return Text(
      item.emoji ?? '💬',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 44),
    );
  }

  Widget _emojiFallback() {
    return Text(
      item.emoji ?? '💬',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 44),
    );
  }

  Uint8List? _decodeImageBytes(String image) {
    try {
      if (image.startsWith('data:image/')) {
        final encoded = image.split(',').last;
        return base64Decode(encoded);
      }

      return null;
    } on FormatException {
      return null;
    }
  }
}

class _ItemBadge extends StatelessWidget {
  const _ItemBadge({required this.item});

  final BoardItem item;

  @override
  Widget build(BuildContext context) {
    final hasCustomAudio = item.audioPath?.trim().isNotEmpty ?? false;
    final icon = hasCustomAudio
        ? Icons.graphic_eq_rounded
        : item.isFolder
        ? Icons.folder_rounded
        : item.isEmergencyPhone
        ? Icons.phone_rounded
        : null;

    if (icon == null) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18),
      ),
    );
  }
}

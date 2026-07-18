/**
 * @file support_content_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description telas de conteúdo auxiliar localizado
 * @motivation Substituir páginas HTML de ajuda/privacidade/apoio por telas nativas.
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/support_content_catalog.dart';
import 'providers/support_providers.dart';

/// Tipo de página auxiliar.
enum SupportContentKind {
  /// Ajuda/manual.
  help,

  /// Privacidade.
  privacy,

  /// Apoio/PIX.
  donation,
}

/// Tela de conteúdo auxiliar.
class SupportContentScreen extends ConsumerWidget {
  /// Cria a tela.
  const SupportContentScreen({required this.kind, super.key});

  /// Tipo de conteúdo exibido.
  final SupportContentKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = switch (kind) {
      SupportContentKind.help => ref.watch(helpContentProvider),
      SupportContentKind.privacy => ref.watch(privacyContentProvider),
      SupportContentKind.donation => ref.watch(donationContentProvider),
    };

    return Scaffold(
      appBar: AppBar(title: Text(content.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final section in content.sections) ...[
              Text(
                section.heading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final paragraph in section.body) ...[
                Text(paragraph),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 16),
            ],
            if (kind == SupportContentKind.donation) ...[
              const Divider(height: 32),
              const Text('PIX'),
              const SizedBox(height: 8),
              SelectableText(SupportContentCatalog.pixKey),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _copyPix(context),
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copiar chave PIX'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _copyPix(BuildContext context) async {
    await Clipboard.setData(
      const ClipboardData(text: SupportContentCatalog.pixKey),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Chave PIX copiada.')));
  }
}

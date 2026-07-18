/**
 * @file board_print_export_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela de exportação imprimível da prancha
 * @motivation Entregar alternativa mobile ao PDF nativo até a conexão de plugins de impressão/arquivo.
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/support_providers.dart';

/// Tela de exportação imprimível.
class BoardPrintExportScreen extends ConsumerWidget {
  /// Cria a tela.
  const BoardPrintExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(boardPrintDocumentProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Exportar prancha')),
      body: SafeArea(
        child: document.when(
          data: (data) {
            final plainText = data.toPlainText();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Documento imprimível',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Alternativa mobile ao PDF: uma página por pasta, com rótulos no idioma atual. O plugin nativo de PDF/impressão poderá substituir esta saída.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _copy(context, plainText),
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Copiar documento'),
                ),
                const SizedBox(height: 16),
                Text('Páginas: ${data.pages.length}'),
                const SizedBox(height: 12),
                TextField(
                  controller: TextEditingController(text: plainText),
                  readOnly: true,
                  minLines: 12,
                  maxLines: 24,
                  decoration: const InputDecoration(
                    labelText: 'Prévia imprimível',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            );
          },
          error: (error, stackTrace) =>
              const Center(child: Text('Erro ao gerar documento.')),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Documento copiado.')));
  }
}

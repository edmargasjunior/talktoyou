/**
 * @file backup_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela de backup, restauração e limpeza
 * @motivation Entregar portabilidade JSON v3 enquanto o seletor nativo de arquivos aguarda plugins.
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import 'providers/backup_providers.dart';

/// Tela de exportação/importação JSON v3 e limpeza de dados.
class BackupScreen extends ConsumerStatefulWidget {
  /// Cria a tela de backup.
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  final _importController = TextEditingController();
  String _exportedJson = '';
  bool _busy = false;

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup e restauração')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Exportar backup',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Gera um JSON TalkToYou v3 compatível com a versão web.',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _exportBackup,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Exportar JSON v3'),
            ),
            if (_exportedJson.isNotEmpty) ...[
              const SizedBox(height: 12),
              TextField(
                controller: TextEditingController(text: _exportedJson),
                readOnly: true,
                minLines: 4,
                maxLines: 10,
                decoration: const InputDecoration(
                  labelText: 'JSON exportado',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _copyExportedJson,
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copiar JSON'),
              ),
            ],
            const Divider(height: 40),
            Text(
              'Importar backup',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Cole um backup web/mobile v3. A importação substitui a prancha atual e tenta rollback em caso de erro.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _importController,
              minLines: 5,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: 'JSON de backup',
                hintText: '{"app":"TalkToYou","version":3,"items":[...]}',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _confirmImport,
              icon: const Icon(Icons.upload_rounded),
              label: const Text('Importar JSON'),
            ),
            const Divider(height: 40),
            Text(
              'Limpeza de dados',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Restaura a prancha oficial inicial. Faça backup antes de continuar.',
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _confirmReset,
              icon: const Icon(Icons.cleaning_services_rounded),
              label: const Text('Restaurar prancha padrão'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _confirmResetTotal,
              icon: const Icon(Icons.delete_forever_rounded),
              label: const Text('Limpeza total de dados'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);

    try {
      final json = await ref.read(boardBackupControllerProvider).exportJson();

      if (!mounted) {
        return;
      }

      setState(() => _exportedJson = json);
      _showMessage('Backup exportado.');
    } catch (error) {
      _showMessage('Não foi possível exportar o backup.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _copyExportedJson() async {
    await Clipboard.setData(ClipboardData(text: _exportedJson));

    if (mounted) {
      _showMessage('JSON copiado.');
    }
  }

  Future<void> _confirmImport() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Importar backup?'),
        content: const Text(
          'A prancha atual será substituída. Se algo falhar, o app tentará restaurar os dados anteriores.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Importar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _importBackup();
    }
  }

  Future<void> _importBackup() async {
    setState(() => _busy = true);

    try {
      await ref
          .read(boardBackupControllerProvider)
          .importJson(_importController.text);

      if (!mounted) {
        return;
      }

      _importController.clear();
      _showMessage('Backup importado com sucesso.');
    } on AppFailure catch (failure) {
      _showMessage(failure.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar prancha padrão?'),
        content: const Text(
          'Todos os cards personalizados serão removidos. Faça backup antes de continuar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _busy = true);

    try {
      await ref.read(boardBackupControllerProvider).resetToSeed();

      if (mounted) {
        _showMessage('Prancha padrão restaurada.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _confirmResetTotal() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpeza total de dados?'),
        content: const Text(
          'Esta ação remove a prancha personalizada, preferências, mídia local e alarmes. '
          'Faça backup antes de continuar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Limpar tudo'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _busy = true);

    try {
      await ref.read(boardBackupControllerProvider).resetTotal();

      if (mounted) {
        _showMessage('Dados locais removidos com sucesso.');
      }
    } on AppFailure catch (failure) {
      _showMessage(failure.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

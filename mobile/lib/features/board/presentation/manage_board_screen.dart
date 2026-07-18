/**
 * @file manage_board_screen.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela de gerenciamento estrutural da prancha
 * @motivation Entregar na Sprint 4 a listagem e exclusão recursiva de cards e pastas.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../i18n/domain/entities/app_strings.dart';
import '../../i18n/presentation/providers/i18n_providers.dart';
import '../domain/entities/board_item.dart';
import 'providers/board_providers.dart';

/// Tela de gerenciamento de todos os itens da prancha.
class ManageBoardScreen extends ConsumerWidget {
  /// Cria a tela de gerenciamento.
  const ManageBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(boardItemsProvider);
    final strings = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.manageTitle),
        actions: [
          IconButton(
            tooltip: strings.manageNewItem,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push('/editor'),
          ),
        ],
      ),
      body: SafeArea(
        child: items.when(
          data: (data) => _ItemList(items: data, strings: strings),
          error: (error, stackTrace) =>
              Center(child: Text(strings.manageLoadError)),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/editor'),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.manageNew),
      ),
    );
  }
}

class _ItemList extends ConsumerWidget {
  const _ItemList({required this.items, required this.strings});

  final List<BoardItem> items;
  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolve = ref.watch(resolveItemLabelProvider);
    final language = ref.watch(currentLanguageProvider);

    if (items.isEmpty) {
      return Center(child: Text(strings.manageEmpty));
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = items[index];
        final displayLabel = resolve(item, language: language);

        return ListTile(
          leading: Icon(_itemIcon(item)),
          title: Text(displayLabel),
          subtitle: Text(_itemSubtitle(strings, item)),
          onTap: () => context.push('/editor/${item.id}'),
          trailing: IconButton(
            tooltip: '${strings.manageDelete} $displayLabel',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context, ref, item, displayLabel),
          ),
        );
      },
    );
  }

  IconData _itemIcon(BoardItem item) {
    if (item.isFolder) {
      return Icons.folder_rounded;
    }

    if (item.isEmergencyPhone) {
      return Icons.phone_rounded;
    }

    return Icons.chat_bubble_rounded;
  }

  String _itemSubtitle(AppStrings strings, BoardItem item) {
    final type = item.isFolder
        ? strings.manageTypeFolder
        : item.isEmergencyPhone
        ? strings.manageTypePhone
        : strings.manageTypeCard;
    final parent = item.parentId == 0
        ? strings.manageRoot
        : strings.manageParent.replaceAll('{id}', '${item.parentId}');

    return strings.manageSubtitle(
      type: type,
      parent: parent,
      compose: item.composeMode,
      phoneConfigured: item.telephone?.trim().isNotEmpty ?? false,
      isEmergency: item.isEmergencyPhone,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    BoardItem item,
    String displayLabel,
  ) async {
    final strings = ref.read(appStringsProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteConfirmTitle(displayLabel)),
        content: Text(strings.manageDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.manageCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.manageDelete),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await ref.read(boardCrudControllerProvider).deleteRecursive(item.id);

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.itemDeleted(displayLabel))),
      );
    } on AppFailure catch (failure) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }
}

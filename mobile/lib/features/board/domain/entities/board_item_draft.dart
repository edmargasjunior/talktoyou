/**
 * @file board_item_draft.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description entrada de criação/edição de item da prancha
 * @motivation Separar dados de formulário do item persistido, mantendo validações de CRUD explícitas.
 */

import 'board_item.dart';

/// Dados necessários para criar ou atualizar um item estrutural da prancha.
class BoardItemDraft {
  /// Cria um rascunho de item.
  const BoardItemDraft({
    required this.parentId,
    required this.type,
    required this.label,
    this.image,
    this.audioPath,
    this.telephone,
    this.alarmTime,
    this.composeMode = false,
    this.customLabels = const {},
  });

  /// Pasta pai; `0` representa raiz.
  final int parentId;

  /// Tipo do item.
  final BoardItemType type;

  /// Nome/rótulo exibido e falado.
  final String label;

  /// Referência de imagem personalizada já preparada para persistência.
  final String? image;

  /// Caminho/referência de áudio gravado.
  final String? audioPath;

  /// Número de telefone para cards de emergência/discagem.
  final String? telephone;

  /// Horário de alarme opcional (`HH:mm`) para cards.
  final String? alarmTime;

  /// Define se uma pasta compõe frase com o card filho.
  final bool composeMode;

  /// Rótulos personalizados por idioma (pt-BR, en-US, es-ES).
  final Map<String, String> customLabels;
}

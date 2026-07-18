/**
 * @file board_item.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description entidade central da prancha CAA
 * @motivation Representar em Dart o contrato funcional dos registros `items` do PWA sem copiar sua implementação JavaScript.
 */

/// Tipos funcionais de item identificados na engenharia reversa.
enum BoardItemType {
  /// Pasta/categoria que contém outros itens.
  folder,

  /// Card simples que fala texto ou áudio gravado.
  card,

  /// Card de emergência que fala e abre o discador.
  emergencyPhone;

  /// Valor serializado compatível com o backup web.
  String get serializedName {
    return switch (this) {
      BoardItemType.folder => 'folder',
      BoardItemType.card => 'card',
      BoardItemType.emergencyPhone => 'emergency-phone',
    };
  }

  /// Converte texto persistido para enum de domínio.
  static BoardItemType fromSerializedName(String value) {
    return switch (value) {
      'folder' => BoardItemType.folder,
      'card' => BoardItemType.card,
      'emergency-phone' => BoardItemType.emergencyPhone,
      _ => throw ArgumentError.value(value, 'value', 'Tipo de item inválido.'),
    };
  }
}

/// Item da prancha, equivalente funcional ao registro `items` do PWA.
class BoardItem {
  /// Cria um item de prancha.
  const BoardItem({
    required this.id,
    required this.parentId,
    required this.type,
    required this.label,
    this.image,
    this.audioPath,
    this.alarmTime,
    this.telephone,
    this.composeMode = false,
    this.systemKey,
    this.isSystem = false,
    this.customLabels = const {},
    this.emoji,
  });

  /// Identificador local. Em itens ainda não persistidos pode ser temporário.
  final int id;

  /// Identificador do pai; `0` representa raiz.
  final int parentId;

  /// Tipo funcional do item.
  final BoardItemType type;

  /// Rótulo base salvo localmente.
  final String label;

  /// Imagem serializada ou referência local planejada.
  final String? image;

  /// Caminho local do áudio gravado, quando existir.
  final String? audioPath;

  /// Horário opcional de alarme em HH:mm.
  final String? alarmTime;

  /// Número para discagem em cards de emergência.
  final String? telephone;

  /// Define se a pasta entra na frase falada com o card filho.
  final bool composeMode;

  /// Chave estável dos itens oficiais.
  final String? systemKey;

  /// Indica item proveniente do seed oficial.
  final bool isSystem;

  /// Rótulos personalizados por idioma.
  final Map<String, String> customLabels;

  /// Emoji oficial usado como placeholder visual quando não há foto.
  final String? emoji;

  /// Indica se o item é uma pasta navegável.
  bool get isFolder => type == BoardItemType.folder;

  /// Indica se o item aciona o fluxo de discagem.
  bool get isEmergencyPhone => type == BoardItemType.emergencyPhone;

  /// Retorna uma cópia com campos alterados.
  BoardItem copyWith({
    int? id,
    int? parentId,
    BoardItemType? type,
    String? label,
    String? image,
    String? audioPath,
    String? alarmTime,
    String? telephone,
    bool? composeMode,
    String? systemKey,
    bool? isSystem,
    Map<String, String>? customLabels,
    String? emoji,
  }) {
    return BoardItem(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      type: type ?? this.type,
      label: label ?? this.label,
      image: image ?? this.image,
      audioPath: audioPath ?? this.audioPath,
      alarmTime: alarmTime ?? this.alarmTime,
      telephone: telephone ?? this.telephone,
      composeMode: composeMode ?? this.composeMode,
      systemKey: systemKey ?? this.systemKey,
      isSystem: isSystem ?? this.isSystem,
      customLabels: customLabels ?? this.customLabels,
      emoji: emoji ?? this.emoji,
    );
  }
}

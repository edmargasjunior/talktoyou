/**
 * @file talk_to_you_schema.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description nomes canônicos de tabelas e colunas planejadas para persistência local
 * @motivation Registrar o contrato de compatibilidade com o backup e o schema Dexie antes da implementação física do banco.
 */

/// Nomes canônicos do schema local.
abstract final class TalkToYouSchema {
  /// Tabela que representa pastas, cards e cards de telefone/emergência.
  static const itemsTable = 'items';

  /// Chave primária local.
  static const id = 'id';

  /// Referência hierárquica ao item pai; `0` representa a raiz.
  static const parentId = 'parent_id';

  /// Tipo funcional: folder, card ou emergency-phone.
  static const type = 'type';

  /// Rótulo base salvo no dispositivo.
  static const label = 'label';

  /// Imagem serializada ou caminho local, conforme decisão da Sprint de mídia.
  static const image = 'image';

  /// Áudio gravado ou referência local ao arquivo de áudio.
  static const audio = 'audio';

  /// Horário opcional de alarme em HH:mm.
  static const alarmTime = 'alarm_time';

  /// Número de telefone para cards `emergency-phone`.
  static const telephone = 'telephone';

  /// Indica composição de fala em pastas.
  static const composeMode = 'compose_mode';

  /// Chave técnica estável para itens oficiais.
  static const systemKey = 'system_key';

  /// Rótulos personalizados por idioma, serializados como JSON.
  static const customLabels = 'custom_labels';

  /// Emoji oficial usado como placeholder visual.
  static const emoji = 'emoji';

  /// Indica item proveniente do seed oficial.
  static const isSystem = 'is_system';
}

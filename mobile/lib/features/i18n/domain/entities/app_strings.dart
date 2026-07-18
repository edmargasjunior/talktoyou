/**
 * @file app_strings.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description strings traduzidas da interface do aplicativo
 * @motivation Centralizar textos de UI em três idiomas sem acoplar widgets ao PWA.
 */

/// Textos da interface traduzidos para um idioma.
class AppStrings {
  /// Cria o catálogo de strings.
  const AppStrings({
    required this.boardHome,
    required this.boardEmpty,
    required this.boardPhraseHint,
    required this.boardBack,
    required this.boardManageItems,
    required this.boardSettings,
    required this.boardOpenFolder,
    required this.boardSelectCard,
    required this.boardCustomImage,
    required this.boardEmergencyMissingPhone,
    required this.settingsTitle,
    required this.settingsGridSize,
    required this.settingsDebounce,
    required this.settingsDebounceHelp,
    required this.settingsVoice,
    required this.settingsVoiceName,
    required this.settingsVoiceNameHint,
    required this.settingsVoiceNameHelp,
    required this.settingsSpeechRate,
    required this.settingsSpeechPitch,
    required this.settingsTestVoice,
    required this.settingsTestingVoice,
    required this.settingsLanguage,
    required this.settingsTestVoicePhrase,
    required this.settingsBackupTitle,
    required this.settingsBackupSubtitle,
    required this.settingsPrintExportTitle,
    required this.settingsPrintExportSubtitle,
    required this.settingsHelpTitle,
    required this.settingsPrivacyTitle,
    required this.settingsDonationTitle,
    required this.settingsLoadError,
    required this.gridAuto,
    required this.gridTwo,
    required this.gridThree,
    required this.gridFour,
    required this.gridFive,
    required this.manageTitle,
    required this.manageNewItem,
    required this.manageNew,
    required this.manageEmpty,
    required this.manageLoadError,
    required this.manageDelete,
    required this.manageDeleteConfirmTitle,
    required this.manageDeleteConfirmBody,
    required this.manageCancel,
    required this.manageDeleted,
    required this.manageTypeFolder,
    required this.manageTypeCard,
    required this.manageTypePhone,
    required this.manageRoot,
    required this.manageParent,
    required this.manageCompose,
    required this.managePhoneConfigured,
    required this.managePhoneMissing,
    required this.editorNewTitle,
    required this.editorEditTitle,
    required this.editorName,
    required this.editorNameHint,
    required this.editorType,
    required this.editorTypeCard,
    required this.editorTypeFolder,
    required this.editorTypeEmergency,
    required this.editorParent,
    required this.editorRoot,
    required this.editorCompose,
    required this.editorComposeHelp,
    required this.editorTelephone,
    required this.editorTelephoneHint,
    required this.editorTelephoneHelp,
    required this.editorAlarm,
    required this.editorAlarmHint,
    required this.editorAlarmHelp,
    required this.editorAlarmInvalid,
    required this.editorCustomLabels,
    required this.editorCustomLabelPt,
    required this.editorCustomLabelEn,
    required this.editorCustomLabelEs,
    required this.editorCustomLabelsHelp,
    required this.editorMedia,
    required this.editorImage,
    required this.editorImageHint,
    required this.editorImageHelp,
    required this.editorAudio,
    required this.editorAudioHint,
    required this.editorAudioHelp,
    required this.editorSave,
    required this.editorLoadError,
    required this.editorNotFound,
    required this.editorNameRequired,
    required this.languagePt,
    required this.languageEn,
    required this.languageEs,
  });

  /// Título da raiz da prancha.
  final String boardHome;

  /// Mensagem quando pasta está vazia.
  final String boardEmpty;

  /// Dica inicial da barra de frase.
  final String boardPhraseHint;

  /// Tooltip voltar.
  final String boardBack;

  /// Tooltip gerenciar itens.
  final String boardManageItems;

  /// Tooltip configurações.
  final String boardSettings;

  /// Semântica abrir pasta.
  final String boardOpenFolder;

  /// Semântica selecionar card.
  final String boardSelectCard;

  /// Semântica imagem personalizada.
  final String boardCustomImage;

  /// Snackbar telefone não configurado.
  final String boardEmergencyMissingPhone;

  /// Título da tela de configurações.
  final String settingsTitle;

  /// Seção tamanho dos cards.
  final String settingsGridSize;

  /// Proteção anti-toque.
  final String settingsDebounce;

  /// Ajuda da proteção anti-toque.
  final String settingsDebounceHelp;

  /// Seção voz.
  final String settingsVoice;

  /// Campo voz preferida.
  final String settingsVoiceName;

  /// Hint voz preferida.
  final String settingsVoiceNameHint;

  /// Ajuda voz preferida.
  final String settingsVoiceNameHelp;

  /// Rótulo velocidade de fala.
  final String settingsSpeechRate;

  /// Rótulo tom de fala.
  final String settingsSpeechPitch;

  /// Botão testar voz.
  final String settingsTestVoice;

  /// Snackbar testando voz.
  final String settingsTestingVoice;

  /// Frase usada no teste de voz.
  final String settingsTestVoicePhrase;

  /// Seção idioma.
  final String settingsLanguage;

  /// Atalhos de suporte em configurações.
  final String settingsBackupTitle;
  final String settingsBackupSubtitle;
  final String settingsPrintExportTitle;
  final String settingsPrintExportSubtitle;
  final String settingsHelpTitle;
  final String settingsPrivacyTitle;
  final String settingsDonationTitle;

  /// Erro ao carregar configurações.
  final String settingsLoadError;

  /// Opções de grade.
  final String gridAuto;
  final String gridTwo;
  final String gridThree;
  final String gridFour;
  final String gridFive;

  /// Gerenciamento.
  final String manageTitle;
  final String manageNewItem;
  final String manageNew;
  final String manageEmpty;
  final String manageLoadError;
  final String manageDelete;
  final String manageDeleteConfirmTitle;
  final String manageDeleteConfirmBody;
  final String manageCancel;
  final String manageDeleted;
  final String manageTypeFolder;
  final String manageTypeCard;
  final String manageTypePhone;
  final String manageRoot;
  final String manageParent;
  final String manageCompose;
  final String managePhoneConfigured;
  final String managePhoneMissing;

  /// Editor.
  final String editorNewTitle;
  final String editorEditTitle;
  final String editorName;
  final String editorNameHint;
  final String editorType;
  final String editorTypeCard;
  final String editorTypeFolder;
  final String editorTypeEmergency;
  final String editorParent;
  final String editorRoot;
  final String editorCompose;
  final String editorComposeHelp;
  final String editorTelephone;
  final String editorTelephoneHint;
  final String editorTelephoneHelp;
  final String editorAlarm;
  final String editorAlarmHint;
  final String editorAlarmHelp;
  final String editorAlarmInvalid;
  final String editorCustomLabels;
  final String editorCustomLabelPt;
  final String editorCustomLabelEn;
  final String editorCustomLabelEs;
  final String editorCustomLabelsHelp;
  final String editorMedia;
  final String editorImage;
  final String editorImageHint;
  final String editorImageHelp;
  final String editorAudio;
  final String editorAudioHint;
  final String editorAudioHelp;
  final String editorSave;
  final String editorLoadError;
  final String editorNotFound;
  final String editorNameRequired;

  /// Nomes dos idiomas no seletor.
  final String languagePt;
  final String languageEn;
  final String languageEs;

  /// Retorna o nome do idioma para exibição no seletor.
  String languageLabel(String code) {
    return switch (code) {
      'pt-BR' => languagePt,
      'en-US' => languageEn,
      'es-ES' => languageEs,
      _ => languagePt,
    };
  }

  /// Mensagem de telefone não configurado para um rótulo.
  String emergencyMissingPhone(String label) =>
      boardEmergencyMissingPhone.replaceAll('{label}', label);

  /// Título de confirmação de exclusão.
  String deleteConfirmTitle(String label) =>
      manageDeleteConfirmTitle.replaceAll('{label}', label);

  /// Mensagem de item excluído.
  String itemDeleted(String label) =>
      manageDeleted.replaceAll('{label}', label);

  /// Subtítulo de item no gerenciamento.
  String manageSubtitle({
    required String type,
    required String parent,
    required bool compose,
    required bool phoneConfigured,
    required bool isEmergency,
  }) {
    final buffer = StringBuffer('$type · $parent');
    if (compose) {
      buffer.write(manageCompose);
    }
    if (isEmergency) {
      buffer.write(
        phoneConfigured ? managePhoneConfigured : managePhoneMissing,
      );
    }
    return buffer.toString();
  }
}

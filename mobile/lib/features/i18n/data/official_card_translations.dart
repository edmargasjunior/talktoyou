/**
 * @file official_card_translations.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description dicionário de traduções dos cards oficiais por systemKey
 * @motivation Replicar o SYSTEM_CARDS do PWA para traduzir apenas itens oficiais sem alterar cards personalizados.
 */

import '../../../shared/domain/value_objects/language_code.dart';

/// Traduções dos cards oficiais identificados por [systemKey].
///
/// Somente itens com `isSystem` e chave conhecida são traduzidos. Cards
/// personalizados permanecem com o `label` salvo pelo usuário.
abstract final class OfficialCardTranslations {
  /// Mapa systemKey → (idioma → rótulo), alinhado ao `js/i18n.js`.
  static const _translations = <String, Map<LanguageCode, String>>{
    'want': {
      LanguageCode.ptBr: 'Eu Quero',
      LanguageCode.enUs: 'I Want',
      LanguageCode.esEs: 'Yo Quiero',
    },
    'communication': {
      LanguageCode.ptBr: 'Comunicação',
      LanguageCode.enUs: 'Communication',
      LanguageCode.esEs: 'Comunicación',
    },
    'feelings': {
      LanguageCode.ptBr: 'Como Estou',
      LanguageCode.enUs: 'How I Feel',
      LanguageCode.esEs: 'Cómo Estoy',
    },
    'food': {
      LanguageCode.ptBr: 'Comer',
      LanguageCode.enUs: 'Food',
      LanguageCode.esEs: 'Comer',
    },
    'drink': {
      LanguageCode.ptBr: 'Beber',
      LanguageCode.enUs: 'Drink',
      LanguageCode.esEs: 'Beber',
    },
    'routine': {
      LanguageCode.ptBr: 'Rotina',
      LanguageCode.enUs: 'Routine',
      LanguageCode.esEs: 'Rutina',
    },
    'sensory': {
      LanguageCode.ptBr: 'Sensorial',
      LanguageCode.enUs: 'Sensory',
      LanguageCode.esEs: 'Sensorial',
    },
    'emergency': {
      LanguageCode.ptBr: 'Emergência',
      LanguageCode.enUs: 'Emergency',
      LanguageCode.esEs: 'Emergencia',
    },
    'people': {
      LanguageCode.ptBr: 'Pessoas',
      LanguageCode.enUs: 'People',
      LanguageCode.esEs: 'Personas',
    },
    'play': {
      LanguageCode.ptBr: 'Brincar',
      LanguageCode.enUs: 'Play',
      LanguageCode.esEs: 'Jugar',
    },
    'water': {
      LanguageCode.ptBr: 'Água',
      LanguageCode.enUs: 'Water',
      LanguageCode.esEs: 'Agua',
    },
    'want_comer': {
      LanguageCode.ptBr: 'Comer',
      LanguageCode.enUs: 'Eat',
      LanguageCode.esEs: 'Comer',
    },
    'yes': {
      LanguageCode.ptBr: 'Sim',
      LanguageCode.enUs: 'Yes',
      LanguageCode.esEs: 'Sí',
    },
    'no': {
      LanguageCode.ptBr: 'Não',
      LanguageCode.enUs: 'No',
      LanguageCode.esEs: 'No',
    },
    'happy': {
      LanguageCode.ptBr: 'Feliz',
      LanguageCode.enUs: 'Happy',
      LanguageCode.esEs: 'Feliz',
    },
    'sad': {
      LanguageCode.ptBr: 'Triste',
      LanguageCode.enUs: 'Sad',
      LanguageCode.esEs: 'Triste',
    },
    'feelings_happy': {
      LanguageCode.ptBr: 'Feliz',
      LanguageCode.enUs: 'Happy',
      LanguageCode.esEs: 'Feliz',
    },
    'feelings_sad': {
      LanguageCode.ptBr: 'Triste',
      LanguageCode.enUs: 'Sad',
      LanguageCode.esEs: 'Triste',
    },
    'food_banana': {
      LanguageCode.ptBr: 'Banana',
      LanguageCode.enUs: 'Banana',
      LanguageCode.esEs: 'Banana',
    },
    'drink_suco': {
      LanguageCode.ptBr: 'Suco',
      LanguageCode.enUs: 'Juice',
      LanguageCode.esEs: 'Jugo',
    },
    'routine_acordar': {
      LanguageCode.ptBr: 'Acordar',
      LanguageCode.enUs: 'Wake up',
      LanguageCode.esEs: 'Despertar',
    },
    'sensory_barulho_alto': {
      LanguageCode.ptBr: 'Barulho alto',
      LanguageCode.enUs: 'Loud noise',
      LanguageCode.esEs: 'Ruido fuerte',
    },
    'emergency_preciso_de_ajuda': {
      LanguageCode.ptBr: 'Preciso de ajuda',
      LanguageCode.enUs: 'I need help',
      LanguageCode.esEs: 'Necesito ayuda',
    },
    'emergency_ligar_mamae': {
      LanguageCode.ptBr: 'Ligar mamãe',
      LanguageCode.enUs: 'Call mom',
      LanguageCode.esEs: 'Llamar a mamá',
    },
    'emergency_ligar_papai': {
      LanguageCode.ptBr: 'Ligar papai',
      LanguageCode.enUs: 'Call dad',
      LanguageCode.esEs: 'Llamar a papá',
    },
    'mother': {
      LanguageCode.ptBr: 'Mamãe',
      LanguageCode.enUs: 'Mom',
      LanguageCode.esEs: 'Mamá',
    },
    'father': {
      LanguageCode.ptBr: 'Papai',
      LanguageCode.enUs: 'Dad',
      LanguageCode.esEs: 'Papá',
    },
    'play_bola': {
      LanguageCode.ptBr: 'Bola',
      LanguageCode.enUs: 'Ball',
      LanguageCode.esEs: 'Pelota',
    },
  };

  /// Traduz um card oficial pelo [systemKey], ou retorna `null` se desconhecido.
  static String? translate(String? systemKey, LanguageCode language) {
    if (systemKey == null || systemKey.isEmpty) {
      return null;
    }

    final entry = _translations[systemKey];
    if (entry == null) {
      return null;
    }

    return entry[language] ?? entry[LanguageCode.ptBr];
  }

  /// Indica se [systemKey] pertence ao dicionário oficial.
  static bool isKnownSystemKey(String? systemKey) {
    return systemKey != null && _translations.containsKey(systemKey);
  }
}

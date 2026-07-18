/**
 * @file app_settings.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description agregado de preferências do usuário
 * @motivation Reunir preferências de acessibilidade da prancha em um objeto imutável e testável.
 */

import 'board_grid_size.dart';
import '../../../../shared/domain/value_objects/language_code.dart';

/// Velocidade padrão de fala herdada do PWA.
const kDefaultSpeechRate = 1.0;

/// Tom padrão de fala herdado do PWA.
const kDefaultSpeechPitch = 1.1;

/// Preferências do usuário relacionadas à prancha.
class AppSettings {
  /// Cria as preferências.
  const AppSettings({
    this.gridSize = BoardGridSize.auto,
    this.debounceEnabled = false,
    this.voiceName,
    this.speechRate = kDefaultSpeechRate,
    this.speechPitch = kDefaultSpeechPitch,
    this.language = LanguageCode.ptBr,
  });

  /// Tamanho de grade escolhido.
  final BoardGridSize gridSize;

  /// Proteção contra toques repetidos (desligada por padrão, como no PWA).
  final bool debounceEnabled;

  /// Nome da voz preferida, quando definida (`talktoyou_voice`).
  final String? voiceName;

  /// Velocidade de fala (0.5–2.0).
  final double speechRate;

  /// Tom de fala (0.5–2.0).
  final double speechPitch;

  /// Idioma do aplicativo (`talktoyou_language`).
  final LanguageCode language;

  /// Retorna uma cópia com campos alterados.
  ///
  /// [clearVoiceName] permite remover a voz preferida (voltar ao padrão).
  AppSettings copyWith({
    BoardGridSize? gridSize,
    bool? debounceEnabled,
    String? voiceName,
    bool clearVoiceName = false,
    double? speechRate,
    double? speechPitch,
    LanguageCode? language,
  }) {
    return AppSettings(
      gridSize: gridSize ?? this.gridSize,
      debounceEnabled: debounceEnabled ?? this.debounceEnabled,
      voiceName: clearVoiceName ? null : (voiceName ?? this.voiceName),
      speechRate: speechRate ?? this.speechRate,
      speechPitch: speechPitch ?? this.speechPitch,
      language: language ?? this.language,
    );
  }
}

/**
 * @file in_memory_speech_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação substituível de síntese de voz
 * @motivation Permitir comunicação por fala testável enquanto o plugin nativo de TTS aguarda desbloqueio de plugins no ambiente.
 */

import 'platform_services.dart';

/// Implementação de [SpeechService] que registra a última fala solicitada.
///
/// O ambiente atual bloqueia plugins nativos (symlink/Developer Mode), então
/// esta implementação garante o fluxo completo de comunicação (composição da
/// frase, feedback visual e testes) sem depender de `flutter_tts`. A troca pelo
/// TTS nativo ocorrerá sem alterar a UI, apenas substituindo este provider.
class InMemorySpeechService implements SpeechService {
  /// Última frase solicitada para fala.
  String? lastSpokenText;

  /// Último idioma solicitado.
  String? lastLanguageCode;

  /// Última voz solicitada.
  String? lastVoiceName;

  /// Última velocidade solicitada.
  double? lastRate;

  /// Último tom solicitado.
  double? lastPitch;

  /// Quantidade de solicitações de fala recebidas.
  int spokenCount = 0;

  @override
  Future<void> speak(
    String text, {
    String? languageCode,
    String? voiceName,
    double? rate,
    double? pitch,
  }) async {
    lastSpokenText = text;
    lastLanguageCode = languageCode;
    lastVoiceName = voiceName;
    lastRate = rate;
    lastPitch = pitch;
    spokenCount++;
  }
}

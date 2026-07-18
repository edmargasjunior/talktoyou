/**
 * @file flutter_tts_speech_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description implementação nativa de TTS
 * @motivation Substituir o stub em memória por `flutter_tts`, equivalente à Web Speech API.
 */

import 'package:flutter_tts/flutter_tts.dart';

import 'platform_services.dart';

/// Síntese de voz nativa via FlutterTts.
class FlutterTtsSpeechService implements SpeechService {
  /// Cria o serviço.
  FlutterTtsSpeechService() : _tts = FlutterTts() {
    _tts.awaitSpeakCompletion(true);
  }

  final FlutterTts _tts;

  @override
  Future<void> speak(
    String text, {
    String? languageCode,
    String? voiceName,
    double? rate,
    double? pitch,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    await _tts.stop();

    if (languageCode != null && languageCode.isNotEmpty) {
      await _tts.setLanguage(languageCode);
    }

    if (voiceName != null && voiceName.isNotEmpty) {
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (final voice in voices) {
          if (voice is Map && voice['name']?.toString() == voiceName) {
            await _tts.setVoice(Map<String, String>.from(voice));
            break;
          }
        }
      }
    }

    await _tts.setSpeechRate(rate ?? 1.0);
    await _tts.setPitch(pitch ?? 1.1);
    await _tts.speak(trimmed);
  }
}

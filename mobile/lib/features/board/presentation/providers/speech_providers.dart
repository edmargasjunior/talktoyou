/**
 * @file speech_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers de fala e estado de comunicação da prancha
 * @motivation Concentrar TTS, composição de frase e debounce anti-toque em uma camada testável e substituível.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/in_memory_speech_service.dart';
import '../../../../core/platform/platform_services.dart';
import '../../../../core/utils/clock.dart';
import '../../../../features/settings/domain/entities/app_settings.dart';
import '../../../../features/settings/presentation/providers/settings_providers.dart';
import '../../../../shared/domain/value_objects/language_code.dart';
import '../../domain/entities/board_item.dart';
import '../../domain/usecases/build_speech_sequence.dart';
import '../../domain/usecases/build_spoken_phrase.dart';
import '../../domain/usecases/resolve_spoken_label.dart';
import 'media_providers.dart';

/// Janela padrão de debounce anti-toque, herdada do PWA (1200ms).
const kDebounceWindow = Duration(milliseconds: 1200);

/// Estado de comunicação por voz da prancha.
class BoardSpeechState {
  /// Cria o estado de fala.
  const BoardSpeechState({this.phrase = '', this.isSpeaking = false});

  /// Última frase composta/falada.
  final String phrase;

  /// Indica se há fala em andamento.
  final bool isSpeaking;

  /// Retorna uma cópia com campos alterados.
  BoardSpeechState copyWith({String? phrase, bool? isSpeaking}) {
    return BoardSpeechState(
      phrase: phrase ?? this.phrase,
      isSpeaking: isSpeaking ?? this.isSpeaking,
    );
  }
}

/// Provider do serviço de fala atual.
final speechServiceProvider = Provider<SpeechService>((ref) {
  return InMemorySpeechService();
});

/// Controller de fala da prancha (composição + TTS + debounce).
final boardSpeechControllerProvider =
    NotifierProvider<BoardSpeechController, BoardSpeechState>(
      BoardSpeechController.new,
    );

/// Notifier que orquestra a fala ao interagir com cards.
class BoardSpeechController extends Notifier<BoardSpeechState> {
  final BuildSpeechSequence _buildSequence = BuildSpeechSequence();
  final BuildSpokenPhrase _buildPhrase = BuildSpokenPhrase();
  final ResolveSpokenLabel _resolveSpokenLabel = ResolveSpokenLabel();

  DateTime? _lastAcceptedAt;

  @override
  BoardSpeechState build() => const BoardSpeechState();

  bool _shouldDebounce({required bool debounceEnabled}) {
    if (!debounceEnabled) {
      return false;
    }

    final now = ref.read(clockProvider)();
    final last = _lastAcceptedAt;

    if (last != null && now.difference(last) < kDebounceWindow) {
      return true;
    }

    _lastAcceptedAt = now;
    return false;
  }

  /// Fala um item, compondo com a pasta pai quando `composeMode` estiver ativo.
  Future<String> speakItem({
    BoardItem? parent,
    required BoardItem item,
    bool debounceEnabled = false,
    LanguageCode language = LanguageCode.ptBr,
  }) async {
    if (_shouldDebounce(debounceEnabled: debounceEnabled)) {
      return '';
    }

    final sequence = _buildSequence(parent: parent, item: item);
    final phrase = _buildPhrase(sequence, language: language);

    if (phrase.isEmpty) {
      return '';
    }

    state = state.copyWith(phrase: phrase, isSpeaking: true);

    try {
      final voice =
          ref.read(settingsControllerProvider).value ?? const AppSettings();
      final speech = ref.read(speechServiceProvider);
      final customAudio = ref.read(customAudioServiceProvider);
      final allWithoutCustomAudio = sequence.every(
        (part) => part.audioPath == null || part.audioPath!.trim().isEmpty,
      );

      if (allWithoutCustomAudio) {
        await speech.speak(
          phrase,
          languageCode: language.value,
          voiceName: voice.voiceName,
          rate: voice.speechRate,
          pitch: voice.speechPitch,
        );
      } else {
        for (final part in sequence) {
          final spoken = _resolveSpokenLabel(part, language: language);
          final audioPath = part.audioPath?.trim();

          if (audioPath != null && audioPath.isNotEmpty) {
            try {
              await customAudio.play(audioPath);
              continue;
            } catch (_) {
              // Fallback para TTS, como no PWA.
            }
          }

          if (spoken.isNotEmpty) {
            await speech.speak(
              spoken,
              languageCode: language.value,
              voiceName: voice.voiceName,
              rate: voice.speechRate,
              pitch: voice.speechPitch,
            );
          }
        }
      }
    } finally {
      state = state.copyWith(isSpeaking: false);
    }

    return phrase;
  }
}

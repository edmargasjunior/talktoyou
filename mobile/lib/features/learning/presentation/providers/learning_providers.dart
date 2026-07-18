/**
 * @file learning_providers.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description providers e controller do módulo Aprender
 * @motivation Implementar a máquina CONFIG → PLAYING → SUCCESS com persistência do toggle.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/preferences_repository.dart';
import '../../../../shared/domain/value_objects/language_code.dart';
import '../../../board/domain/entities/board_item.dart';
import '../../../board/presentation/providers/board_providers.dart';
import '../../../board/presentation/providers/speech_providers.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/entities/learning_challenge.dart';
import '../../domain/entities/learning_phase.dart';
import '../../domain/usecases/build_learning_challenge.dart';

/// Chaves de preferências do módulo Aprender.
abstract final class LearningKeys {
  /// Toggle do módulo Aprender, herdado do PWA.
  static const enabled = 'talktoyou_learning_enabled';

  /// Última pasta selecionada no módulo Aprender.
  static const selectedFolder = 'selected_learning_folder';
}

/// Resultado de clique no tabuleiro do Aprender.
enum LearningTapResult {
  /// Clique ignorado.
  ignored,

  /// Errou a sequência.
  error,

  /// Acertou etapa parcial.
  cont,

  /// Completou sequência.
  success,
}

/// Estado do módulo Aprender.
class LearningState {
  /// Cria o estado.
  const LearningState({
    this.enabled = false,
    this.phase = LearningPhase.config,
    this.selectedFolderId,
    this.challenge,
    this.userSequence = const [],
    this.message = '',
    this.busy = false,
  });

  /// Módulo ativado.
  final bool enabled;

  /// Fase atual.
  final LearningPhase phase;

  /// Pasta selecionada.
  final int? selectedFolderId;

  /// Desafio ativo.
  final LearningChallenge? challenge;

  /// Sequência tocada pelo usuário.
  final List<int> userSequence;

  /// Mensagem de feedback.
  final String message;

  /// Indica ação assíncrona em andamento.
  final bool busy;

  /// Cópia alterada.
  LearningState copyWith({
    bool? enabled,
    LearningPhase? phase,
    int? selectedFolderId,
    bool clearSelectedFolder = false,
    LearningChallenge? challenge,
    bool clearChallenge = false,
    List<int>? userSequence,
    String? message,
    bool? busy,
  }) {
    return LearningState(
      enabled: enabled ?? this.enabled,
      phase: phase ?? this.phase,
      selectedFolderId: clearSelectedFolder
          ? null
          : (selectedFolderId ?? this.selectedFolderId),
      challenge: clearChallenge ? null : (challenge ?? this.challenge),
      userSequence: userSequence ?? this.userSequence,
      message: message ?? this.message,
      busy: busy ?? this.busy,
    );
  }
}

/// Controller do módulo Aprender.
final learningControllerProvider =
    AsyncNotifierProvider<LearningController, LearningState>(
      LearningController.new,
    );

/// Notifier que controla configuração, desafio e validação.
class LearningController extends AsyncNotifier<LearningState> {
  PreferencesRepository get _prefs => ref.read(preferencesRepositoryProvider);

  @override
  Future<LearningState> build() async {
    final enabled = await _prefs.readBool(LearningKeys.enabled) ?? false;
    final folder = int.tryParse(
      await _prefs.readString(LearningKeys.selectedFolder) ?? '',
    );

    return LearningState(enabled: enabled, selectedFolderId: folder);
  }

  /// Ativa/desativa o módulo.
  Future<void> setEnabled(bool enabled) async {
    await _prefs.writeBool(LearningKeys.enabled, enabled);
    final current = state.value ?? const LearningState();
    state = AsyncData(current.copyWith(enabled: enabled));
  }

  /// Seleciona pasta para o desafio.
  Future<void> selectFolder(int? folderId) async {
    if (folderId == null) {
      await _prefs.remove(LearningKeys.selectedFolder);
    } else {
      await _prefs.writeString(LearningKeys.selectedFolder, '$folderId');
    }

    final current = state.value ?? const LearningState();
    state = AsyncData(
      current.copyWith(
        selectedFolderId: folderId,
        clearSelectedFolder: folderId == null,
        clearChallenge: true,
        phase: LearningPhase.config,
        userSequence: const [],
        message: '',
      ),
    );
  }

  /// Inicia desafio para a pasta selecionada.
  Future<void> startGame() async {
    final current = state.value ?? const LearningState();
    final folderId = current.selectedFolderId;

    if (folderId == null) {
      state = AsyncData(current.copyWith(message: 'Selecione uma categoria.'));
      return;
    }

    state = AsyncData(current.copyWith(busy: true, message: ''));

    try {
      final repository = ref.read(boardRepositoryProvider);
      final parent = await repository.getById(folderId);

      if (parent == null || !parent.isFolder) {
        state = AsyncData(
          current.copyWith(busy: false, message: 'Selecione uma categoria.'),
        );
        return;
      }

      final children = await repository.getChildren(folderId);

      if (children.where((item) => !item.isFolder).isEmpty) {
        state = AsyncData(
          current.copyWith(
            busy: false,
            message: 'Esta categoria não tem cards.',
          ),
        );
        return;
      }

      final settings =
          ref.read(settingsControllerProvider).value ?? const AppSettings();
      final allItems = await repository.getAll();
      final challenge = BuildLearningChallenge()(
        parentFolder: parent,
        childCards: children,
        allItems: allItems,
        language: settings.language,
      );

      state = AsyncData(
        current.copyWith(
          phase: LearningPhase.playing,
          challenge: challenge,
          userSequence: const [],
          message: challenge.instruction,
          busy: false,
        ),
      );

      await _speakSequence(challenge.correctSequence, settings.language);
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          busy: false,
          message: 'Não foi possível iniciar o jogo.',
        ),
      );
    }
  }

  /// Valida clique em um card do tabuleiro.
  Future<LearningTapResult> tapCard(BoardItem item) async {
    final current = state.value ?? const LearningState();
    final challenge = current.challenge;

    if (current.phase != LearningPhase.playing || challenge == null) {
      return LearningTapResult.ignored;
    }

    final settings =
        ref.read(settingsControllerProvider).value ?? const AppSettings();
    await ref
        .read(boardSpeechControllerProvider.notifier)
        .speakItem(item: item, language: settings.language);

    final stepIndex = current.userSequence.length;
    final expectedId = challenge.correctSequenceIds[stepIndex];

    if (item.id != expectedId) {
      state = AsyncData(
        current.copyWith(
          userSequence: const [],
          message: 'Vamos tentar de novo.',
        ),
      );
      await _speakLabel('Vamos tentar de novo.', settings.language);
      return LearningTapResult.error;
    }

    final nextSequence = [...current.userSequence, item.id];

    if (nextSequence.length < challenge.correctSequenceIds.length) {
      state = AsyncData(
        current.copyWith(userSequence: nextSequence, message: 'Continue'),
      );
      return LearningTapResult.cont;
    }

    state = AsyncData(
      current.copyWith(
        phase: LearningPhase.success,
        userSequence: nextSequence,
        message: 'Muito bem!',
      ),
    );
    await _speakLabel('Muito bem!', settings.language);
    return LearningTapResult.success;
  }

  /// Volta para a configuração.
  void resetGame() {
    final current = state.value ?? const LearningState();
    state = AsyncData(
      current.copyWith(
        phase: LearningPhase.config,
        clearChallenge: true,
        userSequence: const [],
        message: '',
      ),
    );
  }

  Future<void> _speakSequence(
    List<BoardItem> sequence,
    LanguageCode language,
  ) async {
    for (final item in sequence) {
      await ref
          .read(boardSpeechControllerProvider.notifier)
          .speakItem(item: item, language: language);
    }
  }

  Future<void> _speakLabel(String label, LanguageCode language) async {
    await ref
        .read(speechServiceProvider)
        .speak(label, languageCode: language.value);
  }
}

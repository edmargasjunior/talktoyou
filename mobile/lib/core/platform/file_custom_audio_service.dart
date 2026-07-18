/**
 * @file file_custom_audio_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description reprodução de áudio personalizado salvo localmente
 * @motivation Substituir o stub em memória por reprodução real de arquivos do card.
 */

import 'dart:io';

import 'package:audioplayers/audioplayers.dart';

import 'media_services.dart';

/// Reproduz áudios gravados pelo usuário a partir de caminho local.
class FileCustomAudioService implements CustomAudioService {
  /// Cria o serviço.
  FileCustomAudioService() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> play(String audioPath) async {
    final reference = audioPath.trim();
    if (reference.isEmpty) {
      return;
    }

    await _player.stop();

    if (reference.startsWith('data:')) {
      throw UnsupportedError(
        'Áudio em data URL ainda não suportado no mobile nativo.',
      );
    }

    final file = File(reference);
    if (!file.existsSync()) {
      throw StateError('Arquivo de áudio não encontrado: $reference');
    }

    await _player.play(DeviceFileSource(reference));
    await _player.onPlayerComplete.first;
  }

  /// Libera recursos do player.
  Future<void> dispose() => _player.dispose();
}

/**
 * @file native_audio_recording_service.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description gravação de áudio personalizado para cards
 * @motivation Substituir o fluxo MediaRecorder do PWA no editor nativo.
 */

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Serviço de gravação de áudio personalizado.
class NativeAudioRecordingService {
  /// Cria o serviço.
  NativeAudioRecordingService() : _recorder = AudioRecorder();

  final AudioRecorder _recorder;
  String? _currentPath;

  /// Indica se há gravação em andamento.
  Future<bool> get isRecording => _recorder.isRecording();

  /// Inicia gravação em arquivo privado do app.
  Future<void> start() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw StateError('Permissão de microfone negada.');
    }

    final directory = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(directory.path, 'talktoyou', 'audio'));
    if (!audioDir.existsSync()) {
      await audioDir.create(recursive: true);
    }

    _currentPath = p.join(
      audioDir.path,
      'card_audio_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: _currentPath!,
    );
  }

  /// Finaliza a gravação e retorna o caminho salvo.
  Future<String?> stop() async {
    final path = await _recorder.stop();
    return path ?? _currentPath;
  }

  /// Cancela gravação em andamento.
  Future<void> cancel() async {
    final path = await _recorder.stop();
    if (path != null) {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    }
    _currentPath = null;
  }

  /// Libera recursos do gravador.
  Future<void> dispose() => _recorder.dispose();
}

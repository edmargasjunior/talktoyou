/**
 * @file fake_app_media_storage.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description fake de armazenamento de mídia para testes
 * @motivation Validar reset total sem depender de path_provider em testes unitários.
 */

import 'dart:io';

import 'package:talk_to_you_mobile/core/storage/app_media_storage.dart';

/// Implementação em memória/diretório temporário para testes.
class FakeAppMediaStorage implements AppMediaStorage {
  Directory? _directory;

  @override
  Future<Directory> userMediaDirectory() async {
    _directory ??= await Directory.systemTemp.createTemp('talktoyou_media_');
    return _directory!;
  }

  @override
  Future<void> deleteAllUserMedia() async {
    final dir = _directory;

    if (dir != null && await dir.exists()) {
      await dir.delete(recursive: true);
      _directory = null;
    }
  }
}

/**
 * @file path_provider_media_storage.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description armazenamento privado de mídia via path_provider
 * @motivation Persistir imagens/áudios no escopo privado do app sem permissões amplas.
 */

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_media_storage.dart';

/// Implementação de [AppMediaStorage] com diretório de documentos do app.
class PathProviderMediaStorage implements AppMediaStorage {
  @override
  Future<Directory> userMediaDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'user_media'));

    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    return dir;
  }

  @override
  Future<void> deleteAllUserMedia() async {
    final dir = await userMediaDirectory();

    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}

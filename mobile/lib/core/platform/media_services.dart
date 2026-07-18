/**
 * @file media_services.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description contratos de mídia personalizada
 * @motivation Isolar câmera/galeria/microfone/reprodução para que a Sprint 5 seja testável e substituível por plugins nativos.
 */

/// Porta para preparo/otimização de imagem personalizada.
abstract interface class ImageMediaService {
  /// Recebe uma referência bruta e retorna a referência otimizada para salvar.
  Future<String?> optimizeImageReference(String? rawReference);
}

/// Porta para reprodução de áudio personalizado.
abstract interface class CustomAudioService {
  /// Reproduz o áudio salvo no caminho/referência informado.
  Future<void> play(String audioPath);
}

/// Implementação substituível de otimização de imagem.
///
/// Enquanto câmera/galeria aguardam plugins nativos, esta implementação aplica
/// normalização segura (trim e vazio como nulo). O serviço nativo futuro fará
/// cópia para storage local, resize e compressão sem alterar domínio/UI.
class InMemoryImageMediaService implements ImageMediaService {
  @override
  Future<String?> optimizeImageReference(String? rawReference) async {
    final reference = rawReference?.trim();

    if (reference == null || reference.isEmpty) {
      return null;
    }

    return reference;
  }
}

/// Implementação substituível de reprodução de áudio.
class InMemoryCustomAudioService implements CustomAudioService {
  /// Último áudio solicitado para reprodução.
  String? lastPlayedAudioPath;

  /// Quantidade de reproduções solicitadas.
  int playedCount = 0;

  @override
  Future<void> play(String audioPath) async {
    lastPlayedAudioPath = audioPath;
    playedCount++;
  }
}

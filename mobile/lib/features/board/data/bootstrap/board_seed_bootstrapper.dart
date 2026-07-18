/**
 * @file board_seed_bootstrapper.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description inicialização do seed oficial no SQLite
 * @motivation Garantir sincronização versionada do vocabulário oficial sem travar a UI.
 */

import '../../../../core/storage/preferences_repository.dart';
import '../../../../core/version/talk_to_you_versions.dart';
import '../datasources/board_local_data_source.dart';
import '../seed/official_seed_catalog.dart';
import 'system_seed_synchronizer.dart';

/// Chave persistida com a versão do seed aplicada localmente.
abstract final class SeedBootstrapKeys {
  /// Versão do seed oficial já aplicada no dispositivo.
  static const appliedSeedVersion = 'talktoyou_applied_seed_version';

  /// Chave legada compatível com o PWA.
  static const legacyInstalledSeedVersion = 'installed_seed_version';
}

/// Garante que o banco local contenha o seed oficial quando necessário.
class BoardSeedBootstrapper {
  /// Cria o bootstrapper.
  const BoardSeedBootstrapper({
    required BoardLocalDataSource localDataSource,
    required PreferencesRepository preferences,
  }) : _localDataSource = localDataSource,
       _preferences = preferences;

  final BoardLocalDataSource _localDataSource;
  final PreferencesRepository _preferences;

  /// Sincroniza o seed quando a versão mudou ou o catálogo está incompleto.
  Future<void> ensureSeeded() async {
    final catalog = await OfficialSeedCatalog.load();
    final installedVersion =
        await _preferences.readString(SeedBootstrapKeys.appliedSeedVersion) ??
        await _preferences.readString(
          SeedBootstrapKeys.legacyInstalledSeedVersion,
        );
    final systemCount = await _localDataSource.countSystemItems();
    final needsSync =
        installedVersion != TalkToYouVersions.seedVersion ||
        systemCount < catalog.items.length;

    if (!needsSync) {
      return;
    }

    await SystemSeedSynchronizer(
      localDataSource: _localDataSource,
      catalog: catalog,
    ).sync();

    await _preferences.writeString(
      SeedBootstrapKeys.appliedSeedVersion,
      TalkToYouVersions.seedVersion,
    );
    await _preferences.writeString(
      SeedBootstrapKeys.legacyInstalledSeedVersion,
      TalkToYouVersions.seedVersion,
    );
  }
}

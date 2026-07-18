/**
 * @file official_seed_catalog.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description catálogo versionado do seed oficial
 * @motivation Carregar os cards oficiais exportados do PWA sem duplicar manualmente em Dart.
 */

import 'dart:convert';

import 'package:flutter/services.dart';

import 'official_seed_definition.dart';

/// Catálogo versionado dos itens oficiais do TalkToYou.
class OfficialSeedCatalog {
  /// Cria o catálogo.
  const OfficialSeedCatalog({
    required this.version,
    required this.items,
  });

  /// Versão do seed (`SEED_VERSION` do PWA).
  final String version;

  /// Itens oficiais exportados.
  final List<OfficialSeedDefinition> items;

  /// Carrega o JSON empacotado no app.
  static Future<OfficialSeedCatalog> load() async {
    final raw = await rootBundle.loadString('assets/seed/official_seed.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final items = (decoded['items'] as List<dynamic>)
        .map(
          (entry) =>
              OfficialSeedDefinition.fromJson(entry as Map<String, dynamic>),
        )
        .toList();

    return OfficialSeedCatalog(
      version: decoded['version'] as String? ?? '1.0.1',
      items: items,
    );
  }
}

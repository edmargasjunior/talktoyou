/**
 * @file main.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description ponto de entrada do aplicativo Flutter isolado do PWA original
 * @motivation Exibir a splash imediatamente e inicializar persistência em segundo plano.
 */

import 'package:flutter/material.dart';

import 'app/bootstrap_app.dart';

/// Inicializa o TalkToYou Mobile.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BootstrapApp());
}

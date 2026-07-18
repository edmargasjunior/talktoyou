/**
 * @file bootstrap_error_app.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description tela de falha controlada no bootstrap
 * @motivation Evitar iniciar o app em estado inconsistente quando o banco local falhar.
 */

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// App mínimo exibido quando o bootstrap falha.
class BootstrapErrorApp extends StatelessWidget {
  /// Cria a tela de erro.
  const BootstrapErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TalkToYouAppTheme.light(),
      themeMode: ThemeMode.light,
      home: const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Não foi possível iniciar o armazenamento local. '
                'Reinicie o aplicativo ou reinstale-o se o problema persistir.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

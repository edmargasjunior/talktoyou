/**
 * @file backup_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget do fluxo de backup
 * @motivation Validar acesso, exportação e importação básica pela UI.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('abre backup a partir das configurações', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Backup e restauração'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Backup e restauração'));
    await tester.pumpAndSettle();

    expect(find.text('Exportar backup'), findsOneWidget);
    expect(find.text('Importar backup'), findsOneWidget);
    expect(find.text('Limpeza de dados'), findsOneWidget);
  });

  testWidgets('exporta JSON v3 pela tela de backup', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Backup e restauração'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Backup e restauração'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Exportar JSON v3'));
    await tester.pumpAndSettle();

    expect(find.text('JSON exportado'), findsOneWidget);
    expect(find.textContaining('"app": "TalkToYou"'), findsOneWidget);
  });

  testWidgets('mostra erro ao tentar importar JSON inválido', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Backup e restauração'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Backup e restauração'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'JSON de backup'),
      '{invalid',
    );
    await tester.tap(find.text('Importar JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importar'));
    await tester.pumpAndSettle();

    expect(find.text('Arquivo inválido ou corrompido.'), findsOneWidget);
  });
}

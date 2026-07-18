/**
 * @file learning_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget do módulo Aprender
 * @motivation Validar acesso e fluxo visual mínimo da experiência nativa.
 */

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('abre Aprender e inicia desafio', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Aprender'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Aprender'));
    await tester.pumpAndSettle();

    expect(find.text('Ativar Aprender'), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eu Quero').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar jogo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Monte a frase:'), findsOneWidget);
    expect(find.textContaining('Progresso:'), findsOneWidget);
  });
}

/**
 * @file board_communication_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget da comunicação por voz e configurações
 * @motivation Validar composição visível da frase e o acesso à tela de configurações a partir da prancha.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('mostra dica inicial na barra de frase', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    expect(find.text('Toque nos cards para montar uma frase.'), findsOneWidget);
  });

  testWidgets('toque em card compõe e exibe a frase falada', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('EU QUERO'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ÁGUA'));
    await tester.pumpAndSettle();

    expect(find.text('Eu Quero Água'), findsOneWidget);
  });

  testWidgets('abre a tela de configurações pela prancha', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Idioma do aplicativo'), findsOneWidget);
    expect(find.text('Tamanho dos cards'), findsOneWidget);
  });
}

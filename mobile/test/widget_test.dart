/**
 * @file widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget da prancha mobile
 * @motivation Validar que o app inicial renderiza a pré-carga oficial e navega entre pastas.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('renderiza pastas oficiais na raiz', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('EU QUERO'), findsOneWidget);
    expect(find.text('COMUNICAÇÃO'), findsOneWidget);
    expect(find.text('EMERGÊNCIA'), findsOneWidget);
  });

  testWidgets('entra e volta de uma pasta oficial', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('EU QUERO'));
    await tester.pumpAndSettle();

    expect(find.text('Eu Quero'), findsOneWidget);
    expect(find.text('ÁGUA'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('EU QUERO'), findsOneWidget);
  });
}

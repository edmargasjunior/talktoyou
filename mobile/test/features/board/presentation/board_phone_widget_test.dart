/**
 * @file board_phone_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget do fluxo de telefone/emergência
 * @motivation Validar o campo de telefone no editor e o aviso quando o número não está configurado.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';

void main() {
  testWidgets('editor mostra campo de telefone para tipo emergência', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Gerenciar itens'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Novo item'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Card'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Telefone / Emergência').last);
    await tester.pumpAndSettle();

    expect(find.text('Telefone (discagem)'), findsOneWidget);
  });

  testWidgets('card de emergência sem número avisa o usuário', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TalkToYouApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('EMERGÊNCIA'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('LIGAR MAMÃE'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ligar mamãe: telefone ainda não configurado.'),
      findsOneWidget,
    );
  });
}

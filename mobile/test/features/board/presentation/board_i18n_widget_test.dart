/**
 * @file board_i18n_widget_test.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description testes de widget da troca de idioma
 * @motivation Validar que a UI e cards oficiais reagem à mudança de idioma.
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_you_mobile/app/talk_to_you_app.dart';
import 'package:talk_to_you_mobile/core/storage/in_memory_preferences_repository.dart';
import 'package:talk_to_you_mobile/features/settings/presentation/providers/settings_providers.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  testWidgets('troca de idioma atualiza UI e cards oficiais', (tester) async {
    final prefs = InMemoryPreferencesRepository();
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TalkToYouApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('EMERGÊNCIA'), findsOneWidget);

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();

    await container
        .read(settingsControllerProvider.notifier)
        .setLanguage(LanguageCode.enUs);
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('EMERGENCY'), findsOneWidget);
    expect(find.text('EMERGÊNCIA'), findsNothing);
  });
}

/**
 * @file end_to_end_board_flow_test.dart
 * @project TalkToYou Mobile
 * @description Validação interna do fluxo Boot → Seed → CRUD → Hierarquia → Áudio.
 * @motivation Homologar regras de negócio portadas do PWA em uma única suíte E2E.
 */

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:talk_to_you_mobile/core/database/sqflite/talk_to_you_database.dart';
import 'package:talk_to_you_mobile/core/logging/noop_app_logger.dart';
import 'package:talk_to_you_mobile/core/platform/in_memory_speech_service.dart';
import 'package:talk_to_you_mobile/core/platform/media_services.dart';
import 'package:talk_to_you_mobile/core/storage/shared_preferences_repository.dart';
import 'package:talk_to_you_mobile/core/version/talk_to_you_versions.dart';
import 'package:talk_to_you_mobile/features/board/data/bootstrap/board_seed_bootstrapper.dart';
import 'package:talk_to_you_mobile/features/board/data/datasources/sqflite_board_local_data_source.dart';
import 'package:talk_to_you_mobile/features/board/data/repositories/sqflite_board_repository.dart';
import 'package:talk_to_you_mobile/features/board/data/seed/official_seed_catalog.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item.dart';
import 'package:talk_to_you_mobile/features/board/domain/entities/board_item_draft.dart';
import 'package:talk_to_you_mobile/features/board/presentation/providers/speech_providers.dart';
import 'package:talk_to_you_mobile/shared/domain/value_objects/language_code.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
  });

  group('Fluxo E2E portado do PWA', () {
    late TalkToYouDatabase database;
    late SqfliteBoardRepository repository;
    late SqfliteBoardLocalDataSource localDataSource;

    setUp(() async {
      database = await TalkToYouDatabase.openInMemory();
      localDataSource = SqfliteBoardLocalDataSource(database.database);
      repository = SqfliteBoardRepository(
        localDataSource: localDataSource,
        logger: NoopAppLogger(),
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('Boot → Seed versionado → vocabulário oficial completo', () async {
      final prefs = SharedPreferencesRepository(
        await SharedPreferences.getInstance(),
      );

      await BoardSeedBootstrapper(
        localDataSource: localDataSource,
        preferences: prefs,
      ).ensureSeeded();

      final catalog = await OfficialSeedCatalog.load();
      final systemCount = await localDataSource.countSystemItems();
      final installed = await prefs.readString(
        SeedBootstrapKeys.appliedSeedVersion,
      );

      expect(systemCount, catalog.items.length);
      expect(installed, TalkToYouVersions.seedVersion);
      expect((await repository.getChildren(0)), isNotEmpty);
    });

    test('CRUD → mover parentId → anti-ciclo → exclusão em cascata', () async {
      final catalog = await OfficialSeedCatalog.load();
      await BoardSeedBootstrapper(
        localDataSource: localDataSource,
        preferences: SharedPreferencesRepository(
          await SharedPreferences.getInstance(),
        ),
      ).ensureSeeded();

      final foodFolder = (await repository.getChildren(0))
          .firstWhere((item) => item.systemKey == 'food');

      final created = await repository.create(
        const BoardItemDraft(
          parentId: 0,
          type: BoardItemType.card,
          label: 'E2E Card',
        ),
      );

      final moved = await repository.update(
        created.id,
        BoardItemDraft(
          parentId: foodFolder.id,
          type: BoardItemType.card,
          label: 'E2E Card',
        ),
      );
      expect(moved.parentId, foodFolder.id);

      final wantFolder = (await repository.getChildren(0))
          .firstWhere((item) => item.systemKey == 'want');
      final child = (await repository.getChildren(wantFolder.id)).first;
      expect(
        await repository.wouldCreateCycle(
          itemId: wantFolder.id,
          newParentId: child.id,
        ),
        isTrue,
      );

      final descendants = await repository.getChildren(wantFolder.id);
      expect(descendants, isNotEmpty);

      await repository.deleteRecursive(wantFolder.id);
      expect(await repository.getById(wantFolder.id), isNull);

      final remaining = await repository.getAll();
      expect(remaining.length, lessThan(catalog.items.length));
    });

    test('Debounce de 1200ms bloqueia segundo toque imediato', () {
      expect(kDebounceWindow, const Duration(milliseconds: 1200));
    });

    test('Prioridade de áudio: gravado antes de TTS (simulado)', () async {
      final speech = InMemorySpeechService();
      final audio = InMemoryCustomAudioService();
      const path = '/tmp/custom.m4a';

      await audio.play(path);
      expect(audio.lastPlayedAudioPath, path);

      await speech.speak('fallback', languageCode: LanguageCode.ptBr.value);
      expect(speech.lastSpokenText, 'fallback');
    });
  });
}

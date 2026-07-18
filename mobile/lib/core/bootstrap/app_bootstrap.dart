/**
 * @file app_bootstrap.dart
 * @project TalkToYou Mobile - Aplicativo de Comunicação Alternativa e Aumentativa (CAA)
 * @author Edmar Geraldo Almeida de Souza Junior
 * @institution Universidade Federal de Minas Gerais (UFMG)
 * @year 2026
 * @description inicialização assíncrona de persistência e seed
 * @motivation Permitir exibir a splash enquanto SQLite e preferências são preparados, como no PWA.
 */

import 'package:shared_preferences/shared_preferences.dart';

import '../database/sqflite/sqflite_initializer.dart';
import '../database/sqflite/talk_to_you_database.dart';
import '../logging/debug_app_logger.dart';
import '../platform/file_custom_audio_service.dart';
import '../platform/flutter_tts_speech_service.dart';
import '../platform/media_services.dart';
import '../platform/native_image_media_service.dart';
import '../platform/platform_services.dart';
import '../storage/preferences_repository.dart';
import '../storage/shared_preferences_repository.dart';
import '../../features/board/data/bootstrap/board_seed_bootstrapper.dart';
import '../../features/board/data/datasources/sqflite_board_local_data_source.dart';
import '../../features/board/data/repositories/sqflite_board_repository.dart';
import '../../features/board/domain/repositories/board_repository.dart';

/// Resultado da inicialização nativa do app.
class AppBootstrapResult {
  /// Cria o resultado do bootstrap.
  const AppBootstrapResult({
    required this.logger,
    required this.boardRepository,
    required this.preferencesRepository,
    required this.speechService,
    required this.customAudioService,
    required this.imageMediaService,
  });

  /// Logger de diagnóstico.
  final DebugAppLogger logger;

  /// Repositório SQLite da prancha.
  final BoardRepository boardRepository;

  /// Repositório de preferências.
  final PreferencesRepository preferencesRepository;

  /// Serviço de TTS nativo.
  final SpeechService speechService;

  /// Serviço de áudio personalizado.
  final CustomAudioService customAudioService;

  /// Serviço de imagem nativo.
  final NativeImageMediaService imageMediaService;
}

/// Prepara banco local, preferências e seed oficial.
Future<AppBootstrapResult> runAppBootstrap() async {
  await initializeSqflite();

  final logger = DebugAppLogger();
  final database = await TalkToYouDatabase.open();
  final sharedPreferences = await SharedPreferences.getInstance();
  final preferencesRepository = SharedPreferencesRepository(sharedPreferences);

  final boardLocalDataSource = SqfliteBoardLocalDataSource(database.database);
  final boardRepository = SqfliteBoardRepository(
    localDataSource: boardLocalDataSource,
    logger: logger,
  );

  final speechService = FlutterTtsSpeechService();
  final customAudioService = FileCustomAudioService();
  final imageMediaService = NativeImageMediaService();

  await BoardSeedBootstrapper(
    localDataSource: boardLocalDataSource,
    preferences: preferencesRepository,
  ).ensureSeeded();

  return AppBootstrapResult(
    logger: logger,
    boardRepository: boardRepository,
    preferencesRepository: preferencesRepository,
    speechService: speechService,
    customAudioService: customAudioService,
    imageMediaService: imageMediaService,
  );
}

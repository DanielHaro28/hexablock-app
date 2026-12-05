import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart' show HttpClientAdapter;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../adapters/gateways/api_client.dart';
import '../adapters/gateways/http_level_gateway.dart';
import '../adapters/metrics/log_metrics.dart';
import '../adapters/presentation/settings/settings_cubit.dart';
import '../frameworks/audio/app_sounds.dart';
import '../frameworks/audio/audio_device.dart';
import '../frameworks/audio/audio_facade.dart';
import '../frameworks/audio/audioplayers_device.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/audio/sound_id.dart';
import '../frameworks/network/dio_api_client.dart';
import '../frameworks/network/offline_api_client.dart';
import '../frameworks/persistence/app_database.dart';
import '../frameworks/persistence/asset_level_reader.dart';
import '../frameworks/persistence/drift_level_repository.dart';
import '../frameworks/persistence/drift_profile_repository.dart';
import '../frameworks/persistence/drift_progress_repository.dart';
import '../frameworks/persistence/drift_unit_of_work.dart';
import '../frameworks/platform/platform_logger.dart';
import '../frameworks/platform/prefs_settings_repository.dart';
import '../frameworks/platform/system_clock.dart';
import '../frameworks/platform/system_delay.dart';
import '../frameworks/ui/board/hex_layout.dart';
import '../frameworks/ui/navigation/app_navigator.dart';
import 'api_config.dart';
import 'app_pages.dart';
import 'game_launcher.dart';
import 'game_wiring.dart';
import 'hexa_lines_module.dart';
import 'hexa_merge_module.dart';
import 'hexa_sort_module.dart';
import 'registries.dart';
import 'sort_level_validator.dart';
import 'topology_entry.dart';

export 'game_launcher.dart' show SeedSource, defaultTopology, openGame;

/// Registers what the app needs at startup in [getIt] (ARQ-03 §6): the
/// topologies with their layouts, the clock, the log ([logger], by default
/// a [PlatformLogger]), the metrics and the [AspectChain] that wraps every
/// use case (D-161, D-163), the Drift database and its repositories
/// (`IProfileRepository`, `IProgressRepository`), the [levels] (by
/// default, the ones bundled in [bundle] and the ones downloaded into the
/// database, D-202), the settings in the preferences of the device
/// ([preferences], by default the platform's) and their [SettingsCubit],
/// the variant modules
/// with their configuration read from [bundle], the [newSeed] source (by
/// default, a secure random seed) and the [AppNavigator], which builds each
/// screen with `pageFor` (D-149).
///
/// It also registers the [AudioFacade] (NAV-02) over [audioDevice] (by
/// default, an [AudioplayersDevice], which creates nothing until it plays).
///
/// It also registers the download of levels (LVL-01): the [ApiClient] of
/// the API at [baseUrl] (by default `API_BASE_URL`, D-203), whose network
/// [httpAdapter] replaces in the tests; the [ILevelGateway]; the level
/// validator of each variant played by levels (D-205); and
/// `DownloadLevelsUseCase`, wrapped with its retries (`NetworkRetryPolicy`,
/// waiting with [delay], by default a [SystemDelay]) and its log
/// (`LevelDownloadDescriber`, D-200). A build without a base URL works
/// offline (`OfflineApiClient`, D-207).
///
/// The details of each use case are logged only in development builds
/// ([kDebugMode], SEC-MOB-05).
Future<void> registerDependencies(
  GetIt getIt,
  AssetBundle bundle, {
  SeedSource? newSeed,
  QueryExecutor? databaseExecutor,
  IClock? clock,
  ILogger? logger,
  SharedPreferencesAsync? preferences,
  ILevelRepository? levels,
  String baseUrl = apiBaseUrl,
  HttpClientAdapter? httpAdapter,
  IDelay? delay,
  AudioDevice? audioDevice,
}) async {
  final linesConfig = await _json(bundle, HexaLinesModule.configAsset);
  final sortConfig = await _json(bundle, HexaSortModule.configAsset);
  final mergeConfig = await _json(bundle, HexaMergeModule.configAsset);
  final IClock appClock = clock ?? SystemClock();
  final ILogger appLogger = logger ?? PlatformLogger(verbose: kDebugMode);
  final IMetrics metrics = LogMetrics(appLogger);
  final IDelay appDelay = delay ?? const SystemDelay();
  final chain = AspectChain(
    appLogger,
    metrics,
    appClock,
    verbose: kDebugMode,
    delay: appDelay,
  );
  final database = databaseExecutor == null
      ? AppDatabase.open(clock: appClock)
      : AppDatabase(databaseExecutor, clock: appClock);
  final IProfileRepository profiles = DriftProfileRepository(database);
  final IProgressRepository progress = DriftProgressRepository(database);
  final IUnitOfWork unitOfWork = DriftUnitOfWork(database);
  final ISettingsRepository settings = PrefsSettingsRepository(
    preferences ?? SharedPreferencesAsync(),
  );
  final ILevelRepository appLevels =
      levels ??
      DriftLevelRepository(database, AssetLevelReader(bundle), appClock);
  final seeds = newSeed ?? _secureSeed;
  final wiring = GameWiring(
    progress: progress,
    profiles: profiles,
    clock: appClock,
    unitOfWork: unitOfWork,
    chain: chain,
    newSeed: seeds,
  );
  final topologies = TopologyRegistry()
    ..add(const TopologyEntry(HexTopology(), HexLayout(), _hexCoord));
  final ApiClient api = baseUrl.isEmpty
      ? const OfflineApiClient()
      : DioApiClient(baseUrl, adapter: httpAdapter);
  final ILevelGateway levelGateway = HttpLevelGateway(api);
  // One validator per variant played by levels (D-205).
  final ILevelValidator levelValidator = LevelValidatorRegistry()
    ..add(HexaSortModule.id, SortLevelValidator(sortConfig, topologies));
  getIt
    ..registerSingleton<IClock>(appClock)
    ..registerSingleton<ILogger>(appLogger)
    ..registerSingleton<IMetrics>(metrics)
    ..registerSingleton<AspectChain>(chain)
    ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
    ..registerSingleton<IProfileRepository>(profiles)
    ..registerSingleton<IProgressRepository>(progress)
    ..registerSingleton<IUnitOfWork>(unitOfWork)
    ..registerSingleton<ISettingsRepository>(settings)
    ..registerSingleton(
      SettingsCubit(
        getSettings: chain.wrap(
          GetSettingsUseCase(settings),
          name: 'GetSettings',
        ),
        updateSettings: chain.wrap(
          UpdateSettingsUseCase(settings),
          name: 'UpdateSettings',
        ),
      ),
      dispose: (cubit) => cubit.close(),
    )
    ..registerSingleton(
      AudioFacade(audioDevice ?? AudioplayersDevice(), appLogger),
      dispose: (audio) => audio.dispose(),
    )
    ..registerSingleton<ILevelRepository>(appLevels)
    ..registerSingleton<ApiClient>(api, dispose: (client) => client.close())
    ..registerSingleton<ICommandService<GameKey, LevelDownload>>(
      chain.wrap(
        DownloadLevelsUseCase(levelGateway, appLevels, levelValidator),
        name: 'DownloadLevels',
        retry: const NetworkRetryPolicy(),
        describe: const LevelDownloadDescriber(),
      ),
    )
    ..registerSingleton(topologies)
    ..registerSingleton(
      VariantRegistry()
        ..add(HexaLinesModule(linesConfig, wiring))
        ..add(HexaSortModule(sortConfig, appLevels, wiring))
        ..add(HexaMergeModule(mergeConfig, wiring)),
    )
    ..registerSingleton<SeedSource>(seeds)
    ..registerSingleton(AppNavigator((route) => pageFor(getIt, route)));
}

/// Every effect the app can play, to load them at startup: the click of the
/// interface, the end of a game and what each registered variant declares
/// (D-166). The music is not one: it is started apart.
Set<SoundId> effectsOf(GetIt getIt) => {
  AppSounds.click,
  ...const CommonEventSounds().sounds,
  for (final module in getIt<VariantRegistry>().modules)
    ...module.sounds.sounds,
};

Future<Map<String, Object?>> _json(AssetBundle bundle, String asset) async =>
    switch (jsonDecode(await bundle.loadString(asset))) {
      final Map<String, Object?> json => json,
      _ => throw FormatException('expected a JSON object', asset),
    };

/// Reads a cell of a configuration or level file on hexagons: `[q, r]`
/// only (D-47). The error names no value, since a level may come from
/// outside the app (SEC-MOB-06).
HexCoord _hexCoord(List<int> cell) => switch (cell) {
  [final q, final r] => HexCoord(q, r),
  _ => throw const FormatException('expected [q, r]'),
};

int _secureSeed() => Random.secure().nextInt(Xorshift32.maxSeed + 1);

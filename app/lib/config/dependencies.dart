import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart' show HttpClientAdapter;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../adapters/gateways/api_client.dart';
import '../adapters/gateways/http_auth_gateway.dart';
import '../adapters/gateways/http_leaderboard_gateway.dart';
import '../adapters/gateways/http_level_gateway.dart';
import '../adapters/gateways/http_progress_gateway.dart';
import '../adapters/gateways/http_wallet_gateway.dart';
import '../adapters/mappers/fit_config_mapper.dart';
import '../adapters/mappers/level_mapper.dart';
import '../adapters/metrics/log_metrics.dart';
import '../adapters/presentation/avatar/avatar_cubit.dart';
import '../adapters/presentation/game/level_catalog_handoff.dart';
import '../adapters/presentation/settings/active_cell_shape.dart';
import '../adapters/presentation/settings/settings_cubit.dart';
import '../adapters/presentation/shop/shop_cubit.dart';
import '../adapters/presentation/sync/sync_cubit.dart';
import '../adapters/presentation/theme/theme_cubit.dart';
import '../adapters/presentation/wallet/wallet_cubit.dart';
import '../adapters/repositories/local_session_store.dart';
import '../adapters/repositories/local_settings_repository.dart';
import '../adapters/repositories/memory_leaderboard_cache.dart';
import '../frameworks/audio/app_sounds.dart';
import '../frameworks/audio/audio_device.dart';
import '../frameworks/audio/audio_facade.dart';
import '../frameworks/audio/audioplayers_device.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/audio/sound_id.dart';
import '../frameworks/network/dio_api_client.dart';
import '../frameworks/network/offline_api_client.dart';
import '../frameworks/persistence/app_database.dart';
import '../frameworks/persistence/asset_economy_config.dart';
import '../frameworks/persistence/asset_shop_catalog.dart';
import '../frameworks/persistence/json_asset.dart';
import '../frameworks/platform/connectivity_adapter.dart';
import '../frameworks/platform/flutter_secure_key_value_store.dart';
import '../frameworks/platform/offline_connectivity.dart';
import '../frameworks/platform/platform_logger.dart';
import '../frameworks/platform/prefs_key_value_store.dart';
import '../frameworks/platform/system_clock.dart';
import '../frameworks/platform/system_delay.dart';
import '../frameworks/ui/navigation/app_navigator.dart';
import '../frameworks/ui/topologies/hex_layout.dart';
import 'api_config.dart';
import 'app_pages.dart';
import 'device_storage.dart';
import 'forget_account_after_logout.dart';
import 'forget_ranking_after_profile_change.dart';
import 'game_catalog.dart';
import 'game_catalog_check.dart';
import 'game_launcher.dart';
import 'game_wiring.dart';
import 'hexa_fit_module.dart';
import 'hexa_lines_module.dart';
import 'hexa_merge_module.dart';
import 'hexa_sort_module.dart';
import 'pull_after_login.dart';
import 'registries.dart';
import 'reload_wallet_after_change.dart';
import 'remember_signed_in_account.dart';
import 'save_mode.dart';
import 'signed_in_account.dart';
import 'sync_after_import.dart';
import 'sync_after_save.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

export 'game_launcher.dart' show SeedSource, defaultTopology, openGame;

/// Registers what the app needs at startup in [getIt] (ARQ-03 §6): the
/// topologies with their layouts, the clock, the log ([logger], by default
/// a [PlatformLogger]), the metrics and the [AspectChain] that wraps every
/// use case (D-161, D-163), the Drift database and its repositories
/// (`IProfileRepository`, `IProgressRepository`), the [levels] (by
/// default, the ones bundled in [bundle] and the ones downloaded into the
/// database, D-202), the settings in the preferences of the device
/// ([preferences], by default the platform's) and their [SettingsCubit],
/// the account session ([sessions], by default in the secure storage of
/// the device, SEC-MOB-01), which the [ApiClient] sends (D-203), the
/// variant modules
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
/// And the sync of the progress (API-03): `SyncProgressUseCase` over the
/// `HttpProgressGateway` and the `DriftSyncOutbox`, which runs only with a
/// valid session (`SessionAspect`, D-174) and retries like the download.
/// Whether the device has a network comes from [connectivity], by default
/// the platform's through `connectivity_plus`; the [SyncCubit] hears it and
/// sends the queue when the app opens with a network and when the network
/// comes back, once `main` starts it (API-08), and each time a game saves
/// its progress (`SyncAfterSave` in [GameWiring], RF-72, D-223). An
/// account that signs in downloads its progress (`PullAfterLogin`, the
/// rule of the best attempt of each variant in a `ProgressModelRegistry`,
/// RN-COM-90, D-213, D-224). The honey of the account goes with the
/// progress through the `HttpWalletGateway` (ECO-02, RN-ECO-30 to 35), and
/// the jar counter ([WalletCubit]) is read again each time a sign-up, a
/// sign-in, a sign-out, an import, a download or a sync ends
/// (`ReloadWalletAfterChange`, RN-ECO-34 to 36, 40).
///
/// With [withoutSaving] (RN-COM-114), every port that keeps something of the
/// player is in memory ([DeviceStorage]), the database is not opened and
/// nothing is sent.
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
  ISessionStore? sessions,
  ILevelRepository? levels,
  String baseUrl = apiBaseUrl,
  HttpClientAdapter? httpAdapter,
  IDelay? delay,
  AudioDevice? audioDevice,
  IConnectivity? connectivity,
  bool withoutSaving = false,
}) async {
  final linesConfig = await readJsonAsset(bundle, HexaLinesModule.configAsset);
  final fitConfig = await readJsonAsset(bundle, HexaFitModule.configAsset);
  final sortConfig = await readJsonAsset(bundle, HexaSortModule.configAsset);
  final mergeConfig = await readJsonAsset(bundle, HexaMergeModule.configAsset);
  final IClock appClock = clock ?? SystemClock();
  final ILogger appLogger = logger ?? PlatformLogger(verbose: kDebugMode);
  final IMetrics metrics = LogMetrics(appLogger);
  final IDelay appDelay = delay ?? const SystemDelay();
  final devicePreferences = withoutSaving
      ? null
      : preferences ?? SharedPreferencesAsync();
  AppDatabase? database;
  // What the contract says about the levels of each game played by levels:
  // filled below from the registered modules and sealed before any level is
  // read, so the bundled, kept and downloaded levels are read the same way
  // (D-282).
  final levelFamilies = LevelFamilyRegistry();
  final levelMapper = LevelMapper(levelFamilies.of);
  final DeviceStorage storage;
  if (devicePreferences == null) {
    storage = DeviceStorage.inMemory(
      settings: await _readableSettings(preferences),
      bundle: bundle,
      clock: appClock,
      levelMapper: levelMapper,
      levels: levels,
    );
  } else {
    final opened = database = databaseExecutor == null
        ? AppDatabase.open(clock: appClock)
        : AppDatabase(databaseExecutor, clock: appClock);
    storage = DeviceStorage.onDevice(
      database: opened,
      preferences: devicePreferences,
      sessions:
          sessions ??
          const LocalSessionStore(
            FlutterSecureKeyValueStore(FlutterSecureStorage()),
          ),
      bundle: bundle,
      clock: appClock,
      logger: appLogger,
      levelMapper: levelMapper,
      levels: levels,
    );
  }
  // One store for the whole app, so a late 401 never forgets the session
  // of the account that signed in meanwhile (#371).
  final sessionStore = GuardedSessionStore(storage.sessions);
  final chain = AspectChain(
    appLogger,
    metrics,
    appClock,
    verbose: kDebugMode,
    delay: appDelay,
    sessions: sessionStore,
  );
  final profiles = storage.profiles;
  final progress = storage.progress;
  final unitOfWork = storage.unitOfWork;
  final settings = storage.settings;
  final themeChoices = storage.themes;
  final appLevels = storage.levels;
  // The honey of each profile (ECO-01): the economy and the shop are files
  // of the app, and the spend history and the last wallet of the server
  // live in the database (D-263).
  final IEconomyConfig economy = AssetEconomyConfig(bundle);
  final IShopCatalog shop = AssetShopCatalog(bundle);
  final spends = storage.spends;
  final walletSnapshots = storage.walletSnapshots;
  // One jar counter for the whole app (RN-ECO-40): the home reads it again
  // when the player comes back, and whatever changes the active profile or
  // its wallet reads it again when it ends (RN-ECO-34 to 36); the shop and
  // the games will when they spend (TND-01, POD-02).
  final getWallet = GetWalletUseCase(
    profiles,
    progress,
    appLevels,
    spends,
    walletSnapshots,
    economy,
    shop,
  );
  final wallet = WalletCubit(chain.wrap(getWallet, name: 'GetWallet'));
  // The theme of the active profile (RN-TND-20): what the profile owns comes
  // with its wallet, so it is read again with the counter.
  final themes = ThemeCubit(
    getTheme: chain.wrap(
      GetThemeUseCase(profiles, getWallet, shop, themeChoices),
      name: 'GetTheme',
    ),
    selectTheme: chain.wrap(
      SelectThemeUseCase(profiles, getWallet, shop, themeChoices),
      name: 'SelectTheme',
    ),
  );
  // Its avatar, the same way (RN-TND-21).
  final avatars = AvatarCubit(
    getAvatar: chain.wrap(
      GetAvatarUseCase(profiles, getWallet, shop),
      name: 'GetAvatar',
    ),
    selectAvatar: chain.wrap(
      SelectAvatarUseCase(profiles, getWallet, shop),
      name: 'SelectAvatar',
    ),
  );
  void reloadWallet() {
    unawaited(wallet.load());
    unawaited(themes.load());
    unawaited(avatars.load());
  }

  // Another profile plays: what the one before chose does not stay while
  // its own is read (RN-ECO-36).
  void forgetCosmetics() {
    unawaited(themes.profileChanged());
    unawaited(avatars.profileChanged());
  }

  final seeds = newSeed ?? _secureSeed;
  final topologies = TopologyRegistry()
    ..add(const TopologyEntry(HexTopology(), HexLayout(), _hexCoord, _hexCell));
  // Without saving, nothing is sent either (RN-COM-114): the account and the
  // ranking answer as they do without a connection (D-288).
  final ApiClient api = withoutSaving || baseUrl.isEmpty
      ? const OfflineApiClient()
      : DioApiClient(baseUrl, adapter: httpAdapter, sessions: sessionStore);
  final ILevelGateway levelGateway = HttpLevelGateway(api, levelMapper);
  final IAuthGateway auth = HttpAuthGateway(api, appClock);
  // One queue for every game (D-172).
  final savedGames = storage.savedGames;
  // Built below, with the download of the progress, which needs the rules
  // of the modules; a game only calls it once it ends.
  late final SyncCubit sync;
  final wiring = GameWiring(
    progress: progress,
    profiles: profiles,
    clock: appClock,
    unitOfWork: unitOfWork,
    chain: chain,
    newSeed: seeds,
    savedGames: savedGames,
    wallet: getWallet,
    spends: spends,
    newSpendId: _newSpendId,
    afterSpending: () {
      reloadWallet();
      unawaited(sync.sync());
    },
    // A game that ended sends its progress (RF-72, D-223).
    afterSavingProgress: () => unawaited(sync.sync()),
    canSpend: !withoutSaving,
  );
  // Every module takes the same limit of powers per game (RN-POD-10).
  final powersPerGame = (await economy.read()).powersPerGame;
  // The modules come first: each needs only its configuration, its levels
  // and the wiring. Those played by levels give what the contract says
  // about their levels (D-282), the validator of their levels (D-205) and
  // the rule of their best attempt (D-213), so a variant is registered in
  // one place (D-232).
  final variants = VariantRegistry();
  final levelValidators = LevelValidatorRegistry();
  final bestAttempts = ProgressModelRegistry();
  final levelCatalogHandoff = LevelCatalogHandoff();
  for (final module in [
    HexaLinesModule(linesConfig, wiring, maxPowers: powersPerGame),
    HexaFitModule(
      appLevels,
      wiring,
      topologies,
      maxPowers: powersPerGame,
      hourglassDuration: const FitConfigMapper().hourglassDurationOf(fitConfig),
      onCatalogLoaded: levelCatalogHandoff.record,
    ),
    HexaSortModule(
      sortConfig,
      appLevels,
      wiring,
      topologies,
      maxPowers: powersPerGame,
      onCatalogLoaded: levelCatalogHandoff.record,
    ),
    HexaMergeModule(mergeConfig, wiring, maxPowers: powersPerGame),
  ]) {
    variants.add(module);
    if (module case final LevelVariantModule levelModule) {
      levelFamilies.add(levelModule.gameId, levelModule.levelFamily);
      levelValidators.add(levelModule.gameId, levelModule.levelValidator);
      bestAttempts.add(levelModule.gameId, levelModule.bestAttempt);
    }
  }
  levelFamilies.seal();
  // The home cards open the registered modules (#373).
  checkGameCatalog(
    gameCatalog,
    variants: variants,
    families: levelFamilies,
    validators: levelValidators,
    bestAttempts: bestAttempts,
  );
  final IConnectivity network = withoutSaving
      ? const OfflineConnectivity()
      : connectivity ?? ConnectivityAdapter(Connectivity());
  final IProgressGateway progressGateway = HttpProgressGateway(api);
  final outbox = storage.outbox;
  // The honey of the account goes with the progress (ECO-02).
  final IWalletGateway walletGateway = HttpWalletGateway(api);
  // Only with a valid session (D-174), and safe to retry (RN-COM-84,
  // RN-ECO-30). The wallet the server sends may change the counter
  // (RN-ECO-40).
  final syncProgress = ReloadWalletAfterChange(
    chain.wrap(
      SyncProgressUseCase(
        progressGateway,
        outbox,
        profiles,
        walletGateway,
        spends,
        walletSnapshots,
        appClock,
        unitOfWork,
      ),
      name: 'SyncProgress',
      retry: const NetworkRetryPolicy(),
      requiresSession: true,
    ),
    reloadWallet,
  );
  // The download at sign-in (RN-COM-90, RN-ECO-34, D-224): only with a
  // valid session, and safe to retry, as it only reads.
  final pullProgress = ReloadWalletAfterChange(
    chain.wrap(
      PullProgressUseCase(
        progressGateway,
        progress,
        outbox,
        bestAttempts,
        profiles,
        unitOfWork,
        walletGateway,
        spends,
        walletSnapshots,
        appClock,
      ),
      name: 'PullProgress',
      retry: const NetworkRetryPolicy(),
      requiresSession: true,
    ),
    reloadWallet,
  );
  sync = SyncCubit(
    sync: syncProgress,
    pull: pullProgress,
    connectivity: network,
  );
  // Buying in the shop (TND-01): the counter reads again and the spend goes
  // out with the next sync (RN-TND-11), without the screen knowing.
  final purchaseItem = SyncAfterSave(
    ReloadWalletAfterChange(
      chain.wrap(
        PurchaseItemUseCase(
          profiles,
          getWallet,
          shop,
          spends,
          unitOfWork,
          appClock,
          _newSpendId,
        ),
        name: 'PurchaseItem',
      ),
      reloadWallet,
    ),
    () => unawaited(sync.sync()),
  );
  // The last ranking pages, for offline use (D-212). Register, Login and
  // Logout forget them: a page keeps the `me` of the profile that
  // downloaded it (H-04, RN-COM-106).
  final rankingCache = MemoryLeaderboardCache();
  // Register and Login tell it the account they made active, and the
  // settings show it (API-02, D-237).
  final signedInAccount = SignedInAccount(
    chain.wrap(
      GetSignedInAccountUseCase(sessionStore, profiles, appClock),
      name: 'GetSignedInAccount',
    ),
  );
  final getCellShape = chain.wrap(
    GetCellShapeUseCase(settings, savedGames, profiles),
    name: 'GetCellShape',
  );
  final settingsCubit = SettingsCubit(
    getSettings: chain.wrap(GetSettingsUseCase(settings), name: 'GetSettings'),
    updateSettings: chain.wrap(
      UpdateSettingsUseCase(settings, savedGames, profiles),
      name: 'UpdateSettings',
    ),
    getCellShape: getCellShape,
  );
  final activeCellShape = ActiveCellShape(
    getCellShape,
    available: () => topologies.ids,
    fallback: defaultTopology,
  );
  // Another account has its own games, and it may sign in from a game, with
  // no home screen in between to read the shape again (RN-TOP-31, D-275).
  signedInAccount.addListener(() => unawaited(activeCellShape.refresh()));
  if (database != null) {
    getIt.registerSingleton<AppDatabase>(database, dispose: (db) => db.close());
  }
  getIt
    ..registerSingleton(
      withoutSaving ? SaveMode.withoutSaving : SaveMode.saving,
    )
    ..registerSingleton<IClock>(appClock)
    ..registerSingleton<ILogger>(appLogger)
    ..registerSingleton<IMetrics>(metrics)
    ..registerSingleton<AspectChain>(chain)
    ..registerSingleton<IProfileRepository>(profiles)
    ..registerSingleton<IProgressRepository>(progress)
    ..registerSingleton<IUnitOfWork>(unitOfWork)
    ..registerSingleton<ISavedGameIndex>(savedGames)
    ..registerSingleton<ISettingsRepository>(settings)
    ..registerSingleton<IThemeRepository>(themeChoices)
    ..registerSingleton<ISessionStore>(sessionStore)
    ..registerSingleton<IAuthGateway>(auth)
    // The screen of API-01 resolves it by its type (D-184: a timeout is not
    // sent again).
    ..registerSingleton<ICommandService<NewAccount, Profile>>(
      RememberSignedInAccount(
        PullAfterLogin(
          ReloadWalletAfterChange(
            ForgetRankingAfterProfileChange(
              chain.wrap(
                RegisterUseCase(auth, sessionStore, profiles, appClock),
                name: 'Register',
                retry: NetworkRetryPolicy.connectionOnly,
              ),
              rankingCache.clear,
            ),
            reloadWallet,
          ),
          () {
            forgetCosmetics();
            unawaited(sync.sync());
          },
        ),
        signedInAccount,
      ),
    )
    // The screen of API-02 resolves it by its type (D-184: a timeout is not
    // sent again).
    // An account that signs in downloads its progress (D-224).
    ..registerSingleton<ICommandService<Credentials, Profile>>(
      RememberSignedInAccount(
        PullAfterLogin(
          ReloadWalletAfterChange(
            ForgetRankingAfterProfileChange(
              chain.wrap(
                LoginUseCase(auth, sessionStore, profiles, appClock),
                name: 'Login',
                retry: NetworkRetryPolicy.connectionOnly,
              ),
              rankingCache.clear,
            ),
            reloadWallet,
          ),
          () {
            forgetCosmetics();
            unawaited(sync.pullAfterSignIn());
          },
        ),
        signedInAccount,
      ),
    )
    // `main` loads it from the device (D-238), Register and Login set it,
    // «Cerrar sesión» clears it and the settings show it (API-02, API-07).
    ..registerSingleton(
      signedInAccount,
      dispose: (account) => account.dispose(),
    )
    // «Cerrar sesión» in the settings resolves it by its type (API-07). It
    // sends nothing, so it has no retry policy. Once it signed out, the
    // settings stop showing the account, even if the player left them.
    ..registerSingleton<ICommandService<(), Profile>>(
      ForgetAccountAfterLogout(
        // The counter goes back to the guest's balance (RN-ECO-36).
        ReloadWalletAfterChange(
          ForgetRankingAfterProfileChange(
            chain.wrap(LogoutUseCase(sessionStore, profiles), name: 'Logout'),
            rankingCache.clear,
          ),
          reloadWallet,
        ),
        () {
          signedInAccount.value = null;
          forgetCosmetics();
          // The guest has its own games (RN-TOP-31).
          unawaited(settingsCubit.loadCellShape());
        },
      ),
    )
    ..registerSingleton<IConnectivity>(network)
    ..registerSingleton(settingsCubit, dispose: (cubit) => cubit.close())
    ..registerSingleton(themes, dispose: (cubit) => cubit.close())
    ..registerSingleton(avatars, dispose: (cubit) => cubit.close())
    ..registerSingleton(activeCellShape)
    ..registerSingleton(
      AudioFacade(audioDevice ?? AudioplayersDevice(), appLogger),
      dispose: (audio) => audio.dispose(),
    )
    ..registerSingleton<ILevelRepository>(appLevels)
    // What only reads levels asks for this one (#369).
    ..registerSingleton<ILevelSource>(appLevels)
    ..registerSingleton(levelCatalogHandoff)
    ..registerSingleton<ICommandService<NextLevelQuery, NextLevelResolution>>(
      chain.wrap(ResolveNextLevelUseCase(appLevels), name: 'ResolveNextLevel'),
    )
    ..registerSingleton<IEconomyConfig>(economy)
    ..registerSingleton<IShopCatalog>(shop)
    ..registerSingleton<ISpendLedgerRepository>(spends)
    ..registerSingleton<IWalletSnapshotRepository>(walletSnapshots)
    ..registerSingleton(wallet, dispose: (cubit) => cubit.close())
    ..registerFactory<ShopCubit>(
      () => ShopCubit(
        shop,
        chain.wrap(getWallet, name: 'GetWallet'),
        purchaseItem,
      ),
    )
    ..registerSingleton<ApiClient>(api, dispose: (client) => client.close())
    ..registerSingleton<ICommandService<GameKey, LevelDownload>>(
      chain.wrap(
        DownloadLevelsUseCase(levelGateway, appLevels, levelValidators),
        name: 'DownloadLevels',
        retry: const NetworkRetryPolicy(),
        describe: const LevelDownloadDescriber(),
      ),
    )
    // The ranking screen of NAV-07 resolves it by its type (RF-74). Without
    // a connection it gives the last page downloaded (D-212), if the active
    // profile has not changed since (H-04).
    ..registerSingleton<ICommandService<LeaderboardQuery, LeaderboardPage>>(
      LeaderboardCacheProxy(
        chain.wrap(
          GetLeaderboardUseCase(HttpLeaderboardGateway(api)),
          name: 'GetLeaderboard',
          retry: const NetworkRetryPolicy(),
        ),
        rankingCache,
      ),
    )
    ..registerSingleton<ICommandService<(), SyncReport>>(syncProgress)
    // The screen of API-02 asks the player, after a sign-in, whether to
    // import the guest's progress when it has some (RN-COM-88, D-05). The
    // import runs only with a session and sends what changed the account
    // (D-226); it reads and writes on the device, so it has no retry
    // policy. Each has a command of its own, so no other use case without
    // parameters collides with them in get_it.
    ..registerSingleton<ICommandService<CheckGuestProgress, bool>>(
      chain.wrap(HasGuestProgressUseCase(progress), name: 'HasGuestProgress'),
    )
    ..registerSingleton<ICommandService<ImportGuestProgress, GuestImport>>(
      SyncAfterImport(
        // The guest's spends go to the account (RN-ECO-35).
        ReloadWalletAfterChange(
          chain.wrap(
            ImportGuestProgressUseCase(
              progress,
              bestAttempts,
              profiles,
              unitOfWork,
              spends,
            ),
            name: 'ImportGuestProgress',
            requiresSession: true,
          ),
          reloadWallet,
        ),
        () => unawaited(sync.sync()),
      ),
    )
    ..registerSingleton(sync, dispose: (cubit) => cubit.close())
    ..registerSingleton(topologies)
    ..registerSingleton(variants)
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

/// Reads a cell of a configuration or level file on hexagons: `[q, r]`
/// only (D-47). The error names no value, since a level may come from
/// outside the app (SEC-MOB-06).
HexCoord _hexCoord(List<int> cell) => switch (cell) {
  [final q, final r] => HexCoord(q, r),
  _ => throw const FormatException('expected [q, r]'),
};

/// Writes a hexagon cell as [_hexCoord] reads it (D-219).
List<int> _hexCell(HexCoord cell) => [cell.q, cell.r];

int _secureSeed() => Random.secure().nextInt(Xorshift32.maxSeed + 1);

/// A random RFC 9562 §5.4 UUID for a local ledger entry (RN-ECO-20).
String _newSpendId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return [
    hex.substring(0, 8),
    hex.substring(8, 12),
    hex.substring(12, 16),
    hex.substring(16, 20),
    hex.substring(20),
  ].join('-');
}

/// What the device can still say of the settings, so «Jugar sin guardar»
/// keeps the language and the sound of the player (D-288); the defaults if
/// it cannot.
Future<Settings> _readableSettings(SharedPreferencesAsync? preferences) async {
  try {
    // Its own limit, well under the one of a whole attempt: preferences that
    // hang must not leave the player without «Jugar sin guardar».
    return await LocalSettingsRepository(
      PrefsKeyValueStore(preferences ?? SharedPreferencesAsync()),
    ).read().timeout(const Duration(seconds: 1));
  } catch (_) {
    return const Settings();
  }
}

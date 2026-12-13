import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/mappers/level_family.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';
import 'package:hexablock_app/adapters/repositories/local_level_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_progress_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_saved_game_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_session_store.dart';
import 'package:hexablock_app/adapters/repositories/local_settings_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_spend_ledger_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_sync_outbox.dart';
import 'package:hexablock_app/adapters/repositories/local_theme_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_wallet_snapshot_repository.dart';
import 'package:hexablock_app/adapters/repositories/stores/key_value_store.dart';
import 'package:hexablock_app/adapters/repositories/stores/level_storage.dart';
import 'package:hexablock_app/adapters/repositories/stores/profile_storage.dart';
import 'package:hexablock_app/adapters/repositories/stores/progress_storage.dart';
import 'package:hexablock_app/adapters/repositories/stores/saved_game_storage.dart';
import 'package:hexablock_app/adapters/repositories/stores/secure_key_value_store.dart';
import 'package:hexablock_app/adapters/repositories/stores/spend_ledger_storage.dart';
import 'package:hexablock_app/adapters/repositories/stores/wallet_snapshot_storage.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_downloaded_level_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_progress_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_spend_ledger_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_unit_of_work.dart';
import 'package:hexablock_app/frameworks/persistence/drift_wallet_snapshot_storage.dart';
import 'package:hexablock_app/frameworks/persistence/saved_game_store.dart';
import 'package:hexablock_app/frameworks/platform/flutter_secure_key_value_store.dart';
import 'package:hexablock_app/frameworks/platform/prefs_key_value_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Backend mode for running the repository contract suite (T-36).
enum ContractBackend { memory, drift }

/// Testing API for verifying layer-3 repository contracts against both
/// in-memory drivers and layer-4 Drift/platform drivers, including real SQLite
/// file reopening (D-176, T-36).
final class RepositoryContractsTestApi {
  RepositoryContractsTestApi(this.backend, {this.useDiskFile = false});

  final ContractBackend backend;
  final bool useDiskFile;
  final _clock = FakeClock(startDate: ProgressMother.now);
  final _logger = FakeLogger();

  late _ContractHarness _harness;
  bool _initialized = false;
  bool _acted = false;

  VariantProgress? _loadedProgress;
  VariantProgress? _loadedLevelProgress;
  List<PendingProgress> _pendingProgress = const [];
  int _confirmedCount = 0;
  SavedGame<String>? _loadedGame;
  List<LevelDefinition> _downloadedLevels = const [];
  String? _levelCursor;
  Settings? _settings;
  String? _theme;
  Profile? _activeProfile;
  List<SpendEntry> _spends = const [];
  WalletSnapshot? _walletSnapshot;
  Session? _session;
  Object? _error;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    if (backend == ContractBackend.memory) {
      _harness = _MemoryHarness(_clock, _logger);
    } else if (useDiskFile) {
      final dir = await Directory.systemTemp.createTemp('hexablock_t36_');
      final file = File('${dir.path}/app.sqlite');
      _harness = _DriftHarness(file, _clock, _logger);
      addTearDown(() async {
        await _harness.dispose();
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
    } else {
      _harness = _DriftHarness(null, _clock, _logger);
      addTearDown(_harness.dispose);
    }
  }

  Future<RepositoryContractsTestApi> givenAccountProfile(
    Profile profile,
  ) async {
    await _ensureInitialized();
    await _harness.profiles.activate(profile);
    return this;
  }

  Future<RepositoryContractsTestApi> givenSavedProgress(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async {
    await _ensureInitialized();
    await _harness.progress.save(profile, game, progress);
    return this;
  }

  Future<RepositoryContractsTestApi> givenSavedGameIsFlushed(
    SavedGameKey key,
    String state,
  ) async {
    await _ensureInitialized();
    _harness.savedGames.scheduleSave(key, SavedGame(state));
    await _harness.savedGames.flush(key: key);
    return this;
  }

  Future<RepositoryContractsTestApi> givenDownloadedLevelsAreStored(
    GameKey game,
    List<LevelDefinition> levels,
    String cursor,
  ) async {
    await _ensureInitialized();
    await _harness.levels.store(game, levels, cursor: cursor);
    return this;
  }

  Future<RepositoryContractsTestApi> givenSpendAndWalletAreStored(
    ProfileId profile,
    SpendEntry entry,
    WalletSnapshot snapshot,
  ) async {
    await _ensureInitialized();
    await _harness.spends.append(profile, entry);
    await _harness.walletSnapshots.write(profile, snapshot);
    return this;
  }

  Future<RepositoryContractsTestApi> givenStorageFails() async {
    await _ensureInitialized();
    _harness.failWrites = true;
    return this;
  }

  Future<RepositoryContractsTestApi> givenSavedGameWriteFails() async {
    await _ensureInitialized();
    _harness.failSavedGame = true;
    return this;
  }

  Future<RepositoryContractsTestApi> givenRawInvalidSpendRow(
    ProfileId profile, {
    required String id,
    required int jars,
  }) async {
    await _ensureInitialized();
    await _harness.insertRawSpendRow(profile.value, id: id, jars: jars);
    return this;
  }

  Future<RepositoryContractsTestApi> givenValidSpend(
    ProfileId profile,
    SpendEntry entry,
  ) async {
    await _ensureInitialized();
    await _harness.spends.append(profile, entry);
    return this;
  }

  Future<void> whenProgressIsLoaded(ProfileId profile, GameKey game) =>
      _run(() async {
        _loadedProgress = await _harness.progress.load(profile, game);
      });

  Future<void> whenSavingProgress(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) => _run(() => _harness.progress.save(profile, game, progress));

  Future<void> whenPendingSyncIsRead(ProfileId profile) => _run(() async {
    _pendingProgress = await _harness.outbox.pending(profile);
  });

  Future<void> whenPendingSyncIsConfirmed(
    ProfileId profile,
    GameKey game,
    VariantProgress serverResult,
  ) => _run(() async {
    final pending = await _harness.outbox.pending(profile);
    if (pending.isNotEmpty) {
      _confirmedCount = await _harness.outbox.markSent(
        profile,
        pending.first,
        serverResult,
      );
    }
    _pendingProgress = await _harness.outbox.pending(profile);
    _loadedProgress = await _harness.progress.load(profile, game);
  });

  Future<void> whenSavedGameRetriesAndFlushes(SavedGameKey key, String state) =>
      _run(() async {
        final failedOnce = Completer<void>();
        _harness.onSavedGameAttempt = () {
          if (!failedOnce.isCompleted) failedOnce.complete();
        };
        _harness.failSavedGame = true;
        _harness.savedGames.scheduleSave(key, SavedGame(state));
        await failedOnce.future;
        _harness.onSavedGameAttempt = null;
        _harness.failSavedGame = false;
        await _harness.savedGames.flush(key: key);
        if (useDiskFile) await _harness.reopen();
        _loadedGame = await _harness.savedGames.load(key);
      });

  Future<void> whenDownloadedLevelsAreStored(
    GameKey game,
    List<LevelDefinition> levels,
    String cursor,
  ) => _run(() async {
    await _harness.levels.store(game, levels, cursor: cursor);
    _downloadedLevels = await _harness.levels.downloaded(game);
    _levelCursor = await _harness.levels.cursor(game);
  });

  Future<void> whenSettingsAreSaved(Settings settings) => _run(() async {
    await _harness.settings.write(settings);
    _settings = await _harness.settings.read();
  });

  Future<void> whenThemeIsSaved(ProfileId profile, String themeId) =>
      _run(() async {
        await _harness.themes.keep(profile, themeId);
        _theme = await _harness.themes.themeOf(profile);
      });

  Future<void> whenSpendIsRecorded(ProfileId profile, SpendEntry entry) =>
      _run(() async {
        await _harness.spends.append(profile, entry);
        _spends = await _harness.spends.pending(profile);
      });

  Future<void> whenWalletSnapshotIsSaved(
    ProfileId profile,
    WalletSnapshot snapshot,
  ) => _run(() async {
    await _harness.walletSnapshots.write(profile, snapshot);
    _walletSnapshot = await _harness.walletSnapshots.read(profile);
  });

  Future<void> whenMovingGuestSpendsTo(ProfileId to) =>
      _run(() => _harness.spends.moveTo(ProfileId.guest, to));

  Future<void> whenImportingGuestInTransaction(
    ProfileId to,
    GameKey progressGame,
    VariantProgress migratedProgress,
  ) => _run(() async {
    await _harness.unitOfWork.run(() async {
      await _harness.progress.save(to, progressGame, migratedProgress);
      await _harness.spends.moveTo(ProfileId.guest, to);
    });
  });

  Future<void> whenSessionIsSavedAndRead(Session session) => _run(() async {
    await _harness.sessions.write(session);
    _session = await _harness.sessions.read();
  });

  Future<void> whenDatabaseIsReopened(
    ProfileId profile,
    GameKey recordGame,
    GameKey levelProgressGame,
    SavedGameKey savedKey,
    GameKey levelGame,
  ) => _run(() async {
    await _harness.reopen();
    _activeProfile = await _harness.profiles.active();
    _loadedProgress = await _harness.progress.load(profile, recordGame);
    _loadedLevelProgress = await _harness.progress.load(
      profile,
      levelProgressGame,
    );
    _loadedGame = await _harness.savedGames.load(savedKey);
    _downloadedLevels = await _harness.levels.downloaded(levelGame);
    _levelCursor = await _harness.levels.cursor(levelGame);
    _pendingProgress = await _harness.outbox.pending(profile);
    _spends = await _harness.spends.all(profile);
    _walletSnapshot = await _harness.walletSnapshots.read(profile);
  });

  void thenLoadedProgressIs(VariantProgress? expected) {
    expect(_error, isNull);
    expect(_loadedProgress, expected);
  }

  void thenLoadedLevelProgressIs(VariantProgress? expected) {
    expect(_error, isNull);
    expect(_loadedLevelProgress, expected);
  }

  void thenPendingSyncHasCount(int count) {
    expect(_error, isNull);
    expect(_pendingProgress, hasLength(count));
  }

  void thenPendingSyncIsEmptyAndConfirmed(int count) {
    expect(_error, isNull);
    expect(_confirmedCount, count);
    expect(_pendingProgress, isEmpty);
  }

  void thenLoadedGameStateIs(String? expected) {
    expect(_error, isNull);
    expect(_loadedGame?.state, expected);
  }

  void thenDownloadedLevelsAre(List<String> ids, {required String? cursor}) {
    expect(_error, isNull);
    expect(_downloadedLevels.map((e) => e.id).toList(), ids);
    expect(_levelCursor, cursor);
  }

  void thenSettingsAre(Settings expectedSettings) {
    expect(_error, isNull);
    expect(_settings, expectedSettings);
  }

  void thenThemeIs(String expectedTheme) {
    expect(_error, isNull);
    expect(_theme, expectedTheme);
  }

  void thenSpendsAre(List<SpendEntry> entries) {
    expect(_error, isNull);
    expect(_spends, entries);
  }

  void thenWalletIs(WalletSnapshot snapshot) {
    expect(_error, isNull);
    expect(_walletSnapshot, snapshot);
  }

  void thenSpendsAndWalletAre(
    List<SpendEntry> entries,
    WalletSnapshot snapshot,
  ) {
    expect(_error, isNull);
    expect(_spends, entries);
    expect(_walletSnapshot, snapshot);
  }

  Future<void> thenProfilesAndProgressAreIntact(
    ProfileId accountId,
    GameKey game, {
    required VariantProgress expectedGuestProgress,
    required int expectedGuestRawRows,
  }) async {
    expect(
      await _harness.progress.load(ProfileId.guest, game),
      expectedGuestProgress,
    );
    expect(await _harness.progress.load(accountId, game), isNull);
    expect(
      await _harness.countRawSpends(ProfileId.guest.value),
      expectedGuestRawRows,
    );
    expect(await _harness.countRawSpends(accountId.value), 0);
  }

  void thenSessionIs(Session expected) {
    expect(_error, isNull);
    expect(_session, expected);
  }

  void thenActiveProfileIs(ProfileId id) {
    expect(_error, isNull);
    expect(_activeProfile?.id, id);
  }

  void thenFailsWithPersistenceException() {
    expect(_error, isA<PersistenceException>());
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_acted) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _acted = true;
    await _ensureInitialized();
    try {
      await action();
    } on Object catch (error) {
      _error = error;
    }
  }
}

abstract class _ContractHarness {
  bool failWrites = false;
  bool failSavedGame = false;
  void Function()? onSavedGameAttempt;

  IProfileRepository get profiles;
  IProgressRepository get progress;
  ISyncOutbox get outbox;
  ISavedGameRepository<String> get savedGames;
  ILevelRepository get levels;
  ISettingsRepository get settings;
  IThemeRepository get themes;
  ISpendLedgerRepository get spends;
  IWalletSnapshotRepository get walletSnapshots;
  ISessionStore get sessions;
  IUnitOfWork get unitOfWork;

  Future<void> insertRawSpendRow(
    String profileId, {
    required String id,
    required int jars,
  });
  Future<int> countRawSpends(String profileId);
  Future<void> reopen();
  Future<void> dispose();
}

final class _DriftHarness extends _ContractHarness {
  _DriftHarness(this._file, this._clock, this._logger) {
    _previousPrefs = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    _previousSecure = FlutterSecureStoragePlatform.instance;
    FlutterSecureStoragePlatform.instance = _InMemorySecurePlatform();
    _open();
  }

  final File? _file;
  final FakeClock _clock;
  final FakeLogger _logger;
  SharedPreferencesAsyncPlatform? _previousPrefs;
  FlutterSecureStoragePlatform? _previousSecure;

  late AppDatabase _db;
  late IProfileRepository _profiles;
  late IProgressRepository _progress;
  late ISyncOutbox _outbox;
  late ISavedGameRepository<String> _savedGames;
  late ILevelRepository _levels;
  late ISettingsRepository _settings;
  late IThemeRepository _themes;
  late ISpendLedgerRepository _spends;
  late IWalletSnapshotRepository _walletSnapshots;
  late ISessionStore _sessions;

  late IUnitOfWork _unitOfWork;

  void _open() {
    _db = AppDatabase(
      _file == null ? NativeDatabase.memory() : NativeDatabase(_file),
      clock: _clock,
    );
    _unitOfWork = DriftUnitOfWork(_db);
    final progressStorage = _GuardedProgressStorage(
      DriftProgressStorage(_db),
      () => failWrites,
    );
    _profiles = LocalProfileRepository(DriftProfileStorage(_db));
    _progress = LocalProgressRepository(progressStorage);
    _outbox = LocalSyncOutbox(progressStorage);
    final store = _GuardedSavedGameStorage(
      SavedGameStore(_db, _clock, _logger),
      () => failSavedGame,
      () => onSavedGameAttempt?.call(),
    );
    _savedGames = LocalSavedGameRepository<String>(store, const _TextCodec());
    _levels = LocalLevelRepository(
      DriftDownloadedLevelStorage(_db),
      const _EmptyBundledSource(),
      _clock,
      LevelMapper((_) => const LevelFamily('sort', anyTopology: true)),
    );
    final kv = PrefsKeyValueStore(SharedPreferencesAsync());
    _settings = LocalSettingsRepository(kv);
    _themes = LocalThemeRepository(kv);
    _spends = LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db));
    _walletSnapshots = LocalWalletSnapshotRepository(
      DriftWalletSnapshotStorage(_db),
    );
    _sessions = const LocalSessionStore(
      FlutterSecureKeyValueStore(FlutterSecureStorage()),
    );
  }

  @override
  IProfileRepository get profiles => _profiles;
  @override
  IProgressRepository get progress => _progress;
  @override
  ISyncOutbox get outbox => _outbox;
  @override
  ISavedGameRepository<String> get savedGames => _savedGames;
  @override
  ILevelRepository get levels => _levels;
  @override
  ISettingsRepository get settings => _settings;
  @override
  IThemeRepository get themes => _themes;
  @override
  ISpendLedgerRepository get spends => _spends;
  @override
  IWalletSnapshotRepository get walletSnapshots => _walletSnapshots;
  @override
  ISessionStore get sessions => _sessions;
  @override
  IUnitOfWork get unitOfWork => _unitOfWork;

  @override
  Future<void> insertRawSpendRow(
    String profileId, {
    required String id,
    required int jars,
  }) async {
    await _db
        .into(_db.spendEntries)
        .insert(
          SpendEntriesCompanion.insert(
            profileId: profileId,
            id: id,
            kind: SpendKind.power.name,
            itemId: 'hammer',
            jars: jars,
            units: -1,
            createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
            pending: const Value(true),
          ),
        );
  }

  @override
  Future<int> countRawSpends(String profileId) async {
    final rows = await (_db.select(
      _db.spendEntries,
    )..where((row) => row.profileId.equals(profileId))).get();
    return rows.length;
  }

  @override
  Future<void> reopen() async {
    await _db.close();
    _open();
  }

  @override
  Future<void> dispose() async {
    await _db.close();
    SharedPreferencesAsyncPlatform.instance = _previousPrefs;
    if (_previousSecure != null) {
      FlutterSecureStoragePlatform.instance = _previousSecure!;
    }
  }
}

final class _MemoryHarness extends _ContractHarness {
  _MemoryHarness(this._clock, this._logger) {
    final progressStorage = _MemoryProgressStorage(() => failWrites);
    final profileStorage = _MemoryProfileStorage(_clock);
    final savedStorage = _MemorySavedGameStorage(
      () => failSavedGame,
      _logger,
      () => onSavedGameAttempt?.call(),
    );
    final levelStorage = _MemoryLevelStorage();
    final kv = _MemoryKeyValueStore();
    final secureKv = _MemorySecureKeyValueStore();
    final spendStorage = _memorySpendStorage = _MemorySpendLedgerStorage();
    final walletStorage = _MemoryWalletSnapshotStorage();

    _profiles = LocalProfileRepository(profileStorage);
    _progress = LocalProgressRepository(progressStorage);
    _outbox = LocalSyncOutbox(progressStorage);
    _savedGames = LocalSavedGameRepository<String>(
      savedStorage,
      const _TextCodec(),
    );
    _levels = LocalLevelRepository(
      levelStorage,
      const _EmptyBundledSource(),
      _clock,
      LevelMapper((_) => const LevelFamily('sort', anyTopology: true)),
    );
    _settings = LocalSettingsRepository(kv);
    _themes = LocalThemeRepository(kv);
    _spends = LocalSpendLedgerRepository(spendStorage);
    _walletSnapshots = LocalWalletSnapshotRepository(walletStorage);
    _sessions = LocalSessionStore(secureKv);
  }

  final FakeClock _clock;
  final FakeLogger _logger;
  late final _MemorySpendLedgerStorage _memorySpendStorage;
  final IUnitOfWork _unitOfWork = _NoopUnitOfWork();

  late final IProfileRepository _profiles;
  late final IProgressRepository _progress;
  late final ISyncOutbox _outbox;
  late final ISavedGameRepository<String> _savedGames;
  late final ILevelRepository _levels;
  late final ISettingsRepository _settings;
  late final IThemeRepository _themes;
  late final ISpendLedgerRepository _spends;
  late final IWalletSnapshotRepository _walletSnapshots;
  late final ISessionStore _sessions;

  @override
  IProfileRepository get profiles => _profiles;
  @override
  IProgressRepository get progress => _progress;
  @override
  ISyncOutbox get outbox => _outbox;
  @override
  ISavedGameRepository<String> get savedGames => _savedGames;
  @override
  ILevelRepository get levels => _levels;
  @override
  ISettingsRepository get settings => _settings;
  @override
  IThemeRepository get themes => _themes;
  @override
  ISpendLedgerRepository get spends => _spends;
  @override
  IWalletSnapshotRepository get walletSnapshots => _walletSnapshots;
  @override
  ISessionStore get sessions => _sessions;
  @override
  IUnitOfWork get unitOfWork => _unitOfWork;

  @override
  Future<void> insertRawSpendRow(
    String profileId, {
    required String id,
    required int jars,
  }) => _memorySpendStorage.insert((
    profileId: profileId,
    id: id,
    kind: SpendKind.power.name,
    itemId: 'hammer',
    jars: jars,
    units: -1,
    createdAtMs: _clock.now().toUtc().millisecondsSinceEpoch,
    pending: true,
  ));

  @override
  Future<int> countRawSpends(String profileId) async =>
      (await _memorySpendStorage.readAll(profileId)).length;

  @override
  Future<void> reopen() async {}

  @override
  Future<void> dispose() async {}
}

final class _TextCodec implements IGameStateCodec<String> {
  const _TextCodec();
  @override
  int get version => 1;
  @override
  Map<String, Object?> encode(String state) => {'text': state};
  @override
  String decode(Map<String, Object?> json) => json['text'] as String;
}

final class _EmptyBundledSource implements BundledLevelSource {
  const _EmptyBundledSource();
  @override
  Future<List<Map<String, Object?>>> readBundledJson(String gameId) async =>
      const [];
}

final class _GuardedProgressStorage implements ProgressStorage {
  _GuardedProgressStorage(this._inner, this._fail);
  final ProgressStorage _inner;
  final bool Function() _fail;

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      _inner.runInTransaction(action);
  @override
  Future<StoredRecord?> readRecord(String profileId, GameKey game) =>
      _inner.readRecord(profileId, game);
  @override
  Future<List<StoredLevelResult>> readLevels(String profileId, GameKey game) =>
      _inner.readLevels(profileId, game);
  @override
  Future<({List<StoredRecord> records, List<StoredLevelResult> levels})>
  readAllForProfile(String profileId) => _inner.readAllForProfile(profileId);
  @override
  Future<void> removeGame(String profileId, GameKey game) =>
      _inner.removeGame(profileId, game);
  @override
  Future<void> upsertRecord(StoredRecord record) {
    if (_fail()) throw const PersistenceException();
    return _inner.upsertRecord(record);
  }

  @override
  Future<void> upsertLevel(StoredLevelResult level) {
    if (_fail()) throw const PersistenceException();
    return _inner.upsertLevel(level);
  }

  @override
  Future<List<StoredRecord>> readPendingRecords(String profileId) =>
      _inner.readPendingRecords(profileId);
  @override
  Future<List<StoredLevelResult>> readPendingLevels(String profileId) =>
      _inner.readPendingLevels(profileId);
  @override
  Future<int> updatePendingRecordIfRevision(
    StoredRecord record,
    int expectedRevision,
  ) => _inner.updatePendingRecordIfRevision(record, expectedRevision);
  @override
  Future<int> updatePendingLevelIfRevision(
    StoredLevelResult level,
    int expectedRevision,
  ) => _inner.updatePendingLevelIfRevision(level, expectedRevision);
}

final class _GuardedSavedGameStorage implements SavedGameStorage {
  _GuardedSavedGameStorage(this._inner, this._fail, this._onAttempt);
  final SavedGameStore _inner;
  final bool Function() _fail;
  final void Function() _onAttempt;

  @override
  void save(SavedGameKey key, String Function() encode, int codecVersion) {
    _inner.save(key, () {
      try {
        if (_fail()) throw Exception('disk full');
        return encode();
      } finally {
        _onAttempt();
      }
    }, codecVersion);
  }

  @override
  void delete(SavedGameKey key) => _inner.delete(key);
  @override
  int revisionOf(SavedGameKey key) => _inner.revisionOf(key);
  @override
  void discard(SavedGameKey key, Object error, {required int revision}) =>
      _inner.discard(key, error, revision: revision);
  @override
  Future<void> flush({SavedGameKey? key}) => _inner.flush(key: key);
  @override
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work) =>
      _inner.ordered(key, work);
  @override
  Future<void> writeImmediately(
    SavedGameKey key,
    String Function()? encode,
    int codecVersion,
  ) => _inner.writeImmediately(key, encode, codecVersion);
  @override
  Future<SavedGameRecord?> read(SavedGameKey key) => _inner.read(key);
  @override
  Future<bool> contains(SavedGameKey key) => _inner.contains(key);
  @override
  Future<bool> exists(ProfileId profile) => _inner.exists(profile);
  @override
  Future<String?> savedShapeOf(ProfileId profile) =>
      _inner.savedShapeOf(profile);
}

final class _MemoryProgressStorage implements ProgressStorage {
  _MemoryProgressStorage(this._fail);
  final bool Function() _fail;
  final Map<(String, String, String), StoredRecord> _records = {};
  final Map<(String, String, String, String), StoredLevelResult> _levels = {};

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) => action();
  @override
  Future<StoredRecord?> readRecord(String profileId, GameKey game) async =>
      _records[(profileId, game.gameId, game.topologyId)];
  @override
  Future<List<StoredLevelResult>> readLevels(
    String profileId,
    GameKey game,
  ) async => [
    for (final e in _levels.values)
      if (e.profileId == profileId &&
          e.gameId == game.gameId &&
          e.topology == game.topologyId)
        e,
  ];
  @override
  Future<({List<StoredRecord> records, List<StoredLevelResult> levels})>
  readAllForProfile(String profileId) async => (
    records: [
      for (final r in _records.values)
        if (r.profileId == profileId) r,
    ],
    levels: [
      for (final l in _levels.values)
        if (l.profileId == profileId) l,
    ],
  );
  @override
  Future<void> removeGame(String profileId, GameKey game) async {
    _records.remove((profileId, game.gameId, game.topologyId));
    _levels.removeWhere(
      (k, v) =>
          v.profileId == profileId &&
          v.gameId == game.gameId &&
          v.topology == game.topologyId,
    );
  }

  @override
  Future<void> upsertRecord(StoredRecord record) async {
    if (_fail()) throw const PersistenceException();
    _records[(record.profileId, record.gameId, record.topology)] = record;
  }

  @override
  Future<void> upsertLevel(StoredLevelResult level) async {
    if (_fail()) throw const PersistenceException();
    _levels[(level.profileId, level.gameId, level.topology, level.levelId)] =
        level;
  }

  @override
  Future<List<StoredRecord>> readPendingRecords(String profileId) async => [
    for (final r in _records.values)
      if (r.profileId == profileId && r.pending) r,
  ];
  @override
  Future<List<StoredLevelResult>> readPendingLevels(String profileId) async => [
    for (final l in _levels.values)
      if (l.profileId == profileId && l.pending) l,
  ];
  @override
  Future<int> updatePendingRecordIfRevision(
    StoredRecord record,
    int expectedRevision,
  ) async {
    final key = (record.profileId, record.gameId, record.topology);
    final current = _records[key];
    if (current == null ||
        !current.pending ||
        current.revision != expectedRevision) {
      return 0;
    }
    _records[key] = (
      profileId: record.profileId,
      gameId: record.gameId,
      topology: record.topology,
      score: record.score,
      achievedAtMs: record.achievedAtMs,
      rankedScore: record.rankedScore,
      rankedAchievedAtMs: record.rankedAchievedAtMs,
      pending: false,
      revision: current.revision,
    );
    return 1;
  }

  @override
  Future<int> updatePendingLevelIfRevision(
    StoredLevelResult level,
    int expectedRevision,
  ) async {
    final key = (level.profileId, level.gameId, level.topology, level.levelId);
    final current = _levels[key];
    if (current == null ||
        !current.pending ||
        current.revision != expectedRevision) {
      return 0;
    }
    _levels[key] = (
      profileId: level.profileId,
      gameId: level.gameId,
      topology: level.topology,
      levelId: level.levelId,
      moves: level.moves,
      stars: level.stars,
      timeMs: level.timeMs,
      score: level.score,
      achievedAtMs: level.achievedAtMs,
      rankedMoves: level.rankedMoves,
      rankedStars: level.rankedStars,
      rankedTimeMs: level.rankedTimeMs,
      rankedScore: level.rankedScore,
      rankedAchievedAtMs: level.rankedAchievedAtMs,
      pending: false,
      revision: current.revision,
    );
    return 1;
  }
}

final class _MemoryProfileStorage implements ProfileStorage {
  _MemoryProfileStorage(IClock clock) {
    _profiles[ProfileId.guest.value] = (
      id: ProfileId.guest.value,
      kind: ProfileKind.guest.name,
      displayName: null,
      avatarId: null,
      createdAtMs: clock.now().toUtc().millisecondsSinceEpoch,
      isActive: true,
    );
  }
  final Map<String, StoredProfile> _profiles = {};

  @override
  Future<List<StoredProfile>> readActive() async => [
    for (final p in _profiles.values)
      if (p.isActive) p,
  ];
  @override
  Future<StoredProfile?> readById(String id) async => _profiles[id];
  @override
  Future<void> activate(ActivateProfile profile) async {
    for (final entry in _profiles.entries.toList()) {
      final p = entry.value;
      _profiles[entry.key] = (
        id: p.id,
        kind: p.kind,
        displayName: p.displayName,
        avatarId: p.avatarId,
        createdAtMs: p.createdAtMs,
        isActive: false,
      );
    }
    final existing = _profiles[profile.id];
    _profiles[profile.id] = (
      id: profile.id,
      kind: existing?.kind ?? profile.kind,
      displayName: profile.displayName,
      avatarId: existing?.avatarId,
      createdAtMs: existing?.createdAtMs ?? profile.createdAtMs,
      isActive: true,
    );
  }

  @override
  Future<void> updateAvatar(String profileId, String? avatarId) async {
    final p = _profiles[profileId];
    if (p == null) return;
    _profiles[profileId] = (
      id: p.id,
      kind: p.kind,
      displayName: p.displayName,
      avatarId: avatarId,
      createdAtMs: p.createdAtMs,
      isActive: p.isActive,
    );
  }
}

final class _MemorySavedGameStorage implements SavedGameStorage {
  _MemorySavedGameStorage(this._fail, this._logger, this._onAttempt);
  final bool Function() _fail;
  final FakeLogger _logger;
  final void Function() _onAttempt;
  final Map<SavedGameKey, SavedGameRecord> _saved = {};
  final Map<SavedGameKey, String Function()?> _pending = {};
  final Map<SavedGameKey, int> _codecVersions = {};
  final Map<SavedGameKey, int> _revisions = {};

  @override
  void save(SavedGameKey key, String Function() encode, int codecVersion) {
    _revisions[key] = (_revisions[key] ?? 0) + 1;
    if (_fail()) {
      _pending[key] = encode;
      _codecVersions[key] = codecVersion;
      _logger.log(
        const LogEntry.warning('Saved game write failed', {
          'errorType': 'Exception',
        }),
      );
      _onAttempt();
      return;
    }
    _pending.remove(key);
    _saved[key] = (stateJson: encode(), codecVersion: codecVersion, savedAt: 0);
    _onAttempt();
  }

  @override
  void delete(SavedGameKey key) {
    _revisions[key] = (_revisions[key] ?? 0) + 1;
    _pending.remove(key);
    _saved.remove(key);
  }

  @override
  int revisionOf(SavedGameKey key) => _revisions[key] ?? 0;

  @override
  void discard(SavedGameKey key, Object error, {required int revision}) {
    if (revisionOf(key) == revision) delete(key);
  }

  @override
  Future<void> flush({SavedGameKey? key}) async {
    for (final entry in _pending.entries.toList()) {
      if (key != null && entry.key != key) continue;
      final encode = entry.value;
      if (encode == null) {
        _saved.remove(entry.key);
      } else {
        if (_fail()) throw const PersistenceException();
        _saved[entry.key] = (
          stateJson: encode(),
          codecVersion: _codecVersions[entry.key] ?? 1,
          savedAt: 0,
        );
      }
      _pending.remove(entry.key);
    }
  }

  @override
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work) => work();

  @override
  Future<void> writeImmediately(
    SavedGameKey key,
    String Function()? encode,
    int codecVersion,
  ) async {
    if (encode == null) {
      _saved.remove(key);
    } else {
      _saved[key] = (
        stateJson: encode(),
        codecVersion: codecVersion,
        savedAt: 0,
      );
    }
  }

  @override
  Future<SavedGameRecord?> read(SavedGameKey key) async {
    final pending = _pending[key];
    if (pending != null) {
      return (
        stateJson: pending(),
        codecVersion: _codecVersions[key] ?? 1,
        savedAt: 0,
      );
    }
    return _saved[key];
  }

  @override
  Future<bool> contains(SavedGameKey key) async =>
      _pending.containsKey(key) || _saved.containsKey(key);

  @override
  Future<bool> exists(ProfileId profile) async =>
      await savedShapeOf(profile) != null;

  @override
  Future<String?> savedShapeOf(ProfileId profile) async {
    for (final key in {..._pending.keys, ..._saved.keys}) {
      if (key.profile == profile) return key.game.topologyId;
    }
    return null;
  }
}

final class _MemoryLevelStorage implements DownloadedLevelStorage {
  final Map<(String, String), StoredDownloadedLevel> _levels = {};
  final Map<(String, String), String> _cursors = {};

  @override
  Future<List<StoredDownloadedLevel>> readDownloaded(
    String gameId,
    List<String> topologies,
  ) async {
    final list = [
      for (final l in _levels.values)
        if (l.gameId == gameId && topologies.contains(l.topology)) l,
    ];
    list.sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
    return list;
  }

  @override
  Future<String?> readCursor(String gameId, String topology) async =>
      _cursors[(gameId, topology)];

  @override
  Future<void> storeLevelsAndCursor(
    String gameId,
    String topology,
    List<StoredDownloadedLevel> levels,
    String cursor,
  ) async {
    for (final level in levels) {
      _levels[(level.gameId, level.id)] = level;
    }
    _cursors[(gameId, topology)] = cursor;
  }
}

final class _MemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _data = {};

  @override
  Future<String?> getString(String key) async => _data[key] as String?;
  @override
  Future<void> setString(String key, String value) async => _data[key] = value;
  @override
  Future<bool?> getBool(String key) async => _data[key] as bool?;
  @override
  Future<void> setBool(String key, bool value) async => _data[key] = value;
  @override
  Future<void> remove(String key) async => _data.remove(key);
}

final class _MemorySecureKeyValueStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
  @override
  Future<void> delete(String key) async => _data.remove(key);
}

final class _MemorySpendLedgerStorage implements SpendLedgerStorage {
  final List<StoredSpendEntry> _entries = [];

  @override
  Future<void> insert(StoredSpendEntry entry) async => _entries.add(entry);
  @override
  Future<List<StoredSpendEntry>> readAll(
    String profileId, {
    bool onlyPending = false,
  }) async => [
    for (final e in _entries)
      if (e.profileId == profileId && (!onlyPending || e.pending)) e,
  ];
  @override
  Future<void> markSent(String profileId, Iterable<String> ids) async {
    final set = ids.toSet();
    for (var i = 0; i < _entries.length; i++) {
      final e = _entries[i];
      if (e.profileId == profileId && set.contains(e.id)) {
        _entries[i] = (
          profileId: e.profileId,
          id: e.id,
          kind: e.kind,
          itemId: e.itemId,
          jars: e.jars,
          units: e.units,
          createdAtMs: e.createdAtMs,
          pending: false,
        );
      }
    }
  }

  @override
  Future<void> deleteByIds(String profileId, Iterable<String> ids) async {
    final set = ids.toSet();
    _entries.removeWhere((e) => e.profileId == profileId && set.contains(e.id));
  }

  @override
  Future<void> insertAllIgnore(List<StoredSpendEntry> entries) async {
    for (final entry in entries) {
      final exists = _entries.any(
        (e) => e.profileId == entry.profileId && e.id == entry.id,
      );
      if (!exists) _entries.add(entry);
    }
  }

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) async {
    final snapshot = List<StoredSpendEntry>.of(_entries);
    try {
      return await action();
    } catch (_) {
      _entries
        ..clear()
        ..addAll(snapshot);
      rethrow;
    }
  }

  @override
  Future<void> deleteAll(String profileId) async {
    _entries.removeWhere((e) => e.profileId == profileId);
  }
}

final class _NoopUnitOfWork implements IUnitOfWork {
  @override
  Future<T> run<T>(Future<T> Function() action) => action();
}

final class _MemoryWalletSnapshotStorage implements WalletSnapshotStorage {
  final Map<String, StoredWalletSnapshot> _snapshots = {};

  @override
  Future<StoredWalletSnapshot?> read(String profileId) async =>
      _snapshots[profileId];
  @override
  Future<void> upsert(StoredWalletSnapshot snapshot) async =>
      _snapshots[snapshot.profileId] = snapshot;
}

final class _InMemorySecurePlatform extends FlutterSecureStoragePlatform {
  final Map<String, String> _data = {};

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => _data[key];

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async => _data[key] = value;

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async => _data.remove(key);

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => _data.containsKey(key);

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => Map.of(_data);

  @override
  Future<void> deleteAll({required Map<String, String> options}) async =>
      _data.clear();
}

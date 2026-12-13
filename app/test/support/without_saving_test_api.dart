import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/open_app.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_server.dart';

/// Playing without saving over the real `registerDependencies` (D-176,
/// ESTRATEGIA-PRUEBAS §5.1, RN-COM-114): `given…` says what the device
/// keeps, `when…` opens the app and writes through every port that writes,
/// and `then…` looks at the device itself.
final class WithoutSavingTestApi {
  WithoutSavingTestApi() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final directory = Directory.systemTemp.createTempSync('hexablock_memory');
    _file = File('${directory.path}/hexablock.sqlite');
    addTearDown(() async {
      try {
        directory.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows may still hold the file for a moment.
      }
    });
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  }

  static const _game = GameKey('hexa-lines', 'hex');

  late final File _file;
  final _sessions = InMemorySessionStore();
  final _server = FakeServer();
  final _connectivity = FakeConnectivity();
  List<int>? _before;
  GetIt? _app;

  /// The device keeps a record of [score] from an earlier run.
  Future<void> givenTheDeviceKeepsARecordOf(int score) async {
    final app = await _open(withoutSaving: false);
    await _saveRecord(app, score);
    await app.reset();
    _before = _file.readAsBytesSync();
  }

  /// The database of the device is not a database any more.
  WithoutSavingTestApi givenTheDatabaseIsDamaged() {
    _file.writeAsBytesSync(List.filled(4096, 7));
    _before = List.filled(4096, 7);
    return this;
  }

  /// The app opens without saving.
  Future<void> whenTheAppOpensWithoutSaving() async {
    _app = await _open(withoutSaving: true);
  }

  /// Everything that would write on the device is done once.
  Future<void> whenEverythingThatWritesIsDone() async {
    final app = _app ?? fail('The app is not open');
    final guest = ProfileId.guest;
    final profiles = app<IProfileRepository>();
    await app<IUnitOfWork>().run(() => _saveRecord(app, 9000));
    await profiles.activate(await profiles.guest());
    await profiles.chooseAvatar(guest, 'bee');
    await app<IThemeRepository>().keep(guest, 'night');
    await app<SettingsCubit>().chooseLanguage(AppLanguage.en);
    await app<SettingsCubit>().toggleMusic();
    await app<ISessionStore>().write(
      Session(accessToken: 'test-token', expiresAt: DateTime.utc(2030)),
    );
    await app<ISpendLedgerRepository>().append(
      guest,
      SpendEntryMother.purchase('bee', jars: 0, id: 'spend-1'),
    );
    await app<IWalletSnapshotRepository>().write(guest, _snapshot);
    await app<ILevelRepository>().store(_game, const [], cursor: 'next');
    await app<SyncCubit>().sync();
  }

  /// The record the app shows is [score], the one of this run.
  Future<void> thenTheAppKeepsInMemoryTheRecord(int score) async {
    final app = _app ?? fail('The app is not open');
    final progress = await app<IProgressRepository>().load(
      ProfileId.guest,
      _game,
    );
    expect((progress! as HighScoreProgress).score, score);
  }

  /// The database, the preferences and the secure storage are untouched,
  /// and nothing was sent.
  Future<void> thenNothingWasWrittenOrSent() async {
    final app = _app ?? fail('The app is not open');
    expect(app.isRegistered<AppDatabase>(), isFalse);
    expect(_file.existsSync() ? _file.readAsBytesSync() : null, _before);
    expect(await SharedPreferencesAsync().getKeys(), isEmpty);
    expect(await _sessions.read(), isNull);
    expect(_server.requests, isEmpty);
  }

  /// The next time the app opens, it reads the record of [score].
  Future<void> thenTheNextStartReadsTheRecord(int score) async {
    await (_app ?? fail('The app is not open')).reset();
    _app = await _open(withoutSaving: false);
    await thenTheAppKeepsInMemoryTheRecord(score);
  }

  static final _snapshot = WalletSnapshot(
    earned: 0,
    spent: 0,
    inventory: const {},
    updatedAt: DateTime.utc(2026),
  );

  Future<void> _saveRecord(GetIt app, int score) =>
      app<IProgressRepository>().save(
        ProfileId.guest,
        _game,
        HighScoreProgress(score, ProgressMother.earlier),
      );

  Future<GetIt> _open({required bool withoutSaving}) async {
    final app = await openApp(
      rootBundle,
      logger: FakeLogger(),
      report: (_, [_]) {},
      register: (getIt, bundle) => registerDependencies(
        getIt,
        bundle,
        withoutSaving: withoutSaving,
        databaseExecutor: NativeDatabase(_file),
        logger: FakeLogger(),
        sessions: _sessions,
        connectivity: _connectivity,
        baseUrl: 'https://api.example.com',
        httpAdapter: _server,
      ),
    );
    addTearDown(app.reset);
    return app;
  }
}

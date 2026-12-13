import 'package:dio/dio.dart' show DioExceptionType;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/mappers/progress_mapper.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';
import 'package:hexablock_app/adapters/repositories/local_sync_outbox.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_progress_storage.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'auth_response_mother.dart';
import 'fake_server.dart';
import 'problem_json_mother.dart';

/// The sync of the progress as the app wires it (API-03, D-176,
/// ESTRATEGIA-PRUEBAS §5.1): `SyncProgress` as `registerDependencies`
/// registers it, with the real `DioApiClient`, `HttpProgressGateway`,
/// `DriftSyncOutbox`, aspects and Drift database.
///
/// A test only says what happens: `given…` sets the session, what the
/// account saved and what the server answers, and returns this API so the
/// calls chain; a single `when…` syncs; and `then…` checks what the sync
/// gave, what the device keeps and what went out. The network is a
/// [FakeServer], so no test opens a connection; the database is in memory
/// (D-57); and the clock and the retries are fake, so no wait is real.
///
/// The device has a network unless a `given…` says otherwise, through a
/// [FakeConnectivity]: `whenTheNetworkComesBack` starts the `SyncCubit`
/// the app registers and gives the network back (API-08).
///
/// `whenTheAccountSignsIn` signs in with the `Login` the app registers,
/// which downloads the progress of the account and then sends the queue
/// (RN-COM-90, D-224). The progress of a `given…` written as JSON is read
/// with the app's `ProgressMapper`, as the contract writes it.
final class SyncWiringTestApi {
  static const _baseUrl = 'https://api.test';
  static final _account = ProfileMother.account();

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();
  final _clock = FakeClock(startDate: ProgressMother.now);
  final _saved = <(GameKey, VariantProgress)>[];
  final _confirmed = <(GameKey, VariantProgress)>[];
  final _guest = <(GameKey, VariantProgress)>[];
  final _network = FakeConnectivity();

  GetIt? _getIt;
  Either<AppFailure, SyncReport>? _result;
  Either<AppFailure, Profile>? _signIn;
  Either<AppFailure, GuestImport>? _imported;
  Either<AppFailure, bool>? _hasProgress;
  Object? _registrationError;

  /// The account is signed in with a session that is still valid.
  SyncWiringTestApi givenTheAccountIsSignedIn() {
    _sessions.session = SessionMother.of();
    return this;
  }

  /// The account signed in, and its session expired while the device was
  /// offline (RN-COM-87).
  SyncWiringTestApi givenTheSessionExpired() {
    _sessions.session = SessionMother.of(
      at: ProgressMother.now.subtract(const Duration(minutes: 1)),
    );
    return this;
  }

  /// The device has no network.
  SyncWiringTestApi givenTheDeviceIsOffline() {
    _network.goOffline();
    return this;
  }

  /// The account saved [progress] in [game] since the last sync.
  SyncWiringTestApi givenTheAccountSaved(
    GameKey game,
    VariantProgress progress,
  ) {
    _saved.add((game, progress));
    return this;
  }

  /// The account saved [json], a `gameProgress` of the contract, since the
  /// last sync.
  SyncWiringTestApi givenTheAccountSavedTheJson(Map<String, Object?> json) {
    for (final (game, progress) in _read(json)) {
      givenTheAccountSaved(game, progress);
    }
    return this;
  }

  /// The account already has [json], a `gameProgress` of the contract, on
  /// the device, confirmed by the server: nothing of it is pending.
  SyncWiringTestApi givenTheAccountHasConfirmedTheJson(
    Map<String, Object?> json,
  ) {
    _confirmed.addAll(_read(json));
    return this;
  }

  /// The guest played [json], a `gameProgress` of the contract, on the
  /// device before the account signed in (RN-COM-88).
  SyncWiringTestApi givenTheGuestSavedTheJson(Map<String, Object?> json) {
    _guest.addAll(_read(json));
    return this;
  }

  /// The server keeps [json], a `gameProgress` of the contract, and
  /// [wallet], a `wallet` of the contract (by default one where the
  /// account never spent): it answers the sign-in, then the download of
  /// the progress and the download of the wallet (RN-ECO-34).
  SyncWiringTestApi givenTheServerKeepsAtSignIn(
    Map<String, Object?> json, {
    Map<String, Object?>? wallet,
  }) {
    _server
      ..firstAnswersJson(200, AuthResponseMother.of())
      ..firstAnswersJson(200, {
        'games': [json],
      })
      ..firstAnswersJson(
        200,
        wallet ??
            {
              'earned': 0,
              'spent': 0,
              'balance': 0,
              'inventory': <String, Object?>{},
              'history': <Object?>[],
            },
      );
    return this;
  }

  /// The server answers the sign-in, and then the network fails: the
  /// download and the sync cannot reach the API.
  SyncWiringTestApi givenTheNetworkFailsAfterTheSignIn() {
    _server
      ..firstAnswersJson(200, AuthResponseMother.of())
      ..fails(DioExceptionType.connectionError);
    return this;
  }

  /// The server answers [json] to the sync.
  SyncWiringTestApi givenTheServerAnswers(Object? json) {
    _server.answersJson(200, json);
    return this;
  }

  /// The server rejects the session: it answers 401 `unauthorized`
  /// (SEC-MOB-04).
  SyncWiringTestApi givenTheServerRejectsTheSession() {
    _server.answersJson(401, ProblemJsonMother.unauthorized());
    return this;
  }

  /// The app registers its dependencies and syncs the progress.
  Future<void> whenTheProgressIsSynced() async {
    final getIt = await _register();
    _result = await getIt<ICommandService<(), SyncReport>>().execute(());
  }

  /// The app starts as `main` does, and then the network comes back; the
  /// sync it starts ends.
  Future<void> whenTheNetworkComesBack() async {
    final getIt = await _register();
    final cubit = getIt<SyncCubit>();
    await cubit.start();
    final ended = cubit.stream.firstWhere((state) => state is! SyncRunning);
    _network.goOnline();
    await ended;
  }

  /// The account signs in with the `Login` the app registers; the
  /// download and the sync it starts end. It had signed out before, so its
  /// progress is still on the device and the guest plays (D-237).
  Future<void> whenTheAccountSignsIn() async {
    final getIt = await _register();
    final profiles = getIt<IProfileRepository>();
    await profiles.activate(await profiles.guest());
    final ended = getIt<SyncCubit>().stream.firstWhere(
      (state) => state is! SyncRunning,
    );
    _signIn = await getIt<ICommandService<Credentials, Profile>>().execute(
      const Credentials(
        email: AccountMother.email,
        password: AccountMother.password,
      ),
    );
    await ended;
  }

  /// The player accepts to import the guest's progress with the import the
  /// app registers; the sync it starts ends (RN-COM-88).
  Future<void> whenTheGuestProgressIsImported() async {
    final getIt = await _register();
    final ended = getIt<SyncCubit>().stream.firstWhere(
      (state) => state is! SyncRunning,
    );
    _imported = await getIt<ICommandService<ImportGuestProgress, GuestImport>>()
        .execute(const ImportGuestProgress());
    if (_imported case Right(value: GuestImport(saved: > 0))) {
      await ended;
    } else {
      // No sync starts: the stream closes at the end of the test.
      ended.ignore();
    }
  }

  /// The app asks, with the question it registers, whether the guest has
  /// progress to import (RN-COM-88).
  Future<void> whenItAsksWhetherTheGuestHasProgress() async {
    final getIt = await _register();
    _hasProgress = await getIt<ICommandService<CheckGuestProgress, bool>>()
        .execute(const CheckGuestProgress());
  }

  /// Another use case without parameters is registered beside the app's,
  /// one that answers a flag and one that answers a number, as a future
  /// story would add them.
  Future<void> whenOtherUseCasesWithoutParametersAreRegistered() async {
    final getIt = await _register();
    try {
      getIt
        ..registerSingleton<ICommandService<(), bool>>(const _Answers(true))
        ..registerSingleton<ICommandService<(), int>>(const _Answers(1));
    } on Object catch (error) {
      _registrationError = error;
    }
  }

  Future<GetIt> _register() async {
    final getIt = _getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await registerDependencies(
      getIt,
      rootBundle,
      newSeed: () => 1,
      databaseExecutor: NativeDatabase.memory(),
      clock: _clock,
      logger: FakeLogger(),
      sessions: _sessions,
      baseUrl: _baseUrl,
      httpAdapter: _server,
      delay: FakeDelay(_clock),
      connectivity: _network,
    );
    addTearDown(_network.close);
    await getIt<IProfileRepository>().activate(_account);
    for (final (game, progress) in _saved) {
      await getIt<IProgressRepository>().save(_account.id, game, progress);
    }
    final outbox = LocalSyncOutbox(
      DriftProgressStorage(getIt<AppDatabase>()),
    );
    for (final (game, progress) in _confirmed) {
      await outbox.keepConfirmed(_account.id, game, progress);
    }
    for (final (game, progress) in _guest) {
      await getIt<IProgressRepository>().save(ProfileId.guest, game, progress);
    }
    return getIt;
  }

  /// The app learns that the guest [has] progress to import, or not.
  void thenTheGuestHasProgress({required bool has}) {
    expect(_hasProgress, Right<AppFailure, bool>(has));
  }

  /// The other use cases were registered, and the guest's question and
  /// import are still the app's.
  void thenEachUseCaseKeepsItsOwnRegistration() {
    expect(_registrationError, isNull);
    final getIt = _getIt ?? (throw StateError('no when… ran'));
    expect(getIt<ICommandService<(), bool>>(), isA<_Answers<bool>>());
    expect(getIt<ICommandService<(), int>>(), isA<_Answers<int>>());
    expect(
      getIt<ICommandService<CheckGuestProgress, bool>>(),
      isNot(isA<_Answers<bool>>()),
    );
    expect(
      getIt<ICommandService<ImportGuestProgress, GuestImport>>(),
      isNotNull,
    );
  }

  /// The sync of the app tells the player [state] (API-08).
  void thenTheSyncShows(SyncState state) {
    expect(_theGetIt<SyncCubit>().state, state);
  }

  /// Nothing went out to the API.
  void thenNothingWentOut() {
    expect(_server.requests, isEmpty);
  }

  /// What the account saved in [game] is still in the queue (RN-COM-87).
  Future<void> thenTheQueueStillHas(GameKey game) async {
    final pending = await LocalSyncOutbox(
      DriftProgressStorage(_theGetIt<AppDatabase>()),
    ).pending(_account.id);
    expect(pending.map((entry) => entry.game), contains(game));
  }

  /// The account has [json], a `gameProgress` of the contract, on the
  /// device.
  Future<void> thenTheAccountHasTheJson(Map<String, Object?> json) async {
    for (final (game, progress) in _read(json)) {
      await thenTheAccountHas(game, progress);
    }
  }

  /// Nothing of the account is waiting in the queue.
  Future<void> thenTheQueueIsEmpty() async {
    expect(
      await LocalSyncOutbox(
        DriftProgressStorage(_theGetIt<AppDatabase>()),
      ).pending(_account.id),
      isEmpty,
    );
  }

  /// The requests went to [paths] of the API, in this order.
  void thenTheRequestsWentTo(List<String> paths) {
    expect(_server.requests, [
      for (final path in paths) Uri.parse('$_baseUrl$path'),
    ]);
  }

  /// The account signed in, whatever came after (D-224).
  void thenTheAccountSignedIn() {
    expect(_signIn, isA<Right<AppFailure, Profile>>());
  }

  /// The import took [taken] games and shapes of the guest, and [saved] of
  /// them changed the account's progress (RN-COM-88).
  void thenTheImportTook(int taken, {required int saved}) {
    expect(
      _imported,
      Right<AppFailure, GuestImport>(GuestImport(taken: taken, saved: saved)),
    );
  }

  /// The import was stopped because there is no session, before anything
  /// changed or went out (D-174).
  void thenTheImportAsksToSignIn() {
    expect(
      _imported,
      const Left<AppFailure, GuestImport>(SessionFailure(expired: false)),
    );
    expect(_server.requests, isEmpty);
  }

  /// The guest has [json], a `gameProgress` of the contract, on the device.
  Future<void> thenTheGuestHasTheJson(Map<String, Object?> json) async {
    for (final (game, progress) in _read(json)) {
      expect(
        await _theGetIt<IProgressRepository>().load(ProfileId.guest, game),
        progress,
      );
    }
  }

  /// The guest has no progress left on the device (D-226).
  Future<void> thenTheGuestHasNoProgress() async {
    expect(
      await _theGetIt<IProgressRepository>().all(ProfileId.guest),
      isEmpty,
    );
  }

  /// The spend history of the account on the device is [entries], in any
  /// order (RN-ECO-34).
  Future<void> thenTheAccountSpendHistoryIs(List<SpendEntry> entries) async {
    expect(
      await _theGetIt<ISpendLedgerRepository>().all(_account.id),
      unorderedEquals(entries),
    );
  }

  /// The sync reports [report].
  void thenTheReportIs(SyncReport report) {
    expect(_result, Right<AppFailure, SyncReport>(report));
  }

  /// The sync was stopped because there is no session, before anything
  /// went out (D-174).
  void thenItAsksToSignIn() {
    expect(
      _result,
      const Left<AppFailure, SyncReport>(SessionFailure(expired: false)),
    );
    expect(_server.requests, isEmpty);
  }

  /// The sync failed because the session expired: the player has to sign
  /// in again (RN-COM-87).
  void thenTheSessionExpired() {
    expect(
      _result,
      const Left<AppFailure, SyncReport>(SessionFailure(expired: true)),
    );
  }

  /// The device no longer keeps a session (SEC-MOB-04).
  void thenTheSessionIsForgotten() {
    expect(_sessions.session, isNull);
  }

  /// The only request went to [path] of the API.
  void thenTheRequestWentTo(String path) {
    expect(_server.requests, [Uri.parse('$_baseUrl$path')]);
  }

  /// The account has [progress] in [game] on the device.
  Future<void> thenTheAccountHas(GameKey game, VariantProgress progress) async {
    expect(
      await _theGetIt<IProgressRepository>().load(_account.id, game),
      progress,
    );
  }

  /// The game, shape and progress of each section of [json].
  static Iterable<(GameKey, VariantProgress)> _read(Map<String, Object?> json) {
    final games =
        const ProgressMapper().readAll({
          'games': [json],
        }) ??
        (throw ArgumentError.value(json, 'json', 'is not a gameProgress'));
    return [
      for (final game in games)
        for (final MapEntry(key: topologyId, value: progress)
            in game.sections.entries)
          (GameKey(game.gameId, topologyId), progress),
    ];
  }

  T _theGetIt<T extends Object>() =>
      (_getIt ?? (throw StateError('no when… ran')))<T>();
}

/// A use case without parameters that answers [_answer].
final class _Answers<T> implements ICommandService<(), T> {
  const _Answers(this._answer);

  final T _answer;

  @override
  Future<Either<AppFailure, T>> execute(() command) async => Right(_answer);
}

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_sync_outbox.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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
final class SyncWiringTestApi {
  static const _baseUrl = 'https://api.test';
  static final _account = ProfileMother.account();

  final _server = FakeServer();
  final _sessions = InMemorySessionStore();
  final _clock = FakeClock(startDate: ProgressMother.now);
  final _saved = <(GameKey, VariantProgress)>[];

  GetIt? _getIt;
  Either<AppFailure, SyncReport>? _result;

  /// The account is signed in with a session that is still valid.
  SyncWiringTestApi givenTheAccountIsSignedIn() {
    _sessions.session = SessionMother.of();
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
    );
    await getIt<IProfileRepository>().activate(_account);
    for (final (game, progress) in _saved) {
      await getIt<IProgressRepository>().save(_account.id, game, progress);
    }
    _result = await getIt<ICommandService<(), SyncReport>>().execute(());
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

  /// What the account saved in [game] is still in the queue (RN-COM-87).
  Future<void> thenTheQueueStillHas(GameKey game) async {
    final pending = await DriftSyncOutbox(_theGetIt<AppDatabase>())
        .pending(_account.id);
    expect(pending.map((entry) => entry.game), contains(game));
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

  T _theGetIt<T extends Object>() =>
      (_getIt ?? (throw StateError('no when… ran')))<T>();
}

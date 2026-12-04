import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_server.dart';

/// The download of levels as the app wires it (LVL-01, D-176,
/// ESTRATEGIA-PRUEBAS §5.1): `DownloadLevels` as `registerDependencies`
/// registers it, with the real `DioApiClient`, `HttpLevelGateway`, level
/// validators, aspects and Drift database.
///
/// A test only says what happens: `given…` sets what the server publishes
/// or that the build has no API, and returns this API so the calls chain;
/// a single `when…` downloads the Hexa Sort levels on hexagons, as the
/// level selection does; and `then…` checks what the device keeps, what
/// the download gave and what the log says. The network is a [FakeServer],
/// so no test opens a connection; the database is in memory (D-57); and the
/// retries wait on a [FakeClock], so no wait is real.
final class LevelDownloadWiringTestApi {
  static const _game = GameKey(HexaSortModule.id, 'hex');
  static const _baseUrl = 'https://api.test';

  final _server = FakeServer();
  final _logger = FakeLogger();
  final _clock = FakeClock();
  bool _hasApi = true;

  GetIt? _getIt;
  Either<AppFailure, LevelDownload>? _result;

  /// The server publishes the levels [levels], as the contract writes them,
  /// on its first page (RN-COM-77).
  LevelDownloadWiringTestApi givenTheServerPublishes(
    List<Map<String, Object?>> levels,
  ) {
    _server.answersJson(200, {'levels': levels, 'nextCursor': 'c1'});
    return this;
  }

  /// The server answers 503 to the first [times] requests.
  LevelDownloadWiringTestApi givenTheServerFailsFirst(int times) {
    for (var i = 0; i < times; i++) {
      _server.firstAnswersJson(503, null);
    }
    return this;
  }

  /// The app was built without `API_BASE_URL` (D-207).
  LevelDownloadWiringTestApi givenTheBuildHasNoApiBaseUrl() {
    _hasApi = false;
    return this;
  }

  /// The app registers its dependencies and the level selection downloads
  /// the new Hexa Sort levels on hexagons.
  Future<void> whenTheLevelsAreDownloaded() async {
    final getIt = _getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await registerDependencies(
      getIt,
      rootBundle,
      newSeed: () => 1,
      databaseExecutor: NativeDatabase.memory(),
      logger: _logger,
      baseUrl: _hasApi ? _baseUrl : '',
      httpAdapter: _server,
      delay: FakeDelay(_clock),
    );
    _result = await getIt<ICommandService<GameKey, LevelDownload>>().execute(
      _game,
    );
  }

  /// The download added [added] levels and skipped [skipped].
  void thenTheDownloadReports({required int added, required int skipped}) {
    expect(
      _result,
      Right<AppFailure, LevelDownload>(
        LevelDownload(added: added, skipped: skipped),
      ),
    );
  }

  /// The download failed as without connection, and nothing was thrown.
  void thenTheDownloadFailsAsWithoutConnection() {
    final failure = switch (_result) {
      Left(:final value) => value,
      final other => fail('expected a Left, got $other'),
    };
    expect(failure, isA<NetworkFailure>());
  }

  /// The device keeps the downloaded levels [ids], in any order.
  Future<void> thenTheDownloadedLevelsAre(List<String> ids) async {
    final levels = await _repository.downloaded(_game);
    expect([for (final level in levels) level.id], unorderedEquals(ids));
  }

  /// The device still offers its bundled Hexa Sort levels.
  Future<void> thenTheBundledLevelsAreStillThere() async {
    expect(await _repository.bundled(_game), isNotEmpty);
  }

  /// The download was tried [count] times: the first and its retries
  /// (`NetworkRetryPolicy`, D-162).
  void thenTheDownloadWasTried(int count) {
    expect(
      _logger.messages.where((message) => message == 'DownloadLevels started'),
      hasLength(count),
    );
  }

  /// The development log says how many levels the download [added] and
  /// [skipped] (D-200).
  void thenTheLogSays({required int added, required int skipped}) {
    final finished = _logger.entries.lastWhere(
      (entry) => entry.message == 'DownloadLevels finished',
      orElse: () => fail('the download was not logged as finished'),
    );
    expect(
      finished.data,
      allOf(containsPair('added', added), containsPair('skipped', skipped)),
    );
  }

  /// The app sent no request: it never opened a connection.
  void thenNoRequestWentOut() {
    expect(_server.requests, isEmpty);
  }

  ILevelRepository get _repository =>
      (_getIt ?? (throw StateError('no when… ran')))<ILevelRepository>();
}

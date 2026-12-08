import 'package:dio/dio.dart';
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
import 'leaderboard_json_mother.dart';

/// The ranking as the app wires it (NAV-07, D-212, D-176,
/// ESTRATEGIA-PRUEBAS §5.1): `GetLeaderboard` as `registerDependencies`
/// registers it, with the real `DioApiClient`, `HttpLeaderboardGateway`,
/// aspects and cache.
///
/// A test only says what happens: `given…` says, in order, what the player
/// already saw and when the device went offline, and returns this API so
/// the calls chain; a single `when…` does those steps and opens the
/// ranking of level `sort-any-002` of Hexa Sort on hexagons; and `then…`
/// checks what the player sees. The
/// network is a [FakeServer], so no test opens a connection; the database
/// is in memory (D-57); and the retries wait on a [FakeClock], so no wait
/// is real.
final class LeaderboardWiringTestApi {
  static const _baseUrl = 'https://api.test';
  static final _query = LeaderboardQuery(
    const GameKey(HexaSortModule.id, 'hex'),
    levelId: 'sort-any-002',
  );

  final _server = FakeServer();
  final _clock = FakeClock();

  final _steps = <Future<void> Function()>[];

  GetIt? _getIt;
  Either<AppFailure, LeaderboardPage>? _seen;
  Either<AppFailure, LeaderboardPage>? _result;

  /// The player already opened the ranking while the server answered its
  /// first page (E-COM-3).
  LeaderboardWiringTestApi givenThePlayerSawTheRanking() {
    _steps.add(() async {
      _server.answersJson(200, LeaderboardJsonMother.sortLevel());
      _seen = await (await _ranking()).execute(_query);
    });
    return this;
  }

  /// The device has no connection from now on.
  LeaderboardWiringTestApi givenTheDeviceGoesOffline() {
    _steps.add(() async => _server.fails(DioExceptionType.connectionError));
    return this;
  }

  /// The player opens the ranking of level `sort-any-002` of Hexa Sort.
  Future<void> whenThePlayerOpensTheRanking() async {
    for (final step in _steps) {
      await step();
    }
    _result = await (await _ranking()).execute(_query);
  }

  /// The player sees the page they saw before, with the notice that it is
  /// the last one downloaded.
  void thenThePlayerSeesTheLastPageWithANotice() {
    final seen = switch (_seen) {
      Right(:final value) => value,
      final other => fail('the first page did not arrive: $other'),
    };
    expect(_result, Right<AppFailure, LeaderboardPage>(seen.asCached()));
  }

  /// The player is told there is no connection.
  void thenThePlayerIsToldThereIsNoConnection() {
    expect(_result, const Left<AppFailure, LeaderboardPage>(NetworkFailure()));
  }

  Future<ICommandService<LeaderboardQuery, LeaderboardPage>> _ranking() async {
    final getIt = _getIt ?? await _register();
    return getIt<ICommandService<LeaderboardQuery, LeaderboardPage>>();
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
      logger: FakeLogger(),
      baseUrl: _baseUrl,
      httpAdapter: _server,
      delay: FakeDelay(_clock),
    );
    return getIt;
  }
}

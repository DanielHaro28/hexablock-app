import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_level_gateway.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_logger.dart';
import '../engine/fake_clock.dart';
import '../mothers/level_mother.dart';

/// The download of new levels as a test sees it (LVL-01, D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the device downloaded
/// before, the pages the server publishes after each cursor and the levels
/// that break the rules of their variant, and returns this API so the calls
/// chain; `when…` downloads; `then…` checks the levels and the cursor the
/// device keeps and what the download reports. This class builds the use
/// case and its doubles (D-56), so a constructor that changes is fixed here
/// and in no test (Martin, cap. 28, p. 252).
///
/// Everything happens in one game and cell shape.
final class LevelDownloadTestApi {
  static const _game = GameKey(LevelMother.gameId, LevelMother.topology);

  List<LevelDefinition> _downloaded = const [];
  String? _cursor;
  final _pages = <String?, LevelPage>{};
  final _dropsAfter = <String?>{};
  Set<String> _invalid = const {};
  bool _logged = false;
  final _logger = FakeLogger();

  FakeLevelRepository? _repository;
  FakeLevelGateway? _gateway;
  LevelDownload? _result;
  Object? _error;

  /// The device downloaded [levels] before, and the server gave it
  /// [cursor] (RN-COM-77).
  LevelDownloadTestApi givenTheDeviceDownloaded(
    List<LevelDefinition> levels, {
    required String cursor,
  }) {
    _downloaded = levels;
    _cursor = cursor;
    return this;
  }

  /// After [cursor] (`null`: the first time), the server publishes
  /// [levels] and [rejected] levels that do not follow the contract, and
  /// gives [next] as the cursor that follows.
  LevelDownloadTestApi givenThePageAfter(
    String? cursor,
    List<LevelDefinition> levels, {
    required String next,
    int rejected = 0,
  }) {
    _pages[cursor] = LevelPage(
      levels: levels,
      nextCursor: next,
      rejected: rejected,
    );
    return this;
  }

  /// After [cursor], the server publishes a full page of new levels whose
  /// ids start with [next], [rejected] of them not following the contract,
  /// and gives [next] as the cursor that follows.
  LevelDownloadTestApi givenAFullPageAfter(
    String? cursor, {
    required String next,
    int rejected = 0,
  }) => givenThePageAfter(
    cursor,
    [
      for (var i = 1; i <= LevelPage.maxLevels - rejected; i++)
        LevelMother.level(id: '$next-$i', order: i),
    ],
    next: next,
    rejected: rejected,
  );

  /// The server always has one more full page: `p1`, `p2`… one after the
  /// other, more than one download asks for.
  LevelDownloadTestApi givenAServerThatNeverEnds() {
    String? cursor;
    for (var page = 1; page <= DownloadLevelsUseCase.maxPages + 1; page++) {
      givenAFullPageAfter(cursor, next: 'p$page');
      cursor = 'p$page';
    }
    return this;
  }

  /// The connection drops when the device asks for the page after
  /// [cursor].
  LevelDownloadTestApi givenTheConnectionDropsAfter(String? cursor) {
    _dropsAfter.add(cursor);
    return this;
  }

  /// The levels [ids] break the rules of their variant (RN-COM-71, 76).
  LevelDownloadTestApi givenTheLevelsBreakTheirRules(Set<String> ids) {
    _invalid = ids;
    return this;
  }

  /// The download is logged as a development build logs it: with
  /// `LevelDownloadDescriber` (D-200, SEC-MOB-05).
  LevelDownloadTestApi givenTheDownloadIsLoggedInDevelopment() {
    _logged = true;
    return this;
  }

  /// The device downloads the new levels (LVL-01).
  Future<void> whenTheLevelsAreDownloaded() async {
    final repository = _repository = FakeLevelRepository(
      downloaded: _downloaded,
      cursors: {if (_cursor case final cursor?) _game: cursor},
    );
    final gateway = _gateway = FakeLevelGateway(_pages)
      ..dropsAfter.addAll(_dropsAfter);
    final useCase = DownloadLevelsUseCase(
      gateway,
      repository,
      FakeLevelValidator(_invalid),
    );
    final download = _logged
        ? LoggingAspect(
            useCase,
            _logger,
            FakeClock(),
            name: 'DownloadLevels',
            describe: const LevelDownloadDescriber(),
            verbose: true,
          )
        : useCase;
    try {
      _result = switch (await download.execute(_game)) {
        Right(:final value) => value,
        Left(:final value) => fail('Expected a Right, got a Left with $value'),
      };
    } on NetworkException catch (error) {
      _error = error;
    }
  }

  /// The device keeps the downloaded levels [ids], in any order.
  Future<void> thenTheDownloadedLevelsAre(List<String> ids) async {
    expect([for (final level in await _stored) level.id], unorderedEquals(ids));
  }

  /// The device keeps [count] downloaded levels.
  Future<void> thenTheNumberOfDownloadedLevelsIs(int count) async {
    expect(await _stored, hasLength(count));
  }

  /// The downloaded level [id] is at [version] (RN-COM-72).
  Future<void> thenTheVersionOf(String id, int version) async {
    final level = (await _stored).firstWhere(
      (level) => level.id == id,
      orElse: () => fail('level $id was not downloaded'),
    );
    expect(level.version, version);
  }

  /// The device keeps [cursor] for the next download (RN-COM-77).
  Future<void> thenTheCursorIs(String cursor) async {
    expect(await _repositoryRead.cursor(_game), cursor);
  }

  /// The device wrote nothing: no level and no cursor (D-201).
  void thenTheDeviceSavedNothing() {
    expect(_repositoryRead.stores, 0);
  }

  /// The device asked the server for [count] pages.
  void thenTheServerWasAskedFor(int count) {
    expect(_gateway?.requests, count);
  }

  /// The download added or updated [added] levels and skipped [skipped].
  void thenTheDownloadReports({required int added, required int skipped}) {
    expect(_error, isNull, reason: 'the download threw $_error');
    expect(_result, LevelDownload(added: added, skipped: skipped));
  }

  /// The download stopped because the connection dropped; the use case
  /// lets the error through to `ExceptionAspect` (D-161).
  void thenTheDownloadFailsForTheNetwork() {
    expect(_result, isNull, reason: 'the download finished');
    expect(_error, isA<NetworkException>());
  }

  /// The development log says which game and cell shape the download
  /// asked for when it started, and how many levels it [added] and
  /// [skipped] when it finished (D-200).
  void thenTheDevelopmentLogSays({required int added, required int skipped}) {
    expect(_logger.entries.first.message, 'DownloadLevels started');
    expect(_logger.entries.first.data, {
      'gameId': _game.gameId,
      'topology': _game.topologyId,
    });
    expect(_logger.entries.last.message, 'DownloadLevels finished');
    expect(
      _logger.entries.last.data,
      allOf(containsPair('added', added), containsPair('skipped', skipped)),
    );
  }

  FakeLevelRepository get _repositoryRead =>
      _repository ?? (throw StateError('the levels were not downloaded'));

  Future<List<LevelDefinition>> get _stored =>
      _repositoryRead.downloaded(_game);
}

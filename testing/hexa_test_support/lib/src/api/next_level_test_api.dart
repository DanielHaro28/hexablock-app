import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_delay.dart';
import '../application/fake_logger.dart';
import '../application/fake_metrics.dart';
import '../engine/fake_clock.dart';

/// Resolves the next level of a level-based game as a test sees it (D-176,
/// D-228, RN-COM-72).
final class NextLevelTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');

  late final _CountingLevelRepository _levels = _CountingLevelRepository();
  final _logger = FakeLogger();
  final _metrics = FakeMetrics();

  Either<AppFailure, NextLevelResolution>? _result;
  bool _withAspects = false;

  /// The app bundles [levels].
  NextLevelTestApi givenTheBundledLevels(List<LevelDefinition> levels) {
    _levels.bundledLevels.addAll(levels);
    return this;
  }

  /// The device downloaded [levels].
  NextLevelTestApi givenTheDownloadedLevels(List<LevelDefinition> levels) {
    _levels.downloadedLevels.addAll(levels);
    return this;
  }

  /// The level repository fails when read.
  NextLevelTestApi givenTheStorageFails() {
    _levels.fails = true;
    return this;
  }

  /// The use case runs behind the app's [AspectChain] (AOP).
  NextLevelTestApi givenWrappedInAspects() {
    _withAspects = true;
    return this;
  }

  /// Resolves the level after [currentLevelId].
  Future<void> whenResolvingNextLevelAfter(String currentLevelId) async {
    final clock = FakeClock();
    final ICommandService<NextLevelQuery, NextLevelResolution> service =
        _withAspects
        ? AspectChain(
            _logger,
            _metrics,
            clock,
            verbose: true,
            delay: FakeDelay(clock),
          ).wrap(ResolveNextLevelUseCase(_levels), name: 'ResolveNextLevel')
        : ResolveNextLevelUseCase(_levels);
    _result = await service.execute(NextLevelQuery(_game, currentLevelId));
  }

  /// The next level is [levelId].
  void thenTheNextLevelIs(String levelId) {
    expect(
      _result,
      isA<Right<AppFailure, NextLevelResolution>>().having(
        (r) => r.value,
        'value',
        NextLevelAvailable(levelId),
      ),
    );
  }

  /// The current level is confirmed as the last one in the catalog.
  void thenItIsTheLastLevel() {
    expect(
      _result,
      isA<Right<AppFailure, NextLevelResolution>>().having(
        (r) => r.value,
        'value',
        const LastLevelReached(),
      ),
    );
  }

  /// The current level was not found in the catalog.
  void thenTheCurrentLevelIsMissing() {
    expect(
      _result,
      isA<Right<AppFailure, NextLevelResolution>>().having(
        (r) => r.value,
        'value',
        const CurrentLevelMissing(),
      ),
    );
  }

  /// Resolving failed with a persistence failure and was logged by AOP.
  void thenResolvingFailedAndLogged() {
    expect(
      _result,
      isA<Left<AppFailure, NextLevelResolution>>().having(
        (l) => l.value,
        'failure',
        isA<PersistenceFailure>(),
      ),
    );
    expect(_logger.entries, isNotEmpty);
  }

  /// The bundled and downloaded sources were each read exactly [times] times.
  void thenEachSourceWasRead(int times) {
    expect(_levels.bundledReads, times);
    expect(_levels.downloadedReads, times);
  }
}

final class _CountingLevelRepository implements ILevelRepository {
  final List<LevelDefinition> bundledLevels = [];
  final List<LevelDefinition> downloadedLevels = [];
  bool fails = false;
  int bundledReads = 0;
  int downloadedReads = 0;

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async {
    bundledReads++;
    if (fails) throw const PersistenceException();
    return List.unmodifiable(bundledLevels);
  }

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async {
    downloadedReads++;
    if (fails) throw const PersistenceException();
    return List.unmodifiable(downloadedLevels);
  }

  @override
  Future<String?> cursor(GameKey game) async => null;

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) async {}
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_cubit.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_state.dart';

/// Exercises [LevelExitsCubit] as a test sees it (D-176, T-37).
final class LevelExitsTestApi {
  static const _game = GameKey('hexa-fit', 'hex');

  final _service = _StubResolveNextLevel();
  LevelExitsCubit? _cubit;
  final List<LevelExitsState> _emitted = [];
  StreamSubscription<LevelExitsState>? _subscription;

  /// Resolving the next level returns [nextId].
  LevelExitsTestApi givenNextLevelIs(String nextId) {
    _service.answer = Right(NextLevelAvailable(nextId));
    return this;
  }

  /// The current level is the last one in the catalog.
  LevelExitsTestApi givenCurrentLevelIsLast() {
    _service.answer = const Right(LastLevelReached());
    return this;
  }

  /// The current level is missing from the catalog.
  LevelExitsTestApi givenCurrentLevelIsMissing() {
    _service.answer = const Right(CurrentLevelMissing());
    return this;
  }

  /// Reading the catalog fails.
  LevelExitsTestApi givenCatalogFails() {
    _service.answer = const Left(PersistenceFailure());
    return this;
  }

  /// Resolution stays pending until [whenLateResultArrives] completes it.
  LevelExitsTestApi givenPendingResolution() {
    _service.pending = Completer<Either<AppFailure, NextLevelResolution>>();
    return this;
  }

  /// Creates the cubit without loading yet.
  void whenCreated({String levelId = 'fit-hex-001'}) {
    _cubit = LevelExitsCubit(
      resolveNextLevel: _service,
      game: _game,
      levelId: levelId,
    );
  }

  /// Loads the next level resolution.
  Future<void> whenLoaded({String levelId = 'fit-hex-001'}) async {
    _cubit ??= LevelExitsCubit(
      resolveNextLevel: _service,
      game: _game,
      levelId: levelId,
    );
    await _cubit!.load();
  }

  /// Starts loading, closes the cubit, and then completes the pending query.
  Future<void> whenClosedBeforeResolutionFinishes() async {
    _cubit = LevelExitsCubit(
      resolveNextLevel: _service,
      game: _game,
      levelId: 'fit-hex-001',
    );
    _subscription = _cubit!.stream.listen(_emitted.add);
    final loading = _cubit!.load();
    await _cubit!.close();
    _service.pending!.complete(const Right(LastLevelReached()));
    await loading;
    await _subscription?.cancel();
  }

  /// The cubit state is [expected].
  void thenStateIs(LevelExitsState expected) {
    expect(_cubit?.state, expected);
  }

  /// No state was emitted after closing.
  void thenNoStateWasEmitted() {
    expect(_emitted, isEmpty);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _cubit?.close();
  }
}

final class _StubResolveNextLevel
    implements ICommandService<NextLevelQuery, NextLevelResolution> {
  Either<AppFailure, NextLevelResolution> answer = const Right(
    LastLevelReached(),
  );
  Completer<Either<AppFailure, NextLevelResolution>>? pending;

  @override
  Future<Either<AppFailure, NextLevelResolution>> execute(
    NextLevelQuery command,
  ) => pending?.future ?? Future.value(answer);
}

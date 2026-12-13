import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/settings/active_cell_shape.dart';

/// The cell shape the app plays with, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the app offers hexagons, its default, and
/// squares, over a device that keeps its settings in memory.
final class ActiveCellShapeTestApi {
  final _settings = InMemorySettingsRepository();
  final _savedGames = FakeSavedGameRepository<Object>();
  final _profiles = FakeProfileRepository();
  final _queued = <Completer<Either<AppFailure, CellShapeChoice>>>[];

  late final _shape = ActiveCellShape(
    _queued.isEmpty
        ? ExceptionAspect(
            GetCellShapeUseCase(_settings, _savedGames, _profiles),
            FakeLogger(),
            name: 'GetCellShape',
          )
        : _QueuedCellShape(_queued),
    available: () => const ['hex', 'square'],
    fallback: 'hex',
  );

  /// The player chose [shape].
  ActiveCellShapeTestApi givenThePlayerChose(String shape) {
    _settings.saved = SettingsMother.withCellShape(shape);
    return this;
  }

  /// The guest left a game unfinished on [shape].
  ActiveCellShapeTestApi givenAGameInProgressOn(String shape) {
    _savedGames.scheduleSave(
      SavedGameKey(ProfileId.guest, GameKey('hexa-lines', shape)),
      const SavedGame(Object()),
    );
    return this;
  }

  /// The device cannot be read.
  ActiveCellShapeTestApi givenTheStorageFails() {
    _settings.failing = true;
    return this;
  }

  String? _firstResult;
  String? _secondResult;

  /// The app asks which shape to play with.
  Future<void> whenTheShapeIsRead() => _shape.refresh();

  /// Two refreshes overlap and the earlier one completes after the newer one.
  Future<void> whenAnEarlierRefreshFinishesAfter({
    required String earlier,
    required String latest,
  }) async {
    final first = Completer<Either<AppFailure, CellShapeChoice>>();
    final second = Completer<Either<AppFailure, CellShapeChoice>>();
    _queued.addAll([first, second]);
    final firstRefresh = _shape.refresh();
    final secondRefresh = _shape.refresh();
    second.complete(Right(CellShapeChoice(latest, locked: false)));
    _secondResult = await secondRefresh;
    first.complete(Right(CellShapeChoice(earlier, locked: false)));
    _firstResult = await firstRefresh;
  }

  /// Two refreshes overlap and the earlier one completes before the newer one.
  Future<void> whenAnEarlierRefreshFinishesFirst({
    required String earlier,
    required String latest,
  }) async {
    final first = Completer<Either<AppFailure, CellShapeChoice>>();
    final second = Completer<Either<AppFailure, CellShapeChoice>>();
    _queued.addAll([first, second]);
    final firstRefresh = _shape.refresh();
    final secondRefresh = _shape.refresh();
    first.complete(Right(CellShapeChoice(earlier, locked: false)));
    await Future<void>.delayed(Duration.zero);
    second.complete(Right(CellShapeChoice(latest, locked: false)));
    _secondResult = await secondRefresh;
    _firstResult = await firstRefresh;
  }

  /// New games are played with [shape], and displaced callers receive it too.
  void thenTheShapeIs(String shape) {
    expect(_shape.id, shape);
  }

  /// Both overlapping callers observed [shape] as their returned value.
  void thenBothCallersReceived(String shape) {
    expect(_firstResult, shape);
    expect(_secondResult, shape);
  }
}

final class _QueuedCellShape implements ICommandService<(), CellShapeChoice> {
  _QueuedCellShape(this._queued);

  final List<Completer<Either<AppFailure, CellShapeChoice>>> _queued;

  @override
  Future<Either<AppFailure, CellShapeChoice>> execute(() command) =>
      _queued.removeAt(0).future;
}

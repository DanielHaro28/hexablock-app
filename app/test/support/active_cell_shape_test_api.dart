import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/active_cell_shape.dart';

/// The cell shape the app plays with, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the app offers hexagons, its default, and
/// squares, over a device that keeps its settings in memory.
final class ActiveCellShapeTestApi {
  final _settings = InMemorySettingsRepository();
  final _savedGames = FakeSavedGameRepository<Object>();
  final _profiles = FakeProfileRepository();

  late final _shape = ActiveCellShape(
    ExceptionAspect(
      GetCellShapeUseCase(_settings, _savedGames, _profiles),
      FakeLogger(),
      name: 'GetCellShape',
    ),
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

  /// The app asks which shape to play with.
  Future<void> whenTheShapeIsRead() => _shape.refresh();

  /// New games are played with [shape].
  void thenTheShapeIs(String shape) {
    expect(_shape.id, shape);
  }
}

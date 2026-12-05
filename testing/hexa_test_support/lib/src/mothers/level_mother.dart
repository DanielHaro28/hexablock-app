import 'package:hexa_application/hexa_application.dart';

/// Valid levels for the use case tests, built in one place (D-176;
/// Khorikov, p. 45).
///
/// Every value has a default, so a test only names the data it is about: a
/// level `lvl-001` of the fake game and cell shape in place 1, version 1,
/// with an empty variant section (the use cases never read it, D-185).
abstract final class LevelMother {
  /// The `gameId` of the fake game.
  static const gameId = 'fake-game';

  /// The topology of the fake game.
  static const topology = 'fake-shape';

  /// A level [id] in place [order] at [version], of [game] on [shape].
  static LevelDefinition level({
    String id = 'lvl-001',
    int order = 1,
    int version = 1,
    String game = gameId,
    String shape = topology,
  }) => LevelDefinition(
    id: id,
    gameId: game,
    topology: shape,
    order: order,
    version: version,
    name: {'es': 'Nivel $order', 'en': 'Level $order'},
    variant: const {},
  );
}

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'registries.dart';
import 'variant_module.dart';

/// Draws the seed of a new game when the player gives none (RN-COM-45).
typedef SeedSource = int Function();

/// The cell shape of a new game until NAV-08 lets the player choose one:
/// hexagons (RN-TOP-30).
const defaultTopology = 'hex';

/// The screen of a new game of [gameId], or with [resume] of its saved one, on the default cell shape, with
/// what `registerDependencies` registered in [getIt], on the level [levelId]
/// for a game played by levels.
///
/// The home screen opens it from the card of a game without levels
/// (NAV-01), through `pageFor`; the level selection opens it with the level the
/// player chose (HS-01).
Widget openGame(
  GetIt getIt,
  String gameId, {
  String? levelId,
  bool resume = false,
}) {
  final entry = getIt<TopologyRegistry>()[defaultTopology];
  final module = getIt<VariantRegistry>()[gameId];
  final options = resume
      ? const ContinueSaved()
      : StartNew(NewGameOptions(seed: getIt<SeedSource>()(), levelId: levelId));
  return entry.accept(OpenGame(module, options));
}

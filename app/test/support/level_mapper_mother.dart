import 'package:hexablock_app/adapters/mappers/level_family.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';
import 'package:hexablock_app/config/hexa_fit_module.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:hexablock_app/config/registries.dart';

/// The [LevelMapper]s of the tests, built in one place (D-176): the one of
/// the app, with the level families its modules declare (#372), and one
/// that also reads the levels of a game the app does not have.
abstract final class LevelMapperMother {
  /// The `gameId` of a game played by levels that only these tests have.
  static const fillGameId = 'hexa-fill';

  /// Reads the levels of Hexa Fit and Hexa Sort, as `registerDependencies`
  /// registers their modules.
  static LevelMapper ofTheApp() => LevelMapper(_registry().of);

  /// [ofTheApp] with the levels of [fillGameId] too, `fill-<topology>-<nnn>`
  /// and also for any cell shape, registered without changing the mapper.
  static LevelMapper withAFifthGame() =>
      LevelMapper((_registry()..add(fillGameId, const LevelFamily('fill'))).of);

  static LevelFamilyRegistry _registry() => LevelFamilyRegistry()
    ..add(HexaFitModule.id, HexaFitModule.levels)
    ..add(HexaSortModule.id, HexaSortModule.levels);
}

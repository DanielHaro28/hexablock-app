import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/mappers/sort_level_mapper.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_repository.dart';

/// The levels the app ships, as a test sees them (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): what `AssetLevelRepository` reads from the app's assets.
///
/// A test only says what happens: a single `when…` reads the bundled levels
/// of a game and a cell shape, and `then…` checks which ones came and that
/// each one is a valid level of its variant. This class builds the
/// repository on the app's real asset bundle, so the tests check the files
/// that ship (D-53).
final class BundledLevelsTestApi {
  List<LevelDefinition>? _read;

  /// The bundled levels of [gameId] on the cell shape [topologyId] are read.
  Future<void> whenTheBundledLevelsAreRead(
    String gameId,
    String topologyId,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    _read = await AssetLevelRepository(rootBundle)
        .bundled(GameKey(gameId, topologyId));
  }

  /// [count] levels came.
  void thenThereAreLevels(int count) {
    expect(_levels, hasLength(count));
  }

  /// At least [count] levels came.
  void thenThereAreAtLeastLevels(int count) {
    expect(_levels.length, greaterThanOrEqualTo(count));
  }

  /// Every level that came is for [topologies].
  void thenEveryLevelIsFor(Set<String> topologies) {
    expect({
      for (final level in _levels) level.topology,
    }, everyElement(isIn(topologies)));
  }

  /// Every level that came is a valid Hexa Sort level on hexagons with the
  /// board of RN-HS-10 (RN-HS-12).
  void thenEveryLevelIsAValidSortLevelOnHexagons() {
    for (final level in _levels) {
      expect(
        () => const SortLevelMapper().fromDefinition(
          level,
          SortLevelMother.topology,
          SortLevelMother.board,
          (cell) => HexCoord(cell[0], cell[1]),
        ),
        returnsNormally,
        reason: level.id,
      );
    }
  }

  /// The levels that came have different ids and different orders.
  void thenNoTwoLevelsShareAnIdOrAnOrder() {
    expect({for (final level in _levels) level.id}, hasLength(_levels.length));
    expect({
      for (final level in _levels) level.order,
    }, hasLength(_levels.length));
  }

  /// Every level that came is a level of [gameId].
  void thenEveryLevelIsOf(String gameId) {
    expect(_levels.map((level) => level.gameId), everyElement(gameId));
  }

  List<LevelDefinition> get _levels =>
      _read ?? (throw StateError('the levels were not read'));
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';
import 'package:hexablock_app/config/fit_level_validator.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:hexablock_app/config/registries.dart';
import 'package:hexablock_app/config/sort_level_validator.dart';
import 'package:hexablock_app/config/topology_entry.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';

import 'lines_config_json_mother.dart';
import 'sort_config_json_mother.dart';

/// The validation of a downloaded level as a test sees it (LVL-01, D-176,
/// ESTRATEGIA-PRUEBAS §5.1): whether `DownloadLevelsUseCase` may keep it
/// (RN-COM-71, RN-COM-76, SEC-MOB-06, D-200).
///
/// A test only says what happens: `given…` sets the level, as the contract
/// writes it, and returns this API so the calls chain; a single `when…`
/// checks it for a game and cell shape; and `then…` says whether it was
/// accepted. This class builds the validators as the composition root
/// does: a [LevelValidatorRegistry] with the [SortLevelValidator] of Hexa
/// Sort, over the shipped `hexa-sort.json`, and the [FitLevelValidator] of
/// Hexa Fit, both on the hexagons, so a constructor that changes is fixed
/// here and in no test (Martin, cap. 28, p. 252).
final class LevelValidatorTestApi {
  LevelDefinition? _level;
  Map<String, Object?> _config = SortConfigJsonMother.shipped();
  bool? _accepted;
  Object? _error;

  /// The server publishes the level [json] (`docs/contracts/examples/`, or
  /// a broken version of one from `LevelJsonMother`).
  LevelValidatorTestApi givenTheLevel(Map<String, Object?> json) {
    _level = const LevelMapper().fromJson(json);
    return this;
  }

  /// The `hexa-sort.json` of the app has no board for any cell shape: a
  /// mistake of the app, not of the level.
  LevelValidatorTestApi givenTheConfigurationHasNoBoards() {
    _config = SortConfigJsonMother.withoutBoards();
    return this;
  }

  /// The level is checked for [gameId] (Hexa Sort by default) on the cell
  /// shape [topology] (hexagons by default).
  void whenItIsCheckedFor({
    String gameId = HexaSortModule.id,
    String topology = 'hex',
  }) {
    final level = _level ?? (throw StateError('no givenTheLevel'));
    final topologies = TopologyRegistry()
      ..add(
        const TopologyEntry(
          HexTopology(),
          HexLayout(),
          LinesConfigJsonMother.hexCell,
          _writeCell,
        ),
      );
    final validators = LevelValidatorRegistry()
      ..add(HexaSortModule.id, SortLevelValidator(_config, topologies))
      ..add('hexa-fit', FitLevelValidator(topologies));
    try {
      _accepted = validators.accepts(level, GameKey(gameId, topology));
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The level is valid: the download keeps it.
  void thenItIsAccepted() {
    expect(_error, isNull, reason: 'the validator threw $_error');
    expect(_accepted, isTrue);
  }

  /// The validator threw a [FormatException]: the configuration of the app
  /// is wrong, so the download stops instead of skipping the level.
  void thenItFailsForTheConfiguration() {
    expect(_accepted, isNull);
    expect(_error, isFormatException);
  }

  /// The level is not valid: the download skips it, and the validator did
  /// not throw (D-200).
  void thenItIsRejected() {
    expect(_error, isNull, reason: 'the validator threw $_error');
    expect(_accepted, isFalse);
  }
}

List<int> _writeCell(HexCoord cell) => [cell.q, cell.r];

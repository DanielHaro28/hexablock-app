import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../adapters/mappers/board_config_mapper.dart';
import '../adapters/mappers/sort_level_mapper.dart';
import 'registries.dart';
import 'topology_entry.dart';

/// Checks a downloaded Hexa Sort level with every rule the app knows
/// (RN-COM-71, RN-COM-76, SEC-MOB-06, D-200): the contract of its section
/// and RN-HS-12, geometric rules included, on the cell shape of the game.
///
/// It builds the level as a game would start it (D-188): [SortLevelMapper]
/// reads the section and directs the domain's `SortLevelBuilder`, on the
/// topology of the game, with the default board of `hexa-sort.json` for a
/// level of topology `any`. So a level it accepts is one the factory can
/// build. It never throws for a level, by construction: a level that
/// cannot be read or built, for whatever reason, or whose cell shape the
/// app does not offer, is not valid. Only its own configuration is not
/// excused: a `hexa-sort.json` without the board of an offered cell shape
/// is a programming error, so the `FormatException` goes up to the aspects,
/// which log it, and the download stops before it moves the cursor.
final class SortLevelValidator implements ILevelValidator {
  /// A validator with the decoded `assets/config/hexa-sort.json` and the
  /// cell shapes of [_topologies].
  const SortLevelValidator(this._config, this._topologies);

  final Map<String, Object?> _config;
  final TopologyRegistry _topologies;

  @override
  bool accepts(LevelDefinition level, GameKey game) =>
      _topologies.contains(game.topologyId) &&
      _topologies[game.topologyId].accept(_Builds(level, _config));
}

/// Whether the level builds on the visited cell shape.
final class _Builds implements TopologyEntryVisitor<bool> {
  const _Builds(this._level, this._config);

  final LevelDefinition _level;
  final Map<String, Object?> _config;

  @override
  bool visit<C extends Coord>(TopologyEntry<C> entry) {
    // Outside the `try`: a configuration of the app that breaks is not the
    // fault of the level, and must not skip every level as invalid.
    final board = const BoardConfigMapper().boardOf(_config, entry.topology.id);
    try {
      const SortLevelMapper().fromDefinition(
        _level,
        entry.topology,
        board,
        entry.coordOf,
      );
      return true;
    } on FormatException {
      return false;
    } on InvalidSortLevel {
      return false;
    } on ArgumentError {
      // A cell that the topology refuses, such as a coordinate a future
      // cell shape cannot have: the level is not valid either.
      return false;
    } on Object {
      // Anything else the mapper or the builder might throw for a level
      // that comes from outside the app: the port promises never to throw
      // (D-200), so a strange level is skipped and the download goes on
      // instead of stopping on it every time (SEC-MOB-06).
      return false;
    }
  }
}

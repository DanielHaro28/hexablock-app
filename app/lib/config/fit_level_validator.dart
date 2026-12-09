import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/mappers/fit_level_mapper.dart';
import 'registries.dart';
import 'topology_entry.dart';

/// Checks a downloaded Hexa Fit level with every rule the app knows
/// (RN-COM-71, RN-COM-76, SEC-MOB-06, D-200): the contract of its section
/// and RN-HF-12, including (f), which only the app can check because it
/// turns the shapes (D-19).
///
/// It builds the level as a game would start it (D-188): [FitLevelMapper]
/// reads the section and directs the domain's `FitLevelBuilder` on the
/// topology of the game. It never throws for a level: one that cannot be
/// read or built, for whatever reason, or whose cell shape the app does not
/// offer, is not valid.
final class FitLevelValidator implements ILevelValidator {
  /// A validator over the cell shapes of [_topologies].
  const FitLevelValidator(this._topologies);

  final TopologyRegistry _topologies;

  @override
  bool accepts(LevelDefinition level, GameKey game) =>
      _topologies.contains(game.topologyId) &&
      _topologies[game.topologyId].accept(_Builds(level));
}

/// Whether the level builds on the visited cell shape.
final class _Builds implements TopologyEntryVisitor<bool> {
  const _Builds(this._level);

  final LevelDefinition _level;

  @override
  bool visit<C extends Coord>(TopologyEntry<C> entry) {
    try {
      const FitLevelMapper().fromDefinition(
        _level,
        entry.topology,
        entry.coordOf,
      );
      return true;
    } on Object {
      // A level comes from outside the app and the port promises never to
      // throw (D-200), so whatever it breaks, it is skipped (SEC-MOB-06).
      return false;
    }
  }
}

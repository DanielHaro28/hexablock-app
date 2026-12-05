import '../game_keys.dart';
import '../level.dart';

/// Checks the section of a level with the rules of its variant
/// (RN-COM-71, RN-COM-76, SEC-MOB-06), also the geometric ones (D-19).
///
/// The use cases never read the section (D-185): the module of each
/// variant does, with its own mapper and builder (ARQ-02 §11).
abstract interface class ILevelValidator {
  /// Whether [level] is a valid level of its variant played on the cell
  /// shape of [game]. It never throws: a level it cannot read is not valid.
  bool accepts(LevelDefinition level, GameKey game);
}

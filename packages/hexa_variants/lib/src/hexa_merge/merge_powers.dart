import 'package:hexa_engine/hexa_engine.dart';

import 'merge_moves.dart';

/// The three powers of Hexa Merge, all of them rescue powers (RN-HM-90,
/// RN-POD-20): their catalog `id`s live here and in the shop catalog,
/// never in the engine (D-266).
abstract final class MergePowers {
  /// The Hammer: one cell with a tile or a stone is emptied (RN-HM-91).
  static const hammer = PowerSpec(
    'merge-hammer',
    target: PowerTarget.cell,
    isRescue: true,
  );

  /// The Swap: two tiles of different value change places (RN-HM-92).
  static const swap = PowerSpec(
    'merge-swap',
    target: PowerTarget.twoCells,
    isRescue: true,
  );

  /// The Broom: every tile of value 2 goes away (RN-HM-93).
  static const broom = PowerSpec('merge-broom', isRescue: true);

  /// The value of the tiles the Broom takes away (RN-HM-93).
  static const broomTileValue = 2;

  /// The three, in the order of the power bar (RN-POD-40).
  static const all = [hammer, swap, broom];

  /// The move of the power [powerId] on what the player tapped, or `null`
  /// if [powerId] is not a power of Hexa Merge or [target] is not what it
  /// needs (RN-POD-41): a cell `C` for the Hammer, a record `(C, C)` for
  /// the Swap and nothing for the Broom. Whether the move is valid is
  /// decided by the rules, as for any move (RN-POD-04).
  static MergeMove<C>? moveOf<C extends Coord>(
    String powerId,
    Object? target,
  ) => switch ((powerId, target)) {
    ('merge-hammer', final C cell) => MergeHammerMove(cell),
    ('merge-swap', (final C first, final C second)) => MergeSwapMove(
      first,
      second,
    ),
    ('merge-broom', _) => const MergeBroomMove(),
    _ => null,
  };
}

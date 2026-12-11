/// Modifiers in the order in which a tray refill tries to spawn them.
enum LinesModifier { flower, wax, ice }

/// One modifier's score threshold, board limit and chance (RN-HL-100).
final class LinesModifierSpawn {
  LinesModifierSpawn({
    required this.fromScore,
    required this.max,
    required this.chance,
  }) {
    RangeError.checkNotNegative(fromScore, 'fromScore');
    RangeError.checkNotNegative(max, 'max');
    RangeError.checkValueInInterval(chance, 0, 100, 'chance');
  }

  final int fromScore;
  final int max;
  final int chance;
}

/// Shared modifier configuration for all Hexa Lines topologies.
final class LinesModifiers {
  LinesModifiers({
    required this.flower,
    required this.wax,
    required this.ice,
    required this.flowerPoints,
  }) {
    RangeError.checkNotNegative(flowerPoints, 'flowerPoints');
  }

  final LinesModifierSpawn flower;
  final LinesModifierSpawn wax;
  final LinesModifierSpawn ice;
  final int flowerPoints;
}

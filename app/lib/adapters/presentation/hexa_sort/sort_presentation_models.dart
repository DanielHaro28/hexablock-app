/// Visual color token for a Hexa Sort disc (T-35).
final class SortTileColorVisual {
  const SortTileColorVisual(this.name);

  final String name;

  @override
  bool operator ==(Object other) =>
      other is SortTileColorVisual && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'SortTileColorVisual($name)';
}

/// Visual stack of discs in Hexa Sort, ordered from bottom to top (T-35).
final class SortStackVisual {
  SortStackVisual(Iterable<SortTileColorVisual> tiles)
    : tiles = List.unmodifiable(tiles);

  final List<SortTileColorVisual> tiles;

  int get height => tiles.length;

  SortTileColorVisual get topColor => tiles.last;

  SortStackVisual withBlockOnTop(SortTileColorVisual color, int count) =>
      SortStackVisual([...tiles, ...List.filled(count, color)]);

  @override
  bool operator ==(Object other) =>
      other is SortStackVisual && _sameTiles(other.tiles);

  bool _sameTiles(List<SortTileColorVisual> others) {
    if (others.length != tiles.length) return false;
    for (var i = 0; i < tiles.length; i++) {
      if (others[i] != tiles[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(tiles);
}

/// Visual modifier countdown kind in Hexa Sort (T-35).
enum SortCountdownKindVisual { wasp, coveredComb }

/// Variant-specific presentation events for Hexa Sort (T-35).
sealed class SortEventVisual {
  const SortEventVisual();
}

final class SortStackPlacedVisual extends SortEventVisual {
  const SortStackPlacedVisual(this.cellKey, this.stack);

  final String cellKey;
  final SortStackVisual stack;

  @override
  bool operator ==(Object other) =>
      other is SortStackPlacedVisual &&
      other.cellKey == cellKey &&
      other.stack == stack;

  @override
  int get hashCode => Object.hash(cellKey, stack);
}

final class SortStackDiscardedVisual extends SortEventVisual {
  const SortStackDiscardedVisual();
}

final class SortStackOfferedVisual extends SortEventVisual {
  const SortStackOfferedVisual(this.stack);

  final SortStackVisual stack;

  @override
  bool operator ==(Object other) =>
      other is SortStackOfferedVisual && other.stack == stack;

  @override
  int get hashCode => stack.hashCode;
}

final class SortStackTransferredVisual extends SortEventVisual {
  const SortStackTransferredVisual(
    this.originKey,
    this.destinationKey,
    this.color,
    this.count,
  );

  final String originKey;
  final String destinationKey;
  final SortTileColorVisual color;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is SortStackTransferredVisual &&
      other.originKey == originKey &&
      other.destinationKey == destinationKey &&
      other.color == color &&
      other.count == count;

  @override
  int get hashCode => Object.hash(originKey, destinationKey, color, count);
}

final class SortGoalCompletedVisual extends SortEventVisual {
  const SortGoalCompletedVisual(this.cellKey, this.color, this.count);

  final String cellKey;
  final SortTileColorVisual color;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is SortGoalCompletedVisual &&
      other.cellKey == cellKey &&
      other.color == color &&
      other.count == count;

  @override
  int get hashCode => Object.hash(cellKey, color, count);
}

final class SortStackRemovedVisual extends SortEventVisual {
  const SortStackRemovedVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is SortStackRemovedVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

final class SortStacksSwappedVisual extends SortEventVisual {
  const SortStacksSwappedVisual(this.firstKey, this.secondKey);

  final String firstKey;
  final String secondKey;

  @override
  bool operator ==(Object other) =>
      other is SortStacksSwappedVisual &&
      other.firstKey == firstKey &&
      other.secondKey == secondKey;

  @override
  int get hashCode => Object.hash(firstKey, secondKey);
}

final class SortCountdownChangedVisual extends SortEventVisual {
  const SortCountdownChangedVisual(this.cellKey, this.kind, this.remaining);

  final String cellKey;
  final SortCountdownKindVisual kind;
  final int remaining;

  @override
  bool operator ==(Object other) =>
      other is SortCountdownChangedVisual &&
      other.cellKey == cellKey &&
      other.kind == kind &&
      other.remaining == remaining;

  @override
  int get hashCode => Object.hash(cellKey, kind, remaining);
}

/// Visual preview of placing a Hexa Sort stack (T-35).
final class SortPreviewVisual {
  const SortPreviewVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is SortPreviewVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

/// Variant-specific presentation state for Hexa Sort (T-35).
final class SortExtraVisual {
  SortExtraVisual({
    required this.moves,
    required this.goalsMet,
    required this.goals,
    required this.tray,
    required this.sampleCellKey,
    required Map<String, int> wasps,
    required Map<String, int> covered,
    required Iterable<String> honeyCells,
  }) : wasps = Map.unmodifiable(wasps),
       covered = Map.unmodifiable(covered),
       honeyCells = Set.unmodifiable(honeyCells);

  final int moves;
  final int goalsMet;
  final int goals;
  final SortStackVisual tray;
  final String sampleCellKey;
  final Map<String, int> wasps;
  final Map<String, int> covered;
  final Set<String> honeyCells;

  @override
  bool operator ==(Object other) =>
      other is SortExtraVisual &&
      other.moves == moves &&
      other.goalsMet == goalsMet &&
      other.goals == goals &&
      other.tray == tray &&
      other.sampleCellKey == sampleCellKey &&
      _sameMap(other.wasps, wasps) &&
      _sameMap(other.covered, covered) &&
      other.honeyCells.length == honeyCells.length &&
      other.honeyCells.containsAll(honeyCells);

  static bool _sameMap(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    moves,
    goalsMet,
    goals,
    tray,
    sampleCellKey,
    Object.hashAllUnordered(
      wasps.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(
      covered.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(honeyCells),
  );
}

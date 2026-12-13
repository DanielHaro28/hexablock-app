/// Visual tile value in Hexa Merge (T-35).
final class MergeTileVisual {
  const MergeTileVisual(this.value);

  final int value;

  @override
  bool operator ==(Object other) =>
      other is MergeTileVisual && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'MergeTileVisual($value)';
}

/// Pair of opaque keys `(fromKey, toKey)` representing one topology direction
/// step for angle-based swipe detection in UI (T-35).
final class MergeDirectionSample {
  const MergeDirectionSample({
    required this.id,
    required this.fromKey,
    required this.toKey,
  });

  final String id;
  final String fromKey;
  final String toKey;

  @override
  bool operator ==(Object other) =>
      other is MergeDirectionSample &&
      other.id == id &&
      other.fromKey == fromKey &&
      other.toKey == toKey;

  @override
  int get hashCode => Object.hash(id, fromKey, toKey);
}

/// Variant-specific presentation events for Hexa Merge (T-35).
sealed class MergeEventVisual {
  const MergeEventVisual();
}

final class MergeTilesSlidVisual extends MergeEventVisual {
  MergeTilesSlidVisual(this.directionId, Map<String, String> moves)
    : moves = Map.unmodifiable(moves);

  final String directionId;
  final Map<String, String> moves;

  @override
  bool operator ==(Object other) =>
      other is MergeTilesSlidVisual &&
      other.directionId == directionId &&
      other.moves.length == moves.length &&
      moves.entries.every((e) => other.moves[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    directionId,
    Object.hashAllUnordered(
      moves.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}

final class MergeTilesMergedVisual extends MergeEventVisual {
  const MergeTilesMergedVisual(this.cellKey, this.tile);

  final String cellKey;
  final MergeTileVisual tile;

  @override
  bool operator ==(Object other) =>
      other is MergeTilesMergedVisual &&
      other.cellKey == cellKey &&
      other.tile == tile;

  @override
  int get hashCode => Object.hash(cellKey, tile);
}

final class MergeTileSpawnedVisual extends MergeEventVisual {
  const MergeTileSpawnedVisual(this.cellKey, this.tile);

  final String cellKey;
  final MergeTileVisual tile;

  @override
  bool operator ==(Object other) =>
      other is MergeTileSpawnedVisual &&
      other.cellKey == cellKey &&
      other.tile == tile;

  @override
  int get hashCode => Object.hash(cellKey, tile);
}

final class MergeStonePlacedVisual extends MergeEventVisual {
  const MergeStonePlacedVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is MergeStonePlacedVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

final class MergeTileFellAsleepVisual extends MergeEventVisual {
  const MergeTileFellAsleepVisual(this.cellKey, this.slides);

  final String cellKey;
  final int slides;

  @override
  bool operator ==(Object other) =>
      other is MergeTileFellAsleepVisual &&
      other.cellKey == cellKey &&
      other.slides == slides;

  @override
  int get hashCode => Object.hash(cellKey, slides);
}

final class MergeTileWokeUpVisual extends MergeEventVisual {
  const MergeTileWokeUpVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is MergeTileWokeUpVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

final class MergeFlowerPlacedVisual extends MergeEventVisual {
  const MergeFlowerPlacedVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is MergeFlowerPlacedVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

final class MergeFlowerUsedVisual extends MergeEventVisual {
  const MergeFlowerUsedVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is MergeFlowerUsedVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

final class MergeCellHammeredVisual extends MergeEventVisual {
  const MergeCellHammeredVisual(this.cellKey);

  final String cellKey;

  @override
  bool operator ==(Object other) =>
      other is MergeCellHammeredVisual && other.cellKey == cellKey;

  @override
  int get hashCode => cellKey.hashCode;
}

final class MergeTilesSwappedVisual extends MergeEventVisual {
  const MergeTilesSwappedVisual(this.firstKey, this.secondKey);

  final String firstKey;
  final String secondKey;

  @override
  bool operator ==(Object other) =>
      other is MergeTilesSwappedVisual &&
      other.firstKey == firstKey &&
      other.secondKey == secondKey;

  @override
  int get hashCode => Object.hash(firstKey, secondKey);
}

final class MergeTilesSweptVisual extends MergeEventVisual {
  MergeTilesSweptVisual(Iterable<String> cells)
    : cells = List.unmodifiable(cells);

  final List<String> cells;

  @override
  bool operator ==(Object other) =>
      other is MergeTilesSweptVisual && _sameCells(other.cells);

  bool _sameCells(List<String> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(cells);
}

/// Visual preview placeholder for Hexa Merge (T-35).
final class MergePreviewVisual {
  const MergePreviewVisual(this.tag);

  final String tag;

  @override
  bool operator ==(Object other) =>
      other is MergePreviewVisual && other.tag == tag;

  @override
  int get hashCode => tag.hashCode;
}

/// Variant-specific presentation state for Hexa Merge (T-35).
final class MergeExtraVisual {
  MergeExtraVisual({
    required this.highestTile,
    required Iterable<String> stones,
    required Map<String, int> asleep,
    required this.flower,
    required Iterable<MergeDirectionSample> directions,
  }) : stones = Set.unmodifiable(stones),
       asleep = Map.unmodifiable(asleep),
       directions = List.unmodifiable(directions);

  final int highestTile;
  final Set<String> stones;
  final Map<String, int> asleep;
  final String? flower;
  final List<MergeDirectionSample> directions;

  @override
  bool operator ==(Object other) =>
      other is MergeExtraVisual &&
      other.highestTile == highestTile &&
      other.flower == flower &&
      other.stones.length == stones.length &&
      other.stones.containsAll(stones) &&
      _sameMap(other.asleep, asleep) &&
      _sameDirections(other.directions);

  static bool _sameMap(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  bool _sameDirections(List<MergeDirectionSample> others) {
    if (others.length != directions.length) return false;
    for (var i = 0; i < directions.length; i++) {
      if (others[i] != directions[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    highestTile,
    flower,
    Object.hashAllUnordered(stones),
    Object.hashAllUnordered(
      asleep.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAll(directions),
  );
}

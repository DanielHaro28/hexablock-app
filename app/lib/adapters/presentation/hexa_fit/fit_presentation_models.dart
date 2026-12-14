/// Visual modifier of a Hexa Fit piece or level (T-35).
enum FitModifierVisual {
  anchored('anchored'),
  spare('spare'),
  noRotate('no-rotate');

  const FitModifierVisual(this.keyName);
  final String keyName;
}

/// Visual representation of earned stars in Hexa Fit (RN-HF-62, T-35).
final class FitStarsVisual {
  const FitStarsVisual({required this.forMoves, required this.forTime});

  final bool forMoves;
  final bool forTime;

  List<bool> get earned => [true, forMoves, forTime];

  int get count => 1 + (forMoves ? 1 : 0) + (forTime ? 1 : 0);

  @override
  bool operator ==(Object other) =>
      other is FitStarsVisual &&
      other.forMoves == forMoves &&
      other.forTime == forTime;

  @override
  int get hashCode => Object.hash(forMoves, forTime);
}

/// Visual representation of a Hexa Fit piece (T-35).
final class FitPieceVisual {
  FitPieceVisual({
    required this.id,
    required this.colorName,
    required Iterable<String> cells,
    required this.canRotate,
    required this.isAnchored,
    required this.isInTray,
    required this.isMelted,
    this.anchorMarkerCellKey,
  }) : cells = List.unmodifiable(cells);

  final int id;
  final String colorName;

  /// Current orientation cells as opaque keys.
  final List<String> cells;
  final bool canRotate;
  final bool isAnchored;
  final bool isInTray;
  final bool isMelted;
  final String? anchorMarkerCellKey;

  @override
  bool operator ==(Object other) =>
      other is FitPieceVisual &&
      other.id == id &&
      other.colorName == colorName &&
      other.canRotate == canRotate &&
      other.isAnchored == isAnchored &&
      other.isInTray == isInTray &&
      other.isMelted == isMelted &&
      other.anchorMarkerCellKey == anchorMarkerCellKey &&
      _sameCells(other.cells);

  bool _sameCells(List<String> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    colorName,
    canRotate,
    isAnchored,
    isInTray,
    isMelted,
    anchorMarkerCellKey,
    Object.hashAll(cells),
  );
}

/// Variant-specific presentation events for Hexa Fit (T-35).
sealed class FitEventVisual {
  const FitEventVisual();
}

final class FitPiecePlacedVisual extends FitEventVisual {
  FitPiecePlacedVisual(this.pieceId, Iterable<String> cells)
    : cells = Set.unmodifiable(cells);

  final int pieceId;
  final Set<String> cells;

  @override
  bool operator ==(Object other) =>
      other is FitPiecePlacedVisual &&
      other.pieceId == pieceId &&
      other.cells.length == cells.length &&
      other.cells.containsAll(cells);

  @override
  int get hashCode => Object.hash(pieceId, Object.hashAllUnordered(cells));
}

final class FitPieceMovedVisual extends FitEventVisual {
  FitPieceMovedVisual(this.pieceId, Iterable<String> from, Iterable<String> to)
    : from = Set.unmodifiable(from),
      to = Set.unmodifiable(to);

  final int pieceId;
  final Set<String> from;
  final Set<String> to;

  @override
  bool operator ==(Object other) =>
      other is FitPieceMovedVisual &&
      other.pieceId == pieceId &&
      other.from.length == from.length &&
      other.from.containsAll(from) &&
      other.to.length == to.length &&
      other.to.containsAll(to);

  @override
  int get hashCode => Object.hash(
    pieceId,
    Object.hashAllUnordered(from),
    Object.hashAllUnordered(to),
  );
}

final class FitPieceRemovedVisual extends FitEventVisual {
  FitPieceRemovedVisual(this.pieceId, Iterable<String> cells)
    : cells = Set.unmodifiable(cells);

  final int pieceId;
  final Set<String> cells;

  @override
  bool operator ==(Object other) =>
      other is FitPieceRemovedVisual &&
      other.pieceId == pieceId &&
      other.cells.length == cells.length &&
      other.cells.containsAll(cells);

  @override
  int get hashCode => Object.hash(pieceId, Object.hashAllUnordered(cells));
}

final class FitPieceRotatedVisual extends FitEventVisual {
  const FitPieceRotatedVisual(this.pieceId);

  final int pieceId;

  @override
  bool operator ==(Object other) =>
      other is FitPieceRotatedVisual && other.pieceId == pieceId;

  @override
  int get hashCode => pieceId.hashCode;
}

final class FitPowerAppliedVisual extends FitEventVisual {
  const FitPowerAppliedVisual(this.powerId);

  final String powerId;

  @override
  bool operator ==(Object other) =>
      other is FitPowerAppliedVisual && other.powerId == powerId;

  @override
  int get hashCode => powerId.hashCode;
}

/// Visual preview of placing or moving a Hexa Fit piece (T-35).
final class FitPreviewVisual {
  FitPreviewVisual({required Iterable<String> cells, required this.pieceId})
    : cells = List.unmodifiable(cells);

  final List<String> cells;
  final int pieceId;

  @override
  bool operator ==(Object other) =>
      other is FitPreviewVisual &&
      other.pieceId == pieceId &&
      _sameCells(other.cells);

  bool _sameCells(List<String> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(pieceId, Object.hashAll(cells));
}

/// Variant-specific presentation state for Hexa Fit (T-35).
enum FitEyeVisual { onTrack, stuck, marks }

final class FitExtraVisual {
  FitExtraVisual({
    this.eye,
    Iterable<int> marked = const [],
    required this.levelOrder,
    required this.moves,
    this.playedTime,
    required this.stars,
    required this.thresholdsMoves,
    required this.thresholdsTime,
    required Iterable<FitPieceVisual> pieces,
    required Iterable<FitModifierVisual> levelModifiers,
  }) : marked = Set.unmodifiable(marked),
       pieces = List.unmodifiable(pieces),
       levelModifiers = Set.unmodifiable(levelModifiers);

  final FitEyeVisual? eye;
  final Set<int> marked;
  final int levelOrder;
  final int moves;

  /// The time the player is credited with, or `null` if it was not measured
  /// (T-39).
  final Duration? playedTime;
  final FitStarsVisual stars;
  final int thresholdsMoves;
  final Duration thresholdsTime;
  final List<FitPieceVisual> pieces;
  final Set<FitModifierVisual> levelModifiers;

  List<String> get pieceColors => [for (final piece in pieces) piece.colorName];

  FitPieceVisual? pieceById(int id) =>
      id >= 0 && id < pieces.length ? pieces[id] : null;

  @override
  bool operator ==(Object other) =>
      other is FitExtraVisual &&
      other.eye == eye &&
      other.marked.length == marked.length &&
      other.marked.containsAll(marked) &&
      other.levelOrder == levelOrder &&
      other.moves == moves &&
      other.playedTime == playedTime &&
      other.stars == stars &&
      other.thresholdsMoves == thresholdsMoves &&
      other.thresholdsTime == thresholdsTime &&
      other.levelModifiers.length == levelModifiers.length &&
      other.levelModifiers.containsAll(levelModifiers) &&
      _samePieces(other.pieces);

  bool _samePieces(List<FitPieceVisual> others) {
    if (others.length != pieces.length) return false;
    for (var i = 0; i < pieces.length; i++) {
      if (others[i] != pieces[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    eye,
    Object.hashAllUnordered(marked),
    levelOrder,
    moves,
    playedTime,
    stars,
    thresholdsMoves,
    thresholdsTime,
    Object.hashAll(pieces),
    Object.hashAllUnordered(levelModifiers),
  );
}

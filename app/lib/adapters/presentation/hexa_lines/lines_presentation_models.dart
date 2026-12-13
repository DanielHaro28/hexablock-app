/// Visual color token for a Hexa Lines cell or piece (T-35).
final class LinesColorVisual {
  const LinesColorVisual(this.name);

  final String name;

  @override
  bool operator ==(Object other) =>
      other is LinesColorVisual && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'LinesColorVisual($name)';
}

/// Visual board modifier in Hexa Lines (T-35).
enum LinesModifierVisual { flower, wax, ice }

/// Visual representation of a piece in the Hexa Lines tray (T-35).
final class LinesPieceVisual {
  LinesPieceVisual({required Iterable<String> cells, required this.color})
    : cells = List.unmodifiable(cells);

  /// Normalized cell keys of the piece in reading order.
  final List<String> cells;
  final LinesColorVisual color;

  @override
  bool operator ==(Object other) =>
      other is LinesPieceVisual &&
      other.color == color &&
      _sameCells(other.cells);

  bool _sameCells(List<String> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(color, Object.hashAll(cells));
}

/// Visual representation of a modifier change in a turn (T-35).
final class LinesModifierChangeVisual {
  const LinesModifierChangeVisual({
    required this.modifier,
    required this.appeared,
  });

  final LinesModifierVisual modifier;
  final bool appeared;

  @override
  bool operator ==(Object other) =>
      other is LinesModifierChangeVisual &&
      other.modifier == modifier &&
      other.appeared == appeared;

  @override
  int get hashCode => Object.hash(modifier, appeared);
}

/// Variant-specific presentation events for Hexa Lines (T-35).
sealed class LinesEventVisual {
  const LinesEventVisual();
}

final class LinesPiecePlacedVisual extends LinesEventVisual {
  LinesPiecePlacedVisual(this.trayIndex, Iterable<String> cells)
    : cells = Set.unmodifiable(cells);

  final int trayIndex;
  final Set<String> cells;

  @override
  bool operator ==(Object other) =>
      other is LinesPiecePlacedVisual &&
      other.trayIndex == trayIndex &&
      other.cells.length == cells.length &&
      other.cells.containsAll(cells);

  @override
  int get hashCode => Object.hash(trayIndex, Object.hashAllUnordered(cells));
}

final class LinesLinesClearedVisual extends LinesEventVisual {
  LinesLinesClearedVisual(
    Iterable<Iterable<String>> lines,
    Iterable<String> clearedCells, {
    required this.streak,
  }) : lines = List.unmodifiable([
         for (final line in lines) List<String>.unmodifiable(line),
       ]),
       clearedCells = Set.unmodifiable(clearedCells);

  final List<List<String>> lines;
  final Set<String> clearedCells;
  final int streak;

  @override
  bool operator ==(Object other) =>
      other is LinesLinesClearedVisual &&
      other.streak == streak &&
      other.clearedCells.length == clearedCells.length &&
      other.clearedCells.containsAll(clearedCells) &&
      _sameLines(other.lines);

  bool _sameLines(List<List<String>> others) {
    if (others.length != lines.length) return false;
    for (var i = 0; i < lines.length; i++) {
      final (a, b) = (lines[i], others[i]);
      if (a.length != b.length) return false;
      for (var j = 0; j < a.length; j++) {
        if (a[j] != b[j]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    streak,
    Object.hashAllUnordered(clearedCells),
    Object.hashAll(lines.map(Object.hashAll)),
  );
}

final class LinesTrayRefilledVisual extends LinesEventVisual {
  LinesTrayRefilledVisual(Iterable<LinesPieceVisual> pieces)
    : pieces = List.unmodifiable(pieces);

  final List<LinesPieceVisual> pieces;

  @override
  bool operator ==(Object other) =>
      other is LinesTrayRefilledVisual && _samePieces(other.pieces);

  bool _samePieces(List<LinesPieceVisual> others) {
    if (others.length != pieces.length) return false;
    for (var i = 0; i < pieces.length; i++) {
      if (others[i] != pieces[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(pieces);
}

final class LinesPowerAppliedVisual extends LinesEventVisual {
  LinesPowerAppliedVisual(this.powerId, Iterable<String> clearedCells)
    : clearedCells = Set.unmodifiable(clearedCells);

  final String powerId;
  final Set<String> clearedCells;

  @override
  bool operator ==(Object other) =>
      other is LinesPowerAppliedVisual &&
      other.powerId == powerId &&
      other.clearedCells.length == clearedCells.length &&
      other.clearedCells.containsAll(clearedCells);

  @override
  int get hashCode =>
      Object.hash(powerId, Object.hashAllUnordered(clearedCells));
}

final class LinesModifierChangedVisual extends LinesEventVisual {
  const LinesModifierChangedVisual(
    this.modifier,
    this.cellKey, {
    required this.appeared,
  });

  final LinesModifierVisual modifier;
  final String cellKey;
  final bool appeared;

  @override
  bool operator ==(Object other) =>
      other is LinesModifierChangedVisual &&
      other.modifier == modifier &&
      other.cellKey == cellKey &&
      other.appeared == appeared;

  @override
  int get hashCode => Object.hash(modifier, cellKey, appeared);
}

/// Visual preview of placing a Hexa Lines piece (T-35).
final class LinesPreviewVisual {
  LinesPreviewVisual({required Iterable<String> cells, required this.color})
    : cells = List.unmodifiable(cells);

  final List<String> cells;
  final LinesColorVisual color;

  @override
  bool operator ==(Object other) =>
      other is LinesPreviewVisual &&
      other.color == color &&
      _sameCells(other.cells);

  bool _sameCells(List<String> others) {
    if (others.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (others[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(color, Object.hashAll(cells));
}

/// Variant-specific presentation state for Hexa Lines (T-35).
final class LinesExtraVisual {
  LinesExtraVisual({
    required Iterable<LinesPieceVisual?> tray,
    required Iterable<String> flowers,
    required Iterable<String> wax,
    required Iterable<String> ice,
  }) : tray = List.unmodifiable(tray),
       flowers = Set.unmodifiable(flowers),
       wax = Set.unmodifiable(wax),
       ice = Set.unmodifiable(ice);

  final List<LinesPieceVisual?> tray;
  final Set<String> flowers;
  final Set<String> wax;
  final Set<String> ice;

  @override
  bool operator ==(Object other) =>
      other is LinesExtraVisual &&
      _sameTray(other.tray) &&
      flowers.length == other.flowers.length &&
      flowers.containsAll(other.flowers) &&
      wax.length == other.wax.length &&
      wax.containsAll(other.wax) &&
      ice.length == other.ice.length &&
      ice.containsAll(other.ice);

  bool _sameTray(List<LinesPieceVisual?> others) {
    if (others.length != tray.length) return false;
    for (var i = 0; i < tray.length; i++) {
      if (others[i] != tray[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(tray),
    Object.hashAllUnordered(flowers),
    Object.hashAllUnordered(wax),
    Object.hashAllUnordered(ice),
  );
}

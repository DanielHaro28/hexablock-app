import '../../../adapters/presentation/game/game_presentation_models.dart';

/// Engine-independent immutable surface of board cells and their visual
/// content, consumed by `BoardView`, `MoveTimeline`, and `MoveAnimation`
/// (T-34).
final class BoardSurface<C extends Object, TCell extends Object> {
  BoardSurface._(this.cells, this._contents);

  /// Builds a surface from [cells] in reading order and a [contentOf] lookup.
  factory BoardSurface.fromEntries(
    Iterable<C> cells,
    TCell? Function(C cell) contentOf,
  ) {
    final ordered = List<C>.unmodifiable(cells);
    final contents = Map<C, TCell?>.unmodifiable({
      for (final cell in ordered) cell: contentOf(cell),
    });
    return BoardSurface._(ordered, contents);
  }

  /// Builds a surface from an opaque-key [BoardViewModel] without domain types.
  static BoardSurface<String, TCell> fromViewModel<TCell extends Object>(
    BoardViewModel<TCell> board,
  ) => BoardSurface._(
    List<String>.unmodifiable([for (final cell in board.cells) cell.coordKey]),
    Map<String, TCell?>.unmodifiable({
      for (final cell in board.cells) cell.coordKey: cell.content,
    }),
  );

  /// The coordinates of the board in reading order.
  final List<C> cells;
  final Map<C, TCell?> _contents;

  /// The visual content of [coord], or `null` if empty.
  TCell? cell(C coord) => _contents[coord];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoardSurface<C, TCell> && _sameContents(other);

  bool _sameContents(BoardSurface<C, TCell> other) {
    if (other.cells.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      final coord = cells[i];
      if (other.cells[i] != coord || other.cell(coord) != cell(coord)) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll([
    for (final coord in cells) Object.hash(coord, _contents[coord]),
  ]);
}

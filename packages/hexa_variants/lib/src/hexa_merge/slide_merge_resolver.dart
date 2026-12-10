import 'package:hexa_engine/hexa_engine.dart';

/// Slides every content of a board towards a direction and fuses the equal
/// ones: the resolution of Hexa Merge (RN-HM-40 to 42).
///
/// It only needs to know whether two contents fuse and into what, so `T`
/// is any [Mergeable] content, not only a tile of a power of two (D-30,
/// ARQ-02 §4). It works on any topology: it walks the lines of the
/// direction's axis that the topology gives (RN-COM-12). The front of a
/// line is its last cell when the direction runs in the order of the
/// line, and its first one otherwise (RN-COM-13).
///
/// The board must have no holes along a line, like every board shape of
/// RN-TOP-12 (the default of RN-HM-10): a hole would be skipped, not
/// treated as a border. A Merge board with holes would need a rule of its
/// own first, which the team decides.
final class SlideMergeResolver<C extends Coord, T extends Mergeable<T>> {
  /// The resolver; it holds no state.
  const SlideMergeResolver();

  /// What sliding [board] towards [direction] gives. [direction] must be
  /// one of the board topology's.
  ///
  /// The [fixed] cells (the stones and the tiles asleep of Hexa Merge,
  /// RN-HM-101, 102) do not move and nothing enters or crosses them: they
  /// split each line into stretches, and each stretch slides as a line of
  /// its own.
  SlideOutcome<C, T> slide(
    Board<C, T> board,
    Direction direction, {
    Set<C> fixed = const {},
  }) {
    final changes = <C, T?>{};
    final moves = <C, C>{};
    final merges = <(C, T)>[];
    for (final line in board.linesAlong(direction.axis)) {
      // RN-HM-40: from the front backwards, skipping the empty cells.
      final frontFirst = direction.forward ? line.reversed.toList() : line;
      var stretch = <C>[];
      for (final cell in frontFirst) {
        if (fixed.contains(cell)) {
          _slideStretch(board, stretch, changes, moves, merges);
          stretch = <C>[];
        } else {
          stretch.add(cell);
        }
      }
      _slideStretch(board, stretch, changes, moves, merges);
    }
    return SlideOutcome._(board.withCells(changes), moves, merges);
  }

  /// Slides the cells of [frontFirst], a line or a stretch of one ordered
  /// from its front, into [changes], [moves] and [merges].
  void _slideStretch(
    Board<C, T> board,
    List<C> frontFirst,
    Map<C, T?> changes,
    Map<C, C> moves,
    List<(C, T)> merges,
  ) {
    final pending = [
      for (final cell in frontFirst)
        if (board.cell(cell) case final content?) (cell, content),
    ];
    for (final cell in frontFirst) {
      changes[cell] = null;
    }
    // RN-HM-41, 42: the first two pending contents fuse if they can, and
    // a fused content is not looked at again in this slide. The results go
    // next to the front, in order.
    var slot = 0;
    for (var i = 0; i < pending.length; slot++) {
      final target = frontFirst[slot];
      final (from, content) = pending[i];
      final next = i + 1 < pending.length ? pending[i + 1] : null;
      if (next != null && content.canMergeWith(next.$2)) {
        final merged = content.mergedWith(next.$2);
        changes[target] = merged;
        merges.add((target, merged));
        if (from != target) moves[from] = target;
        moves[next.$1] = target;
        i += 2;
      } else {
        changes[target] = content;
        if (from != target) moves[from] = target;
        i += 1;
      }
    }
  }
}

/// The result of a slide: the board after it, how the contents moved and
/// where they fused.
final class SlideOutcome<C extends Coord, T extends Mergeable<T>> {
  SlideOutcome._(this.board, Map<C, C> moves, List<(C, T)> merges)
    : moves = Map.unmodifiable(moves),
      merges = List.unmodifiable(merges);

  /// The board after the slide.
  final Board<C, T> board;

  /// From where to where each content that moved went; one that stayed is
  /// not here.
  final Map<C, C> moves;

  /// Each fusion, line by line and from the front: the cell and the
  /// content it produced.
  final List<(C cell, T merged)> merges;

  /// Whether the slide changed the board (RN-HM-31). A fusion always moves
  /// one of its two contents, so looking at [moves] is enough.
  bool get changedTheBoard => moves.isNotEmpty;
}

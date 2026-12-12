import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';
import 'fit_powers.dart';
import 'fit_state.dart';

/// The Bee Eye of Hexa Fit (RN-HF-91): looks at what the player placed and
/// says which placed pieces are in no solution of the level, or whether the
/// placed pieces can still be completed.
///
/// A solution covers every cell of the figure exactly (RN-HF-50) with the
/// pieces of the level in the orientations they can have (RN-HF-30, 31,
/// 102). An anchored piece stays where it is (RN-HF-100), a melted piece
/// counts as its single cells (RN-HF-93) and a spare piece may stay out
/// (RN-HF-101). The answer never has a cell of a solution (RN-HF-13): only
/// the pieces the player already placed.
FitEyeReading readTheEye<C extends Coord>(FitState<C> state) {
  final ids = [
    for (var index = 0; index < state.pieces.length; index++)
      if (!state.melted.contains(PieceId(index))) PieceId(index),
  ];
  final solver = _Solver<C>(state.board.topology, state.level.figure.cells, [
    // An anchored piece is pinned where the reference solution has it, which
    // may be a turned orientation, so its pin is the one that has to match.
    for (final id in ids)
      (
        state.pieces[id.value].shape,
        state.pieces[id.value].canRotate || state.pieces[id.value].isAnchored,
      ),
  ]);

  // Where each piece is now, by its position in [ids]; the anchored ones are
  // in every solution, so they are always pinned (RN-HF-100).
  final anchored = <int, Set<C>>{};
  final free = <PieceId, (int, Set<C>)>{};
  for (final (position, id) in ids.indexed) {
    final cells = {
      for (final MapEntry(:key, :value) in state.board.contents.entries)
        if (value == id) key,
    };
    if (cells.isEmpty) continue;
    if (state.pieces[id.value].isAnchored) {
      anchored[position] = cells;
    } else {
      free[id] = (position, cells);
    }
  }

  final marked = <PieceId>{};
  for (final MapEntry(:key, :value) in free.entries) {
    if (!solver.covers({...anchored, value.$1: value.$2})) marked.add(key);
  }
  if (marked.isNotEmpty) return FitEyeReading(FitEyeVerdict.marks, marked);

  final all = {
    ...anchored,
    for (final (position, cells) in free.values) position: cells,
  };
  return FitEyeReading(
    solver.covers(all) ? FitEyeVerdict.onTrack : FitEyeVerdict.stuck,
    const {},
  );
}

/// An exact cover by backtracking, always on the empty cell with the fewest
/// ways to be covered, so the levels of the game answer far under the
/// 500 ms of RNF-37.
final class _Solver<C extends Coord> {
  _Solver(
    GridTopology<C> topology,
    Iterable<C> figure,
    List<(Shape<C>, bool)> pieces,
  ) : _index = {for (final (i, cell) in figure.indexed) cell: i},
      _placements = [],
      _byCell = [for (final _ in figure) []] {
    for (final (piece, (shape, canRotate)) in pieces.indexed) {
      final shapes = canRotate
          ? topology.orientations(shape)
          : [topology.normalize(shape)];
      final placements = <List<int>>[];
      final seen = <String>{};
      for (final orientation in shapes) {
        for (final anchor in figure) {
          final indices = _indicesOf(topology.place(orientation, anchor));
          if (indices == null || !seen.add(indices.join(','))) continue;
          placements.add(indices);
          for (final cell in indices) {
            _byCell[cell].add((piece, indices));
          }
        }
      }
      _placements.add(placements);
    }
  }

  final Map<C, int> _index;

  /// The placements of each piece inside the figure, as sorted indices.
  final List<List<List<int>>> _placements;

  /// For each cell, the placements (with their piece) that cover it.
  final List<List<(int, List<int>)>> _byCell;

  List<int>? _indicesOf(Set<C>? cells) {
    if (cells == null) return null;
    final indices = <int>[];
    for (final cell in cells) {
      final index = _index[cell];
      if (index == null) return null;
      indices.add(index);
    }
    return indices..sort();
  }

  /// Whether some solution has each piece of [pinned], by position, on
  /// exactly the cells it is given.
  bool covers(Map<int, Set<C>> pinned) {
    final covered = List.filled(_byCell.length, false);
    final used = List.filled(_placements.length, false);
    for (final MapEntry(:key, :value) in pinned.entries) {
      final target = _indicesOf(value);
      if (target == null || !_isPlacement(key, target)) return false;
      for (final cell in target) {
        if (covered[cell]) return false;
        covered[cell] = true;
      }
      used[key] = true;
    }
    return _fill(covered, used);
  }

  bool _isPlacement(int piece, List<int> target) => _placements[piece].any(
    (placement) =>
        placement.length == target.length &&
        [for (var i = 0; i < placement.length; i++) placement[i] == target[i]]
            .every((same) => same),
  );

  bool _fill(List<bool> covered, List<bool> used) {
    List<(int, List<int>)>? best;
    for (var cell = 0; cell < covered.length; cell++) {
      if (covered[cell]) continue;
      final options = [
        for (final option in _byCell[cell])
          if (!used[option.$1] && option.$2.every((i) => !covered[i])) option,
      ];
      if (options.isEmpty) return false;
      if (best == null || options.length < best.length) best = options;
      if (best.length == 1) break;
    }
    if (best == null) return true;
    for (final (piece, placement) in best) {
      used[piece] = true;
      for (final cell in placement) {
        covered[cell] = true;
      }
      if (_fill(covered, used)) return true;
      used[piece] = false;
      for (final cell in placement) {
        covered[cell] = false;
      }
    }
    return false;
  }
}

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'cell_json.dart';
import 'saved_json.dart';

/// Writes and reads a saved game of Hexa Fit (D-156, ARQ-04 §8).
///
/// The game carries the whole level it plays, since a downloaded level may
/// change or go away while the game is saved (RN-COM-115, D-165). The level
/// is rebuilt with its builder, so one that could not be played is refused,
/// as is a piece the level does not have, an orientation that is not one of
/// its piece, a placed piece that does not cover its shape or a piece that
/// broke its modifier (RN-MOD-04, RN-HF-100, 102).
///
/// A piece without modifiers is written as before they existed, so older
/// saved games read the same.
final class FitStateCodec<C extends Coord>
    implements IGameStateCodec<FitState<C>> {
  /// The codec over the cells of [_cells].
  const FitStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 1;

  @override
  Map<String, Object?> encode(FitState<C> state) => {
    'level': _writeLevel(state.level),
    'board': _cells.writeBoard(state.board, (piece) => piece.value),
    'shapes': [
      for (final shape in state.shapes) _cells.writeCells(shape.cells),
    ],
    'moves': state.moves,
  };

  @override
  FitState<C> decode(Map<String, Object?> json) => readSaved(() {
    final level = _readLevel(json['level']);
    final board = _cells.readBoard(
      json['board'],
      (value) => _readPiece(value, level),
    );
    if (board.cells.length != level.figure.cells.length ||
        !board.cells.containsAll(level.figure.cells)) {
      invalidSavedGame();
    }
    final shapes = [
      for (final shape in readList(json['shapes']))
        Shape.fromCells(_cells.readCells(shape)),
    ];
    for (final (index, shape) in shapes.indexed) {
      if (!_cells.topology
          .orientations(level.pieces[index].shape)
          .contains(shape)) {
        invalidSavedGame();
      }
      final placed = [
        for (final MapEntry(:key, :value) in board.contents.entries)
          if (value == PieceId(index)) key,
      ];
      if (placed.isNotEmpty &&
          _cells.topology.normalize(Shape.fromCells(placed)) != shape) {
        invalidSavedGame();
      }
      final piece = level.pieces[index];
      if (piece.isAnchored) {
        final home = level.solution[piece.name]!;
        if (placed.length != home.length || !home.containsAll(placed)) {
          invalidSavedGame();
        }
      } else if (!piece.canRotate && shape != piece.shape) {
        invalidSavedGame();
      }
    }
    return FitState<C>(
      level: level,
      board: board,
      shapes: shapes,
      moves: readInt(json['moves']),
    );
  });

  static PieceId _readPiece<C extends Coord>(Object? json, FitLevel<C> level) {
    final index = readInt(json);
    if (index < 0 || index >= level.pieces.length) invalidSavedGame();
    return PieceId(index);
  }

  static Set<FitModifier> _readModifiers(Object? piece) {
    if (piece case {'modifiers': final modifiers}) {
      return {
        for (final name in readList(modifiers))
          FitModifier.values.asNameMap()[readText(name)] ?? invalidSavedGame(),
      };
    }
    return const {};
  }

  Map<String, Object?> _writeLevel(FitLevel<C> level) => {
    'id': level.id,
    'order': level.order,
    'figure': _cells.writeCells(level.figure.cells),
    'pieces': [
      for (final piece in level.pieces)
        {
          'name': piece.name,
          'color': piece.color.name,
          'shape': _cells.writeCells(piece.shape.cells),
          if (level.solution[piece.name] case final cells?)
            'solution': _cells.writeCells(cells),
          if (piece.modifiers.isNotEmpty)
            'modifiers': [
              for (final modifier in piece.modifiers) modifier.name,
            ],
        },
    ],
    'thresholds': {
      'moves': level.thresholds.moves,
      'timeMs': level.thresholds.time.inMilliseconds,
    },
  };

  FitLevel<C> _readLevel(Object? json) {
    if (json case {
      'id': final id,
      'order': final order,
      'figure': final figure,
      'pieces': final pieces,
      'thresholds': {'moves': final moves, 'timeMs': final timeMs},
    }) {
      final builder = FitLevelBuilder<C>(_cells.topology)
        ..withId(readText(id))
        ..withOrder(readInt(order))
        ..withFigure(_cells.readCells(figure))
        ..withStarThresholds(
          StarThresholds(
            moves: readInt(moves),
            time: Duration(milliseconds: readInt(timeMs)),
          ),
        );
      for (final piece in readList(pieces)) {
        if (piece case {
          'name': final name,
          'color': final color,
          'shape': final shape,
        }) {
          builder.withPiece(
            readText(name),
            _cells.readCells(shape),
            FitColor(readText(color)),
            modifiers: _readModifiers(piece),
          );
          // A spare piece has none; the builder refuses any other without it.
          if (piece case {'solution': final solution}) {
            builder.withSolution(readText(name), _cells.readCells(solution));
          }
        } else {
          invalidSavedGame();
        }
      }
      return builder.build();
    }
    invalidSavedGame();
  }
}

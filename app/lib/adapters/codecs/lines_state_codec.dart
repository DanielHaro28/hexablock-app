import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'cell_json.dart';
import 'saved_json.dart';

/// Writes and reads a saved game of Hexa Lines (D-156, ARQ-04 §8): its
/// board, its tray with the used slots, the generator, the score and the
/// streak.
final class LinesStateCodec<C extends Coord>
    implements IGameStateCodec<LinesState<C>> {
  /// The codec over the cells of [_cells].
  const LinesStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 1;

  @override
  Map<String, Object?> encode(LinesState<C> state) => {
    'board': _cells.writeBoard(state.board, (color) => color.name),
    'tray': [
      for (final piece in state.tray)
        if (piece == null)
          null
        else
          {
            'shape': _cells.writeCells(piece.shape.cells),
            'color': piece.color.name,
          },
    ],
    'random': state.random.state,
    'seed': state.seed,
    'score': state.score,
    'streak': state.streak,
  };

  @override
  LinesState<C> decode(Map<String, Object?> json) => readSaved(
    () => LinesState<C>(
      board: _cells.readBoard(
        json['board'],
        (color) => PieceColor(readText(color)),
      ),
      tray: [for (final slot in readList(json['tray'])) _piece(slot)],
      random: readRandom(json['random']),
      seed: readInt(json['seed']),
      score: readInt(json['score']),
      streak: readInt(json['streak']),
    ),
  );

  LinesPiece<C>? _piece(Object? json) => switch (json) {
    null => null,
    {'shape': final shape, 'color': final color} => LinesPiece(
      Shape.fromCells(_cells.readCells(shape)),
      PieceColor(readText(color)),
    ),
    _ => invalidSavedGame(),
  };
}

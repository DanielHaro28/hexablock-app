import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'cell_json.dart';
import 'saved_json.dart';

/// Writes and reads a saved game of Hexa Lines (D-156, ARQ-04 §8): its
/// board, its tray with the used slots, the generator, the score and the
/// streak. Version 2 adds the power count and extra tray slots (RN-POD-16).
/// Version 3 adds flowers, wax and ice (RN-MOD-04).
final class LinesStateCodec<C extends Coord>
    implements LegacyGameStateCodec<LinesState<C>> {
  /// The codec over the cells of [_cells].
  const LinesStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 3;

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
            if (piece.isDrop) 'is_drop': true,
          },
    ],
    'random': state.random.state,
    'seed': state.seed,
    'score': state.score,
    'streak': state.streak,
    'powers_used': state.powersUsed,
    'modifiers': {
      'flowers': _cells.writeCells(state.flowers),
      'wax': _cells.writeCells(state.wax),
      'ice': _cells.writeCells(state.ice),
    },
  };

  @override
  LinesState<C> decode(Map<String, Object?> json) =>
      switch (json['modifiers']) {
        final Map<String, Object?> modifiers => _decode(
          json,
          readInt(json['powers_used']),
          modifiers: modifiers,
        ),
        _ => invalidSavedGame(),
      };

  @override
  LinesState<C> decodeLegacy(int version, Map<String, Object?> json) =>
      switch (version) {
        1 => _decode(json, 0),
        2 => _decode(json, readInt(json['powers_used'])),
        _ => invalidSavedGame(),
      };

  LinesState<C> _decode(
    Map<String, Object?> json,
    int powersUsed, {
    Map<String, Object?>? modifiers,
  }) => readSaved(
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
      powersUsed: powersUsed,
      flowers: _modifierCells(modifiers, 'flowers'),
      wax: _modifierCells(modifiers, 'wax'),
      ice: _modifierCells(modifiers, 'ice'),
    ),
  );

  Set<C> _modifierCells(Map<String, Object?>? modifiers, String key) {
    if (modifiers == null) return {};
    final cells = _cells.readCells(modifiers[key]);
    final unique = cells.toSet();
    if (unique.length != cells.length) invalidSavedGame();
    return unique;
  }

  LinesPiece<C>? _piece(Object? json) => switch (json) {
    null => null,
    {'shape': final shape, 'color': final color, 'is_drop': true} =>
      LinesPiece.drop(
        CellShape(_cells.readCells(shape).single),
        PieceColor(readText(color)),
      ),
    {'is_drop': _} => invalidSavedGame(),
    {'shape': final shape, 'color': final color} => LinesPiece(
      Shape.fromCells(_cells.readCells(shape)),
      PieceColor(readText(color)),
    ),
    _ => invalidSavedGame(),
  };
}

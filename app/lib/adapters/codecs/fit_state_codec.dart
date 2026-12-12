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
/// saved games read the same. Version 2 adds the powers used, the time the
/// Hourglass stopped, and the single cells and the pieces of a melt
/// (RN-POD-16, RN-HF-92, RN-HF-93); version 1 reads as a game that used no
/// power. The answer of the Bee Eye is not saved: it lasts until the next
/// move (RN-HF-91).
final class FitStateCodec<C extends Coord>
    implements LegacyGameStateCodec<FitState<C>> {
  /// The codec over the cells of [_cells].
  const FitStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 2;

  @override
  Map<String, Object?> encode(FitState<C> state) => {
    'level': _writeLevel(state.level),
    'board': _cells.writeBoard(state.board, (piece) => piece.value),
    'shapes': [
      for (final shape in state.shapes) _cells.writeCells(shape.cells),
    ],
    'moves': state.moves,
    'powers_used': state.powersUsed,
    if (state.freeze.startedAt case final startedAt?)
      'freeze': {
        'closedMs': state.freeze.closed.inMilliseconds,
        'startedAtMs': startedAt.inMilliseconds,
        'lengthMs': state.freeze.length.inMilliseconds,
      },
    if (state.singles.isNotEmpty)
      'singles': [
        for (final piece in state.singles)
          {
            'name': piece.name,
            'color': piece.color.name,
            'shape': _cells.writeCells(piece.shape.cells),
            if (piece.modifiers.isNotEmpty)
              'modifiers': [
                for (final modifier in piece.modifiers) modifier.name,
              ],
          },
      ],
    if (state.melted.isNotEmpty)
      'melted': [for (final piece in state.melted) piece.value],
  };

  @override
  FitState<C> decode(Map<String, Object?> json) =>
      _decode(json, readInt(json['powers_used']));

  @override
  FitState<C> decodeLegacy(int version, Map<String, Object?> json) =>
      version == 1 ? _decode(json, 0) : invalidSavedGame();

  FitState<C> _decode(Map<String, Object?> json, int powersUsed) =>
      readSaved(() {
        final level = _readLevel(json['level']);
        final singles = [
          for (final single in switch (json['singles']) {
            null => const <Object?>[],
            final value => readList(value),
          })
            _readSingle(single),
        ];
        final pieces = [...level.pieces, ...singles];
        final board = _cells.readBoard(
          json['board'],
          (value) => _readPiece(value, pieces.length),
        );
        if (board.cells.length != level.figure.cells.length ||
            !board.cells.containsAll(level.figure.cells)) {
          invalidSavedGame();
        }
        final shapes = [
          for (final shape in readList(json['shapes']))
            Shape.fromCells(_cells.readCells(shape)),
        ];
        if (shapes.length != pieces.length) invalidSavedGame();
        final melted = {
          for (final index in switch (json['melted']) {
            null => const <Object?>[],
            final value => readList(value),
          })
            _readMelted(index, level, board),
        };
        for (final (index, shape) in shapes.indexed) {
          if (!_cells.topology
              .orientations(pieces[index].shape)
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
          final piece = pieces[index];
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
          powersUsed: powersUsed,
          freeze: _readFreeze(json['freeze']),
          singles: singles,
          melted: melted,
        );
      });

  static PieceId _readPiece<C extends Coord>(Object? json, int pieces) {
    final index = readInt(json);
    if (index < 0 || index >= pieces) invalidSavedGame();
    return PieceId(index);
  }

  /// A piece that was melted: one of the level that has 2 or more cells and
  /// is not on the figure (RN-HF-93).
  PieceId _readMelted(
    Object? json,
    FitLevel<C> level,
    Board<C, PieceId> board,
  ) {
    final piece = _readPiece(json, level.pieces.length);
    if (level.pieces[piece.value].shape.cells.length < 2 ||
        board.contents.containsValue(piece)) {
      invalidSavedGame();
    }
    return piece;
  }

  /// A single cell of a melted piece (RN-HF-93).
  FitPiece<C> _readSingle(Object? json) {
    if (json case {
      'name': final name,
      'color': final color,
      'shape': final shape,
    }) {
      final cells = _cells.readCells(shape);
      if (cells.length != 1) invalidSavedGame();
      return FitPiece(
        readText(name),
        Shape.fromCells(cells),
        FitColor(readText(color)),
        modifiers: _readModifiers(json),
      );
    }
    invalidSavedGame();
  }

  static FitFreeze _readFreeze(Object? json) {
    if (json == null) return const FitFreeze();
    if (json case {
      'closedMs': final closed,
      'startedAtMs': final startedAt,
      'lengthMs': final length,
    }) {
      final freeze = FitFreeze.of(
        closed: Duration(milliseconds: readInt(closed)),
        startedAt: Duration(milliseconds: readInt(startedAt)),
        length: Duration(milliseconds: readInt(length)),
      );
      if (freeze.closed.isNegative ||
          freeze.startedAt!.isNegative ||
          freeze.length.isNegative) {
        invalidSavedGame();
      }
      return freeze;
    }
    invalidSavedGame();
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

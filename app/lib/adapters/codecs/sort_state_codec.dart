import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'cell_json.dart';
import 'saved_json.dart';

/// Writes and reads a saved game of Hexa Sort (D-156, ARQ-04 §8).
///
/// The game carries the whole level it plays, since a downloaded level may
/// change or go away while the game is saved (RN-COM-115, D-165). The level
/// is rebuilt with its builder, so one that could not be played is refused.
/// Version 3 adds the level's modifiers and current countdowns. Version 2
/// saved the power count, which was absent in version 1.
final class SortStateCodec<C extends Coord>
    implements LegacyGameStateCodec<SortState<C>> {
  /// The codec over the cells of [_cells].
  const SortStateCodec(this._cells);

  final CellJson<C> _cells;

  @override
  int get version => 3;

  @override
  Map<String, Object?> encode(SortState<C> state) => {
    'level': _writeLevel(state.level),
    'board': _cells.writeBoard(state.board, _writeStack),
    'tray': _writeStack(state.tray),
    'random': state.random.state,
    'goalsMet': state.goalsMet,
    'score': state.score,
    'moves': state.moves,
    'powersUsed': state.powersUsed,
    'wasps': _writeCountdowns(state.wasps),
    'covered': _writeCountdowns(state.covered),
    'lastPlaced': switch (state.lastPlaced) {
      null => null,
      final cell => _cells.write(cell),
    },
  };

  @override
  SortState<C> decode(Map<String, Object?> json) => _decode(json, version);

  @override
  SortState<C> decodeLegacy(int version, Map<String, Object?> json) =>
      switch (version) {
        1 || 2 => _decode(json, version),
        _ => invalidSavedGame(),
      };

  SortState<C> _decode(Map<String, Object?> json, int savedVersion) =>
      readSaved(() {
        final level = _readLevel(
          json['level'],
          hasModifiers: savedVersion >= 3,
        );
        final board = _cells.readBoard(json['board'], _readStack);
        if (board.cells.length != level.board.cells.length ||
            !board.cells.every(level.board.contains)) {
          invalidSavedGame();
        }
        return SortState<C>(
          level: level,
          board: board,
          tray: _readStack(json['tray']),
          random: readRandom(json['random']),
          goalsMet: readInt(json['goalsMet']),
          score: readInt(json['score']),
          moves: readInt(json['moves']),
          powersUsed: savedVersion >= 2 ? readInt(json['powersUsed']) : 0,
          wasps: savedVersion >= 3 ? _readCountdowns(json['wasps']) : null,
          covered: savedVersion >= 3 ? _readCountdowns(json['covered']) : null,
          lastPlaced: switch (json['lastPlaced']) {
            null => null,
            final cell => _cells.read(cell),
          },
        );
      });

  Map<String, Object?> _writeLevel(SortLevel<C> level) => {
    'id': level.id,
    'goals': level.goals,
    'palette': [for (final color in level.palette) color.name],
    'seed': level.seed,
    'generation': {
      'minHeight': level.generation.minHeight,
      'maxHeight': level.generation.maxHeight,
      'maxBlocks': level.generation.maxBlocks,
    },
    'board': _cells.writeBoard(level.board, _writeStack),
    'wasps': _writeCountdowns(level.wasps),
    'honeyCells': [for (final cell in level.honeyCells) _cells.write(cell)],
    'covered': _writeCountdowns(level.covered),
  };

  SortLevel<C> _readLevel(Object? json, {required bool hasModifiers}) {
    if (json case {
      'id': final id,
      'goals': final goals,
      'palette': final palette,
      'seed': final seed,
      'generation': {
        'minHeight': final minHeight,
        'maxHeight': final maxHeight,
        'maxBlocks': final maxBlocks,
      },
      'board': final board,
    }) {
      final initial = _cells.readBoard(board, _readStack);
      final builder = SortLevelBuilder<C>(_cells.topology)
        ..withId(readText(id))
        ..withGoals(readInt(goals))
        ..withPalette(_readColors(palette))
        ..withSeed(readInt(seed))
        ..withGeneration(
          SortGeneration(
            minHeight: readInt(minHeight),
            maxHeight: readInt(maxHeight),
            maxBlocks: readInt(maxBlocks),
          ),
        )
        ..withBoardCells(initial.cells);
      initial.contents.forEach(builder.withInitialStack);
      if (hasModifiers) {
        _readCountdowns(json['wasps']).forEach(builder.withWasp);
        for (final cell in readList(json['honeyCells'])) {
          builder.withHoneyCell(_cells.read(cell));
        }
        _readCountdowns(json['covered']).forEach(builder.withCoveredComb);
      }
      return builder.build();
    }
    invalidSavedGame();
  }

  List<Object?> _writeCountdowns(Map<C, int> countdowns) => [
    for (final MapEntry(:key, :value) in countdowns.entries)
      {'cell': _cells.write(key), 'remaining': value},
  ];

  Map<C, int> _readCountdowns(Object? json) {
    final countdowns = <C, int>{};
    for (final entry in readList(json)) {
      if (entry case {'cell': final coordinate, 'remaining': final remaining}) {
        final cell = _cells.read(coordinate);
        if (countdowns.containsKey(cell)) invalidSavedGame();
        countdowns[cell] = readInt(remaining);
      } else {
        invalidSavedGame();
      }
    }
    return countdowns;
  }

  static List<String> _writeStack(ColorStack stack) => [
    for (final color in stack.tiles) color.name,
  ];

  static ColorStack _readStack(Object? json) => ColorStack(_readColors(json));

  static List<TileColor> _readColors(Object? json) => [
    for (final name in readList(json)) TileColor(readText(name)),
  ];
}

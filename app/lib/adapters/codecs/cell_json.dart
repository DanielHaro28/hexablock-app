import 'package:hexa_engine/hexa_engine.dart';

import '../mappers/coord_of.dart';
import 'saved_json.dart';

/// How a saved game writes the cells and boards of a topology, with the
/// same lists of integers as the configuration files, so no codec names a
/// shape (D-219).
final class CellJson<C extends Coord> {
  /// The cells of [topology], read by [_read] and written by [_write].
  const CellJson(this.topology, this._read, this._write);

  /// The topology of the cells.
  final GridTopology<C> topology;

  final CoordOf<C> _read;
  final CellOf<C> _write;

  /// [cell] as its list of integers.
  List<int> write(C cell) => _write(cell);

  /// The cell written in [json].
  C read(Object? json) => switch (json) {
    final List<Object?> values => _read([
      for (final value in values) readInt(value),
    ]),
    _ => invalidSavedGame(),
  };

  /// Every one of [cells], written.
  List<List<int>> writeCells(Iterable<C> cells) => [
    for (final cell in cells) write(cell),
  ];

  /// The cells written in [json].
  List<C> readCells(Object? json) => [
    for (final cell in readList(json)) read(cell),
  ];

  /// The cells of [board] and what each one holds, written by [content].
  Map<String, Object?> writeBoard<TCell extends Object>(
    Board<C, TCell> board,
    Object Function(TCell value) content,
  ) => {
    'cells': writeCells(board.cells),
    'contents': [
      for (final MapEntry(:key, :value) in board.contents.entries)
        [write(key), content(value)],
    ],
  };

  /// The board written in [json], whose contents [content] reads.
  Board<C, TCell> readBoard<TCell extends Object>(
    Object? json,
    TCell Function(Object? json) content,
  ) => switch (json) {
    {'cells': final cells, 'contents': final List<Object?> contents} =>
      Board<C, TCell>(topology, readCells(cells)).withCells({
        for (final entry in contents)
          ...switch (entry) {
            [final cell, final value] => {read(cell): content(value)},
            _ => invalidSavedGame(),
          },
      }),
    _ => invalidSavedGame(),
  };
}

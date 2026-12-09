/// Values of `common.schema.json` that more than one level mapper reads
/// (D-47): the color tokens and the address of a cell. What does not follow
/// the contract is a [FormatException] that names no value (SEC-MOB-06).
library;

/// The color tokens of the contract (`#/$defs/color`).
const contractColors = {
  'red',
  'orange',
  'yellow',
  'green',
  'teal',
  'blue',
  'purple',
  'pink',
};

/// The most a coordinate of a cell can be (`#/$defs/cell`).
const _maxCoordinate = 64;

/// [json] as the integers of a cell (`#/$defs/cell`).
List<int> readContractCell(Object? json) {
  final values = json is List<Object?> ? json : const <Object?>[];
  final ints = values.whereType<int>().toList();
  if (ints.length != values.length ||
      ints.length < 2 ||
      ints.length > 3 ||
      ints.any((value) => value.abs() > _maxCoordinate)) {
    throw const FormatException('malformed cell');
  }
  return ints;
}

/// [json] as a list of [min] to [max] different cells (`#/$defs/cellList`):
/// a repeated cell would shrink the shape it describes.
List<List<int>> readContractCells(Object? json, int min, int max) {
  final cells = switch (json) {
    final List<Object?> cells when cells.length >= min && cells.length <= max =>
      [for (final cell in cells) readContractCell(cell)],
    _ => throw const FormatException('malformed cell list'),
  };
  if ({for (final cell in cells) cell.join(',')}.length != cells.length) {
    throw const FormatException('repeated cell');
  }
  return cells;
}

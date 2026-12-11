/// Values of `common.schema.json` that more than one mapper reads: the
/// color tokens and the address of a cell of the levels (D-47), and the
/// instants of the progress and the wallet (D-46). A cell that does not
/// follow the contract is a [FormatException] that names no value, and an
/// instant is `null` (SEC-MOB-06).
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

final _utcInstant = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?Z$',
);

/// The instant in [json], or `null` if it is not an RFC 3339 instant in UTC
/// (`#/$defs/dateTime`, D-46). A date that does not exist, as February 31,
/// is refused: Dart would move it to the next month.
DateTime? readContractInstant(Object? json) {
  if (json is! String) return null;
  final parts = _utcInstant.firstMatch(json);
  final instant = DateTime.tryParse(json);
  if (parts == null || instant == null) return null;
  final written = [for (var i = 1; i <= 6; i++) int.parse(parts[i]!)];
  final read = [
    instant.year,
    instant.month,
    instant.day,
    instant.hour,
    instant.minute,
    instant.second,
  ];
  for (var i = 0; i < written.length; i++) {
    if (written[i] != read[i]) return null;
  }
  return instant;
}

/// [instant] as the contract writes it: in UTC, with its milliseconds only
/// if it has them (`2026-11-10T14:12:00Z`).
String contractInstantOf(DateTime instant) {
  final text = instant.toUtc().toIso8601String();
  return text.endsWith('.000Z')
      ? '${text.substring(0, text.length - 5)}Z'
      : text;
}

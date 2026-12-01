import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'coord_of.dart';

/// Reads the section of a Hexa Sort level (RN-HS-11) and builds the level
/// with the domain's [SortLevelBuilder], as its director (ARQ-02 §11).
///
/// It checks what the contract's `sortVariant` says (ranges, color tokens,
/// no own board or initial stacks for topology `any`), so a level outside
/// the contract fails with a [FormatException] that names no value
/// (SEC-MOB-06). The rules of RN-HS-12 are the builder's, which throws an
/// [InvalidSortLevel].
final class SortLevelMapper {
  /// The mapper.
  const SortLevelMapper();

  /// The color tokens of the contract (`common.schema.json#/$defs/color`).
  static const colors = {
    'red',
    'orange',
    'yellow',
    'green',
    'teal',
    'blue',
    'purple',
    'pink',
  };

  static const _fields = {
    'goals',
    'palette',
    'seed',
    'generation',
    'board',
    'initialStacks',
  };
  static const _maxGoals = 50, _minHeight = 2, _maxHeight = 6, _maxBlocks = 3;
  static const _maxStacks = 64, _maxTiles = 20;
  static const _minBoard = 2, _maxBoard = 100;

  /// The Sort level of [level] on [topology], whose board is [defaultBoard]
  /// unless the level brings its own, with cells read by [coordOf].
  ///
  /// Throws a [FormatException] if the section does not follow the contract
  /// and an [InvalidSortLevel] if it breaks RN-HS-12.
  SortLevel<C> fromDefinition<C extends Coord>(
    LevelDefinition level,
    GridTopology<C> topology,
    ShapeSpec defaultBoard,
    CoordOf<C> coordOf,
  ) {
    final json = level.variant;
    if (json.keys.any((key) => !_fields.contains(key))) {
      throw const FormatException('unknown Hexa Sort field');
    }
    final anyShape = level.topology == 'any';
    if (anyShape && (json['board'] != null || _hasStacks(json))) {
      throw const FormatException('a level for any shape has its own cells');
    }
    final builder = SortLevelBuilder(topology)
      ..withId(level.id)
      ..withGoals(_int(json['goals'], 1, _maxGoals, 'goals'))
      ..withPalette(_palette(json['palette']))
      ..withSeed(_int(json['seed'], 0, Xorshift32.maxSeed, 'seed'))
      ..withGeneration(_generation(json['generation']));
    switch (json['board']) {
      case null:
        builder.withBoardShape(defaultBoard);
      case final List<Object?> cells
          when cells.length >= _minBoard && cells.length <= _maxBoard:
        builder.withBoardCells([
          for (final cell in cells) coordOf(_cell(cell)),
        ]);
      case _:
        throw const FormatException('malformed Hexa Sort board');
    }
    for (final (cell, stack) in _stacks(json['initialStacks'])) {
      builder.withInitialStack(coordOf(cell), stack);
    }
    return builder.build();
  }

  static bool _hasStacks(Map<String, Object?> json) =>
      switch (json['initialStacks']) {
        final List<Object?> stacks => stacks.isNotEmpty,
        _ => false,
      };

  static int _int(Object? json, int min, int max, String field) =>
      switch (json) {
        final int value when value >= min && value <= max => value,
        _ => throw FormatException('Hexa Sort $field out of the contract'),
      };

  static List<TileColor> _palette(Object? json) => switch (json) {
    final List<Object?> names
        when names.length >= 3 &&
            names.length <= 6 &&
            names.toSet().length == names.length =>
      [for (final name in names) _color(name)],
    _ => throw const FormatException('malformed Hexa Sort palette'),
  };

  static TileColor _color(Object? json) => switch (json) {
    final String name when colors.contains(name) => TileColor(name),
    _ => throw const FormatException('unknown Hexa Sort color'),
  };

  static SortGeneration _generation(Object? json) => switch (json) {
    {
      'minHeight': final Object? minHeight,
      'maxHeight': final Object? maxHeight,
      'maxBlocks': final Object? maxBlocks,
    }
        when json.length == 3 =>
      SortGeneration(
        minHeight: _int(minHeight, _minHeight, _maxHeight, 'minHeight'),
        maxHeight: _int(maxHeight, _minHeight, _maxHeight, 'maxHeight'),
        maxBlocks: _int(maxBlocks, 1, _maxBlocks, 'maxBlocks'),
      ),
    _ => throw const FormatException('malformed Hexa Sort generation'),
  };

  static List<(List<int>, ColorStack)> _stacks(Object? json) => switch (json) {
    null => const [],
    final List<Object?> stacks when stacks.length <= _maxStacks => [
      for (final stack in stacks) _stack(stack),
    ],
    _ => throw const FormatException('malformed Hexa Sort initial stacks'),
  };

  static (List<int>, ColorStack) _stack(Object? json) => switch (json) {
    {'cell': final Object? cell, 'stack': final List<Object?> tiles}
        when json.length == 2 &&
            tiles.isNotEmpty &&
            tiles.length <= _maxTiles =>
      (_cell(cell), ColorStack([for (final tile in tiles) _color(tile)])),
    _ => throw const FormatException('malformed Hexa Sort initial stack'),
  };

  static List<int> _cell(Object? json) {
    final values = json is List<Object?> ? json : const <Object?>[];
    final ints = values.whereType<int>().toList();
    if (ints.length != values.length || ints.length < 2 || ints.length > 3) {
      throw const FormatException('malformed cell');
    }
    return ints;
  }
}

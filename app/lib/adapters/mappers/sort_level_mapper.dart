import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'contract_values.dart';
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

  static const _fields = {
    'goals',
    'palette',
    'seed',
    'generation',
    'board',
    'initialStacks',
    'wasps',
    'honeyCells',
    'covered',
  };
  // The bounds of `sortVariant` in `level.schema.json` and of `cell` in
  // `common.schema.json`. The palette uses the domain's bounds, which are
  // the same 3 to 6 of the contract today; if a rule change moves them,
  // the contract changes with `/paired-change`.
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
    final anyShape = level.topology == LevelDefinition.anyTopology;
    final stacks = json.containsKey('initialStacks')
        ? _stacks(json['initialStacks'])
        : const <(List<int>, ColorStack)>[];
    final wasps = _readCountdowns(json, 'wasps');
    final covered = _readCountdowns(json, 'covered');
    final honeyCells = json.containsKey('honeyCells')
        ? readContractCells(json['honeyCells'], 0, _maxStacks)
        : const <List<int>>[];
    if (anyShape &&
        (json.containsKey('board') ||
            stacks.isNotEmpty ||
            wasps.isNotEmpty ||
            covered.isNotEmpty ||
            honeyCells.isNotEmpty)) {
      throw const FormatException('a level for any shape has its own cells');
    }
    final builder = SortLevelBuilder(topology)
      ..withId(level.id)
      ..withGoals(_int(json['goals'], 1, _maxGoals, 'goals'))
      ..withPalette(_palette(json['palette']))
      ..withSeed(_int(json['seed'], 0, Xorshift32.maxSeed, 'seed'))
      ..withGeneration(_generation(json['generation']));
    if (!json.containsKey('board')) {
      builder.withBoardShape(defaultBoard);
    } else {
      builder.withBoardCells([
        for (final cell in readContractCells(
          json['board'],
          _minBoard,
          _maxBoard,
        ))
          coordOf(cell),
      ]);
    }
    for (final (cell, stack) in stacks) {
      builder.withInitialStack(coordOf(cell), stack);
    }
    for (final (cell, goals) in wasps) {
      builder.withWasp(coordOf(cell), goals);
    }
    for (final cell in honeyCells) {
      builder.withHoneyCell(coordOf(cell));
    }
    for (final (cell, goals) in covered) {
      builder.withCoveredComb(coordOf(cell), goals);
    }
    return builder.build();
  }

  static List<(List<int>, int)> _readCountdowns(
    Map<String, Object?> json,
    String field,
  ) {
    if (!json.containsKey(field)) return const [];
    return switch (json[field]) {
      final List<Object?> entries when entries.length <= _maxStacks => [
        for (final entry in entries)
          if (entry case {'cell': final cell, 'goals': final goals}
              when entry.length == 2)
            (
              readContractCell(cell),
              _int(
                goals,
                SortLevelBuilder.minModifierGoals,
                SortLevelBuilder.maxModifierGoals,
                field,
              ),
            )
          else
            throw FormatException('malformed Hexa Sort $field entry'),
      ],
      _ => throw FormatException('malformed Hexa Sort $field'),
    };
  }

  static int _int(Object? json, int min, int max, String field) =>
      switch (json) {
        final int value when value >= min && value <= max => value,
        _ => throw FormatException('Hexa Sort $field out of the contract'),
      };

  static List<TileColor> _palette(Object? json) => switch (json) {
    final List<Object?> names
        when names.length >= SortLevelBuilder.minPalette &&
            names.length <= SortLevelBuilder.maxPalette &&
            names.toSet().length == names.length =>
      [for (final name in names) _color(name)],
    _ => throw const FormatException('malformed Hexa Sort palette'),
  };

  static TileColor _color(Object? json) => switch (json) {
    final String name when contractColors.contains(name) => TileColor(name),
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
      (
        readContractCell(cell),
        ColorStack([for (final tile in tiles) _color(tile)]),
      ),
    _ => throw const FormatException('malformed Hexa Sort initial stack'),
  };
}

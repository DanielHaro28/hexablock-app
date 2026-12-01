import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';
import 'package:hexablock_app/adapters/mappers/sort_level_mapper.dart';

import '../../support/level_json_mother.dart';

/// `SortLevelMapper.fromDefinition` reads the section of a Hexa Sort level
/// and directs the domain's builder (ARQ-02 §11): a pure function, so it is
/// called directly with the examples of [LevelJsonMother] (D-176, D-23).
const _null = LevelJsonMother.explicitNull;

void main() {
  const levels = LevelMapper();
  const mapper = SortLevelMapper();
  const topology = HexTopology();
  final radius2 = ShapeSpec(HexTopology.hexagon, const [2]);
  // As strict as the reader the app registers for hexagons: `[q, r]` only.
  HexCoord hexCell(List<int> cell) => switch (cell) {
    [final q, final r] => HexCoord(q, r),
    _ => throw const FormatException('expected [q, r]'),
  };

  SortLevel<HexCoord> read(Map<String, Object?> json) =>
      mapper.fromDefinition(levels.fromJson(json), topology, radius2, hexCell);

  group('RN-HS-11', () {
    test('should_read_goals_palette_seed_and_generation_when_the_level_is_'
        'the_example', () {
      // Arrange
      final json = LevelJsonMother.sortAny001();

      // Act
      final level = read(json);

      // Assert
      expect(level.id, 'sort-any-001');
      expect(level.goals, 1);
      expect(level.palette, const [
        TileColor('red'),
        TileColor('green'),
        TileColor('blue'),
      ]);
      expect(level.seed, 2256373056);
      expect(
        level.generation,
        const SortGeneration(minHeight: 2, maxHeight: 6, maxBlocks: 3),
      );
    });

    test('should_use_the_default_board_when_the_level_has_none', () {
      // Arrange: RN-HS-10, radius 2 on hexagons.
      final json = LevelJsonMother.sortAny001();

      // Act
      final level = read(json);

      // Assert
      expect(level.board.cells, hasLength(19));
      expect(level.board.contents, isEmpty);
    });

    test('should_place_the_initial_stacks_when_the_level_has_them', () {
      // Arrange
      final json = LevelJsonMother.sortHex007();

      // Act
      final level = read(json);

      // Assert
      expect(
        level.board.cell(const HexCoord(2, -2)),
        ColorStack(const [
          TileColor('green'),
          TileColor('green'),
          TileColor('yellow'),
          TileColor('yellow'),
        ]),
      );
      expect(level.board.contents, hasLength(2));
    });

    test('should_use_the_cells_of_the_level_when_it_has_its_own_board', () {
      // Arrange
      final json = LevelJsonMother.sortHex007WithVariant('board', [
        [0, 0],
        [1, 0],
        [2, -2],
        [-1, -1],
      ]);

      // Act
      final level = read(json);

      // Assert
      expect(level.board.cells, hasLength(4));
    });
  });

  group('RN-HS-12', () {
    test('should_refuse_the_level_when_its_rules_do_not_hold', () {
      // Arrange: an initial stack outside the radius-2 board.
      final json = LevelJsonMother.sortHex007WithVariant('initialStacks', [
        {
          'cell': [3, 0],
          'stack': ['red'],
        },
      ]);

      // Act
      void map() => read(json);

      // Assert
      expect(
        map,
        throwsA(
          isA<InvalidSortLevel>().having(
            (e) => e.problem,
            'problem',
            SortLevelProblem.stackOutsideBoard,
          ),
        ),
      );
    });
  });

  group('SEC-MOB-06', () {
    final broken = <String, Map<String, Object?> Function()>{
      'it has no goals': () =>
          LevelJsonMother.sortAny001WithVariant('goals', null),
      'it has more than 50 goals': () =>
          LevelJsonMother.sortAny001WithVariant('goals', 51),
      'a color is not a token of the contract': () =>
          LevelJsonMother.sortAny001WithVariant('palette', [
            'red',
            'green',
            'black',
          ]),
      'the palette repeats a color': () =>
          LevelJsonMother.sortAny001WithVariant('palette', [
            'red',
            'green',
            'red',
          ]),
      'the seed does not fit in 32 bits': () =>
          LevelJsonMother.sortAny001WithVariant('seed', 4294967296),
      'the highest stack is above 6': () =>
          LevelJsonMother.sortAny001WithGeneration('maxHeight', 7),
      'the lowest stack is below 2': () =>
          LevelJsonMother.sortAny001WithGeneration('minHeight', 1),
      'a stack can have 4 blocks': () =>
          LevelJsonMother.sortAny001WithGeneration('maxBlocks', 4),
      'a level for any shape has its own board': () =>
          LevelJsonMother.sortAny001WithVariant('board', [
            [0, 0],
            [1, 0],
          ]),
      'a level for any shape has initial stacks': () =>
          LevelJsonMother.sortAny001WithVariant('initialStacks', [
            {
              'cell': [0, 0],
              'stack': ['red'],
            },
          ]),
      'an initial stack has no tile': () =>
          LevelJsonMother.sortHex007WithVariant('initialStacks', [
            {
              'cell': [0, 0],
              'stack': <Object?>[],
            },
          ]),
      'it has a field the contract does not know': () =>
          LevelJsonMother.sortAny001WithVariant('timeLimit', 60),
      'a level for any shape writes its board as null': () =>
          LevelJsonMother.sortAny001WithVariant('board', _null),
      'the board is written as null': () =>
          LevelJsonMother.sortHex007WithVariant('board', _null),
      'the initial stacks are written as null': () =>
          LevelJsonMother.sortHex007WithVariant('initialStacks', _null),
      'the board repeats a cell': () =>
          LevelJsonMother.sortHex007WithVariant('board', [
            [0, 0],
            [0, 0],
            [1, 0],
          ]),
      'a coordinate is beyond 64': () =>
          LevelJsonMother.sortHex007WithVariant('initialStacks', [
            {
              'cell': [65, 0],
              'stack': ['red'],
            },
          ]),
      'a cell has three numbers on hexagons': () =>
          LevelJsonMother.sortHex007WithVariant('initialStacks', [
            {
              'cell': [1, 0, 5],
              'stack': ['red'],
            },
          ]),
    };
    for (final MapEntry(key: condition, value: json) in broken.entries) {
      test(
        'should_refuse_the_level_when_${condition.replaceAll(' ', '_')}',
        () {
          // Arrange
          final level = json();

          // Act
          void map() => read(level);

          // Assert
          expect(map, throwsFormatException);
        },
      );
    }
  });
}

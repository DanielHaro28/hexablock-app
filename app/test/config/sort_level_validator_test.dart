import 'package:flutter_test/flutter_test.dart';

import '../support/level_json_mother.dart';
import '../support/level_validator_test_api.dart';

const _null = LevelJsonMother.explicitNull;

/// `SortLevelValidator` decides which downloaded Hexa Sort levels the app
/// keeps (LVL-01): it reads the section and builds the level as a game
/// would, on the cell shape of the game, and never throws (RN-COM-71,
/// RN-COM-76, SEC-MOB-06, D-200).
void main() {
  group('RN-COM-71', () {
    test('should_accept_the_level_when_it_is_for_any_cell_shape', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortAny001(),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsAccepted();
    });

    test('should_accept_the_level_when_its_initial_stacks_are_valid', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortHex007(),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsAccepted();
    });

    test('should_reject_the_level_when_its_game_has_no_validator', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortAny001(),
      );

      // Act
      validation.whenItIsCheckedFor(gameId: 'hexa-lines');

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_the_app_does_not_offer_the_shape', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortAny001(),
      );

      // Act
      validation.whenItIsCheckedFor(topology: 'square');

      // Assert
      validation.thenItIsRejected();
    });
  });

  group('RN-HS-12', () {
    test('should_reject_the_level_when_its_palette_has_two_colors', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortAny001WithVariant('palette', ['red', 'green']),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_its_generation_is_not_coherent', () {
      // Arrange: a minimum height above the maximum.
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortAny001WithVariant('generation', {
          'minHeight': 6,
          'maxHeight': 2,
          'maxBlocks': 3,
        }),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });

    test(
      'should_reject_the_level_when_a_stack_uses_a_color_off_the_palette',
      () {
        // Arrange
        final validation = LevelValidatorTestApi().givenTheLevel(
          LevelJsonMother.sortHex007WithVariant('initialStacks', [
            {
              'cell': [0, 0],
              'stack': ['pink'],
            },
          ]),
        );

        // Act
        validation.whenItIsCheckedFor();

        // Assert
        validation.thenItIsRejected();
      },
    );

    test('should_reject_the_level_when_a_stack_has_a_top_block_of_ten', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortHex007WithVariant('initialStacks', [
          {
            'cell': [0, 0],
            'stack': [for (var i = 0; i < 10; i++) 'red'],
          },
        ]),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_it_leaves_no_empty_cell', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortHex007WithEveryCellTaken(),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });
  });

  group('RN-HS-13', () {
    final invalid = {
      'wasp_without_a_stack': LevelJsonMother.sortHex007WithVariant('wasps', [
        {
          'cell': [0, 0],
          'goals': 1,
        },
      ]),
      'wasp_countdown_is_four': LevelJsonMother.sortHex007WithVariant('wasps', [
        {
          'cell': [2, -2],
          'goals': 4,
        },
      ]),
      'honey_cell_is_outside': LevelJsonMother.sortHex007WithVariant(
        'honeyCells',
        [
          [10, 0],
        ],
      ),
      'honey_cell_has_an_initial_stack': LevelJsonMother.sortHex007WithVariant(
        'honeyCells',
        [
          [2, -2],
        ],
      ),
      'covered_cell_is_repeated': LevelJsonMother.sortHex007WithVariant(
        'covered',
        [
          {
            'cell': [0, 0],
            'goals': 1,
          },
          {
            'cell': [0, 0],
            'goals': 2,
          },
        ],
      ),
      'any_topology_has_a_modifier': LevelJsonMother.sortAny001WithVariant(
        'honeyCells',
        [
          [0, 0],
        ],
      ),
      'wasp_countdown_is_zero': LevelJsonMother.sortHex007WithVariant('wasps', [
        {
          'cell': [2, -2],
          'goals': 0,
        },
      ]),
      'covered_cell_has_an_initial_stack':
          LevelJsonMother.sortHex007WithVariant('covered', [
            {
              'cell': [2, -2],
              'goals': 1,
            },
          ]),
      'honey_and_covered_share_a_cell': () {
        final json = LevelJsonMother.sortHex007WithVariant('honeyCells', [
          [0, 0],
        ]);
        (json['variant']! as Map<String, Object?>)['covered'] = [
          {
            'cell': [0, 0],
            'goals': 1,
          },
        ];
        return json;
      }(),
      'covered_cells_leave_no_open_empty_cell': () {
        final json = LevelJsonMother.sortHex007WithVariant('board', [
          [2, -2],
          [-1, -1],
          [0, 0],
        ]);
        (json['variant']! as Map<String, Object?>)['covered'] = [
          {
            'cell': [0, 0],
            'goals': 1,
          },
        ];
        return json;
      }(),
    };

    for (final MapEntry(key: description, value: json) in invalid.entries) {
      test('should_reject_a_level_when_$description', () {
        // Arrange
        final validation = LevelValidatorTestApi().givenTheLevel(json);

        // Act
        validation.whenItIsCheckedFor();

        // Assert
        validation.thenItIsRejected();
      });
    }
  });

  group('RN-COM-76', () {
    test('should_reject_the_level_when_a_stack_is_outside_the_board', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortHex008WithAStackOutsideTheBoard(),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_two_stacks_share_a_cell', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortHex007WithVariant('initialStacks', [
          for (final color in ['red', 'green'])
            {
              'cell': [0, 0],
              'stack': [color],
            },
        ]),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_a_cell_is_not_a_hexagon', () {
      // Arrange: [x, y, z] is a cell of the cubes, not of the hexagons.
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.sortHex007WithVariant('initialStacks', [
          {
            'cell': [0, 0, 0],
            'stack': ['red'],
          },
        ]),
      );

      // Act
      validation.whenItIsCheckedFor();

      // Assert
      validation.thenItIsRejected();
    });
  });

  group('SEC-MOB-06', () {
    // Sections that break the contract, each in one way (D-185): the
    // validator says no and never throws.
    final malformed = <String, Map<String, Object?>>{
      'goals that are text': LevelJsonMother.sortAny001WithVariant(
        'goals',
        'eight',
      ),
      'goals written as null': LevelJsonMother.sortAny001WithVariant(
        'goals',
        _null,
      ),
      'no palette': LevelJsonMother.sortAny001WithVariant('palette', null),
      'a palette that is not a list': LevelJsonMother.sortAny001WithVariant(
        'palette',
        'red',
      ),
      'an unknown color': LevelJsonMother.sortAny001WithVariant('palette', [
        'red',
        'green',
        'black',
      ]),
      'a seed out of range': LevelJsonMother.sortAny001WithVariant('seed', -1),
      'a generation without maxBlocks': LevelJsonMother.sortAny001WithVariant(
        'generation',
        {'minHeight': 2, 'maxHeight': 6},
      ),
      'an unknown field': LevelJsonMother.sortAny001WithVariant('bonus', 1),
      'initial stacks that are not a list':
          LevelJsonMother.sortHex007WithVariant('initialStacks', {'a': 1}),
      'an initial stack without tiles': LevelJsonMother.sortHex007WithVariant(
        'initialStacks',
        [
          {
            'cell': [0, 0],
            'stack': <Object?>[],
          },
        ],
      ),
      'a board that is not a list': LevelJsonMother.sortHex007WithVariant(
        'board',
        'hexagon',
      ),
      'a board with a repeated cell': LevelJsonMother.sortHex007WithVariant(
        'board',
        [
          [0, 0],
          [0, 0],
        ],
      ),
      'a level for any shape with its own board':
          LevelJsonMother.sortAny001WithVariant('board', [
            [0, 0],
            [1, 0],
          ]),
    };

    for (final MapEntry(key: problem, value: json) in malformed.entries) {
      test(
        'should_reject_the_level_without_throwing_when_it_has_${problem.replaceAll(' ', '_')}',
        () {
          // Arrange
          final validation = LevelValidatorTestApi().givenTheLevel(json);

          // Act
          validation.whenItIsCheckedFor();

          // Assert
          validation.thenItIsRejected();
        },
      );
    }
  });

  group('D-205', () {
    test(
      'should_throw_when_the_configuration_has_no_board_for_the_cell_shape',
      () {
        // Arrange
        final validator = LevelValidatorTestApi()
            .givenTheConfigurationHasNoBoards()
            .givenTheLevel(LevelJsonMother.sortHex007());

        // Act
        validator.whenItIsCheckedFor();

        // Assert
        validator.thenItFailsForTheConfiguration();
      },
    );
  });
}

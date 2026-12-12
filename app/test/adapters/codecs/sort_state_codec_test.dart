import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../support/state_codec_test_api.dart';

/// `SortStateCodec` writes and reads a saved game of Hexa Sort, with the
/// level it plays (ARQ-04 §8, D-37, D-165, RN-COM-115).
void main() {
  final level = SortLevelMother.level(
    goals: 3,
    initialStacks: {const HexCoord(0, 0): ColorStackMother.of('RRG')},
  );

  group('RN-POD-16', () {
    test('should_preserve_power_uses_when_a_game_is_saved_and_restored', () {
      // Arrange
      final codec = StateCodecTestApi.sort().givenTheState(
        SortStateMother.state(level: level, powersUsed: 2),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_assume_zero_uses_when_an_older_game_has_no_power_count', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: level))
          .givenTheSavedStateHasNoField('powersUsed');

      // Act
      codec.whenItIsSavedAndReadBack(legacyVersion: 1);

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_refuse_to_read_when_a_current_save_has_no_power_count', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: level))
          .givenTheSavedStateHasNoField('powersUsed');

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_the_power_count_is_negative', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: level))
          .givenTheSavedFieldIs(['powersUsed'], -1);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_the_legacy_version_is_unsupported', () {
      // Arrange
      final codec = StateCodecTestApi.sort().givenTheState(
        SortStateMother.state(level: level),
      );

      // Act
      codec.whenItIsSavedAndReadBack(legacyVersion: 0);

      // Assert
      codec.thenItIsRefused();
    });
  });

  group('RN-MOD-04', () {
    const guarded = HexCoord(0, 0);
    const opened = HexCoord(1, 0);
    final modifiedLevel = SortLevelMother.level(
      initialStacks: {guarded: ColorStackMother.of('RRG')},
      wasps: {guarded: 3},
      covered: {opened: 1},
      honeyCells: {const HexCoord(-1, 0)},
    );

    test(
      'should_preserve_remaining_goals_when_a_modified_game_is_restored',
      () {
        // Arrange
        final codec = StateCodecTestApi.sort().givenTheState(
          SortStateMother.state(
            level: modifiedLevel,
            wasps: {guarded: 2},
            covered: {},
          ),
        );

        // Act
        codec.whenItIsSavedAndReadBack();

        // Assert
        codec.thenTheStateReadIsTheSame();
      },
    );

    test('should_read_an_older_save_when_it_has_powers_but_no_modifiers', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: level, powersUsed: 2))
          .givenTheSavedStateHasNoField('wasps')
          .givenTheSavedStateHasNoField('covered');

      // Act
      codec.whenItIsSavedAndReadBack(legacyVersion: 2);

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_refuse_a_save_when_the_live_board_omits_the_honey_cell', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: modifiedLevel))
          .givenTheSavedFieldIs(
            ['board', 'cells'],
            [
              for (final cell in modifiedLevel.board.cells)
                if (!modifiedLevel.honeyCells.contains(cell)) [cell.q, cell.r],
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test(
      'should_refuse_a_saved_countdown_when_it_exceeds_its_initial_count',
      () {
        // Arrange
        final codec = StateCodecTestApi.sort()
            .givenTheState(SortStateMother.state(level: modifiedLevel))
            .givenTheSavedFieldIs(
              ['covered'],
              [
                {
                  'cell': [1, 0],
                  'remaining': 2,
                },
              ],
            );

        // Act
        codec.whenItIsSavedAndReadBack();

        // Assert
        codec.thenItIsRefused();
      },
    );

    test('should_refuse_a_saved_countdown_when_remaining_is_zero', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: modifiedLevel))
          .givenTheSavedFieldIs(
            ['wasps'],
            [
              {
                'cell': [0, 0],
                'remaining': 0,
              },
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_a_saved_wasp_when_its_cell_is_empty', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(
            SortStateMother.state(
              level: modifiedLevel,
              wasps: const {},
            ).copyWith(
              board: Board(SortLevelMother.topology, modifiedLevel.board.cells),
            ),
          )
          .givenTheSavedFieldIs(
            ['wasps'],
            [
              {
                'cell': [0, 0],
                'remaining': 1,
              },
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_a_saved_covered_comb_when_its_cell_is_occupied', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(
            SortStateMother.state(
              level: modifiedLevel,
              stacks: {opened: ColorStackMother.of('R')},
              wasps: const {},
              covered: const {},
            ),
          )
          .givenTheSavedFieldIs(
            ['covered'],
            [
              {
                'cell': [1, 0],
                'remaining': 1,
              },
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test(
      'should_refuse_a_saved_countdown_when_the_level_has_no_modifier_there',
      () {
        // Arrange
        final codec = StateCodecTestApi.sort()
            .givenTheState(SortStateMother.state(level: modifiedLevel))
            .givenTheSavedFieldIs(
              ['covered'],
              [
                {
                  'cell': [-1, 0],
                  'remaining': 1,
                },
              ],
            );

        // Act
        codec.whenItIsSavedAndReadBack();

        // Assert
        codec.thenItIsRefused();
      },
    );
  });

  group('RN-COM-115', () {
    test('should_read_the_same_state_when_it_was_written', () {
      // Arrange: the board already differs from the one of the level.
      final codec = StateCodecTestApi.sort().givenTheState(
        SortStateMother.state(
          level: level,
          stacks: {const HexCoord(1, 0): ColorStackMother.of('BBBR')},
          tray: ColorStackMother.of('GGR'),
          random: Xorshift32(55),
          goalsMet: 1,
          score: 30,
          moves: 4,
          lastPlaced: const HexCoord(1, 0),
        ),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_read_the_same_state_when_nothing_was_placed', () {
      // Arrange
      final codec = StateCodecTestApi.sort().givenTheState(
        SortStateMother.state(level: level),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_offer_the_same_next_stack_when_it_was_written', () {
      // Arrange
      final codec = StateCodecTestApi.sort().givenTheState(
        SortStateMother.state(level: level),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheNextDrawIsTheSame(
        (state) => RandomStackSource(
          level.palette,
          level.generation,
        ).next(state.random),
      );
    });

    test('should_refuse_to_read_when_the_level_is_not_playable', () {
      // Arrange
      final codec = StateCodecTestApi.sort()
          .givenTheState(SortStateMother.state(level: level))
          .givenTheSavedFieldIs(['level', 'goals'], 0);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });
  });
}

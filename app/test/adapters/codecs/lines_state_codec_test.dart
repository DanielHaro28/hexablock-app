import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../support/state_codec_test_api.dart';

/// `LinesStateCodec` writes and reads a saved game of Hexa Lines
/// (ARQ-04 §8, D-37).
void main() {
  group('RN-POD-16', () {
    test('should_keep_the_power_count_and_drop_when_resuming', () {
      // Arrange
      final codec = StateCodecTestApi.lines().givenTheState(
        LinesStateMother.withDrop(),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_read_zero_uses_when_the_save_predates_powers', () {
      // Arrange
      final codec = StateCodecTestApi.lines()
          .givenTheState(LinesStateMother.state())
          .givenTheSavedVersion(1)
          .givenTheSavedFieldIsAbsent('powers_used');

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_refuse_to_read_when_powers_used_is_negative', () {
      // Arrange
      final codec = StateCodecTestApi.lines()
          .givenTheState(LinesStateMother.state())
          .givenTheSavedFieldIs(['powers_used'], -1);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_powers_used_is_missing_in_v2', () {
      // Arrange
      final codec = StateCodecTestApi.lines()
          .givenTheState(LinesStateMother.state())
          .givenTheSavedFieldIsAbsent('powers_used');

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_is_drop_is_placed_in_a_regular_slot', () {
      // Arrange
      final codec = StateCodecTestApi.lines()
          .givenTheState(LinesStateMother.state())
          .givenTheSavedFieldIs(
            ['tray'],
            [
              {
                'shape': [
                  [0, 0],
                ],
                'color': 'red',
                'is_drop': true,
              },
              null,
              null,
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_drop_piece_has_more_than_one_cell', () {
      // Arrange
      final codec = StateCodecTestApi.lines()
          .givenTheState(LinesStateMother.withDrop())
          .givenTheSavedFieldIs(
            ['tray'],
            [
              null,
              null,
              null,
              {
                'shape': [
                  [0, 0],
                  [1, 0],
                ],
                'color': 'red',
                'is_drop': true,
              },
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_the_legacy_version_is_unsupported', () {
      // Arrange
      final codec = StateCodecTestApi.lines()
          .givenTheState(LinesStateMother.state())
          .givenTheSavedVersion(0);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });
  });

  group('RN-COM-42', () {
    test('should_read_the_same_state_when_it_was_written', () {
      // Arrange: a used slot, a score, a streak and a generator that moved.
      final codec = StateCodecTestApi.lines().givenTheState(
        LinesStateMother.exampleHl2(
          tray: [LinesPieceMother.triangle(), null, LinesPieceMother.lineOf3()],
          streak: 2,
        ).copyWith(score: 40, random: Xorshift32(7).next().$2),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_draw_the_same_next_piece_when_it_was_written', () {
      // Arrange
      final codec = StateCodecTestApi.lines().givenTheState(
        LinesStateMother.state(random: Xorshift32(1234)),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheNextDrawIsTheSame(
        (state) => LinesPieceMother.source().next(state.random),
      );
    });

    for (final (name, field, value) in <(String, String, Object?)>[
      ('the_board_is_missing', 'board', null),
      (
        'a_cell_is_not_q_r',
        'tray',
        [
          null,
          null,
          {
            'shape': [
              [1],
            ],
            'color': 'red',
          },
        ],
      ),
      ('the_generator_is_out_of_range', 'random', 0),
      ('the_score_is_not_a_number', 'score', 'ten'),
    ]) {
      test('should_refuse_to_read_when_$name', () {
        // Arrange
        final codec = StateCodecTestApi.lines()
            .givenTheState(LinesStateMother.state())
            .givenTheSavedFieldIs([field], value);

        // Act
        codec.whenItIsSavedAndReadBack();

        // Assert
        codec.thenItIsRefused();
      });
    }
  });
}

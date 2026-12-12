import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../support/state_codec_test_api.dart';

/// `FitStateCodec` writes and reads a saved game of Hexa Fit, with the
/// level it plays (ARQ-04 §8, D-37, D-165, RN-COM-115).
void main() {
  group('RN-POD-16', () {
    test('should_keep_the_powers_the_freeze_and_the_melt_when_resuming', () {
      // Arrange
      final codec = StateCodecTestApi.fit().givenTheState(
        FitStateMother.afterMeltingB(),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_read_zero_uses_when_the_save_predates_powers', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.afterStep4())
          .givenTheSavedStateHasNoField('powers_used');

      // Act
      codec.whenItIsSavedAndReadBack(legacyVersion: 1);

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_refuse_to_read_when_powers_used_is_missing_in_v2', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start())
          .givenTheSavedStateHasNoField('powers_used');

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_powers_used_is_negative', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start())
          .givenTheSavedFieldIs(['powers_used'], -1);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_melted_piece_is_not_of_the_level', () {
      // Arrange: 2 is a single, which has one cell and cannot be melted
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.afterMeltingB())
          .givenTheSavedFieldIs(['melted'], [2]);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_single_has_two_cells', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.afterMeltingB())
          .givenTheSavedFieldIs(
            ['singles'],
            [
              {
                'name': 'B.1',
                'color': 'orange',
                'shape': [
                  [0, 0],
                  [1, 0],
                ],
              },
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_negative_freeze_is_saved', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.afterMeltingB())
          .givenTheSavedFieldIs(
            ['freeze'],
            {'closedMs': 0, 'startedAtMs': -1, 'lengthMs': 20000},
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });
  });

  group('RN-COM-115', () {
    test('should_read_the_same_state_when_nothing_was_placed', () {
      // Arrange
      final codec = StateCodecTestApi.fit().givenTheState(
        FitStateMother.start(),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_read_the_same_state_when_a_turned_piece_is_placed', () {
      // Arrange
      final codec = StateCodecTestApi.fit().givenTheState(
        FitStateMother.afterStep4(),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_refuse_to_read_when_the_level_is_not_playable', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start())
          .givenTheSavedFieldIs(['level', 'thresholds', 'moves'], 0);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_the_level_has_no_such_piece', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start())
          .givenTheSavedFieldIs(
            ['board', 'contents'],
            [
              [
                [0, 0],
                7,
              ],
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_placed_piece_lost_its_shape', () {
      // Arrange: only one of the three cells of A.
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start())
          .givenTheSavedFieldIs(
            ['board', 'contents'],
            [
              [
                [0, 0],
                0,
              ],
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_shape_is_not_of_its_piece', () {
      // Arrange: A as a straight line.
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start())
          .givenTheSavedFieldIs(
            ['shapes'],
            [
              [
                [0, 0],
                [1, 0],
                [2, 0],
              ],
              [
                [0, 0],
                [1, 0],
                [0, 1],
              ],
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });
  });

  group('RN-MOD-04', () {
    for (final (name, level) in [
      ('is_anchored', FitLevelMother.withAnchoredA()),
      ('is_spare', FitLevelMother.withASparePiece()),
      ('does_not_rotate', FitLevelMother.withNoRotateB()),
    ]) {
      test('should_read_the_same_state_when_a_piece_$name', () {
        // Arrange
        final codec = StateCodecTestApi.fit().givenTheState(
          FitStateMother.start(level),
        );

        // Act
        codec.whenItIsSavedAndReadBack();

        // Assert
        codec.thenTheStateReadIsTheSame();
      });
    }

    test('should_refuse_to_read_when_an_anchored_piece_left_its_place', () {
      // Arrange
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start(FitLevelMother.withAnchoredA()))
          .givenTheSavedFieldIs(['board', 'contents'], <Object?>[]);

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });

    test('should_refuse_to_read_when_a_piece_that_does_not_rotate_turned', () {
      // Arrange: B turned one step.
      final codec = StateCodecTestApi.fit()
          .givenTheState(FitStateMother.start(FitLevelMother.withNoRotateB()))
          .givenTheSavedFieldIs(
            ['shapes'],
            [
              [
                [0, 0],
                [1, 0],
                [1, 1],
              ],
              [
                [0, 0],
                [0, 1],
                [-1, 1],
              ],
            ],
          );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenItIsRefused();
    });
  });
}

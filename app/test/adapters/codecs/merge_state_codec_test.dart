import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../support/state_codec_test_api.dart';

/// `MergeStateCodec` writes and reads a saved game of Hexa Merge
/// (ARQ-04 §8, D-37).
void main() {
  group('RN-COM-42', () {
    test('should_read_the_same_state_when_it_was_written', () {
      // Arrange
      final codec = StateCodecTestApi.merge().givenTheState(
        MergeStateMother.alreadyWon().copyWith(
          score: 20480,
          targetAlreadyReached: true,
          random: Xorshift32(99),
        ),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheStateReadIsTheSame();
    });

    test('should_spawn_the_same_next_tile_when_it_was_written', () {
      // Arrange
      final codec = StateCodecTestApi.merge().givenTheState(
        MergeStateMother.exampleHm1(),
      );

      // Act
      codec.whenItIsSavedAndReadBack();

      // Assert
      codec.thenTheNextDrawIsTheSame(
        (state) => spawnTile(RandomTileSource(percentOfFours: 50), state),
      );
    });

    test('should_refuse_to_read_when_a_tile_is_not_a_power_of_two', () {
      // Arrange
      final codec = StateCodecTestApi.merge()
          .givenTheState(MergeStateMother.exampleHm1())
          .givenTheSavedFieldIs(
            ['board', 'contents'],
            [
              [
                [0, 0],
                3,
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

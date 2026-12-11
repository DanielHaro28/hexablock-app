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

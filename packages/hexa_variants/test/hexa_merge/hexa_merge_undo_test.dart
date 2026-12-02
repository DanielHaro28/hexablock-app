import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// Undoing the last move (HM-04): RN-HM-80 to 82, with the example E-HM-7.
/// The phases that forbid undo (RN-HM-83, RN-COM-63) are the engine's and
/// are tested with the victory and the defeat (HM-05).
void main() {
  group('E-HM-7', () {
    HexaMergeTestApi<HexCoord> example() => HexaMergeTestApi.onHexagons()
        .givenTheGameIsUnderway(MergeStateMother.exampleHm7());

    test('should_bring_back_the_board_the_score_and_the_generator_when_the_slide_is_undone', () {
      // Arrange
      final game = example().givenTheEngineHasSlid(HexTopology.west);

      // Act
      game.whenThePlayerUndoes();

      // Assert: the board "Después" of E-HM-1, 12 points, the same generator
      game.thenTheGameIsTheGivenOne();
    });

    test('should_disable_undo_when_the_slide_was_just_undone', () {
      // Arrange
      final game = example().givenTheEngineHasSlid(HexTopology.west);

      // Act
      game.whenThePlayerUndoes();

      // Assert
      game.thenUndoIsNotAvailable();
    });

    test(
      'should_give_the_same_new_tile_when_the_same_slide_is_played_again',
      () {
        // Arrange
        final game = example();

        // Act
        game.whenThePlayerSlidesUndoesAndSlidesAgain(HexTopology.west);

        // Assert: undo does not roll the dice again (RN-HM-82)
        game.thenTheSameNewTileAppearedBothTimes();
      },
    );
  });

  group('RN-HM-80', () {
    test('should_allow_undo_when_a_slide_was_played', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGameIsUnderway(
        MergeStateMother.exampleHm1(),
      );

      // Act
      game.whenTheEngineSlides(HexTopology.east);

      // Assert
      game.thenUndoIsAvailable();
    });

    test('should_have_undo_and_no_timer_when_the_game_is_new', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons();

      // Act
      game.whenANewGameStarts();

      // Assert
      game.thenThereIsUndoButNoTimer();
    });
  });

  group('RN-HM-81', () {
    test('should_disable_undo_when_the_game_has_just_started', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons();

      // Act
      game.whenANewGameStarts();

      // Assert
      game.thenUndoIsNotAvailable();
    });

    test('should_enable_undo_again_when_another_slide_follows_the_undo', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheGameIsUnderway(MergeStateMother.exampleHm7())
          .givenTheEngineHasSlid(HexTopology.west)
          .givenThePlayerHasUndone();

      // Act
      game.whenTheEngineSlides(HexTopology.west);

      // Assert
      game.thenUndoIsAvailable();
    });

    test('should_undo_only_the_last_slide_when_two_were_played', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheGameIsUnderway(MergeStateMother.exampleHm7())
          .givenTheEngineHasSlid(HexTopology.west)
          .givenTheEngineHasSlid(HexTopology.east)
          .givenThePlayerHasUndone();

      // Act
      game.whenThePlayerUndoes();

      // Assert: the second undo does nothing, the limit is 1 (RN-HM-80)
      game
        ..thenUndoIsNotAvailable()
        ..thenTheGameIsNotTheGivenOne();
    });
  });
}

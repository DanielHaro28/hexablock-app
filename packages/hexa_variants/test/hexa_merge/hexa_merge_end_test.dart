import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_merge_test_api.dart';

/// Winning and losing (HM-05): RN-HM-43, 50 to 53 and 83, D-115, with the
/// example E-HM-5. Keeping the record (RN-HM-70) is the app's, like in every
/// variant with a record.
void main() {
  group('E-HM-5', () {
    test('should_list_no_slide_when_the_full_board_has_no_equal_neighbors', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm5(),
      );

      // Act
      game.whenTheValidMovesAreListed();

      // Assert: none of the 6 directions changes the board (RN-HM-52, 53)
      game.thenTheValidSlidesAre(const []);
    });

    test('should_not_be_a_move_when_the_full_board_slides_east', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.exampleHm5(),
      );

      // Act
      game.whenThePlayerChecks(HexTopology.east);

      // Assert
      game.thenTheSlideIsNotAMove();
    });
  });

  group('RN-HM-52', () {
    test(
      'should_lose_when_the_new_tile_fills_a_board_without_equal_neighbors',
      () {
        // Arrange: the new tile is always a 2
        final game = HexaMergeTestApi.onSquares()
            .givenTheChanceOfAFour(0)
            .givenTheGame(MergeStateMother.oneSlideFromDefeat());

        // Act
        game.whenThePlayerSlides(FakeTopology.east);

        // Assert
        game.thenTheGameIsLost();
      },
    );

    test('should_end_the_game_and_forbid_undo_when_the_engine_plays_the_last_slide', () {
      // Arrange
      final game = HexaMergeTestApi.onSquares()
          .givenTheChanceOfAFour(0)
          .givenTheGameIsUnderway(MergeStateMother.oneSlideFromDefeat());

      // Act
      game.whenTheEngineSlides(FakeTopology.east);

      // Assert: no undo after the defeat (RN-HM-83, RN-COM-63)
      game
        ..thenTheGameIsOver()
        ..thenUndoIsNotAvailable();
    });
  });

  group('RN-HM-50', () {
    test('should_win_and_go_on_when_two_1024_make_the_2048', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.aboutToWin(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheGameIsWonAndCanGoOn();
    });

    test('should_win_with_the_configured_target_when_it_is_not_2048', () {
      // Arrange: two 8s make the 16 of the configuration (RNF-11)
      final game = HexaMergeTestApi.onHexagons()
          .givenTheTarget(16)
          .givenTheGame(MergeStateMother.row([null, null, null, 8, 8]));

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheGameIsWonAndCanGoOn();
    });

    test('should_reject_the_configuration_when_the_target_is_not_above_4', () {
      // Arrange: a new game could start with the target on the board
      final game = HexaMergeTestApi.onHexagons().givenTheTarget(4);

      // Act
      game.whenTheVariantIsConfigured();

      // Assert
      game.thenTheConfigurationIsRejected();
    });

    test(
      'should_reject_the_configuration_when_the_target_is_not_a_power_of_two',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons().givenTheTarget(1000);

        // Act
        game.whenTheVariantIsConfigured();

        // Assert
        game.thenTheConfigurationIsRejected();
      },
    );
  });

  group('RN-HM-51', () {
    test('should_not_announce_the_victory_again_when_the_target_was_already_reached', () {
      // Arrange: the player kept playing with a 2048 on the board
      final game = HexaMergeTestApi.onHexagons().givenTheGame(
        MergeStateMother.alreadyWon(),
      );

      // Act
      game.whenThePlayerSlides(HexTopology.east);

      // Assert
      game.thenTheGameGoesOn();
    });

    test(
      'should_announce_the_victory_when_the_engine_plays_the_winning_slide',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons().givenTheGameIsUnderway(
          MergeStateMother.aboutToWin(),
        );

        // Act
        game.whenTheEngineSlides(HexTopology.east);

        // Assert
        game.thenTheVictoryIsAnnounced();
      },
    );

    test(
      'should_play_again_when_the_player_keeps_playing_after_the_victory',
      () {
        // Arrange
        final game = HexaMergeTestApi.onHexagons()
            .givenTheGameIsUnderway(MergeStateMother.aboutToWin())
            .givenTheEngineHasSlid(HexTopology.east);

        // Act
        game.whenThePlayerKeepsPlaying();

        // Assert
        game
          ..thenThePlayerIsPlaying()
          ..thenUndoIsAvailable();
      },
    );
  });

  group('D-115', () {
    test('should_bring_back_the_game_before_the_victory_when_the_winning_slide_is_undone', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheGameIsUnderway(MergeStateMother.aboutToWin())
          .givenTheEngineHasSlid(HexTopology.east)
          .givenThePlayerKeptPlaying();

      // Act
      game.whenThePlayerUndoes();

      // Assert (RN-HM-83)
      game.thenTheGameIsTheGivenOne();
    });

    test('should_announce_the_victory_again_when_the_undone_winning_slide_is_played_again', () {
      // Arrange
      final game = HexaMergeTestApi.onHexagons()
          .givenTheGameIsUnderway(MergeStateMother.aboutToWin())
          .givenTheEngineHasSlid(HexTopology.east)
          .givenThePlayerKeptPlaying()
          .givenThePlayerHasUndone();

      // Act
      game.whenTheEngineSlides(HexTopology.east);

      // Assert
      game.thenTheVictoryIsAnnounced();
    });
  });

  group('RN-HM-51', () {
    test('should_not_announce_the_victory_again_when_the_turn_after_it_is_undone_and_replayed', () {
      // Arrange: won, kept playing, slid once more and undid that slide,
      // which brings back the 2048 on the board
      final game = HexaMergeTestApi.onHexagons()
          .givenTheGameIsUnderway(MergeStateMother.aboutToWin())
          .givenTheEngineHasSlid(HexTopology.east)
          .givenThePlayerKeptPlaying()
          .givenTheEngineHasSlid(HexTopology.west)
          .givenThePlayerHasUndone();

      // Act
      game.whenTheEngineSlides(HexTopology.west);

      // Assert
      game.thenThePlayerIsPlaying();
    });
  });

  group('RN-HM-43', () {
    test(
      'should_win_without_going_on_when_the_winning_slide_also_leaves_no_slide',
      () {
        // Arrange: sliding east makes an 8, the target, and the new 2 fills the
        // last cell of a board without equal neighbors
        final game = HexaMergeTestApi.onSquares()
            .givenTheChanceOfAFour(0)
            .givenTheTarget(8)
            .givenTheGame(MergeStateMother.oneSlideFromDefeatWithAnEight());

        // Act
        game.whenThePlayerSlides(FakeTopology.east);

        // Assert: the victory is checked before the defeat
        game.thenTheGameIsWonWithoutGoingOn();
      },
    );
  });
}

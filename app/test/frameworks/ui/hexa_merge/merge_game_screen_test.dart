import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/frameworks/audio/app_sounds.dart';

import '../../../support/hexa_merge_screen_driver.dart';

/// The Hexa Merge screen (HM-01): a swipe slides the board towards the
/// nearest direction, and the screen shows what the use case returns.
void main() {
  group('E-HM-1', () {
    testWidgets('should_slide_and_fuse_the_row_when_the_player_swipes_east', (
      tester,
    ) async {
      // Arrange: the row r = 0 is 2 . 2 4 4
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert: 4 8 at the east end, and 8 + 4 points
      screen
        ..thenTheCellShows(const HexCoord(1, 0), 4)
        ..thenTheCellShows(const HexCoord(2, 0), 8)
        ..thenTheScoreReads('12');
    });
  });

  group('D-199 · the sounds of a move', () {
    testWidgets('should_sound_once_when_a_swipe_merges_two_pairs', (
      tester,
    ) async {
      // Arrange: the row r = 0 is 2 . 2 4 4
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert
      screen.thenTheEffectsHeardAre([AppSounds.pop]);
    });
  });

  group('E-HM-4', () {
    testWidgets(
      'should_leave_the_board_as_it_was_when_the_swipe_changes_nothing',
      (tester) async {
        // Arrange: every tile is against the east border of its row
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm4());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert: no slide, so no new tile (RN-HM-31)
        screen
          ..thenTheBoardIsUnchanged()
          ..thenTheScoreReads('0');
      },
    );

    testWidgets('should_slide_the_tiles_and_add_one_when_the_swipe_is_west', (
      tester,
    ) async {
      // Arrange: the same board, whose tiles have room to the west
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm4());

      // Act
      await screen.whenThePlayerSwipes(degrees: 180);

      // Assert: each tile against the west border of its row, and the new
      // tile of a valid slide (RN-HM-20)
      screen
        ..thenTheCellShows(const HexCoord(-2, 0), 2)
        ..thenTheCellShows(const HexCoord(-2, 1), 4)
        ..thenTheCellShows(const HexCoord(-1, -1), 8)
        ..thenTheNumberOfTilesIs(4);
    });
  });

  group('HM-01', () {
    testWidgets(
      'should_slide_east_when_the_swipe_is_closer_to_east_than_to_south_east',
      (tester) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm1());

        // Act: 20 degrees below east; south-east is at 60
        await screen.whenThePlayerSwipes(degrees: 20);

        // Assert
        screen.thenTheCellShows(const HexCoord(2, 0), 8);
      },
    );

    testWidgets('should_slide_west_when_the_player_swipes_west', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenThePlayerSwipes(degrees: 180);

      // Assert: from the west front, 2 2 4 4 gives 4 8 on the west end
      screen
        ..thenTheCellShows(const HexCoord(-2, 0), 4)
        ..thenTheCellShows(const HexCoord(-1, 0), 8);
    });

    testWidgets('should_play_nothing_when_the_player_only_taps_the_board', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenThePlayerTapsTheBoard();

      // Assert
      screen.thenTheBoardIsUnchanged();
    });
  });

  group('E-HM-7', () {
    testWidgets(
      'should_bring_back_the_board_and_the_score_when_the_player_taps_undo',
      (tester) async {
        // Arrange: the board "Después" of E-HM-1, 12 points, slid west
        final screen = await HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm7())
            .givenThePlayerSwiped(degrees: 180);

        // Act
        await screen.whenThePlayerTapsUndo();

        // Assert
        screen
          ..thenTheBoardIsUnchanged()
          ..thenTheScoreReads('12')
          ..thenUndoIsDisabled();
      },
    );

    testWidgets(
      'should_get_the_same_tile_when_the_player_repeats_the_undone_swipe',
      (tester) async {
        // Arrange: the same swipe, with its new tile from the generator
        final screen = await HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm7())
            .givenThePlayerSwiped(degrees: 180);

        // Act
        await screen.whenThePlayerUndoesAndSwipesAgain(degrees: 180);

        // Assert: undoing brought the generator back too (RN-HM-82)
        screen.thenTheBoardIsAsAfterTheFirstSwipe();
      },
    );
  });

  group('RN-HM-80', () {
    testWidgets('should_enable_undo_when_the_player_slid_the_board', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert
      screen.thenUndoIsEnabled();
    });
  });

  group('RN-HM-81', () {
    testWidgets('should_show_undo_disabled_when_the_game_opens', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester);

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenUndoIsDisabled();
    });

    testWidgets(
      'should_leave_the_board_as_it_was_when_disabled_undo_is_tapped',
      (tester) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.exampleHm1());

        // Act
        await screen.whenThePlayerTapsUndo();

        // Assert
        screen
          ..thenTheBoardIsUnchanged()
          ..thenTheScoreReads('0');
      },
    );
  });

  group('RN-HM-51', () {
    testWidgets(
      'should_offer_to_keep_playing_or_a_new_game_when_the_player_wins',
      (tester) async {
        // Arrange: two 1024 against the east border
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.aboutToWin());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert (RN-HM-50)
        screen
          ..thenTheVictoryIsShown()
          ..thenThePlayerCanKeepPlayingOrStartANewGame();
      },
    );

    testWidgets('should_read_only_the_victory_when_the_player_wins', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.aboutToWin());

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert (PRG-01, RNF-51)
      screen.thenAScreenReaderHearsOnlyTheVictory();
    });

    testWidgets(
      'should_offer_a_new_game_first_when_the_victory_leaves_no_slide',
      (tester) async {
        // Arrange: the 2048 fills the board with no equal neighbors
        final screen = HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.aboutToWinWithNoSlideLeft());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert (D-180, PRG-01)
        screen
          ..thenTheVictoryIsShown()
          ..thenANewGameIsTheOnlyWayForward();
      },
    );

    testWidgets('should_show_the_score_and_the_record_when_the_player_wins', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.aboutToWin());

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert: what every game shows unless it says otherwise (PRG-01)
      screen.thenTheVictoryShowsTheScoreAndTheRecord();
    });

    testWidgets('should_go_on_with_the_2048_when_the_player_keeps_playing', (
      tester,
    ) async {
      // Arrange
      final screen = await HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.aboutToWin())
          .givenThePlayerSwiped(degrees: 0);

      // Act
      await screen.whenThePlayerTapsKeepPlaying();

      // Assert: the score stays (RN-HM-51)
      screen
        ..thenNoVictoryIsShown()
        ..thenTheCellShows(const HexCoord(2, 0), 2048)
        ..thenTheScoreReads('2,048');
    });
  });

  group('RN-HM-70', () {
    testWidgets(
      'should_keep_the_score_as_the_record_when_the_player_starts_a_new_game',
      (tester) async {
        // Arrange: the winning slide scored 2048
        final screen = await HexaMergeScreenDriver(tester)
            .givenTheGame(MergeStateMother.aboutToWin())
            .givenThePlayerSwiped(degrees: 0);

        // Act
        await screen.whenThePlayerTapsNewGame();

        // Assert: a new game, with the record beside its score
        screen
          ..thenNoVictoryIsShown()
          ..thenTheScoreReads('0')
          ..thenTheRecordReads('2,048');
      },
    );
  });

  group('RN-HM-20', () {
    testWidgets('should_show_one_new_tile_when_the_swipe_is_valid', (
      tester,
    ) async {
      // Arrange: four tiles, two fusions
      final screen = HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.exampleHm1());

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert: the 4 and the 8, and the new tile
      screen.thenTheNumberOfTilesIs(3);
    });
  });

  group('RN-HM-11', () {
    testWidgets(
      'should_show_the_radius_2_board_with_two_tiles_when_the_app_opens_it',
      (tester) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester);

        // Act
        await screen.whenTheAppOpensHexaMerge();

        // Assert: the shipped configuration (RN-HM-10)
        screen
          ..thenTheBoardHasCells(19)
          ..thenTheNumberOfTilesIs(2)
          ..thenTheScoreReads('0');
      },
    );
  });

  group('RN-HM-70', () {
    testWidgets('should_show_the_record_beside_the_score_when_there_is_one', (
      tester,
    ) async {
      // Arrange
      final screen = HexaMergeScreenDriver(tester).givenTheRecord(2048);

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenTheRecordReads('2,048');
    });
  });

  // The name of the game is the same in both languages; the test checks
  // that the screen takes it from the texts of each one.
  group('RNF-50', () {
    for (final (language, title) in [
      ('es', 'Hexa Merge'),
      ('en', 'Hexa Merge'),
    ]) {
      testWidgets('should_show_the_title_when_the_language_is_$language', (
        tester,
      ) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester).givenTheLanguage(language);

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen.thenItShows(title);
      });
    }
  });

  group('D-235', () {
    testWidgets(
      'should_say_new_record_when_the_score_of_the_victory_beats_the_saved_record',
      (tester) async {
        // Arrange: the 2048 scores more than the record, which is only
        // saved once the game ends (RN-HM-70)
        final screen = HexaMergeScreenDriver(tester)
            .givenTheRecord(1000)
            .givenTheGame(MergeStateMother.aboutToWin());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert: the sheet shows the saved record, as the markers do
        screen
          ..thenTheVictoryShowsTheScoreAndTheRecord()
          ..thenTheVictorySaysNewRecord();
      },
    );

    testWidgets(
      'should_not_say_new_record_when_the_score_of_the_victory_does_not_beat_the_record',
      (tester) async {
        // Arrange
        final screen = HexaMergeScreenDriver(tester)
            .givenTheRecord(100000)
            .givenTheGame(MergeStateMother.aboutToWin());

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert
        screen.thenTheVictoryDoesNotSayNewRecord();
      },
    );
  });
}

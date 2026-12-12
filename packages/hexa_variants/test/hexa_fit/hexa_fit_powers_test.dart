import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;
  // The three single pieces B melts into (RN-HF-93): they come after the
  // pieces of the level.
  const first = PieceId(2);
  const second = PieceId(3);
  const third = PieceId(4);
  const wrongArc = HexCoord(0, 0); // A on (0,0)(1,0)(1,1), step 1 of E-HF-1

  HexaFitTestApi<HexCoord> afterStepOne() => HexaFitTestApi.onHexagons()
      .givenTheLevelIsOpen(FitLevelMother.level())
      .givenThePlayerPlaced(a, wrongArc);

  group('RN-HF-90', () {
    test('should_have_three_powers_and_no_rescue_when_playing_hexa_fit', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.level(),
      );

      // Act
      final powers = ['fit-eye', 'fit-hourglass', 'fit-melt'];

      // Assert (RN-POD-23)
      fit.thenThePowersAre(powers);
    });

    test('should_keep_the_board_out_of_the_history_when_it_is_not_changed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.level(),
      );

      // Act
      final eye = 'fit-eye';
      final hourglass = 'fit-hourglass';

      // Assert (RN-POD-03)
      fit
        ..thenThePowerChangesTheBoard(eye, does: false)
        ..thenThePowerChangesTheBoard(hourglass, does: false)
        ..thenThePowerChangesTheBoard('fit-melt', does: true);
    });

    test('should_reject_the_power_when_the_game_used_the_limit', () {
      // Arrange
      // The limit is read when the rules are created, so it is given first.
      final fit = HexaFitTestApi.onHexagons()
          .givenThePowerLimit(1)
          .givenTheLevelIsOpen(FitLevelMother.level())
          .givenThePlayerPlaced(a, wrongArc)
          .givenThePlayerUsedTheEye();

      // Act
      fit.whenThePlayerMelts(b);

      // Assert (RN-POD-10)
      fit
        ..thenTheMoveIsRejected()
        ..thenThePowersUsedAre(1);
    });
  });

  group('E-HF-5', () {
    test('should_mark_the_piece_when_it_is_in_no_solution', () {
      // Arrange
      final fit = afterStepOne();

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert
      fit
        ..thenTheEyeMarks({a})
        ..thenTheEyeSays(FitEyeVerdict.marks);
    });

    test(
      'should_not_count_a_move_or_enter_the_history_when_the_eye_is_used',
      () {
        // Arrange
        final fit = afterStepOne();

        // Act
        fit.whenThePlayerUsesTheEye();

        // Assert (RN-POD-15, RN-POD-03): the one placement is the one undo
        fit
          ..thenTheMovesAre(1)
          ..thenThePowersUsedAre(1)
          ..thenTheUndoStepsAre(1);
      },
    );

    test('should_leave_the_marks_for_the_undo_to_revert_the_placement', () {
      // Arrange
      final fit = afterStepOne().givenThePlayerUsedTheEye();

      // Act
      fit.whenThePlayerUndoes();

      // Assert: the placement is back in the tray, the power is not given back
      fit
        ..thenTheTrayHas([a, b])
        ..thenThePowersUsedAre(1);
    });

    test('should_clear_the_marks_when_the_player_undoes', () {
      // Arrange
      final fit = afterStepOne().givenThePlayerUsedTheEye();

      // Act
      fit.whenThePlayerUndoes();

      // Assert (RN-HF-91): the mark does not come back with the old state
      fit.thenTheEyeSaysNothing();
    });

    test('should_say_on_track_when_a_solution_has_all_the_placed_pieces', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.level())
          .givenThePlayerPlaced(b, wrongArc);

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RN-HF-91): B on (0,0)(1,0)(0,1) is the reference solution
      fit
        ..thenTheEyeMarks(const {})
        ..thenTheEyeSays(FitEyeVerdict.onTrack);
    });

    test('should_say_it_cannot_be_finished_when_no_solution_has_them_all', () {
      // Arrange: the domino on 0-1 is in two orders, the single on 3 in one
      // that puts the domino elsewhere
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.rowOfThreePieces())
          .givenThePlayerPlaced(const PieceId(1), const HexCoord(0, 0))
          .givenThePlayerPlaced(const PieceId(2), const HexCoord(3, 0));

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert: each piece is in some solution, none has both
      fit
        ..thenTheEyeMarks(const {})
        ..thenTheEyeSays(FitEyeVerdict.stuck);
    });

    test('should_clear_the_marks_when_the_player_moves_next', () {
      // Arrange
      final fit = afterStepOne().givenThePlayerUsedTheEye();

      // Act
      fit.whenThePlayerRemoves(a);

      // Assert (RN-HF-91): the mark lasts until the next move
      fit.thenTheEyeSaysNothing();
    });

    test('should_reject_the_eye_when_no_piece_is_placed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.level(),
      );

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RN-POD-04)
      fit
        ..thenTheMoveIsRejected()
        ..thenThePowersUsedAre(0);
    });

    test('should_reject_the_eye_when_only_the_anchored_piece_is_placed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withAnchoredA(),
      );

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RN-HF-91)
      fit.thenTheMoveIsRejected();
    });

    test('should_answer_in_half_a_second_when_the_level_is_the_hardest', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.rowOfThreePieces())
          .givenThePlayerPlaced(const PieceId(2), const HexCoord(4, 0));
      final clock = Stopwatch()..start();

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RNF-37)
      expect(clock.elapsed, lessThan(const Duration(milliseconds: 500)));
      fit.thenTheEyeMarks({const PieceId(2)});
    });
  });

  group('RN-HF-92', () {
    test('should_stop_the_time_for_20_seconds_when_the_hourglass_is_used', () {
      // Arrange
      final fit = afterStepOne().givenTimePasses(const Duration(seconds: 10));

      // Act
      fit
        ..whenThePlayerUsesTheHourglass()
        ..whenTimePasses(const Duration(seconds: 5));

      // Assert: 5 s into the pause, the time is where it was
      fit.thenThePlayedTimeIs(const Duration(seconds: 10));
    });

    test('should_run_again_when_the_20_seconds_are_over', () {
      // Arrange
      final fit = afterStepOne()
          .givenTimePasses(const Duration(seconds: 10))
          .givenThePlayerUsedTheHourglass();

      // Act
      fit.whenTimePasses(const Duration(seconds: 25));

      // Assert: 25 s went by, 20 of them stopped
      fit.thenThePlayedTimeIs(const Duration(seconds: 15));
    });

    test('should_not_use_the_stopped_time_when_the_game_is_paused', () {
      // Arrange
      final fit = afterStepOne()
          .givenTimePasses(const Duration(seconds: 10))
          .givenThePlayerUsedTheHourglass()
          .givenTheGameIsPaused();

      // Act
      fit
        ..whenTimePasses(const Duration(seconds: 60))
        ..whenTheGameIsResumed()
        ..whenTimePasses(const Duration(seconds: 5));

      // Assert (RN-HF-92): the pause does not consume the 20 s
      fit.thenThePlayedTimeIs(const Duration(seconds: 10));
    });

    test('should_reject_another_hourglass_when_one_is_running', () {
      // Arrange
      final fit = afterStepOne()
          .givenThePlayerUsedTheHourglass()
          .givenTimePasses(const Duration(seconds: 19));

      // Act
      fit.whenThePlayerUsesTheHourglass();

      // Assert
      fit
        ..thenTheMoveIsRejected()
        ..thenThePowersUsedAre(1);
    });

    test('should_accept_another_hourglass_when_the_last_one_is_over', () {
      // Arrange
      final fit = afterStepOne()
          .givenThePlayerUsedTheHourglass()
          .givenTimePasses(const Duration(seconds: 20));

      // Act
      fit.whenThePlayerUsesTheHourglass();

      // Assert
      fit.thenThePowersUsedAre(2);
    });

    test('should_build_no_hourglass_when_the_game_has_no_timer', () {
      // Arrange
      Duration? noTimer() => null;

      // Act
      final move = fitPowerMoveOf<HexCoord>(
        'fit-hourglass',
        null,
        activeTime: noTimer,
      );

      // Assert: a made-up time would credit seconds that were never stopped
      expect(move, isNull);
    });

    test('should_not_count_a_move_or_enter_the_history_when_it_is_used', () {
      // Arrange
      final fit = afterStepOne();

      // Act
      fit.whenThePlayerUsesTheHourglass();

      // Assert (RN-POD-15, RN-POD-03)
      fit
        ..thenTheMovesAre(1)
        ..thenTheUndoStepsAre(1);
    });

    test('should_keep_the_time_stopped_when_the_player_undoes', () {
      // Arrange
      final fit = afterStepOne()
          .givenTimePasses(const Duration(seconds: 10))
          .givenThePlayerUsedTheHourglass();

      // Act
      fit
        ..whenThePlayerUndoes()
        ..whenTimePasses(const Duration(seconds: 5));

      // Assert (RN-POD-12): undo does not give the power back
      fit
        ..thenThePlayedTimeIs(const Duration(seconds: 10))
        ..thenThePowersUsedAre(1);
    });
  });

  group('E-HF-6', () {
    test('should_win_with_four_moves_when_the_melted_pieces_are_placed', () {
      // Arrange: B does not fit in (0,1), (2,-1) and (2,0)
      final fit = afterStepOne().givenThePlayerMelted(b);

      // Act
      fit
        ..whenThePlayerPlaces(first, const HexCoord(0, 1))
        ..whenThePlayerPlaces(second, const HexCoord(2, -1))
        ..whenThePlayerPlaces(third, const HexCoord(2, 0));

      // Assert: 3 moves is the threshold, and the stars do not change
      fit
        ..thenTheGameIsWon()
        ..thenTheMovesAre(4)
        ..thenTheStarsAre(moves: false, time: true);
    });

    test('should_change_the_piece_for_singles_when_it_is_melted', () {
      // Arrange
      final fit = afterStepOne();

      // Act
      fit.whenThePlayerMelts(b);

      // Assert (RN-HF-93): as many as cells it had, and the piece is gone
      fit
        ..thenTheTrayHas([first, second, third])
        ..thenTheMovesAre(1)
        ..thenThePowersUsedAre(1);
    });

    test('should_give_the_piece_back_whole_when_the_melt_is_undone', () {
      // Arrange
      final fit = afterStepOne().givenThePlayerMelted(b);

      // Act
      fit.whenThePlayerUndoes();

      // Assert
      fit
        ..thenTheTrayHas([b])
        ..thenThePowersUsedAre(1);
    });

    test('should_say_on_track_when_the_melt_made_the_piece_fit', () {
      // Arrange: A on the wrong place is in a solution once B is singles
      final fit = afterStepOne().givenThePlayerMelted(b);

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RN-HF-91)
      fit
        ..thenTheEyeMarks(const {})
        ..thenTheEyeSays(FitEyeVerdict.onTrack);
    });

    test('should_reject_the_melt_when_the_piece_has_one_cell', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.threeSingles(),
      );

      // Act
      fit.whenThePlayerMelts(const PieceId(0));

      // Assert (RN-POD-04)
      fit
        ..thenTheMoveIsRejected()
        ..thenThePowersUsedAre(0);
    });

    test('should_reject_the_melt_when_the_piece_is_placed', () {
      // Arrange
      final fit = afterStepOne();

      // Act
      fit.whenThePlayerMelts(a);

      // Assert (RN-HF-93): only a piece of the tray
      fit.thenTheMoveIsRejected();
    });

    test('should_melt_the_piece_when_it_is_a_spare_one', () {
      // Arrange: refusing it would tell the player which piece is spare
      final fit = HexaFitTestApi.onHexagons().givenTheLevelIsOpen(
        FitLevelMother.withASparePiece(),
      );

      // Act
      fit.whenThePlayerMelts(const PieceId(2));

      // Assert (RN-HF-101)
      fit.thenThePowersUsedAre(1);
    });
  });
}

import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;
  const turn = HexTopology.clockwise;

  HexaFitTestApi<HexCoord> openLevel() =>
      HexaFitTestApi.onHexagons().givenTheLevelIsOpen(FitLevelMother.level());

  /// Steps 1 to 4 of E-HF-1: only B is missing, after 2 moves.
  HexaFitTestApi<HexCoord> oneStepFromVictory() => openLevel()
      .givenThePlayerPlaced(a, const HexCoord(0, 0))
      .givenThePlayerUndid()
      .givenThePlayerRotated(a, turn)
      .givenThePlayerPlaced(a, const HexCoord(2, -1));

  group('E-HF-1', () {
    test('should_win_without_the_time_star_when_it_takes_45_seconds', () {
      // Arrange
      final fit = oneStepFromVictory().givenTimePasses(
        const Duration(seconds: 45),
      );

      // Act: step 5
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert: 2 stars, the one of the time is missing
      fit
        ..thenTheGameIsWon()
        ..thenTheMovesAre(3)
        ..thenTheStarsAre(moves: true, time: false);
    });

    test('should_earn_the_three_stars_when_it_takes_exactly_40_seconds', () {
      // Arrange
      final fit = oneStepFromVictory().givenTimePasses(
        const Duration(seconds: 40),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert
      fit.thenTheStarsAre(moves: true, time: true);
    });
  });

  group('RN-HF-62', () {
    test('should_not_earn_the_moves_star_when_it_takes_one_move_too_many', () {
      // Arrange: A placed, taken back and placed again, 3 moves before B
      final fit = openLevel()
          .givenThePlayerRotated(a, turn)
          .givenThePlayerPlaced(a, const HexCoord(2, -1))
          .givenThePlayerRemoved(a)
          .givenThePlayerPlaced(a, const HexCoord(2, -1));

      // Act: the fourth move, over m = 3
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert: the time star does not depend on the moves one
      fit.thenTheStarsAre(moves: false, time: true);
    });

    test('should_earn_one_star_when_both_thresholds_are_passed', () {
      // Arrange
      final fit = openLevel()
          .givenThePlayerRotated(a, turn)
          .givenThePlayerPlaced(a, const HexCoord(2, -1))
          .givenThePlayerRemoved(a)
          .givenThePlayerPlaced(a, const HexCoord(2, -1))
          .givenTimePasses(const Duration(milliseconds: 40001));

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert
      fit.thenTheStarsAre(moves: false, time: false);
    });
  });

  group('RN-HF-92', () {
    // The Hourglass is used at 10 s and stops 20 s of the clock, so the
    // played time is the active time minus 20 s.
    HexaFitTestApi<HexCoord> hourglassAtTenSeconds() => oneStepFromVictory()
        .givenTimePasses(const Duration(seconds: 10))
        .givenThePlayerUsedTheHourglass();

    test('should_earn_the_time_star_when_the_hourglass_leaves_the_limit', () {
      // Arrange: 60 s of active time, 40 s played, t = 40 s
      final fit = hourglassAtTenSeconds().givenTimePasses(
        const Duration(seconds: 50),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert
      fit.thenTheAttemptIs(
        moves: 3,
        time: const Duration(seconds: 40),
        stars: 3,
      );
    });

    test(
      'should_not_earn_the_time_star_when_the_hourglass_leaves_1_ms_more',
      () {
        // Arrange
        final fit = hourglassAtTenSeconds().givenTimePasses(
          const Duration(seconds: 50, milliseconds: 1),
        );

        // Act
        fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

        // Assert
        fit.thenTheAttemptIs(
          moves: 3,
          time: const Duration(seconds: 40, milliseconds: 1),
          stars: 2,
        );
      },
    );
  });

  group('RN-HF-62', () {
    test('should_not_earn_the_time_star_when_the_time_was_not_measured', () {
      // Arrange: won in 1 s, well under t
      final fit = oneStepFromVictory().givenTimePasses(
        const Duration(seconds: 1),
      );

      // Act
      fit.whenThePlayerPlaces(b, const HexCoord(0, 0));

      // Assert: no zero stands in for the missing clock
      fit.thenTheAttemptWithoutATimeEarns(moves: true);
    });
  });

  group('RN-HF-52', () {
    test('should_count_the_time_when_the_level_is_open', () {
      // Arrange
      final fit = openLevel();

      // Act
      fit.whenTimePasses(const Duration(seconds: 12));

      // Assert
      fit.thenTheActiveTimeIs(const Duration(seconds: 12));
    });

    test('should_not_count_the_time_when_the_game_is_paused', () {
      // Arrange
      final fit = openLevel()
          .givenTimePasses(const Duration(seconds: 5))
          .givenTheGameIsPaused();

      // Act
      fit.whenTimePasses(const Duration(minutes: 1));

      // Assert
      fit.thenTheActiveTimeIs(const Duration(seconds: 5));
    });

    test('should_go_on_counting_when_the_game_is_resumed', () {
      // Arrange
      final fit = openLevel()
          .givenTimePasses(const Duration(seconds: 5))
          .givenTheGameIsPaused()
          .givenTimePasses(const Duration(minutes: 1));

      // Act
      fit
        ..whenTheGameIsResumed()
        ..whenTimePasses(const Duration(seconds: 3));

      // Assert
      fit.thenTheActiveTimeIs(const Duration(seconds: 8));
    });

    test('should_stop_the_time_when_the_figure_is_covered', () {
      // Arrange
      final fit = oneStepFromVictory().givenTimePasses(
        const Duration(seconds: 30),
      );

      // Act
      fit
        ..whenThePlayerPlaces(b, const HexCoord(0, 0))
        ..whenTimePasses(const Duration(minutes: 1));

      // Assert
      fit.thenTheActiveTimeIs(const Duration(seconds: 30));
    });

    test('should_not_give_the_time_back_when_a_turn_is_undone', () {
      // Arrange
      final fit = openLevel()
          .givenTimePasses(const Duration(seconds: 7))
          .givenThePlayerPlaced(a, const HexCoord(0, 0));

      // Act
      fit.whenThePlayerUndoes();

      // Assert (RN-COM-61)
      fit.thenTheActiveTimeIs(const Duration(seconds: 7));
    });

    test('should_keep_the_time_when_the_game_is_saved_and_continued', () {
      // Arrange
      final fit = openLevel().givenTimePasses(const Duration(seconds: 9));

      // Act
      fit.whenTheGameIsSavedAndContinued();

      // Assert
      fit.thenTheActiveTimeIs(const Duration(seconds: 9));
    });

    test('should_wait_for_the_resume_when_a_saved_game_continues', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenASavedGameWithTime(
        FitStateMother.start(),
        const Duration(seconds: 20),
      );

      // Act
      fit
        ..whenTheSavedGameContinues()
        ..whenTimePasses(const Duration(minutes: 1));

      // Assert (D-111)
      fit.thenTheActiveTimeIs(const Duration(seconds: 20));
    });

    test('should_start_at_zero_when_the_saved_game_has_no_time', () {
      // Arrange: a game saved before the time was measured
      final fit = HexaFitTestApi.onHexagons().givenASavedGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenTheSavedGameContinues();

      // Assert
      fit.thenTheActiveTimeIs(Duration.zero);
    });
  });
}

import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `PauseGameUseCase` and `ResumeGameUseCase` stop and resume the game, and
/// a pause saves it (NAV-04, RF-05, ARQ-03 §3).
void main() {
  group('RN-COM-31', () {
    test('should_pause_when_the_game_is_being_played', () async {
      // Arrange
      final game = GameUseCasesTestApi();

      // Act
      await game.whenThePlayerPauses();

      // Assert
      game.thenThePauseIsAnswered();
    });

    test('should_play_again_when_the_paused_game_is_resumed', () async {
      // Arrange
      final game = await GameUseCasesTestApi().givenTheGameWasPaused();

      // Act
      await game.whenThePlayerResumes();

      // Assert
      game.thenTheResumeIsAnswered();
    });

    test('should_stay_over_when_a_lost_game_is_paused', () async {
      // Arrange: one cell, so taking it loses
      final game = GameUseCasesTestApi().givenAGameOf(1).givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerPauses();

      // Assert: nothing is saved for a finished game (D-110)
      game
        ..thenTheGameStaysIn(const GameOverPhase())
        ..thenThereIsNoSavedGame();
    });

    test('should_save_nothing_when_a_won_game_is_paused', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerPauses();

      // Assert: its save waits for the player's choice (D-112)
      game
        ..thenTheGameStaysIn(const VictoryPhase(canContinue: true))
        ..thenThereIsNoSavedGame();
    });
  });

  group('RN-COM-24', () {
    test('should_reject_the_move_when_the_game_is_paused', () async {
      // Arrange
      final game = await GameUseCasesTestApi().givenTheGameWasPaused();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game.thenTheMoveIsRejectedBecauseTheGameIsNotBeingPlayed();
    });
  });

  group('RN-COM-33', () {
    test('should_write_the_saved_game_when_the_game_is_paused', () async {
      // Arrange: a save only waits in the queue until it is flushed
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenSavingTheGameWaits();

      // Act
      await game.whenThePlayerPauses();

      // Assert
      game.thenTheSavedGameIsTheCurrentOne();
    });

    test('should_report_the_failure_when_the_game_cannot_be_written', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenTheSavedGameCannotBeWritten();

      // Act
      await game.whenThePlayerPauses();

      // Assert
      game.thenThePauseFailsToSave();
    });
  });

  group('RN-COM-52', () {
    test('should_save_the_time_played_when_the_game_is_paused', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenTheGameIsTimed().givenTimePasses(
        const Duration(seconds: 40),
      );

      // Act
      await game.whenThePlayerPauses();

      // Assert
      game.thenTheSavedActiveTimeIs(const Duration(seconds: 40));
    });

    test('should_not_count_the_time_when_the_game_is_paused', () async {
      // Arrange: 40 s played, then 5 minutes in pause
      final game = await GameUseCasesTestApi()
          .givenTheGameIsTimed()
          .givenTimePasses(const Duration(seconds: 40))
          .givenTheGameWasPaused();
      game.givenTimePasses(const Duration(minutes: 5));

      // Act
      await game.whenThePlayerResumes();

      // Assert
      game.thenTheActiveTimeIs(const Duration(seconds: 40));
    });
  });

  group('T-32 · pending turn pause', () {
    test('should_wait_for_pending_turn_before_pausing', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenATurnIsPending();

      // Act
      await game.whenThePlayerPausesWhileTurnIsPending();

      // Assert
      game.thenThePauseIsAnswered();
    });
  });
}

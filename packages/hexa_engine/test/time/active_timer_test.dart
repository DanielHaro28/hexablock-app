import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const second = Duration(seconds: 1);

  group('RN-COM-52', () {
    test('should_count_the_time_played_when_playing', () async {
      // Arrange
      final timer = TimerTestApi();

      // Act
      await timer.whenTimePasses(second * 3);

      // Assert
      timer.thenTheActiveTimeIs(second * 3);
    });

    test('should_not_count_the_pause_when_paused', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenTimePassed(second * 2)
          .givenThePlayerPaused();

      // Act
      await timer.whenTimePasses(second * 10);

      // Assert
      timer.thenTheActiveTimeIs(second * 2);
    });

    test('should_count_again_when_resumed', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenTimePassed(second * 2)
          .givenThePlayerPaused()
          .givenTimePassed(second * 10)
          .givenThePlayerResumed();

      // Act
      await timer.whenTimePasses(second * 3);

      // Assert
      timer.thenTheActiveTimeIs(second * 5);
    });

    test('should_add_up_every_stretch_when_paused_twice', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenTimePassed(second * 2)
          .givenThePlayerPaused()
          .givenThePlayerResumed()
          .givenTimePassed(second * 3)
          .givenThePlayerPaused();

      // Act
      await timer.whenTimePasses(second * 10);

      // Assert
      timer.thenTheActiveTimeIs(second * 5);
    });

    test('should_stop_counting_when_the_game_is_won', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenEveryMoveWins()
          .givenTimePassed(second * 4)
          .givenThePlayerPlayed(0);

      // Act
      await timer.whenTimePasses(second * 10);

      // Assert
      timer.thenTheActiveTimeIs(second * 4);
    });

    test('should_stop_counting_when_the_game_is_lost', () async {
      // Arrange: the only cell is filled, a defeat
      final timer = TimerTestApi()
          .givenAGameOf(1)
          .givenTimePassed(second * 4)
          .givenThePlayerPlayed(0);

      // Act
      await timer.whenTimePasses(second * 10);

      // Assert
      timer
        ..thenThePhaseIs(const GameOverPhase())
        ..thenTheActiveTimeIs(second * 4);
    });

    test('should_count_again_when_playing_on_after_a_victory', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenTimePassed(second)
          .givenThePlayerPlayed(0)
          .givenTimePassed(second * 10)
          .givenThePlayerContinued();

      // Act
      await timer.whenTimePasses(second * 2);

      // Assert
      timer.thenTheActiveTimeIs(second * 3);
    });
  });

  group('D-106', () {
    test(
      'should_include_the_running_stretch_when_read_while_playing',
      () async {
        // Arrange
        final timer = TimerTestApi()
            .givenTimePassed(second)
            .givenTheTimeWasRead();

        // Act
        await timer.whenTimePasses(second);

        // Assert
        timer.thenTheActiveTimeIs(second * 2);
      },
    );

    test('should_count_the_time_of_a_turn_while_it_is_resolved', () async {
      // Arrange
      final timer = TimerTestApi().givenEachTurnTakes(
        const Duration(milliseconds: 5),
      );

      // Act
      await timer.whenThePlayerPlays(0);

      // Assert
      timer.thenTheActiveTimeIs(const Duration(milliseconds: 5));
    });

    test('should_start_from_the_elapsed_time_when_given', () async {
      // Arrange
      final timer = TimerTestApi().givenTheGameWasAlreadyPlayedFor(second * 90);

      // Act
      await timer.whenTimePasses(second);

      // Assert
      timer.thenTheActiveTimeIs(second * 91);
    });

    test('should_start_stopped_when_the_engine_is_paused', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenTheGameContinuesFromASave()
          .givenTheGameWasAlreadyPlayedFor(second * 90);

      // Act
      await timer.whenTimePasses(second * 10);

      // Assert
      timer.thenTheActiveTimeIs(second * 90);
    });

    test('should_not_rewind_when_a_turn_is_undone', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenTimePassed(second * 2)
          .givenThePlayerPlayed(0)
          .givenTimePassed(second * 3);

      // Act
      await timer.whenThePlayerUndoes();

      // Assert
      timer.thenTheActiveTimeIs(second * 5);
    });

    test('should_stop_counting_when_the_engine_is_closed', () async {
      // Arrange
      final timer = TimerTestApi()
          .givenTimePassed(second * 2)
          .givenTheEngineWasClosed();

      // Act
      await timer.whenTimePasses(second * 10);

      // Assert
      timer.thenTheActiveTimeIs(second * 2);
    });

    test('should_throw_when_the_elapsed_time_is_negative', () async {
      // Arrange
      final timer = TimerTestApi().givenTheGameWasAlreadyPlayedFor(-second);

      // Act
      await timer.whenTheTimerIsCreated();

      // Assert
      timer.thenTheTimerIsRefused();
    });
  });

  group('D-111', () {
    test(
      'should_count_only_after_resume_when_the_engine_starts_paused',
      () async {
        // Arrange: the app was closed for a minute (RN-COM-34)
        final timer = TimerTestApi()
            .givenTheGameContinuesFromASave()
            .givenTheGameWasAlreadyPlayedFor(second * 5)
            .givenTimePassed(second * 60)
            .givenThePlayerResumed();

        // Act
        await timer.whenTimePasses(second * 2);

        // Assert
        timer.thenTheActiveTimeIs(second * 7);
      },
    );
  });
}

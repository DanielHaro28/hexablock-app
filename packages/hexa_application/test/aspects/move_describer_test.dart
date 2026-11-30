import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `MoveDescriber` puts the board in the development log (D-40; the board
/// dump of section 3.5 of the assignment). It is seen where it shows: in the
/// log of `ApplyMove` when the chain is verbose. The move, the board and the
/// events are logged as their own text, so the tests compare with the text
/// of the same objects and not with a format of theirs.
void main() {
  group('D-40', () {
    test(
      'should_describe_the_move_and_the_board_before_it_is_played',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseAppliesTheMovesOfAGame()
            .givenTheChainIsVerbose()
            .givenTheMovesAreDescribed()
            .givenThePlayerPlayed(0);

        // Act
        await aspects.whenThePlayerPlays(1);

        // Assert
        aspects.thenTheStartLogsTheMoveAndTheBoardBeforeIt();
      },
    );

    test('should_describe_the_board_events_and_score_when_accepted', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseAppliesTheMovesOfAGame()
          .givenEachMoveScores(10)
          .givenTheChainIsVerbose()
          .givenTheMovesAreDescribed();

      // Act
      await aspects.whenThePlayerPlays(0);

      // Assert
      aspects.thenTheEndLogsTheAcceptedMoveWithTheScore(10);
    });

    test('should_describe_the_reason_when_the_move_is_rejected', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseAppliesTheMovesOfAGame()
          .givenTheChainIsVerbose()
          .givenTheMovesAreDescribed()
          .givenThePlayerPlayed(0);

      // Act
      await aspects.whenThePlayerPlays(0);

      // Assert
      aspects
        ..thenTheMoveIsRejected()
        ..thenTheEndLogsTheReasonOfTheRejection();
    });
  });
}

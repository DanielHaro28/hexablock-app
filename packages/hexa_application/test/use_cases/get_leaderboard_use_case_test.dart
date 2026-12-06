import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RF-74', () {
    test('should_show_the_ranking_the_api_gives_when_it_answers', () async {
      // Arrange
      final ranking = LeaderboardTestApi().givenTheApiAnswers(
        LeaderboardMother.page(),
      );

      // Act
      await ranking.whenThePlayerOpensTheRanking();

      // Assert
      ranking.thenThePlayerSees(LeaderboardMother.page());
    });

    test(
      'should_let_the_failure_through_when_there_is_no_connection',
      () async {
        // Arrange
        const offline = NetworkException();
        final ranking = LeaderboardTestApi().givenTheApiFails(offline);

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenTheFailureComesThrough(offline);
      },
    );
  });

  group('RN-COM-100', () {
    test('should_ask_for_the_level_when_the_player_chooses_one', () async {
      // Arrange
      final ranking = LeaderboardTestApi().givenTheApiAnswers(
        LeaderboardMother.page(),
      );
      final query = LeaderboardMother.query(levelId: LeaderboardMother.levelId);

      // Act
      await ranking.whenThePlayerOpensTheRanking(query);

      // Assert
      ranking.thenTheApiWasAskedFor(query);
    });

    test('should_ask_for_the_next_page_when_the_player_scrolls', () async {
      // Arrange
      final ranking = LeaderboardTestApi().givenTheApiAnswers(
        LeaderboardMother.page(),
      );
      final query = LeaderboardMother.query(offset: 20);

      // Act
      await ranking.whenThePlayerOpensTheRanking(query);

      // Assert
      ranking.thenTheApiWasAskedFor(query);
    });
  });

  group('RN-COM-106', () {
    test(
      'should_show_the_position_of_the_player_when_the_api_gives_it',
      () async {
        // Arrange
        final ranking = LeaderboardTestApi().givenTheApiAnswers(
          LeaderboardMother.page(me: LeaderboardMother.ana),
        );

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenThePlayerSees(
          LeaderboardMother.page(me: LeaderboardMother.ana),
        );
      },
    );
  });
}

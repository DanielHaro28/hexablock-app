import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-212', () {
    test('should_keep_the_page_when_the_api_gives_it', () async {
      // Arrange
      final ranking = LeaderboardCacheTestApi().givenTheApiAnswers(
        LeaderboardMother.page(),
      );

      // Act
      await ranking.whenThePlayerOpensTheRanking();

      // Assert
      ranking.thenTheAppKeeps(LeaderboardMother.page());
    });

    test(
      'should_keep_the_new_page_when_the_api_gives_another_one_later',
      () async {
        // Arrange
        final ranking = LeaderboardCacheTestApi()
            .givenTheAppKept(LeaderboardMother.page())
            .givenTheApiAnswers(
              LeaderboardMother.page(me: LeaderboardMother.ana),
            );

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenTheAppKeeps(
          LeaderboardMother.page(me: LeaderboardMother.ana),
        );
      },
    );

    test(
      'should_show_the_new_page_without_a_notice_when_the_api_answers',
      () async {
        // Arrange
        final ranking = LeaderboardCacheTestApi()
            .givenTheAppKept(LeaderboardMother.page())
            .givenTheApiAnswers(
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

    test('should_tell_the_failure_when_nothing_was_downloaded', () async {
      // Arrange
      final ranking = LeaderboardCacheTestApi().givenTheApiFails(
        const NetworkException(),
      );

      // Act
      await ranking.whenThePlayerOpensTheRanking();

      // Assert
      ranking.thenThePlayerIsTold(const NetworkFailure());
    });

    test(
      'should_tell_the_failure_when_only_another_page_was_downloaded',
      () async {
        // Arrange
        final ranking = LeaderboardCacheTestApi()
            .givenTheAppKept(LeaderboardMother.page())
            .givenTheApiFails(const NetworkException());

        // Act
        await ranking.whenThePlayerOpensTheRanking(
          LeaderboardMother.query(offset: 20),
        );

        // Assert
        ranking.thenThePlayerIsTold(const NetworkFailure());
      },
    );

    test(
      'should_tell_the_failure_when_the_api_asks_to_wait_even_with_a_page',
      () async {
        // Arrange
        const wait = Duration(seconds: 1);
        final ranking = LeaderboardCacheTestApi()
            .givenTheAppKept(LeaderboardMother.page())
            .givenTheApiFails(const NetworkException(retryAfter: wait));

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenThePlayerIsTold(const NetworkFailure(retryAfter: wait));
      },
    );

    test(
      'should_tell_the_failure_when_it_is_not_the_network_even_with_a_page',
      () async {
        // Arrange
        final ranking = LeaderboardCacheTestApi()
            .givenTheAppKept(LeaderboardMother.page())
            .givenTheApiFails(const SessionExpiredException());

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenThePlayerIsTold(const SessionFailure(expired: true));
      },
    );
  });

  group('D-246', () {
    test(
      'should_not_keep_the_page_when_the_profile_changed_while_it_came',
      () async {
        // Arrange
        final ranking = LeaderboardCacheTestApi()
            .givenTheApiAnswers(
              LeaderboardMother.page(me: LeaderboardMother.ana),
            )
            .givenTheProfileChangesWhileTheApiAnswers();

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking
          ..thenTheAppKeepsNothing()
          ..thenThePlayerSees(
            LeaderboardMother.page(me: LeaderboardMother.ana),
          );
      },
    );
  });

  group('NAV-07', () {
    for (final (name, failure) in [
      ('there_is_no_connection', const NetworkException()),
      ('the_request_timed_out', const NetworkException(timeout: true)),
    ]) {
      test('should_show_the_last_page_with_a_notice_when_$name', () async {
        // Arrange
        final ranking = LeaderboardCacheTestApi()
            .givenTheAppKept(LeaderboardMother.page())
            .givenTheApiFails(failure);

        // Act
        await ranking.whenThePlayerOpensTheRanking();

        // Assert
        ranking.thenThePlayerSees(LeaderboardMother.page().asCached());
      });
    }
  });
}

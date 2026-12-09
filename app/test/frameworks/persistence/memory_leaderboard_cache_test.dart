import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/frameworks/persistence/memory_leaderboard_cache.dart';

import '../../support/memory_leaderboard_cache_test_api.dart';

void main() {
  group('D-212', () {
    test('should_give_the_page_back_when_the_app_kept_it', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi().givenTheAppKept(
        LeaderboardMother.page(),
      );

      // Act
      await cache.whenTheAppReads();

      // Assert
      cache.thenTheAppGets(LeaderboardMother.page());
    });

    test('should_give_nothing_when_no_page_was_kept', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi();

      // Act
      await cache.whenTheAppReads();

      // Assert
      cache.thenTheAppGetsNothing();
    });

    test('should_give_the_last_page_when_the_app_kept_two', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi()
          .givenTheAppKept(LeaderboardMother.page())
          .givenTheAppKept(LeaderboardMother.page(me: LeaderboardMother.ana));

      // Act
      await cache.whenTheAppReads();

      // Assert
      cache.thenTheAppGets(LeaderboardMother.page(me: LeaderboardMother.ana));
    });

    test('should_give_nothing_when_only_another_page_was_kept', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi().givenTheAppKept(
        LeaderboardMother.page(),
      );

      // Act
      await cache.whenTheAppReads(MemoryLeaderboardCacheTestApi.queryAt(20));

      // Assert
      cache.thenTheAppGetsNothing();
    });

    test(
      'should_forget_the_page_used_longest_ago_when_one_more_comes',
      () async {
        // Arrange
        final cache = MemoryLeaderboardCacheTestApi().givenTheAppKeptPages(
          MemoryLeaderboardCache.maxPages + 1,
        );

        // Act
        await cache.whenTheAppReads(MemoryLeaderboardCacheTestApi.queryAt(0));

        // Assert
        cache.thenTheAppGetsNothing();
      },
    );

    test('should_keep_a_page_when_it_was_read_lately', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi()
          .givenTheAppKeptPages(MemoryLeaderboardCache.maxPages)
          .givenTheAppRead(MemoryLeaderboardCacheTestApi.queryAt(0))
          .givenTheAppKept(
            LeaderboardMother.page(),
            MemoryLeaderboardCacheTestApi.queryAt(
              MemoryLeaderboardCache.maxPages,
            ),
          );

      // Act
      await cache.whenTheAppReads(MemoryLeaderboardCacheTestApi.queryAt(1));

      // Assert
      cache.thenTheAppGetsNothing();
      await cache.thenTheAppStillHas(MemoryLeaderboardCacheTestApi.queryAt(0));
    });
  });

  group('D-246', () {
    test('should_give_nothing_when_the_app_forgot_its_pages', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi()
          .givenTheAppKept(LeaderboardMother.page(me: LeaderboardMother.ana))
          .givenTheAppForgot();

      // Act
      await cache.whenTheAppReads();

      // Assert
      cache.thenTheAppGetsNothing();
    });

    test('should_not_keep_a_page_asked_for_before_the_app_forgot', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi()
          .givenAPageAskedForBeforeTheAppForgotCame(
            LeaderboardMother.page(me: LeaderboardMother.ana),
          );

      // Act
      await cache.whenTheAppReads();

      // Assert
      cache.thenTheAppGetsNothing();
    });

    test('should_keep_a_page_asked_for_after_the_app_forgot', () async {
      // Arrange
      final cache = MemoryLeaderboardCacheTestApi()
          .givenTheAppForgot()
          .givenTheAppKept(LeaderboardMother.page());

      // Act
      await cache.whenTheAppReads();

      // Assert
      cache.thenTheAppGets(LeaderboardMother.page());
    });
  });
}

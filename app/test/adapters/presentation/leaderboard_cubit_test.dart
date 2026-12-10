import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/leaderboard_cubit_test_api.dart';

void main() {
  const endless = LeaderboardCubitTestApi.endlessGame;
  const byLevels = LeaderboardCubitTestApi.levelGame;
  final two = [
    LevelMother.level(id: 'lvl-001', order: 1),
    LevelMother.level(id: 'lvl-002', order: 2),
  ];

  group('RN-COM-100', () {
    test(
      'should_show_the_ranking_of_the_first_game_when_the_screen_opens',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi();

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen
          ..thenTheScreenShowsTheRankingOf(endless)
          ..thenTheSelectorOffersTheLevels([])
          ..thenTheRankingIsFresh();
      },
    );

    test(
      'should_show_all_levels_first_when_the_game_is_played_by_levels',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi().givenTheLevels(two);

        // Act
        await screen.whenThePlayerChoosesTheGame(byLevels);

        // Assert
        screen
          ..thenTheScreenShowsTheRankingOf(byLevels)
          ..thenTheSelectorOffersTheLevels(['lvl-001', 'lvl-002']);
      },
    );

    test(
      'should_show_the_ranking_of_a_level_when_the_player_chooses_it',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi().givenTheLevels(two);

        // Act
        await screen.whenThePlayerChoosesTheLevel('lvl-002');

        // Assert
        screen.thenTheScreenShowsTheRankingOf(byLevels, levelId: 'lvl-002');
      },
    );

    test(
      'should_show_the_ranking_of_the_variant_when_all_levels_is_chosen',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi().givenTheLevels(two);

        // Act
        await screen.whenThePlayerGoesBackToAllLevelsFrom('lvl-002');

        // Assert
        screen.thenTheScreenShowsTheRankingOf(byLevels);
      },
    );

    test(
      'should_still_show_the_global_ranking_when_the_levels_cannot_be_read',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi().givenTheLevelsCannotBeRead();

        // Act
        await screen.whenThePlayerChoosesTheGame(byLevels);

        // Assert
        screen
          ..thenTheScreenShowsTheRankingOf(byLevels)
          ..thenTheSelectorOffersTheLevels([]);
      },
    );
  });

  group('RF-74', () {
    test(
      'should_show_the_last_ranking_downloaded_when_there_is_no_connection',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi()
            .givenTheRankingWasDownloadedBefore()
            .givenThereIsNoConnection();

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen
          ..thenTheScreenShowsTheRankingOf(endless)
          ..thenTheRankingIsTheSavedOne();
      },
    );

    test(
      'should_say_there_is_no_connection_when_nothing_was_downloaded',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi().givenThereIsNoConnection();

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen.thenThereIsNoRankingBecauseThereIsNoConnection();
      },
    );

    test('should_show_the_ranking_when_the_player_retries_online', () async {
      // Arrange
      final screen = LeaderboardCubitTestApi();

      // Act
      await screen.whenThePlayerRetriesOnceTheConnectionIsBack();

      // Assert
      screen
        ..thenTheScreenShowsTheRankingOf(endless)
        ..thenTheRankingIsFresh();
    });

    test(
      'should_keep_the_chosen_ranking_when_an_older_one_arrives_last',
      () async {
        // Arrange
        final screen = LeaderboardCubitTestApi();

        // Act
        await screen.whenAnOlderRankingArrivesLast();

        // Assert
        screen.thenTheScreenShowsTheRankingOf(byLevels);
      },
    );

    test('should_keep_the_chosen_game_when_older_levels_arrive_last', () async {
      // Arrange
      final screen = LeaderboardCubitTestApi().givenTheLevels(two);

      // Act
      await screen.whenThePlayerChangesGameWhileTheLevelsLoad();

      // Assert
      screen
        ..thenTheScreenShowsTheRankingOf(endless)
        ..thenTheSelectorOffersTheLevels([]);
    });

    test('should_show_nothing_more_when_the_player_leaves', () async {
      // Arrange
      final screen = LeaderboardCubitTestApi();

      // Act
      await screen.whenThePlayerLeavesWhileItLoads();

      // Assert
      screen.thenNothingFailed();
    });
  });
}

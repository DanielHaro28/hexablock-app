import 'package:flutter_test/flutter_test.dart';

import '../../../support/leaderboard_screen_driver.dart';

void main() {
  const offline =
      'No pudimos cargar la clasificación. Tus puntajes siguen guardados aquí.';
  const saved = 'Sin conexión. Esta es la última clasificación descargada.';
  const join = 'Crea una cuenta para aparecer en la clasificación';

  group('RN-COM-100', () {
    testWidgets('should_name_the_cell_shape_in_the_title_when_it_opens', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenTheTitleIs('Clasificación · Hexágonos')
        ..thenThereIsNoLevelSelector();
    });

    testWidgets('should_speak_english_when_the_device_is_in_english', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en');

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenTheTitleIs('Leaderboard · Hexagons')
        ..thenTheOwnRowShows('You', 128, '850');
    });

    for (final gameId in ['hexa-fit', 'hexa-sort']) {
      testWidgets('should_offer_all_levels_first_when_the_game_is_$gameId', (
        tester,
      ) async {
        // Arrange
        final screen = LeaderboardScreenDriver(tester);

        // Act
        await screen.whenThePlayerChoosesTheGame(gameId);

        // Assert
        screen.thenTheLevelSelectorOffers([
          'Todos los niveles',
          'Nivel 1',
          'Nivel 2',
        ]);
      });
    }
  });

  group('RN-COM-101', () {
    testWidgets('should_show_the_score_when_the_game_has_no_levels', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenTheScreenOpens();

      // Assert: the podium and a row of the list.
      screen
        ..thenThePositionShows(1, 'luna_v', '49\u00a0000')
        ..thenThePositionShows(4, 'ana.r', '46\u00a0000');
    });
  });

  group('RN-COM-102', () {
    testWidgets('should_show_stars_time_and_moves_when_a_fit_level_is_chosen', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenThePlayerChoosesTheLevel('hexa-fit', 2);

      // Assert
      screen
        ..thenThePositionShows(1, 'luna_v', '3★ · 0:51 · 9 mov.')
        ..thenThePositionShows(4, 'ana.r', '3★ · 0:54 · 9 mov.')
        ..thenTheOwnRowShows('Tú', 128, '3★ · 2:58 · 9 mov.');
    });
  });

  group('RN-COM-103', () {
    testWidgets('should_show_moves_and_score_when_a_sort_level_is_chosen', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenThePlayerChoosesTheLevel('hexa-sort', 1);

      // Assert
      screen.thenThePositionShows(4, 'ana.r', '14 mov. · 2\u00a0448');
    });
  });

  group('RN-COM-104', () {
    testWidgets('should_show_levels_and_stars_when_all_fit_levels_are_shown', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenThePlayerChoosesTheGame('hexa-fit');

      // Assert
      screen
        ..thenThePositionShows(4, 'ana.r', '16 niveles · 31★')
        ..thenTheOwnRowShows('Tú', 128, '1 nivel · 31★');
    });

    testWidgets('should_show_only_levels_when_all_sort_levels_are_shown', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenThePlayerChoosesTheGame('hexa-sort');

      // Assert
      screen.thenThePositionShows(4, 'ana.r', '16 niveles');
    });
  });

  group('RN-COM-106', () {
    testWidgets('should_show_the_own_position_when_it_is_outside_the_list', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenTheOwnRowShows('Tú', 128, '850')
        ..thenItDoesNotInviteToSignIn()
        ..thenThereIsNoWarning();
    });

    testWidgets('should_show_no_own_row_when_the_player_has_no_result', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)
        ..givenThePlayerHasNoResult();

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenThereIsNoOwnRow();
    });
  });

  group('RN-COM-107', () {
    testWidgets('should_invite_to_sign_in_when_the_player_is_a_guest', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)..givenAGuest();

      // Act
      await screen.whenTheScreenOpens();

      // Assert: the ranking is still there, without a position of theirs.
      screen
        ..thenItInvitesToSignIn(join)
        ..thenThePositionShows(1, 'luna_v', '49\u00a0000')
        ..thenThereIsNoOwnRow();
    });

    testWidgets('should_open_the_account_screen_when_the_guest_taps_sign_in', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)..givenAGuest();

      // Act
      await screen.whenThePlayerSignsIn();

      // Assert
      screen.thenTheAccountScreenWasOpened();
    });
  });

  group('RF-74', () {
    testWidgets('should_ask_to_wait_when_the_api_has_too_many_requests', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)
        ..givenTheApiHasTooManyRequests();

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenItSaysItCouldNotLoad(
        'Demasiados intentos. Espera un momento y prueba de nuevo.',
      );
    });

    testWidgets('should_read_the_ranking_again_when_back_from_signing_in', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)
        ..givenAGuest()
        ..givenTheRankingChangesWhileTheySignIn();

      // Act
      await screen.whenThePlayerSignsIn();

      // Assert
      screen.thenItSays('Todavía no hay nadie en esta clasificación.');
    });

    testWidgets(
      'should_show_that_it_is_loading_when_the_api_has_not_answered',
      (tester) async {
        // Arrange
        final screen = LeaderboardScreenDriver(tester)
          ..givenTheRankingNeverArrives();

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen.thenItIsLoading();
      },
    );

    testWidgets('should_show_the_saved_ranking_with_a_warning_when_offline', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)
        ..givenTheRankingWasDownloadedBefore()
        ..givenThereIsNoConnection();

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenItWarnsThereIsNoConnection(saved)
        ..thenThePositionShows(1, 'luna_v', '49\u00a0000');
    });

    testWidgets('should_offer_to_retry_when_offline_with_nothing_saved', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)
        ..givenThereIsNoConnection();

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenItSaysItCouldNotLoad(offline);
    });

    testWidgets('should_show_the_ranking_when_the_player_retries_online', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenThePlayerRetriesOnceTheConnectionIsBack();

      // Assert
      screen.thenThePositionShows(1, 'luna_v', '49\u00a0000');
    });

    testWidgets('should_say_that_nobody_is_there_when_the_ranking_is_empty', (
      tester,
    ) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester)..givenTheRankingIsEmpty();

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenItSays('Todavía no hay nadie en esta clasificación.');
    });

    testWidgets('should_go_back_when_the_player_taps_back', (tester) async {
      // Arrange
      final screen = LeaderboardScreenDriver(tester);

      // Act
      await screen.whenThePlayerGoesBack();

      // Assert
      screen.thenItWentBack();
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/home/home_state.dart';

import '../../support/home_cubit_test_api.dart';

void main() {
  group('NAV-01', () {
    test('should_start_loading_when_created', () async {
      // Arrange
      final home = HomeCubitTestApi();

      // Act
      await home.whenTheHomeIsCreated();

      // Assert
      home.thenTheHomeIsLoading();
    });

    test('should_say_new_for_every_game_when_nothing_was_played', () async {
      // Arrange
      final home = HomeCubitTestApi();

      // Act
      await home.whenTheHomeLoads();

      // Assert
      home.thenTheCardsShow(const HomeNewGame(), const HomeNewGame());
    });

    test('should_show_the_record_when_a_game_keeps_one', () async {
      // Arrange
      final home = HomeCubitTestApi()..givenARecordOf(12850);

      // Act
      await home.whenTheHomeLoads();

      // Assert
      home.thenTheCardsShow(const HomeRecord(12850), const HomeNewGame());
    });

    test(
      'should_ignore_the_record_of_another_cell_shape_when_reading',
      () async {
        // Arrange
        final home = HomeCubitTestApi()..givenARecordOnAnotherShape(500);

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(const HomeNewGame(), const HomeNewGame());
      },
    );

    test(
      'should_leave_a_level_game_empty_when_it_has_completed_levels',
      () async {
        // Arrange
        final home = HomeCubitTestApi()
          ..givenCompletedLevelsIn(HomeCubitTestApi.byLevels);

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(const HomeNewGame(), const HomeUnknownStatus());
      },
    );
  });

  group('RNF-35', () {
    test(
      'should_leave_the_footer_empty_when_the_progress_cannot_be_read',
      () async {
        // Arrange
        final home = HomeCubitTestApi()..givenTheProgressCannotBeRead();

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(
          const HomeUnknownStatus(),
          const HomeUnknownStatus(),
        );
      },
    );
  });

  group('D-155', () {
    test('should_show_the_new_record_when_loaded_again_after_a_game', () async {
      // Arrange
      final home = HomeCubitTestApi()
        ..givenTheHomeWasLoaded()
        ..givenARecordWasSavedMeanwhile(320);

      // Act
      await home.whenTheHomeLoads();

      // Assert
      home.thenTheCardsShow(const HomeRecord(320), const HomeNewGame());
    });
  });

  group('DIS-11', () {
    test('should_offer_to_continue_when_a_game_is_saved', () async {
      // Arrange
      final home = HomeCubitTestApi()
          .givenARecordOf(100)
          .givenASavedGameOf(HomeCubitTestApi.endless);

      // Act
      await home.whenTheHomeLoads();

      // Assert
      home.thenTheCardsShow(const HomeSavedGame(), const HomeNewGame());
    });

    test('should_offer_to_continue_a_level_when_it_is_saved', () async {
      // Arrange
      final home = HomeCubitTestApi().givenASavedGameOf(
        HomeCubitTestApi.byLevels,
      );

      // Act
      await home.whenTheHomeLoads();

      // Assert
      home.thenTheCardsShow(const HomeNewGame(), const HomeSavedGame());
    });

    test('should_show_the_progress_when_saved_games_cannot_be_read', () async {
      // Arrange
      final home = HomeCubitTestApi()
          .givenARecordOf(100)
          .givenTheSavedGamesCannotBeRead();

      // Act
      await home.whenTheHomeLoads();

      // Assert
      home.thenTheCardsShow(const HomeRecord(100), const HomeNewGame());
    });
  });

  group('D-243', () {
    test(
      'should_not_offer_the_game_of_the_guest_when_an_account_signed_in',
      () async {
        // Arrange
        final home = HomeCubitTestApi()
            .givenASavedGameOf(HomeCubitTestApi.endless)
            .givenAnAccountSignedIn();

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(const HomeNewGame(), const HomeNewGame());
      },
    );
  });

  group('RN-TOP-34', () {
    test(
      'should_say_unavailable_when_a_game_has_no_level_for_the_shape',
      () async {
        // Arrange
        final home = HomeCubitTestApi()..givenNoLevelsForTheShape();

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(
          const HomeNewGame(),
          const HomeUnavailableShape(),
        );
      },
    );

    test(
      'should_still_offer_the_game_when_its_levels_cannot_be_read',
      () async {
        // Arrange
        final home = HomeCubitTestApi()..givenTheLevelsCannotBeRead();

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(const HomeNewGame(), const HomeNewGame());
      },
    );

    test(
      'should_offer_to_continue_when_a_game_without_levels_was_saved',
      () async {
        // Arrange
        final home = HomeCubitTestApi()
          ..givenNoLevelsForTheShape()
          ..givenASavedGameOf(HomeCubitTestApi.byLevels);

        // Act
        await home.whenTheHomeLoads();

        // Assert
        home.thenTheCardsShow(const HomeNewGame(), const HomeSavedGame());
      },
    );
  });
}

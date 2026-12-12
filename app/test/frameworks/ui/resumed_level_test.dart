import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';

import '../../support/hexa_fit_screen_driver.dart';
import '../../support/hexa_sort_screen_driver.dart';
import '../../support/level_json_mother.dart';

void main() {
  group('RN-COM-34 · PRG-01', () {
    testWidgets('should_offer_next_when_fit_is_continued_from_home', (
      tester,
    ) async {
      // Arrange
      final fit = await HexaFitScreenDriver(tester)
          .givenTheOfferedLevelWasContinued();

      // Act
      await fit.whenThePlayerSolvesTheFirstLevel(taking: Duration.zero);

      // Assert
      fit.thenTheNextLevelIsOffered();
    });

    testWidgets('should_replay_the_same_level_when_repeating_continued_fit', (
      tester,
    ) async {
      // Arrange
      final fit = await HexaFitScreenDriver(tester)
          .givenTheOfferedLevelWasContinued();
      await fit.givenTheFirstLevelWasCleared();

      // Act
      await fit.whenThePlayerRepeatsTheLevel();

      // Assert
      fit
        ..thenTheTitleIs('Hexa Fit · Nivel 1')
        ..thenTheFigureIsEmptyWith(6);
    });

    testWidgets('should_show_updated_levels_when_continued_fit_ends', (
      tester,
    ) async {
      // Arrange
      final fit = await HexaFitScreenDriver(tester)
          .givenTheFirstLevelsWereWonWith(List.filled(17, 3))
          .givenTheOfferedLevelWasContinued();
      await fit.givenTheLastLevelWasCleared();

      // Act
      await fit.whenThePlayerTapsAllTheLevels();

      // Assert
      fit.thenTheSelectionChipsSay(['¡Todo completado!', 'Estrellas 54/54']);
    });

    testWidgets('should_replay_the_saved_level_when_repeating_continued_sort', (
      tester,
    ) async {
      // Arrange
      final app = await HexaSortScreenDriver(tester)
          .givenTheLanguage('es')
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex902OneGoal(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection(
            'sort-hex-902',
            continueFromHome: true,
          );
      await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

      // Act
      await app.whenThePlayerRepeatsTheLevel();

      // Assert
      app
        ..thenTheGoalsRead('Metas 0/1')
        ..thenTheMovesRead(0);
    });

    testWidgets(
      'should_show_completed_level_when_last_sort_level_was_continued',
      (tester) async {
        // Arrange
        final app = await HexaSortScreenDriver(tester)
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortHex904LastOneGoal(),
            )
            .givenTheLevelIsOpenFromTheLevelSelection(
              'sort-hex-904',
              continueFromHome: true,
            );
        await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

        // Act
        await app.whenThePlayerTapsAllTheLevels();

        // Assert
        app.thenTheLevelIsListedAsCompleted('sort-hex-904');
      },
    );

    Future<HexaSortScreenDriver> givenThePlayerAdvancedAndWon(
      WidgetTester tester,
    ) async {
      final app = await HexaSortScreenDriver(tester)
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex905BeforeTheLastOneGoal(),
          )
          .givenALevelDownloadedAfterTheAppStarted(
            LevelJsonMother.sortHex904LastOneGoal(),
          )
          .givenTheLevelIsOpenFromTheLevelSelection(
            'sort-hex-905',
            continueFromHome: true,
          );
      await app.givenThePlayerPlacedOn(const HexCoord(1, -1));
      await app.givenThePlayerTappedNextLevel();
      await app.givenThePlayerPlacedOn(const HexCoord(1, -1));

      return app;
    }

    testWidgets('should_return_home_when_leaving_levels_after_continue', (
      tester,
    ) async {
      // Arrange
      final app = await givenThePlayerAdvancedAndWon(tester);
      await app.givenThePlayerOpenedAllLevels();

      // Act
      await app.whenThePlayerGoesBackFromSelection();

      // Assert
      app.thenTheHomeIsShown();
    });

    testWidgets('should_show_updated_levels_when_advancing_after_continue', (
      tester,
    ) async {
      // Arrange
      final app = await givenThePlayerAdvancedAndWon(tester);

      // Act
      await app.whenThePlayerTapsAllTheLevels();

      // Assert
      app
        ..thenTheLevelIsListedAsCompleted('sort-hex-905')
        ..thenTheLevelIsListedAsCompleted('sort-hex-904');
    });
  });
}

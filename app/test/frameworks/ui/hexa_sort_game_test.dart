import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../support/hexa_sort_screen_driver.dart';
import '../../support/level_json_mother.dart';

/// A Hexa Sort level opened the way the app opens it, with the app's own
/// dependencies and the levels it ships (HS-01).
void main() {
  group('HS-01', () {
    testWidgets('should_show_the_goals_of_the_level_when_it_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester).givenTheLanguage('es');

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app.thenTheGoalsRead('Metas 0/8');
    });

    testWidgets('should_show_the_initial_stacks_when_the_level_has_them', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester);

      // Act
      await app.whenThePlayerOpensTheLevel('sort-hex-007');

      // Assert
      app
        ..thenTheCellHolds(const HexCoord(2, -2), ColorStackMother.of('GGYY'))
        ..thenTheCellHolds(const HexCoord(-1, -1), ColorStackMother.of('BBB'))
        ..thenTheNumberOfEmptyCellsIs(17);
    });

    testWidgets('should_offer_a_stack_of_the_palette_when_the_level_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaSortScreenDriver(tester);

      // Act
      await app.whenThePlayerOpensTheLevel('sort-any-001');

      // Assert
      app.thenTheTrayOffersAStackOf([
        ColorStackMother.red,
        ColorStackMother.green,
        ColorStackMother.blue,
      ]);
    });

    testWidgets(
      'should_show_the_texts_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final app = HexaSortScreenDriver(tester).givenTheLanguage('en');

        // Act
        await app.whenThePlayerOpensTheLevel('sort-any-001');

        // Assert
        app
          ..thenItShows('Hexa Sort')
          ..thenItShows('SCORE')
          ..thenTheGoalsRead('Goals 0/1');
      },
    );
  });

  group('RN-HS-10', () {
    testWidgets(
      'should_show_an_empty_board_of_19_cells_when_the_level_has_no_board',
      (tester) async {
        // Arrange
        final app = HexaSortScreenDriver(tester);

        // Act
        await app.whenThePlayerOpensTheLevel('sort-any-001');

        // Assert
        app
          ..thenTheBoardHasCells(19)
          ..thenTheNumberOfEmptyCellsIs(19);
      },
    );
  });

  group('D-167', () {
    testWidgets(
      'should_say_the_level_is_no_longer_available_when_it_is_not_there',
      (tester) async {
        // Arrange: the app's Sort module checks the level in its repository
        // before the factory sees it.
        final app = HexaSortScreenDriver(tester).givenTheLanguage('es');

        // Act
        await app.whenThePlayerOpensTheLevel('sort-hex-999');

        // Assert
        app
          ..thenTheGameDidNotStart()
          ..thenItShows('Este nivel ya no está disponible.');
      },
    );
  });

  group('D-188', () {
    testWidgets(
      'should_play_a_level_downloaded_after_the_app_started_when_it_opens',
      (tester) async {
        // Arrange
        final app = HexaSortScreenDriver(tester)
            .givenTheLanguage('es')
            .givenALevelDownloadedAfterTheAppStarted(
              LevelJsonMother.sortAny001With('id', 'sort-any-901'),
            );

        // Act
        await app.whenThePlayerOpensTheLevel('sort-any-901');

        // Assert
        app
          ..thenTheBoardHasCells(19)
          ..thenTheGoalsRead('Metas 0/1');
      },
    );
  });
}

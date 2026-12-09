import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/hexa_fit_screen_driver.dart';

/// Choosing a level of Hexa Fit and seeing it before playing (HF-01).
void main() {
  group('RN-HF-72', () {
    testWidgets('should_show_the_stars_won_out_of_all_when_levels_are_won', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenTheFirstLevelsWereWonWith([3, 2]);

      // Act
      await fit.whenThePlayerOpensHexaFit();

      // Assert
      fit.thenTheSelectionChipsSay(['Nivel 2 de 15', 'Estrellas 5/45']);
    });
  });

  group('RN-HF-20', () {
    testWidgets(
      'should_show_the_empty_figure_and_every_piece_when_a_level_starts',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester);

        // Act
        await fit.whenThePlayerPlaysTheLevelOffered();

        // Assert
        fit
          ..thenTheTitleIs('Hexa Fit · Nivel 1')
          ..thenTheFiguresSay(['0:00', '0 mov.', '≤ 3 mov.', '≤ 0:40'])
          ..thenTheFigureIsEmptyWith(6)
          ..thenTheTrayShows(2)
          ..thenThereIsNoScoreNorUndo();
      },
    );

    testWidgets(
      'should_show_the_figures_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final fit = HexaFitScreenDriver(tester)..givenTheDeviceLanguageIs('en');

        // Act
        await fit.whenThePlayerPlaysTheLevelOffered();

        // Assert
        fit
          ..thenTheTitleIs('Hexa Fit · Level 1')
          ..thenTheFiguresSay(['0:00', '0 moves', '≤ 3 moves', '≤ 0:40']);
      },
    );
  });

  group('DIS-14', () {
    testWidgets('should_keep_all_seven_pieces_when_the_screen_is_small', (
      tester,
    ) async {
      // Arrange
      final fit = HexaFitScreenDriver(tester)
        ..givenAScreenOf(const Size(360, 640))
        ..givenTheFirstLevelsWereWonWith([for (var i = 0; i < 13; i++) 3]);

      // Act
      await fit.whenThePlayerPlaysTheLevelOffered();

      // Assert
      fit
        ..thenTheTrayShows(7)
        ..thenNothingOverflows();
    });
  });
}

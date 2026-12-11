import 'package:flutter_test/flutter_test.dart';

import '../../support/hexa_lines_screen_driver.dart';

/// Hexa Lines opened the way `main` opens it, with the app's own
/// dependencies (TEC-11).
void main() {
  group('TEC-11', () {
    testWidgets('should_show_an_empty_board_of_61_cells_when_lines_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaLinesScreenDriver(tester);

      // Act
      await app.whenTheAppOpensHexaLines();

      // Assert
      app
        ..thenTheBoardHasCells(61)
        ..thenTheNumberOfEmptyCellsIs(61);
    });

    testWidgets('should_show_a_tray_of_3_pieces_when_lines_opens', (
      tester,
    ) async {
      // Arrange
      final app = HexaLinesScreenDriver(tester);

      // Act
      await app.whenTheAppOpensHexaLines();

      // Assert
      app.thenTheTrayHasPieces(3);
    });

    testWidgets(
      'should_show_the_texts_in_spanish_when_the_device_is_in_spanish',
      (tester) async {
        // Arrange
        final app = HexaLinesScreenDriver(tester).givenTheLanguage('es');

        // Act
        await app.whenTheAppOpensHexaLines();

        // Assert
        app
          ..thenItShows('Hexa Lines')
          ..thenItShows('PUNTAJE')
          ..thenItShows('RÉCORD');
      },
    );

    testWidgets(
      'should_show_the_texts_in_english_when_the_device_is_in_english',
      (tester) async {
        // Arrange
        final app = HexaLinesScreenDriver(tester).givenTheLanguage('en');

        // Act
        await app.whenTheAppOpensHexaLines();

        // Assert
        app
          ..thenItShows('SCORE')
          ..thenItShows('BEST');
      },
    );
  });

  group('D-142', () {
    testWidgets(
      'should_show_the_record_of_the_app_repository_when_lines_opens',
      (tester) async {
        // Arrange: one repository for the whole app, so a record saved by
        // an earlier game is the one the next game shows.
        final app = HexaLinesScreenDriver(tester).givenTheAppHasTheRecord(1240);

        // Act
        await app.whenTheAppOpensHexaLines();

        // Assert
        app.thenTheRecordReads('1,240');
      },
    );
  });

  group('PRG-03', () {
    testWidgets('should_keep_saved_record_when_app_reopens_offline', (
      tester,
    ) async {
      // Arrange: the record is saved on the device's file, and the app is
      // closed completely before it opens again.
      final app = HexaLinesScreenDriver(tester)
          .givenTheAppWasClosedWithTheRecord(1880);

      // Act
      await app.whenTheAppOpensHexaLines();

      // Assert
      app.thenTheRecordReads('1,880');
    });
  });
}

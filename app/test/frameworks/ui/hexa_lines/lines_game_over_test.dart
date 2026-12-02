import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_lines_screen_driver.dart';

/// The end of a Hexa Lines game on screen (HL-05, D-141): a notice in place
/// of the tray, until PRG-02 brings the defeat screen.
void main() {
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final line3 = LinesPieceMother.lineOf3();

  /// The tray of the last turn: the mono fills the board of E-HL-4, and
  /// neither the domino nor the line of 3 left fits then.
  final tray = [mono, domino, line3];

  /// Where the mono goes to leave the board of E-HL-4.
  const lastCell = LinesStateMother.exampleHl4LastCell;

  group('HL-05', () {
    testWidgets(
      'should_show_the_game_over_notice_in_spanish_when_no_piece_fits',
      (tester) async {
        // Arrange
        final screen = HexaLinesScreenDriver(tester)
            .givenTheGame(LinesStateMother.beforeExampleHl4(tray: tray))
            .givenTheLanguage('es');

        // Act
        await screen.whenThePlayerPlaces(0, at: lastCell);

        // Assert
        screen
          ..thenTheGameIsOver()
          ..thenItShows('Sin movimientos');
      },
    );

    testWidgets(
      'should_show_the_game_over_notice_in_english_when_no_piece_fits',
      (tester) async {
        // Arrange
        final screen = HexaLinesScreenDriver(tester)
            .givenTheGame(LinesStateMother.beforeExampleHl4(tray: tray))
            .givenTheLanguage('en');

        // Act
        await screen.whenThePlayerPlaces(0, at: lastCell);

        // Assert
        screen
          ..thenTheGameIsOver()
          ..thenItShows('No moves left');
      },
    );

    testWidgets('should_leave_no_piece_to_drag_when_the_game_is_over', (
      tester,
    ) async {
      // Arrange
      final screen = HexaLinesScreenDriver(tester)
          .givenTheGame(LinesStateMother.beforeExampleHl4(tray: tray));

      // Act
      await screen.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      screen.thenTheTrayHasPieces(0);
    });

    testWidgets('should_keep_the_tray_when_a_piece_left_still_fits', (
      tester,
    ) async {
      // Arrange: after the first mono, the domino does not fit but the
      // other mono does.
      final screen = HexaLinesScreenDriver(tester)
          .givenTheGame(
            LinesStateMother.beforeExampleHl4(tray: [mono, domino, mono]),
          )
          .givenTheLanguage('en');

      // Act
      await screen.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      screen
        ..thenTheTrayHasPieces(2)
        ..thenItDoesNotShow('No moves left');
    });
  });
}

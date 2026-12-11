import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_lines_screen_driver.dart';

/// The end of a Hexa Lines game on screen: the defeat sheet over it (HL-05,
/// PRG-02).
void main() {
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final line3 = LinesPieceMother.lineOf3();

  /// The tray of the last turn: the mono fills the board of E-HL-4, and
  /// neither the domino nor the line of 3 left fits then.
  final tray = [mono, domino, line3];

  /// Where the mono goes to leave the board of E-HL-4.
  const lastCell = LinesStateMother.exampleHl4LastCell;

  /// A game about to end, in [language], with a saved record of [record].
  HexaLinesScreenDriver aboutToEnd(
    WidgetTester tester, {
    required String language,
    int record = 99999,
  }) =>
      HexaLinesScreenDriver(tester)
          .givenTheGame(LinesStateMother.beforeExampleHl4(tray: tray))
          .givenTheRecord(record)
          .givenTheLanguage(language);

  group('PRG-02', () {
    testWidgets('should_show_the_defeat_in_spanish_when_no_piece_fits', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToEnd(tester, language: 'es');

      // Act
      await screen.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      screen
        ..thenTheGameIsOver()
        ..thenAbiHoldsACup()
        ..thenTheDefeatSays('Sin movimientos')
        ..thenTheDefeatSays(
          'Ninguna pieza cabe ya. Tómate un respiro y vuelve a intentarlo. '
          'Tu récord sigue en 99\u00A0999.',
        )
        ..thenTheDefeatCardsRead(score: '1', record: '99\u00A0999')
        ..thenTheDefeatHasNoNewRecordChip()
        ..thenTheDefeatSays('Nueva partida');
    });

    testWidgets('should_show_the_defeat_in_english_when_no_piece_fits', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToEnd(tester, language: 'en');

      // Act
      await screen.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      screen
        ..thenTheDefeatSays('No moves left')
        ..thenTheDefeatSays(
          'No piece fits any more. Take a breather and try again. '
          'Your best is still 99,999.',
        )
        ..thenTheDefeatSays('New game');
    });

    testWidgets('should_celebrate_the_record_when_the_game_ends_above_it', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToEnd(tester, language: 'es', record: 0);

      // Act
      await screen.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      screen
        ..thenTheDefeatSays('¡Nuevo récord!')
        ..thenTheDefeatSays('Ninguna pieza cabe ya. Tu nuevo récord es 1.')
        ..thenTheDefeatCardsRead(score: '1', record: '1')
        ..thenTheDefeatHasTheNewRecordChip();
    });

    testWidgets('should_start_a_new_game_when_the_player_asks_for_it', (
      tester,
    ) async {
      // Arrange
      final screen = await aboutToEnd(
        tester,
        language: 'es',
      ).givenThePlayerPlaced(0, at: lastCell);

      // Act
      await screen.whenThePlayerRetries();

      // Assert
      screen
        ..thenNoDefeatIsShown()
        ..thenTheScoreReads('0')
        ..thenTheTrayHasPieces(3);
    });
  });

  group('HL-05', () {
    testWidgets('should_leave_no_piece_to_drag_when_the_game_is_over', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToEnd(tester, language: 'en');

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
        ..thenNoDefeatIsShown();
    });
  });
}

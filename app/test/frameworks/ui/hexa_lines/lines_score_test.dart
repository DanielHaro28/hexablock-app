import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_lines_screen_driver.dart';

/// The score and the record of a Hexa Lines game on screen (HL-06).
void main() {
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final line3 = LinesPieceMother.lineOf3();
  final tray = [mono, domino, line3];

  /// An empty board with a mono, a domino and a line of 3 in the tray.
  HexaLinesScreenDriver firstTurn(WidgetTester tester) =>
      HexaLinesScreenDriver(tester)
          .givenTheGame(LinesStateMother.state(tray: tray))
          .givenTheLanguage('en');

  group('RN-HL-70', () {
    testWidgets(
      'should_show_the_score_and_the_record_in_spanish_when_playing',
      (tester) async {
        // Arrange
        final screen = HexaLinesScreenDriver(tester)
            .givenTheGame(LinesStateMother.state(tray: tray))
            .givenTheRecord(1240)
            .givenTheLanguage('es');

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen
          ..thenItShows('PUNTAJE')
          ..thenTheScoreReads('0')
          ..thenItShows('RÉCORD')
          ..thenTheRecordReads('1\u00A0240');
      },
    );

    testWidgets(
      'should_show_the_score_and_the_record_in_english_when_playing',
      (tester) async {
        // Arrange
        final screen = firstTurn(tester).givenTheRecord(1240);

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen
          ..thenItShows('SCORE')
          ..thenTheScoreReads('0')
          ..thenItShows('BEST')
          ..thenTheRecordReads('1,240');
      },
    );

    testWidgets('should_show_a_record_of_0_when_no_game_was_finished', (
      tester,
    ) async {
      // Arrange
      final screen = firstTurn(tester);

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen.thenTheRecordReads('0');
    });
  });

  group('RN-HL-60', () {
    testWidgets('should_add_the_placed_cells_to_the_score_when_a_piece_fits', (
      tester,
    ) async {
      // Arrange
      final screen = firstTurn(tester).givenTheRecord(1240);

      // Act: the domino clears no line, so it scores its 2 cells
      await screen.whenThePlayerPlaces(1, at: const HexCoord(0, 0));

      // Assert
      screen
        ..thenTheScoreReads('2')
        ..thenTheRecordReads('1,240');
    });
  });

  group('RN-HL-71', () {
    testWidgets('should_show_the_new_record_when_the_game_ends_above_it', (
      tester,
    ) async {
      // Arrange
      final screen = HexaLinesScreenDriver(tester)
          .givenTheGame(LinesStateMother.beforeExampleHl4(tray: tray))
          .givenTheLanguage('en')
          .givenTheRecord(0);

      // Act
      await screen.whenThePlayerPlaces(
        0,
        at: LinesStateMother.exampleHl4LastCell,
      );

      // Assert
      screen
        ..thenTheScoreIsNotZero()
        ..thenTheRecordReadsTheScore()
        ..thenTheSavedRecordIsTheScore();
    });

    testWidgets('should_keep_the_record_when_the_game_ends_below_it', (
      tester,
    ) async {
      // Arrange
      final screen = HexaLinesScreenDriver(tester)
          .givenTheGame(LinesStateMother.beforeExampleHl4(tray: tray))
          .givenTheLanguage('en')
          .givenTheRecord(99999);

      // Act
      await screen.whenThePlayerPlaces(
        0,
        at: LinesStateMother.exampleHl4LastCell,
      );

      // Assert
      screen.thenTheRecordReads('99,999');
    });
  });

  group('RN-COM-117', () {
    testWidgets('should_draw_no_symbol_when_the_player_hid_them', (
      tester,
    ) async {
      // Arrange
      final game = HexaLinesScreenDriver(tester)..givenTheSymbolsAreHidden();

      // Act
      await game.whenTheScreenOpens();

      // Assert
      game.thenNoTileShowsASymbol();
    });
  });
}

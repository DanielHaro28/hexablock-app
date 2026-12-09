import 'package:flutter_test/flutter_test.dart';

import '../../../support/sheet_dialog_driver.dart';

/// The sheet of the victory (PRG-01, SheetDialog of the design system): its
/// body is the list of sections a game gives, so a game that needs a
/// section of its own adds it without changing the sheet (D-227).
void main() {
  group('RN-HF-64', () {
    testWidgets('should_mark_the_earned_and_the_missed_stars_when_shown', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester)
        ..givenTheStars(
          earned: [true, true, false],
          labels: ['Completar', '≤ 8 mov.', '≤ 2:20'],
          spoken: '2 de 3 estrellas; te faltó la de tiempo',
        );

      // Act
      await sheet.whenItIsShown();

      // Assert
      sheet
        ..thenTheStarsAre([true, true, false])
        ..thenItShows('≤ 2:20');
    });

    testWidgets('should_read_the_stars_in_one_sentence_when_a_reader_is_on', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester)
        ..givenTheStars(
          earned: [true, true, false],
          labels: ['Completar', '≤ 8 mov.', '≤ 2:20'],
          spoken: '2 de 3 estrellas; te faltó la de tiempo',
        );

      // Act
      await sheet.whenItIsShown();

      // Assert
      await sheet.thenAScreenReaderReads(
        '2 de 3 estrellas; te faltó la de tiempo',
      );
    });
  });

  group('PRG-01', () {
    testWidgets('should_show_the_sections_in_the_order_given_when_shown', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester)
        ..givenTheChip('Metas 5/5')
        ..givenTheStats({'MOVIMIENTOS': '9', 'PUNTAJE': '1120'})
        ..givenTheNote('Récord del nivel: 8 mov.');

      // Act
      await sheet.whenItIsShown();

      // Assert: the cards of the stats side by side
      sheet.thenTheTextsReadInOrder([
        '¡Nivel superado!',
        'Metas 5/5',
        'MOVIMIENTOS',
        'PUNTAJE',
        'Récord del nivel: 8 mov.',
      ]);
    });

    testWidgets('should_show_a_section_of_a_game_when_it_brings_its_own', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester)
        ..givenASectionOfItsOwn('Ficha máxima 2048');

      // Act
      await sheet.whenItIsShown();

      // Assert
      sheet.thenItShows('Ficha máxima 2048');
    });

    testWidgets('should_run_the_action_when_the_player_taps_it', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester);

      // Act
      await sheet.whenThePlayerTapsTheAction();

      // Assert
      sheet.thenTheActionRan(1);
    });
  });

  group('D-229', () {
    testWidgets('should_keep_taps_off_the_game_when_it_does_not_close', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester);

      // Act
      await sheet.whenThePlayerTapsTheDimmedScreen();

      // Assert: as the victory, which waits for an action
      sheet
        ..thenNothingBehindWasTapped()
        ..thenItWasClosed(0);
    });

    testWidgets('should_close_when_the_dimmed_screen_is_tapped', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester).givenItClosesFromOutside();

      // Act
      await sheet.whenThePlayerTapsTheDimmedScreen();

      // Assert: as the pause (D-217)
      sheet
        ..thenItWasClosed(1)
        ..thenNothingBehindWasTapped();
    });
  });

  group('D-235', () {
    testWidgets('should_show_the_chip_under_the_stats_when_they_bring_one', (
      tester,
    ) async {
      // Arrange
      final sheet = SheetDialogDriver(tester)
        ..givenTheStats({
          'PUNTAJE': '2500',
          'RÉCORD': '1000',
        }, chip: '¡Nuevo récord!');

      // Act
      await sheet.whenItIsShown();

      // Assert
      sheet.thenTheTextsReadInOrder([
        'PUNTAJE',
        'RÉCORD',
        '1000',
        '¡Nuevo récord!',
      ]);
    });
  });

  group('RNF-51', () {
    testWidgets('should_fit_the_stats_and_their_chip_when_the_text_is_large', (
      tester,
    ) async {
      // Arrange: the largest text a phone offers, on the widest figures
      final sheet = SheetDialogDriver(tester)
        ..givenANarrowPhone()
        ..givenATextScaleOf(2)
        ..givenTheStats({
          'MOVIMIENTOS': '1234',
          'PUNTAJE': '9999999',
        }, chip: '¡Nuevo récord!');

      // Act
      await sheet.whenItIsShown();

      // Assert
      sheet
        ..thenEverythingFits()
        ..thenItShows('9999999')
        ..thenItShows('¡Nuevo récord!');
    });
  });
}

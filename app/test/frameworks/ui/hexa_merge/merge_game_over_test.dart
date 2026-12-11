import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_merge_screen_driver.dart';

/// The defeat of a Hexa Merge game on screen (PRG-02, RN-HM-52).
void main() {
  /// A game that the slide east loses, in [language], with a saved record
  /// of [record].
  HexaMergeScreenDriver aboutToLose(
    WidgetTester tester, {
    required String language,
    int record = 4096,
  }) =>
      HexaMergeScreenDriver(tester)
          .givenTheGame(MergeStateMother.oneSlideFromDefeatOnHexagons())
          .givenTheRecord(record)
          .givenTheLanguage(language);

  group('PRG-02', () {
    testWidgets('should_say_the_highest_tile_when_no_slide_is_left', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToLose(tester, language: 'es');

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert
      screen
        ..thenAbiHoldsACup()
        ..thenTheDefeatSays('Sin movimientos')
        ..thenTheDefeatSays(
          'Llegaste hasta la ficha 1024. Tu récord sigue en 4\u00A0096.',
        )
        ..thenTheDefeatCardsRead(score: '1\u00A0024', record: '4\u00A0096')
        ..thenTheDefeatHasNoNewRecordChip()
        ..thenThereIsNoUndoButton();
    });

    testWidgets('should_celebrate_the_record_when_the_game_ends_above_it', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToLose(tester, language: 'en', record: 100);

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert
      screen
        ..thenTheDefeatSays('New best!')
        ..thenTheDefeatSays('You got to the 1024 tile. Your new best is 1,024.')
        ..thenTheDefeatCardsRead(score: '1,024', record: '1,024')
        ..thenTheDefeatHasTheNewRecordChip();
    });

    testWidgets(
      'should_not_name_the_record_when_it_can_be_neither_read_nor_saved',
      (tester) async {
        // Arrange (D-258)
        final screen = aboutToLose(
          tester,
          language: 'es',
          record: 100,
        ).givenTheRecordCannotBeRead().givenTheRecordCannotBeSaved();

        // Act
        await screen.whenThePlayerSwipes(degrees: 0);

        // Assert
        screen
          ..thenTheDefeatSays('Llegaste hasta la ficha 1024.')
          ..thenTheDefeatHasNoNewRecordChip();
      },
    );

    testWidgets('should_say_so_when_the_new_record_cannot_be_saved', (
      tester,
    ) async {
      // Arrange
      final screen = aboutToLose(
        tester,
        language: 'es',
        record: 100,
      ).givenTheRecordCannotBeSaved();

      // Act
      await screen.whenThePlayerSwipes(degrees: 0);

      // Assert
      screen
        ..thenTheDefeatSays('Sin movimientos')
        ..thenTheDefeatSays(
          'No pudimos guardar en tu dispositivo. Prueba de nuevo.',
        )
        ..thenTheDefeatCardsRead(score: '1\u00A0024', record: '100')
        ..thenTheDefeatHasNoNewRecordChip();
    });

    testWidgets('should_start_a_new_game_when_the_player_asks_for_it', (
      tester,
    ) async {
      // Arrange
      final screen = await aboutToLose(
        tester,
        language: 'es',
      ).givenThePlayerSwiped(degrees: 0);

      // Act
      await screen.whenThePlayerRetries();

      // Assert
      screen
        ..thenNoDefeatIsShown()
        ..thenTheScoreReads('0');
    });
  });
}

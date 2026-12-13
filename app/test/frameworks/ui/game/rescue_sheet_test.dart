import 'package:flutter_test/flutter_test.dart';

import '../../../support/rescue_sheet_driver.dart';

/// The dialog of the rescue and the notice of the ranking (POD-03).
void main() {
  group('RN-POD-20', () {
    testWidgets('should_offer_the_rescue_powers_and_the_end_when_shown', (
      tester,
    ) async {
      // Arrange
      final sheet = RescueSheetDriver(tester)..givenTheRescuePower('a');

      // Act
      await sheet.whenItIsShown();

      // Assert
      sheet
        ..thenItShows('¡Todavía puedes salvarte!')
        ..thenItShows('Bomba')
        ..thenItShows('Terminar');
    });

    testWidgets('should_ask_for_the_power_when_it_is_tapped', (tester) async {
      // Arrange
      final sheet = RescueSheetDriver(tester)..givenTheRescuePower('a');

      // Act
      await sheet.whenThePlayerTaps('a');

      // Assert
      sheet.thenThePowersAskedAre(['a']);
    });
  });

  group('RN-POD-22', () {
    testWidgets('should_end_the_game_when_the_player_finishes', (tester) async {
      // Arrange
      final sheet = RescueSheetDriver(tester)..givenTheRescuePower('a');

      // Act
      await sheet.whenThePlayerEndsTheGame();

      // Assert
      sheet.thenTheGameWasEnded(1);
    });
  });

  group('RN-POD-31', () {
    testWidgets('should_say_the_game_does_not_count_for_the_ranking', (
      tester,
    ) async {
      // Arrange
      final sheet = RescueSheetDriver(tester)..givenTheGameUsedPowers();

      // Act
      await sheet.whenItIsShown();

      // Assert
      sheet.thenItShows(
        'Usaste poderes: esta partida no cuenta para el ranking',
      );
    });
  });
}

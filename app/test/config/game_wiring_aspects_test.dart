import 'package:flutter_test/flutter_test.dart';

import '../support/game_wiring_test_api.dart';

void main() {
  group('D-40', () {
    testWidgets('should_go_once_through_the_aspects_when_the_player_plays', (
      tester,
    ) async {
      // Arrange
      final game = await tester.runAsync(
        () => GameWiringTestApi().givenTheGameIsOpen(),
      );

      // Act
      await tester.runAsync(game!.whenThePlayerPlays);

      // Assert: logged and measured once, not once per decorator (#374)
      game
        ..thenTheLogSaysItFinished('ApplyMove', times: 1)
        ..thenItWasMeasured('ApplyMove', times: 1);
    });
  });

  group('D-138', () {
    testWidgets('should_measure_without_logging_when_the_player_previews', (
      tester,
    ) async {
      // Arrange
      final game = await tester.runAsync(
        () => GameWiringTestApi().givenTheGameIsOpen(),
      );

      // Act
      await tester.runAsync(game!.whenThePlayerPreviews);

      // Assert: a drag checks a move on every step and would fill the log
      game
        ..thenNothingIsLoggedAbout('CheckMove')
        ..thenItWasMeasured('CheckMove', times: 1);
    });
  });
}

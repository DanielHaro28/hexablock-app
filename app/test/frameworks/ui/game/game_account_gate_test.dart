import 'package:flutter_test/flutter_test.dart';

import '../../../support/game_account_gate_driver.dart';

void main() {
  group('RN-COM-87 (D-243)', () {
    testWidgets('should_restore_game_when_account_check_allows_return', (
      tester,
    ) async {
      // Arrange
      final game = await GameAccountGateDriver(tester).givenTheGameIsOpen();
      // Act
      await game.whenTheAccountCheckFinishes(true);
      // Assert
      game.thenTheGameReturns();
    });

    testWidgets(
      'should_go_home_without_showing_game_when_account_check_refuses_return',
      (tester) async {
        // Arrange
        final game = await GameAccountGateDriver(tester).givenTheGameIsOpen();
        // Act
        await game.whenTheAccountCheckFinishes(false);
        // Assert
        game.thenTheGameStaysHiddenAndGoesHome();
      },
    );
  });
}

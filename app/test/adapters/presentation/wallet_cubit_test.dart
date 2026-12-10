import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/wallet_cubit_test_api.dart';

/// The jar counter shows the balance of the active profile (RN-ECO-40, 41).
void main() {
  group('RN-ECO-40', () {
    test('should_show_the_balance_when_the_counter_is_loaded', () async {
      // Arrange: 50 jars of the starting gift, less 35.
      final counter = WalletCubitTestApi().givenTheGuestSpent([
        SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35),
      ]);

      // Act
      await counter.whenTheCounterIsLoaded();

      // Assert
      counter.thenTheCounterShows(15);
    });

    test(
      'should_show_the_new_balance_when_the_counter_is_loaded_again',
      () async {
        // Arrange
        final counter = WalletCubitTestApi()
            .givenTheGuestSpentAfterTheCounterWasLoaded([
              SpendEntryMother.purchase(ShopMother.avatar, jars: 40),
            ]);

        // Act
        await counter.whenTheCounterIsLoaded();

        // Assert
        counter.thenTheCounterShows(10);
      },
    );
  });

  group('RN-ECO-41', () {
    test(
      'should_say_honey_cannot_be_spent_when_the_balance_is_negative',
      () async {
        // Arrange: 50 jars less 120, as after two phones spent offline.
        final counter = WalletCubitTestApi().givenTheGuestSpent([
          SpendEntryMother.purchase(ShopMother.theme, jars: 120),
        ]);

        // Act
        await counter.whenTheCounterIsLoaded();

        // Assert
        counter
          ..thenTheCounterShows(-70)
          ..thenTheCounterSaysHoneyCannotBeSpent();
      },
    );
  });

  group('RNF-35', () {
    test('should_show_nothing_when_the_wallet_cannot_be_read', () async {
      // Arrange
      final counter = WalletCubitTestApi().givenTheHistoryCannotBeRead();

      // Act
      await counter.whenTheCounterIsLoaded();

      // Assert
      counter.thenTheCounterShowsNothing();
    });
  });
}

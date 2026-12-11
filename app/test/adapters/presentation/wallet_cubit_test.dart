import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/wallet_cubit_test_api.dart';

/// The jar counter shows the balance of the active profile (RN-ECO-40, 41),
/// and reads it again when a sign-in, a sign-out or a sync ends
/// (RN-ECO-34, 36, `ReloadWalletAfterChange`).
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

  group('RN-ECO-34', () {
    test('should_show_the_balance_of_the_account_when_it_signs_in', () async {
      // Arrange: the guest has 50 - 35, the account 50 - 20.
      final counter = WalletCubitTestApi()
          .givenTheGuestSpent([
            SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35),
          ])
          .givenTheAccountSpent([
            SpendEntryMother.purchase(ShopMother.avatar, jars: 20),
          ]);

      // Act
      await counter.whenTheAccountSignsIn();

      // Assert
      counter.thenTheCounterShows(30);
    });

    test('should_show_the_balance_of_the_account_when_the_sign_in_failed_after_activating_it', () async {
      // Arrange
      final counter = WalletCubitTestApi()
          .givenTheAccountSpent([
            SpendEntryMother.purchase(ShopMother.avatar, jars: 20),
          ])
          .givenTheChangeFailsAfterwards(const PersistenceFailure());

      // Act
      await counter.whenTheAccountSignsIn();

      // Assert
      counter.thenTheCounterShows(30);
    });
  });

  group('RN-ECO-36', () {
    test(
      'should_show_the_balance_of_the_guest_when_the_account_signs_out',
      () async {
        // Arrange
        final counter = WalletCubitTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheAccountSpent([
              SpendEntryMother.purchase(ShopMother.avatar, jars: 20),
            ])
            .givenTheGuestSpent([
              SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35),
            ]);

        // Act
        await counter.whenTheAccountSignsOut();

        // Assert
        counter.thenTheCounterShows(15);
      },
    );

    test('should_keep_the_balance_of_the_guest_when_a_read_of_the_account_ends_after_the_sign_out', () async {
      // Arrange
      final counter = WalletCubitTestApi()
          .givenTheAccountIsSignedIn()
          .givenTheAccountSpent([
            SpendEntryMother.purchase(ShopMother.avatar, jars: 20),
          ])
          .givenTheGuestSpent([
            SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35),
          ]);

      // Act
      await counter.whenTheAccountSignsOutWhileTheCounterReads();

      // Assert
      counter.thenTheCounterShows(15);
    });
  });

  group('RN-ECO-40 · sync', () {
    test(
      'should_show_the_balance_the_server_corrected_when_a_sync_ends',
      () async {
        // Arrange: the server earned 134 with the progress of another phone.
        final counter = WalletCubitTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheAccountSpent([
              SpendEntryMother.purchase(ShopMother.avatar, jars: 20),
            ]);

        // Act
        await counter.whenASyncKeepsTheWalletOfTheServer(earned: 134);

        // Assert
        counter.thenTheCounterShows(114);
      },
    );

    test(
      'should_show_the_new_balance_when_the_sync_failed_after_keeping_a_wallet',
      () async {
        // Arrange
        final counter = WalletCubitTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheChangeFailsAfterwards(const NetworkFailure());

        // Act
        await counter.whenASyncKeepsTheWalletOfTheServer(earned: 134);

        // Assert
        counter.thenTheCounterShows(134);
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

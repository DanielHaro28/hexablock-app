import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  final goals = EconomyMother.game(EconomyMother.goalsGame);
  final record = EconomyMother.game(EconomyMother.recordGame);
  final bomb = SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35);

  group('RN-ECO-40', () {
    test(
      'should_show_the_starting_gift_when_a_profile_has_not_played',
      () async {
        // Arrange
        final wallet = WalletTestApi();

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet.thenTheBalanceIs(50);
      },
    );
  });

  group('RN-ECO-21', () {
    test(
      'should_subtract_the_spends_when_the_profile_played_and_spent',
      () async {
        // Arrange: 50 + 10 + 2 goals, less 35.
        final wallet = WalletTestApi()
            .givenTheBundledLevels([EconomyMother.goalsLevel('g1', goals: 2)])
            .givenTheProgress(
              goals,
              ProgressMother.levels({'g1': ProgressMother.attempt()}),
            )
            .givenTheSpends([bomb]);

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet
          ..thenTheEarnedHoneyIs(62)
          ..thenTheSpentHoneyIs(35)
          ..thenTheBalanceIs(27);
      },
    );

    test('should_add_a_pack_to_the_inventory_when_it_was_bought', () async {
      // Arrange
      final wallet = WalletTestApi().givenTheSpends([
        SpendEntryMother.purchase(ShopMother.hammerPack, jars: 75, units: 3),
      ]);

      // Act
      await wallet.whenTheWalletIsRead();

      // Assert
      wallet.thenTheUnitsOf(ShopMother.hammer, 3);
    });
  });

  group('RN-COM-72', () {
    test('should_pay_a_downloaded_level_when_it_is_completed', () async {
      // Arrange: 50 + 10 + 3 goals.
      final wallet = WalletTestApi()
          .givenTheDownloadedLevels([EconomyMother.goalsLevel('g9', goals: 3)])
          .givenTheProgress(
            goals,
            ProgressMother.levels({'g9': ProgressMother.attempt()}),
          );

      // Act
      await wallet.whenTheWalletIsRead();

      // Assert
      wallet.thenTheEarnedHoneyIs(63);
    });
  });

  group('RN-ECO-14', () {
    test(
      'should_give_the_power_of_an_achievement_when_it_was_reached',
      () async {
        // Arrange
        final wallet = WalletTestApi().givenTheProgress(
          record,
          ProgressMother.record(score: 5000),
        );

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet.thenTheUnitsOf(EconomyMother.bomb, 1);
      },
    );
  });

  group('RN-ECO-02', () {
    test(
      'should_not_count_the_spends_of_another_profile_when_reading',
      () async {
        // Arrange
        final wallet = WalletTestApi().givenAnotherProfileSpent([bomb]);

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet.thenTheBalanceIs(50);
      },
    );
  });

  group('RN-ECO-31', () {
    test(
      'should_use_the_server_honey_when_it_earned_more_than_the_device',
      () async {
        // Arrange
        final wallet = WalletTestApi()
            .givenTheAccountIsActive()
            .givenTheServerSentTheWallet(
              EconomyMother.serverWallet(earned: 200),
            )
            .givenTheSpends([bomb]);

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet
          ..thenTheEarnedHoneyIs(200)
          ..thenTheBalanceIs(165);
      },
    );

    test(
      'should_keep_the_device_honey_when_the_server_wallet_is_older',
      () async {
        // Arrange: the record gives 50 + 5; the server saw only 40.
        final wallet = WalletTestApi()
            .givenTheAccountIsActive()
            .givenTheServerSentTheWallet(EconomyMother.serverWallet(earned: 40))
            .givenTheProgress(record, ProgressMother.record(score: 5000));

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet.thenTheEarnedHoneyIs(55);
      },
    );

    test(
      'should_count_the_spends_of_the_history_when_the_server_sent_its_total',
      () async {
        // Arrange: the history of the account joins the one of the server
        // by id at sign-in (RN-ECO-34), so its total adds nothing.
        final wallet = WalletTestApi()
            .givenTheAccountIsActive()
            .givenTheServerSentTheWallet(
              EconomyMother.serverWallet(earned: 200, spent: 100),
            )
            .givenTheSpends([bomb]);

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet.thenTheSpentHoneyIs(35);
      },
    );
  });

  group('D-39', () {
    test(
      'should_fail_with_a_persistence_exception_when_the_device_fails',
      () async {
        // Arrange
        final wallet = WalletTestApi().givenTheDeviceFails();

        // Act
        await wallet.whenTheWalletIsRead();

        // Assert
        wallet.thenItFailsWithAPersistenceException();
      },
    );
  });
}

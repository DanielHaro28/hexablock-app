import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// Syncing the honey of an account (ECO-02, RF-96): the spend entries that
/// `SyncProgressUseCase` sends after the progress, the wallet that
/// `PullProgressUseCase` downloads at sign-in and the guest's balance after
/// signing out (RN-ECO-30 to 36, ARQ-04 §4).
void main() {
  // The ids of E-ECO-3 and E-TND-3, as UUIDs (RN-ECO-20).
  const a1 = '7c9e6679-7425-40de-944b-e07fc1f90aa1';
  const b1 = '7c9e6679-7425-40de-944b-e07fc1f90ab1';
  const pack = '7c9e6679-7425-40de-944b-e07fc1f90a01';
  const avatar = '7c9e6679-7425-40de-944b-e07fc1f90a02';

  group('E-ECO-3', () {
    // Phone A buys an avatar of 40 (a1); phone B used a Bomb paying 35
    // (b1). The account's balance was 60.
    final boughtOnA = SpendEntryMother.purchase(
      ShopMother.avatar,
      jars: 40,
      id: a1,
    );
    final usedOnB = SpendEntryMother.powerPaid(
      ShopMother.bomb,
      jars: 35,
      id: b1,
    );

    test('should_join_both_histories_by_id_when_the_two_phones_sync', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(60)
          .givenTheServerKeeps([usedOnB])
          .givenThisPhoneSpent([boughtOnA]);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenTheHistoryIs([boughtOnA, usedOnB]);
      await api.thenTheBalanceIs(-15);
    });

    test(
      'should_not_let_honey_be_spent_when_the_balance_is_negative',
      () async {
        // Arrange
        final api = WalletSyncTestApi()
            .givenTheServerComputes(60)
            .givenTheServerKeeps([usedOnB])
            .givenThisPhoneSpent([boughtOnA]);

        // Act
        await api.whenTheWalletIsSynced();

        // Assert
        await api.thenNoHoneyCanBeSpent();
      },
    );

    test('should_keep_the_avatar_when_the_balance_is_negative', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(60)
          .givenTheServerKeeps([usedOnB])
          .givenThisPhoneSpent([boughtOnA]);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenTheUnitsOf(ShopMother.avatar, 1);
    });

    test(
      'should_leave_the_balance_as_it_was_when_phone_a_sends_a1_again',
      () async {
        // Arrange: the server kept a1 but its answer never reached phone A.
        final api = WalletSyncTestApi()
            .givenTheServerComputes(60)
            .givenTheServerKeeps([usedOnB, boughtOnA])
            .givenThisPhoneSpent([boughtOnA]);

        // Act
        await api.whenTheWalletIsSynced();

        // Assert
        api.thenTheServerKeeps([usedOnB, boughtOnA]);
        await api.thenTheBalanceIs(-15);
      },
    );
  });

  group('E-TND-3', () {
    // The pack of 3 hammers paid with 60 instead of 75, and an avatar of 40.
    final packAt60 = SpendEntryMother.purchase(
      ShopMother.hammerPack,
      jars: 60,
      units: 3,
      id: pack,
    );
    final boughtAvatar = SpendEntryMother.purchase(
      ShopMother.avatar,
      jars: 40,
      id: avatar,
    );

    test('should_take_the_rejected_purchase_out_and_keep_the_rest_when_the'
        '_price_does_not_match', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenThisPhoneSpent([packAt60, boughtAvatar])
          .givenTheServerRejects(pack, 'price-mismatch');

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenTheHistoryIs([boughtAvatar]);
      await api.thenStillPending([]);
    });

    test('should_give_the_jars_back_when_the_purchase_is_rejected', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenThisPhoneSpent([packAt60, boughtAvatar])
          .givenTheServerRejects(pack, 'price-mismatch');

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenTheBalanceIs(94);
      await api.thenTheUnitsOf(EconomyMother.hammer, 0);
    });
  });

  group('D-277', () {
    test('should_undo_the_purchase_when_the_server_says_the_item_is'
        '_retired', () async {
      // Arrange
      final retired = SpendEntryMother.purchase(
        ShopMother.retiredTheme,
        jars: 100,
        id: pack,
      );
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenThisPhoneSpent([retired])
          .givenTheServerRejects(pack, 'item-retired');

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenTheHistoryIs([]);
      await api.thenTheBalanceIs(134);
    });
  });

  group('RN-ECO-30', () {
    final bought = SpendEntryMother.purchase(ShopMother.avatar, jars: 40);
    final used = SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35);

    test('should_send_the_pending_entries_and_mark_them_sent_when_it'
        '_syncs', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(100)
          .givenThisPhoneSpent([bought, used]);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      api.thenTheServerReceived([
        [bought, used],
      ]);
      await api.thenStillPending([]);
    });

    test('should_send_nothing_when_no_entry_is_pending', () async {
      // Arrange
      final api = WalletSyncTestApi().givenTheServerComputes(100);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      api.thenNothingReachedTheServer();
    });

    test('should_send_batches_of_at_most_100_when_more_entries_wait', () async {
      // Arrange
      final entries = [
        for (var i = 0; i < 150; i++)
          SpendEntryMother.powerFromInventory(ShopMother.bomb, id: 'used-$i'),
      ];
      final api = WalletSyncTestApi().givenThisPhoneSpent(entries);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      api.thenTheServerReceived([
        entries.sublist(0, 100),
        entries.sublist(100),
      ]);
    });

    test('should_leave_the_queue_as_it_was_when_the_api_fails', () async {
      // Arrange
      const failure = NetworkException();
      final api = WalletSyncTestApi()
          .givenThisPhoneSpent([bought, used])
          .givenTheApiFails(failure);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      api.thenTheFailureComesThrough(failure);
      await api.thenStillPending([bought, used]);
      await api.thenNoAccountWalletIsKept();
    });

    test(
      'should_never_send_the_guest_entries_when_the_account_syncs',
      () async {
        // Arrange
        final api = WalletSyncTestApi()
            .givenTheGuestSpent([bought])
            .givenThisPhoneSpent([used]);

        // Act
        await api.whenTheWalletIsSynced();

        // Assert
        api.thenTheServerReceived([
          [used],
        ]);
      },
    );
  });

  group('RN-ECO-31', () {
    test('should_keep_the_wallet_the_server_answers_when_it_syncs', () async {
      // Arrange
      final used = SpendEntryMother.powerFromInventory(ShopMother.bomb);
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenThisPhoneSpent([used]);

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenTheAccountWalletIs(
        earned: 134,
        spent: 0,
        inventory: {ShopMother.bomb: -1},
      );
    });

    test(
      'should_take_the_earned_honey_of_the_server_when_it_is_higher',
      () async {
        // Arrange: the account has no progress on this phone, so the phone
        // only computes the starting gift of 50.
        final api = WalletSyncTestApi()
            .givenTheServerComputes(134)
            .givenThisPhoneSpent([
              SpendEntryMother.purchase(ShopMother.avatar, jars: 40),
            ]);

        // Act
        await api.whenTheWalletIsSynced();

        // Assert
        await api.thenTheBalanceIs(94);
      },
    );
  });

  group('RN-ECO-34', () {
    final bought = SpendEntryMother.purchase(ShopMother.avatar, jars: 40);

    test('should_download_the_history_without_sending_it_again_when_the'
        '_account_signs_in', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenTheServerKeeps([bought]);

      // Act
      await api.whenTheAccountSignsIn();

      // Assert
      await api.thenTheHistoryIs([bought]);
      await api.thenStillPending([]);
    });

    test('should_keep_the_wallet_of_the_server_when_the_account_signs'
        '_in', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenTheServerKeeps([bought]);

      // Act
      await api.whenTheAccountSignsIn();

      // Assert
      await api.thenTheAccountWalletIs(
        earned: 134,
        spent: 40,
        inventory: {ShopMother.avatar: 1},
      );
      await api.thenTheBalanceIs(94);
    });

    test('should_keep_nothing_when_the_download_fails', () async {
      // Arrange
      const failure = NetworkException();
      final api = WalletSyncTestApi()
          .givenTheServerKeeps([bought])
          .givenTheApiFails(failure);

      // Act
      await api.whenTheAccountSignsIn();

      // Assert
      api.thenTheFailureComesThrough(failure);
      await api.thenTheHistoryIs([]);
      await api.thenNoAccountWalletIsKept();
    });
  });

  group('RN-ECO-32', () {
    test('should_keep_pending_what_only_this_phone_has_when_the_account'
        '_signs_in', () async {
      // Arrange
      final onThisPhone = SpendEntryMother.purchase(
        ShopMother.avatar,
        jars: 40,
        id: a1,
      );
      final onTheServer = SpendEntryMother.powerPaid(
        ShopMother.bomb,
        jars: 35,
        id: b1,
      );
      final api = WalletSyncTestApi()
          .givenTheServerComputes(60)
          .givenTheServerKeeps([onTheServer])
          .givenThisPhoneSpent([onThisPhone]);

      // Act
      await api.whenTheAccountSignsIn();

      // Assert
      await api.thenTheHistoryIs([onThisPhone, onTheServer]);
      await api.thenStillPending([onThisPhone]);
      await api.thenTheBalanceIs(-15);
    });
  });

  group('RN-ECO-36', () {
    test('should_show_the_guest_balance_again_when_the_account_signs'
        '_out', () async {
      // Arrange: the guest spent 30 of its gift of 50; the account spent
      // 40 of the 134 the server computed.
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenTheGuestSpent([
            SpendEntryMother.powerPaid(ShopMother.hammer, jars: 30),
          ])
          .givenThisPhoneSpent([
            SpendEntryMother.purchase(ShopMother.avatar, jars: 40),
          ]);

      // Act
      await api.whenTheAccountSignsOut();

      // Assert
      await api.thenTheBalanceIs(20);
    });

    test('should_keep_the_account_history_on_the_device_when_it_signs'
        '_out', () async {
      // Arrange
      final bought = SpendEntryMother.purchase(ShopMother.avatar, jars: 40);
      final api = WalletSyncTestApi().givenThisPhoneSpent([bought]);

      // Act
      await api.whenTheAccountSignsOut();

      // Assert
      await api.thenStillPending([bought]);
    });
  });

  group('D-237', () {
    test('should_leave_the_entries_pending_when_another_account_signs_in'
        '_while_they_are_sent', () async {
      // Arrange
      final bought = SpendEntryMother.purchase(ShopMother.avatar, jars: 40);
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenThisPhoneSpent([bought])
          .givenAnotherAccountSignsInWhileItIsSent();

      // Act
      await api.whenTheWalletIsSynced();

      // Assert
      await api.thenStillPending([bought]);
      await api.thenNoAccountWalletIsKept();
    });

    test('should_keep_nothing_when_another_account_signs_in_while_the'
        '_wallet_is_downloaded', () async {
      // Arrange
      final api = WalletSyncTestApi()
          .givenTheServerComputes(134)
          .givenTheServerKeeps([
            SpendEntryMother.purchase(ShopMother.avatar, jars: 40),
          ])
          .givenAnotherAccountSignsInWhileItIsDownloaded();

      // Act
      await api.whenTheAccountSignsIn();

      // Assert
      await api.thenTheHistoryIs([]);
      await api.thenNoAccountWalletIsKept();
    });
  });
}

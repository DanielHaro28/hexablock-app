import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/wallet_storage_test_api.dart';

/// `DriftSpendLedgerRepository` and `DriftWalletSnapshotRepository` over
/// the Drift database: the honey the device keeps (ARQ-04 §2 and §4).
void main() {
  final account = WalletStorageTestApi.account;
  const guest = WalletStorageTestApi.guest;
  final pack = SpendEntryMother.purchase('pack', jars: 75, units: 3, id: 'e1');
  final bomb = SpendEntryMother.powerPaid('bomb', jars: 35, id: 'e2');
  final theme = SpendEntryMother.purchase('theme', jars: 120, id: 'e3');

  group('RN-ECO-20', () {
    test(
      'should_keep_the_entries_in_order_when_the_profile_spends_twice',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheProfileSpent(account, [
          pack,
        ]);

        // Act
        await storage.whenTheProfileSpends(account, bomb);

        // Assert
        await storage.thenTheHistoryIs(account, ['e1', 'e2']);
      },
    );

    test(
      'should_read_an_entry_as_it_was_written_when_the_profile_spends',
      () async {
        // Arrange
        final storage = WalletStorageTestApi();

        // Act
        await storage.whenTheProfileSpends(account, pack);

        // Assert
        await storage.thenTheHistoryKeeps(account, pack);
      },
    );
  });

  group('RN-ECO-02', () {
    test('should_not_show_the_guest_entries_when_the_account_spends', () async {
      // Arrange
      final storage = WalletStorageTestApi().givenTheProfileSpent(guest, [
        pack,
      ]);

      // Act
      await storage.whenTheProfileSpends(account, bomb);

      // Assert
      await storage.thenTheHistoryIs(account, ['e2']);
    });
  });

  group('RN-ECO-30', () {
    test(
      'should_leave_pending_only_the_rest_when_the_server_receives_an_entry',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheProfileSpent(account, [
          pack,
          bomb,
        ]);

        // Act
        await storage.whenTheServerReceives({'e1'});

        // Assert
        await storage.thenThePendingEntriesAre(account, ['e2']);
      },
    );
  });

  group('RN-ECO-33', () {
    test('should_take_out_an_entry_when_the_server_rejects_it', () async {
      // Arrange
      final storage = WalletStorageTestApi().givenTheProfileSpent(account, [
        pack,
        theme,
      ]);

      // Act
      await storage.whenTheServerRejects({'e3'});

      // Assert
      await storage.thenTheHistoryIs(account, ['e1']);
    });
  });

  group('RN-ECO-34', () {
    test(
      'should_put_older_entries_first_when_the_server_history_is_joined',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheProfileSpent(account, [
          pack,
        ]);
        final older = SpendEntryMother.purchase(
          'avatar',
          jars: 40,
          id: 'e0',
          at: ProgressMother.earlier,
        );

        // Act
        await storage.whenTheServerHistoryIsJoined([older]);

        // Assert
        await storage.thenTheHistoryIs(account, ['e0', 'e1']);
      },
    );

    test('should_join_by_id_when_the_server_history_is_joined', () async {
      // Arrange
      final storage = WalletStorageTestApi().givenTheProfileSpent(account, [
        pack,
      ]);

      // Act
      await storage.whenTheServerHistoryIsJoined([pack, bomb]);

      // Assert
      await storage.thenTheHistoryIs(account, ['e1', 'e2']);
    });

    test(
      'should_not_send_again_what_came_when_the_server_history_is_joined',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheProfileSpent(account, [
          pack,
        ]);

        // Act
        await storage.whenTheServerHistoryIsJoined([bomb]);

        // Assert
        await storage.thenThePendingEntriesAre(account, ['e1']);
      },
    );
  });

  group('RN-ECO-35', () {
    test(
      'should_send_the_guest_entries_when_the_guest_history_is_imported',
      () async {
        // Arrange
        final storage = WalletStorageTestApi()
            .givenTheProfileSpent(guest, [pack, bomb])
            .givenTheProfileSpent(account, [theme])
            .givenTheServerReceived({'e3'});

        // Act
        await storage.whenTheGuestHistoryIsImported();

        // Assert
        await storage.thenThePendingEntriesAre(account, ['e1', 'e2']);
      },
    );

    test(
      'should_leave_the_guest_without_history_when_it_is_imported',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheProfileSpent(guest, [
          pack,
        ]);

        // Act
        await storage.whenTheGuestHistoryIsImported();

        // Assert
        await storage.thenTheHistoryIs(guest, []);
      },
    );
  });

  group('RN-ECO-31', () {
    final first = WalletSnapshot(
      earned: 134,
      spent: 110,
      inventory: const {'hammer': 3},
      updatedAt: ProgressMother.earlier,
    );
    final later = WalletSnapshot(
      earned: 139,
      spent: 110,
      inventory: const {'hammer': 2, 'theme': 1},
      updatedAt: ProgressMother.now,
    );

    test('should_keep_the_wallet_when_the_server_sends_it', () async {
      // Arrange
      final storage = WalletStorageTestApi();

      // Act
      await storage.whenTheServerSendsTheWallet(first);

      // Assert
      await storage.thenTheWalletIs(account, first);
    });

    test(
      'should_keep_only_the_last_wallet_when_the_server_sends_another',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheServerSentTheWallet(
          first,
        );

        // Act
        await storage.whenTheServerSendsTheWallet(later);

        // Assert
        await storage.thenTheWalletIs(account, later);
      },
    );

    test(
      'should_have_no_wallet_for_the_guest_when_the_account_gets_one',
      () async {
        // Arrange
        final storage = WalletStorageTestApi();

        // Act
        await storage.whenTheServerSendsTheWallet(first);

        // Assert
        await storage.thenTheWalletIs(guest, null);
      },
    );
  });

  group('D-39', () {
    test(
      'should_fail_with_a_persistence_exception_when_an_entry_is_corrupt',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenACorruptEntry('gift');

        // Act
        await storage.whenTheHistoryIsRead(account);

        // Assert
        storage.thenItFailsWithAPersistenceException();
      },
    );

    test(
      'should_fail_with_a_persistence_exception_when_the_wallet_cannot_be_read',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheDatabaseIsBroken();

        // Act
        await storage.whenTheWalletIsRead(account);

        // Assert
        storage.thenItFailsWithAPersistenceException();
      },
    );

    test(
      'should_fail_with_a_persistence_exception_when_the_device_breaks',
      () async {
        // Arrange
        final storage = WalletStorageTestApi().givenTheDatabaseIsBroken();

        // Act
        await storage.whenTheProfileSpends(account, pack);

        // Assert
        storage.thenItFailsWithAPersistenceException();
      },
    );
  });
}

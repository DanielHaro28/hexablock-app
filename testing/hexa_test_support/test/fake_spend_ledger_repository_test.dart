import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The spend history in memory keeps the promises of its port, as
/// `DriftSpendLedgerRepository` does (D-56, D-177).
void main() {
  const account = ProfileId('account-1');
  const guest = ProfileId.guest;
  final pack = SpendEntryMother.purchase('pack', jars: 75, units: 3, id: 'e1');
  final bomb = SpendEntryMother.powerPaid('bomb', jars: 35, id: 'e2');

  group('RN-ECO-30', () {
    test('should_leave_pending_only_the_rest_when_an_entry_is_sent', () async {
      // Arrange
      final ledger = FakeSpendLedgerRepository({
        account: [pack, bomb],
      });

      // Act
      await ledger.markSent(account, {'e1'});

      // Assert
      expect(await ledger.pending(account), [bomb]);
    });
  });

  group('RN-ECO-34', () {
    test('should_add_only_new_ids_and_not_send_them_when_merged', () async {
      // Arrange
      final ledger = FakeSpendLedgerRepository({
        account: [pack],
      });

      // Act
      await ledger.merge(account, [pack, bomb]);

      // Assert
      expect(await ledger.all(account), [pack, bomb]);
      expect(await ledger.pending(account), [pack]);
    });
  });

  group('RN-ECO-35', () {
    test(
      'should_send_the_guest_entries_when_they_move_to_the_account',
      () async {
        // Arrange
        final ledger = FakeSpendLedgerRepository({
          guest: [pack],
        });

        // Act
        await ledger.moveTo(guest, account);

        // Assert
        expect(await ledger.pending(account), [pack]);
        expect(await ledger.all(guest), isEmpty);
      },
    );
  });

  group('RN-ECO-33', () {
    test('should_take_out_an_entry_when_it_is_removed', () async {
      // Arrange
      final ledger = FakeSpendLedgerRepository({
        account: [pack, bomb],
      });

      // Act
      await ledger.remove(account, {'e2'});

      // Assert
      expect(await ledger.all(account), [pack]);
    });
  });

  group('D-39', () {
    test('should_throw_a_persistence_exception_when_it_fails', () async {
      // Arrange
      final ledger = FakeSpendLedgerRepository()..fails = true;

      // Act
      Future<void> spend() => ledger.append(account, pack);

      // Assert
      await expectLater(spend, throwsA(isA<PersistenceException>()));
    });
  });
}

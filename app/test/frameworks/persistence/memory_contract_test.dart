import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/frameworks/persistence/memory/memory_profile_repository.dart';
import 'package:hexablock_app/frameworks/persistence/memory/memory_spend_ledger_repository.dart';

/// The adapters of «Jugar sin guardar» keep the promises of their ports, as
/// the Drift ones do (RN-COM-114).
void main() {
  group('RN-COM-114', () {
    test('should_keep_the_avatar_when_a_profile_is_activated_again', () async {
      // Arrange
      final profiles = MemoryProfileRepository(FakeClock());
      final guest = await profiles.guest();
      await profiles.chooseAvatar(guest.id, 'bee');

      // Act
      await profiles.activate(guest);

      // Assert
      expect((await profiles.active()).avatarId, 'bee');
    });

    test('should_keep_the_entry_it_has_when_a_merged_one_has_its_id', () async {
      // Arrange
      final ledger = MemorySpendLedgerRepository();
      final own = SpendEntryMother.purchase('bee', jars: 5, id: 'a');
      await ledger.append(ProfileId.guest, own);

      // Act
      await ledger.merge(ProfileId.guest, [
        SpendEntryMother.purchase('bee', jars: 9, id: 'a'),
      ]);

      // Assert
      expect(await ledger.pending(ProfileId.guest), [own]);
    });

    test('should_leave_entries_pending_when_they_move_to_an_account', () async {
      // Arrange
      final ledger = MemorySpendLedgerRepository();
      final entry = SpendEntryMother.purchase('bee', jars: 5, id: 'a');
      await ledger.append(ProfileId.guest, entry);
      await ledger.markSent(ProfileId.guest, ['a']);
      const account = ProfileId('account');

      // Act
      await ledger.moveTo(ProfileId.guest, account);

      // Assert
      expect(await ledger.pending(account), [entry]);
    });
  });
}

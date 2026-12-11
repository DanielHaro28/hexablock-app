import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The wallet API in memory keeps the promises of its port and of the
/// contract, as the server does (D-56, D-177).
void main() {
  final pack = SpendEntryMother.purchase('pack', jars: 75, units: 3, id: 'e1');
  final bomb = SpendEntryMother.powerPaid('bomb', jars: 35, id: 'e2');

  group('RN-ECO-30', () {
    test('should_keep_an_entry_once_when_it_is_sent_twice', () async {
      // Arrange
      final server = FakeWalletGateway()..earned = 134;
      await server.pushSpends([pack]);

      // Act
      final answer = await server.pushSpends([pack]);

      // Assert
      expect(answer.outcomes, [const SpendOutcome.accepted('e1')]);
      expect(server.kept, [pack]);
      expect(answer.wallet.balance, 59);
    });

    test('should_reject_a_batch_of_more_than_100_entries', () async {
      // Arrange
      final server = FakeWalletGateway();
      final entries = [
        for (var i = 0; i <= SpendsResult.maxEntries; i++)
          SpendEntryMother.powerFromInventory('bomb', id: 'used-$i'),
      ];

      // Act
      final sending = server.pushSpends(entries);

      // Assert
      await expectLater(sending, throwsA(isA<ValidationException>()));
      expect(server.received, isEmpty);
    });
  });

  group('RN-ECO-33', () {
    test('should_answer_the_reason_and_keep_the_rest_when_an_entry_is'
        '_rejected', () async {
      // Arrange
      final server = FakeWalletGateway()..rejects['e1'] = 'price-mismatch';

      // Act
      final answer = await server.pushSpends([pack, bomb]);

      // Assert
      expect(answer.outcomes, [
        const SpendOutcome.rejected('e1', 'price-mismatch'),
        const SpendOutcome.accepted('e2'),
      ]);
      expect(answer.wallet.history, [bomb]);
    });
  });

  group('RN-ECO-34', () {
    test('should_give_the_kept_history_and_inventory_when_fetched', () async {
      // Arrange
      final server = FakeWalletGateway()
        ..earned = 134
        ..keep([pack, bomb]);

      // Act
      final wallet = await server.fetch();

      // Assert
      expect(
        wallet,
        RemoteWallet(
          earned: 134,
          spent: 110,
          inventory: {'pack': 3, 'bomb': 0},
          history: [pack, bomb],
        ),
      );
    });
  });

  group('D-161', () {
    test(
      'should_throw_the_failure_and_receive_nothing_when_it_fails',
      () async {
        // Arrange
        const failure = NetworkException();
        final server = FakeWalletGateway()..failure = failure;

        // Act
        final sending = server.pushSpends([pack]);

        // Assert
        await expectLater(sending, throwsA(same(failure)));
        expect(server.received, isEmpty);
      },
    );
  });
}

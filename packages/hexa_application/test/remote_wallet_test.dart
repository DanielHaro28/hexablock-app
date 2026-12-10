import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// What the API answers about the honey of an account (RN-ECO-30 to 34):
/// value objects, built directly (ESTRATEGIA-PRUEBAS §5.1).
void main() {
  final bought = SpendEntryMother.purchase('avatar', jars: 40, id: 'a1');
  final used = SpendEntryMother.powerPaid('bomb', jars: 35, id: 'b1');

  group('RN-ECO-32', () {
    test('should_have_a_negative_balance_when_more_was_spent_than'
        '_earned', () {
      // Arrange
      final wallet = EconomyMother.remoteWallet(earned: 60, spent: 75);

      // Act
      final balance = wallet.balance;

      // Assert
      expect(balance, -15);
    });
  });

  group('RN-ECO-31', () {
    test('should_keep_the_values_of_the_server_when_it_becomes_a'
        '_snapshot', () {
      // Arrange
      final wallet = EconomyMother.remoteWallet(
        earned: 60,
        spent: 75,
        inventory: {'avatar': 1},
        history: [bought, used],
      );

      // Act
      final snapshot = wallet.snapshotAt(ProgressMother.now);

      // Assert
      expect(
        snapshot,
        WalletSnapshot(
          earned: 60,
          spent: 75,
          inventory: {'avatar': 1},
          updatedAt: ProgressMother.now,
        ),
      );
    });

    test('should_differ_when_the_history_is_in_another_order', () {
      // Arrange
      final wallet = EconomyMother.remoteWallet(history: [bought, used]);

      // Act
      final other = EconomyMother.remoteWallet(history: [used, bought]);

      // Assert
      expect(other, isNot(wallet));
      expect(EconomyMother.remoteWallet(history: [bought, used]), wallet);
      expect(
        EconomyMother.remoteWallet(history: [bought, used]).hashCode,
        wallet.hashCode,
      );
      expect(wallet.toString(), contains('2 entries'));
    });
  });

  group('RN-ECO-33', () {
    test('should_say_why_when_an_entry_is_rejected', () {
      // Arrange
      const outcome = SpendOutcome.rejected('a1', 'price-mismatch');

      // Act
      final accepted = outcome.accepted;

      // Assert
      expect(accepted, isFalse);
      expect(outcome.reason, 'price-mismatch');
      expect(outcome.toString(), contains('price-mismatch'));
      expect(const SpendOutcome.accepted('a1').toString(), contains('a1'));
    });

    test('should_compare_the_outcomes_in_order_when_two_answers_meet', () {
      // Arrange
      final answer = SpendsResult(
        outcomes: [
          const SpendOutcome.accepted('a1'),
          const SpendOutcome.rejected('b1', 'unknown-power'),
        ],
        wallet: EconomyMother.remoteWallet(history: [bought]),
      );

      // Act
      final same = SpendsResult(
        outcomes: [
          const SpendOutcome.accepted('a1'),
          const SpendOutcome.rejected('b1', 'unknown-power'),
        ],
        wallet: EconomyMother.remoteWallet(history: [bought]),
      );

      // Assert
      expect(same, answer);
      expect(same.hashCode, answer.hashCode);
      expect(
        SpendsResult(
          outcomes: answer.outcomes.reversed.toList(),
          wallet: answer.wallet,
        ),
        isNot(answer),
      );
      expect(answer.toString(), contains('unknown-power'));
    });
  });

  group('RN-ECO-30', () {
    test('should_throw_when_an_answer_has_more_than_100_outcomes', () {
      // Arrange
      final outcomes = [
        for (var i = 0; i <= SpendsResult.maxEntries; i++)
          SpendOutcome.accepted('e$i'),
      ];

      // Act
      SpendsResult answer() => SpendsResult(
        outcomes: outcomes,
        wallet: EconomyMother.remoteWallet(history: []),
      );

      // Assert
      expect(answer, throwsArgumentError);
    });
  });
}

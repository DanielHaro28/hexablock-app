import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/problem_json_mother.dart';
import '../../support/wallet_gateway_test_api.dart';
import '../../support/wallet_json_mother.dart';

/// `HttpWalletGateway` against the contract (`openapi.yaml`, `getMyWallet`
/// and `recordSpends`): what it sends, what it reads of the answer, what it
/// refuses and how each error of the API comes out.
void main() {
  final entries = WalletJsonMother.tndThreeEntries();

  group('E-TND-3', () {
    test('should_send_the_entries_as_the_contract_writes_them_when_they_are_pending', () async {
      // Arrange
      final api = WalletGatewayTestApi().givenTheServerAnswers(
        WalletJsonMother.tndThreeResult(),
      );

      // Act
      await api.whenTheSpendsAreSent(entries);

      // Assert
      api.thenThePostWentTo(
        '/v1/me/wallet/spends',
        WalletJsonMother.tndThreeBatch(),
      );
    });

    test(
      'should_read_the_rejected_and_the_accepted_entry_when_the_server_answers',
      () async {
        // Arrange
        final api = WalletGatewayTestApi().givenTheServerAnswers(
          WalletJsonMother.tndThreeResult(),
        );

        // Act
        await api.whenTheSpendsAreSent(entries);

        // Assert
        api.thenTheResultIs(WalletJsonMother.tndThreeAnswer());
      },
    );
  });

  group('E-ECO-2', () {
    test('should_read_the_wallet_when_the_server_answers', () async {
      // Arrange
      final api = WalletGatewayTestApi().givenTheServerAnswers(
        WalletJsonMother.ecoTwo(),
      );

      // Act
      await api.whenTheWalletIsRead();

      // Assert
      api.thenTheWalletIs(WalletJsonMother.ecoTwoWallet());
    });
  });

  group('RN-ECO-32', () {
    test('should_read_a_negative_balance_and_inventory_when_two_phones_spent_offline', () async {
      // Arrange: E-ECO-3, the account at -15 after both phones synced.
      final api = WalletGatewayTestApi().givenTheServerAnswers(
        WalletJsonMother.ecoTwo()
          ..['earned'] = 95
          ..['balance'] = -15
          ..['inventory'] = {'lines-bomb': -1, 'sort-hammer': 3},
      );

      // Act
      await api.whenTheWalletIsRead();

      // Assert
      final wallet = WalletJsonMother.ecoTwoWallet();
      api.thenTheWalletIs(
        EconomyMother.remoteWallet(
          earned: 95,
          spent: 110,
          inventory: const {'lines-bomb': -1, 'sort-hammer': 3},
          history: wallet.history,
        ),
      );
    });
  });

  group('RN-ECO-34', () {
    test('should_ask_for_the_wallet_of_the_account', () async {
      // Arrange
      final api = WalletGatewayTestApi().givenTheServerAnswers(
        WalletJsonMother.ecoTwo(),
      );

      // Act
      await api.whenTheWalletIsRead();

      // Assert
      api.thenTheGetWentTo('/v1/me/wallet');
    });

    test('should_read_an_empty_wallet_when_the_account_never_spent', () async {
      // Arrange
      final api = WalletGatewayTestApi().givenTheServerAnswers({
        'earned': 0,
        'spent': 0,
        'balance': 0,
        'inventory': <String, Object?>{},
        'history': <Object?>[],
      });

      // Act
      await api.whenTheWalletIsRead();

      // Assert
      api.thenTheWalletIs(EconomyMother.remoteWallet());
    });
  });

  group('RN-COM-87', () {
    test('should_send_the_token_when_the_entries_are_sent', () async {
      // Arrange
      final session = SessionMother.of();
      final api = WalletGatewayTestApi()
          .givenTheSession(session)
          .givenTheServerAnswers(WalletJsonMother.tndThreeResult());

      // Act
      await api.whenTheSpendsAreSent(entries);

      // Assert
      api.thenTheRequestCarriedTheTokenOf(session);
    });

    test('should_send_the_token_when_the_wallet_is_read', () async {
      // Arrange
      final session = SessionMother.of();
      final api = WalletGatewayTestApi()
          .givenTheSession(session)
          .givenTheServerAnswers(WalletJsonMother.ecoTwo());

      // Act
      await api.whenTheWalletIsRead();

      // Assert
      api.thenTheRequestCarriedTheTokenOf(session);
    });

    test(
      'should_forget_the_session_when_the_server_rejects_the_entries',
      () async {
        // Arrange
        final api = WalletGatewayTestApi()
            .givenTheSession(SessionMother.of())
            .givenTheServerRejectsTheSession();

        // Act
        await api.whenTheSpendsAreSent(entries);

        // Assert
        api.thenTheSessionExpired();
      },
    );

    test(
      'should_forget_the_session_when_the_server_rejects_the_read',
      () async {
        // Arrange
        final api = WalletGatewayTestApi()
            .givenTheSession(SessionMother.of())
            .givenTheServerRejectsTheSession();

        // Act
        await api.whenTheWalletIsRead();

        // Assert
        api.thenTheSessionExpired();
      },
    );
  });

  group('RN-ECO-30', () {
    test(
      'should_say_which_fields_failed_when_the_server_answers_400',
      () async {
        // Arrange
        final api = WalletGatewayTestApi().givenTheServerRefuses(
          400,
          ProblemJsonMother.invalidField('/entries/0/createdAt'),
        );

        // Act
        await api.whenTheSpendsAreSent(entries);

        // Assert
        api.thenTheFieldsThatFailedAre({
          '/entries/0/createdAt': 'invalid-value',
        });
      },
    );

    test(
      'should_say_it_may_have_arrived_when_the_server_answers_413',
      () async {
        // Arrange
        final api = WalletGatewayTestApi().givenTheServerRefuses(
          413,
          ProblemJsonMother.payloadTooLarge(),
        );

        // Act
        await api.whenTheSpendsAreSent(entries);

        // Assert
        api.thenItMayHaveReachedTheServer();
      },
    );

    test('should_ask_to_wait_when_the_server_answers_429', () async {
      // Arrange
      final api = WalletGatewayTestApi().givenTheServerRefuses(
        429,
        ProblemJsonMother.tooManyRequests(),
        headers: {
          'retry-after': ['30'],
        },
      );

      // Act
      await api.whenTheSpendsAreSent(entries);

      // Assert
      api.thenItAsksToWait(const Duration(seconds: 30));
    });

    test(
      'should_say_it_may_have_arrived_when_the_server_answers_500',
      () async {
        // Arrange
        final api = WalletGatewayTestApi().givenTheServerRefuses(
          500,
          ProblemJsonMother.internalError(),
        );

        // Act
        await api.whenTheWalletIsRead();

        // Assert
        api.thenItMayHaveReachedTheServer();
      },
    );

    test('should_say_it_never_left_when_there_is_no_connection', () async {
      // Arrange
      final api = WalletGatewayTestApi().givenThereIsNoConnection();

      // Act
      await api.whenTheSpendsAreSent(entries);

      // Assert
      api.thenItNeverLeftTheDevice();
    });
  });

  group('SEC-MOB-06', () {
    for (final (name, answer) in [
      (
        'an_entry_that_was_sent_has_no_outcome',
        WalletJsonMother.tndThreeResultWithOutcomes(
          (outcomes) => outcomes.removeLast(),
        ),
      ),
      (
        'it_has_an_outcome_of_an_entry_that_was_not_sent',
        WalletJsonMother.tndThreeResultWithOutcomes(
          (outcomes) => outcomes.add({
            'id': '7c9e6679-7425-40de-944b-e07fc1f90a03',
            'status': 'accepted',
          }),
        ),
      ),
      (
        'the_outcomes_are_not_in_the_order_of_the_batch',
        WalletJsonMother.tndThreeResultWithOutcomes((outcomes) {
          final first = outcomes.removeAt(0);
          outcomes.add(first);
        }),
      ),
      (
        'a_rejection_has_no_reason',
        WalletJsonMother.tndThreeResultWithOutcomes(
          (outcomes) =>
              (outcomes.first! as Map<String, Object?>).remove('reason'),
        ),
      ),
      (
        'a_rejection_has_a_reason_the_contract_does_not_name',
        WalletJsonMother.tndThreeResultWithOutcomes(
          (outcomes) =>
              (outcomes.first! as Map<String, Object?>)['reason'] = 'because',
        ),
      ),
      (
        'an_acceptance_carries_a_reason',
        WalletJsonMother.tndThreeResultWithOutcomes(
          (outcomes) => (outcomes.last! as Map<String, Object?>)['reason'] =
              'item-retired',
        ),
      ),
      (
        'an_outcome_has_an_unknown_status',
        WalletJsonMother.tndThreeResultWithOutcomes(
          (outcomes) =>
              (outcomes.last! as Map<String, Object?>)['status'] = 'pending',
        ),
      ),
      ('it_has_no_wallet', WalletJsonMother.tndThreeResult()..remove('wallet')),
      (
        'its_wallet_does_not_follow_the_contract',
        WalletJsonMother.tndThreeResult()..['wallet'] = <String, Object?>{},
      ),
      (
        'it_has_a_key_the_contract_does_not_name',
        WalletJsonMother.tndThreeResult()..['extra'] = 1,
      ),
      ('it_is_not_an_object', <Object?>[]),
    ]) {
      test('should_not_trust_the_result_when_$name', () async {
        // Arrange
        final api = WalletGatewayTestApi().givenTheServerAnswers(answer);

        // Act
        await api.whenTheSpendsAreSent(entries);

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      });
    }

    for (final (name, answer) in [
      (
        'the_balance_is_not_earned_less_spent',
        WalletJsonMother.ecoTwo()..['balance'] = 999,
      ),
      (
        'the_earned_honey_is_negative',
        WalletJsonMother.ecoTwo()..['earned'] = -1,
      ),
      (
        'the_spent_honey_is_missing',
        WalletJsonMother.ecoTwo()..remove('spent'),
      ),
      (
        'it_has_a_key_the_contract_does_not_name',
        WalletJsonMother.ecoTwo()..['email'] = 'ana@hexablock.test',
      ),
      (
        'an_inventory_count_is_not_a_whole_number',
        WalletJsonMother.ecoTwo()..['inventory'] = {'lines-bomb': 1.5},
      ),
      (
        'an_inventory_item_has_an_invalid_id',
        WalletJsonMother.ecoTwo()..['inventory'] = {'Lines Bomb': 1},
      ),
      (
        'the_inventory_has_more_than_200_items',
        WalletJsonMother.ecoTwo()
          ..['inventory'] = {for (var i = 0; i < 201; i++) 'item-$i': 1},
      ),
      (
        'an_entry_comes_twice',
        WalletJsonMother.ecoTwo()
          ..['history'] = [
            ...(WalletJsonMother.ecoTwo()['history']! as List<Object?>),
            (WalletJsonMother.ecoTwo()['history']! as List<Object?>).first,
          ],
      ),
      (
        'an_entry_has_an_id_that_is_not_a_uuid',
        WalletJsonMother.ecoTwoWithFirstEntry((entry) => entry['id'] = 'a1'),
      ),
      (
        'an_entry_has_an_unknown_kind',
        WalletJsonMother.ecoTwoWithFirstEntry(
          (entry) => entry['kind'] = 'gift',
        ),
      ),
      (
        'an_entry_pays_negative_jars',
        WalletJsonMother.ecoTwoWithFirstEntry((entry) => entry['jars'] = -5),
      ),
      (
        'an_entry_adds_more_than_100_units',
        WalletJsonMother.ecoTwoWithFirstEntry((entry) => entry['units'] = 101),
      ),
      (
        'an_entry_has_no_date',
        WalletJsonMother.ecoTwoWithFirstEntry(
          (entry) => entry.remove('createdAt'),
        ),
      ),
      (
        'a_date_is_not_in_utc',
        WalletJsonMother.ecoTwoWithFirstEntry(
          (entry) => entry['createdAt'] = '2026-12-10T11:00:00-04:00',
        ),
      ),
      (
        'an_entry_carries_an_email',
        WalletJsonMother.ecoTwoWithFirstEntry(
          (entry) => entry['email'] = 'ana@hexablock.test',
        ),
      ),
      ('it_is_not_an_object', <Object?>[]),
    ]) {
      test('should_not_trust_the_wallet_when_$name', () async {
        // Arrange
        final api = WalletGatewayTestApi().givenTheServerAnswers(answer);

        // Act
        await api.whenTheWalletIsRead();

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      });
    }
  });
}

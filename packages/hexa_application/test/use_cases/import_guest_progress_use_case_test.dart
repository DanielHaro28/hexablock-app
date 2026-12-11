import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// Importing the guest's progress and its spend entries into the account
/// (RN-COM-88, RN-ECO-35, D-05, D-225, D-226), through
/// [GuestImportTestApi] (D-176).
void main() {
  final later = ProgressMother.earlier.add(const Duration(hours: 1));

  group('RN-COM-88', () {
    test('should_take_every_game_and_shape_of_the_guest_when_the_account_has'
        '_none', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheGuestHas(ProgressMother.game, ProgressMother.record())
          .givenTheGuestHas(
            ProgressMother.otherGame,
            ProgressMother.levels({'a': ProgressMother.attempt()}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(ProgressMother.game, ProgressMother.record())
        ..thenTheAccountHas(
          ProgressMother.otherGame,
          ProgressMother.levels({'a': ProgressMother.attempt()}),
        )
        ..thenTheImportTook(2, saved: 2);
    });

    test('should_leave_what_it_took_pending_when_it_imports', () async {
      // Arrange
      final api = GuestImportTestApi().givenTheGuestHas(
        ProgressMother.game,
        ProgressMother.levels({
          'a': ProgressMother.attempt(),
          'b': ProgressMother.attempt(),
        }),
      );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api.thenPendingIn(ProgressMother.game, {
        const ResultKey.level('a'),
        const ResultKey.level('b'),
      });
    });

    test('should_import_nothing_when_the_guest_has_no_progress', () async {
      // Arrange
      final api = GuestImportTestApi().givenTheAccountHas(
        ProgressMother.game,
        ProgressMother.record(),
      );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(ProgressMother.game, ProgressMother.record())
        ..thenPendingIn(ProgressMother.game, {})
        ..thenTheImportTook(0, saved: 0);
    });

    test('should_say_the_guest_has_progress_when_it_played', () async {
      // Arrange
      final api = GuestImportTestApi().givenTheGuestHas(
        ProgressMother.game,
        ProgressMother.record(),
      );

      // Act
      await api.whenItAsksWhetherTheGuestHasProgress();

      // Assert
      api.thenTheGuestHasProgress(has: true);
    });

    test('should_say_the_guest_has_no_progress_when_it_never_played', () async {
      // Arrange
      final api = GuestImportTestApi().givenTheAccountHas(
        ProgressMother.game,
        ProgressMother.record(),
      );

      // Act
      await api.whenItAsksWhetherTheGuestHasProgress();

      // Assert
      api.thenTheGuestHasProgress(has: false);
    });
  });

  group('RN-COM-83', () {
    test('should_take_the_attempt_of_the_guest_when_it_is_better', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheAccountHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 5)}),
          )
          .givenTheGuestHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(
          ProgressMother.game,
          ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
        )
        ..thenPendingIn(ProgressMother.game, {const ResultKey.level('a')});
    });

    test('should_keep_the_other_levels_of_the_account_when_the_guest_improves'
        '_only_one', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheAccountHas(
            ProgressMother.game,
            ProgressMother.levels({
              'a': ProgressMother.attempt(moves: 5),
              'b': ProgressMother.attempt(moves: 4),
            }),
          )
          .givenTheGuestHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(
          ProgressMother.game,
          ProgressMother.levels({
            'a': ProgressMother.attempt(moves: 3),
            'b': ProgressMother.attempt(moves: 4),
          }),
        )
        ..thenPendingIn(ProgressMother.game, {const ResultKey.level('a')});
    });

    test('should_keep_the_attempt_of_the_account_and_send_nothing_when_the'
        '_guest_has_a_worse_one', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheAccountHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
          )
          .givenTheGuestHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 5)}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(
          ProgressMother.game,
          ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
        )
        ..thenPendingIn(ProgressMother.game, {})
        ..thenTheImportTook(1, saved: 0);
    });

    test('should_keep_the_higher_record_when_both_have_one', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheAccountHas(
            ProgressMother.game,
            ProgressMother.record(score: 90),
          )
          .givenTheGuestHas(
            ProgressMother.game,
            ProgressMother.record(score: 120, at: later),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(
          ProgressMother.game,
          ProgressMother.record(score: 120, at: later),
        )
        ..thenPendingIn(ProgressMother.game, {const ResultKey.record()});
    });

    test('should_keep_the_record_of_the_account_when_the_guest_has_a_lower'
        '_one', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheAccountHas(
            ProgressMother.game,
            ProgressMother.record(score: 120),
          )
          .givenTheGuestHas(
            ProgressMother.game,
            ProgressMother.record(score: 90, at: later),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(
          ProgressMother.game,
          ProgressMother.record(score: 120),
        )
        ..thenPendingIn(ProgressMother.game, {});
    });
  });

  group('E-COM-2', () {
    test(
      'should_leave_the_consolidated_progress_with_only_the_level_the'
      '_account_lacks_pending_when_the_guest_and_the_account_differ',
      () async {
        // Arrange
        LevelAttempt attempt(int stars, int seconds, int moves, String at) =>
            ProgressMother.attempt(
              stars: stars,
              timeMs: seconds * 1000,
              moves: moves,
              at: DateTime.parse(at),
            );
        final api = GuestImportTestApi()
            .givenTheBestAttemptIsBy(ProgressMother.byStarsTimeMoves)
            .givenTheGuestHas(
              ProgressMother.game,
              ProgressMother.levels({
                'fit-hex-001': attempt(2, 30, 4, '2026-11-10T14:00:00Z'),
                'fit-hex-002': attempt(3, 35, 2, '2026-11-10T14:05:00Z'),
                'fit-hex-003': attempt(1, 180, 15, '2026-11-10T14:12:00Z'),
              }),
            )
            .givenTheAccountHas(
              ProgressMother.game,
              ProgressMother.levels({
                'fit-hex-001': attempt(3, 38, 3, '2026-11-09T20:00:00Z'),
                'fit-hex-002': attempt(3, 28, 3, '2026-11-09T20:10:00Z'),
                'fit-hex-004': attempt(2, 60, 8, '2026-11-09T20:30:00Z'),
              }),
            );

        // Act
        await api.whenTheGuestProgressIsImported();

        // Assert
        api
          ..thenTheAccountHas(
            ProgressMother.game,
            ProgressMother.levels({
              'fit-hex-001': attempt(3, 38, 3, '2026-11-09T20:00:00Z'),
              'fit-hex-002': attempt(3, 28, 3, '2026-11-09T20:10:00Z'),
              'fit-hex-003': attempt(1, 180, 15, '2026-11-10T14:12:00Z'),
              'fit-hex-004': attempt(2, 60, 8, '2026-11-09T20:30:00Z'),
            }),
          )
          ..thenPendingIn(ProgressMother.game, {
            const ResultKey.level('fit-hex-003'),
          });
      },
    );
  });

  group('D-226', () {
    test(
      'should_forget_the_progress_of_the_guest_when_it_is_imported',
      () async {
        // Arrange
        final api = GuestImportTestApi()
            .givenTheAccountHas(
              ProgressMother.game,
              ProgressMother.record(score: 120),
            )
            .givenTheGuestHas(
              ProgressMother.game,
              ProgressMother.record(score: 90),
            );

        // Act
        await api.whenTheGuestProgressIsImported();

        // Assert
        api.thenTheGuestHasNothingIn(ProgressMother.game);
      },
    );

    test('should_leave_the_section_with_the_guest_when_its_shape_differs_from'
        '_the_account', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheAccountHas(ProgressMother.game, ProgressMother.record())
          .givenTheGuestHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt()}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(ProgressMother.game, ProgressMother.record())
        ..thenTheGuestHas(
          ProgressMother.game,
          ProgressMother.levels({'a': ProgressMother.attempt()}),
        )
        ..thenTheImportTook(0, saved: 0);
    });

    test('should_leave_the_levels_with_the_guest_when_both_have_levels_of_a'
        '_game_without_a_rule_of_the_best_attempt', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheGameHasNoRuleOfTheBestAttempt(ProgressMother.otherGame)
          .givenTheAccountHas(
            ProgressMother.otherGame,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 5)}),
          )
          .givenTheGuestHas(
            ProgressMother.otherGame,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHas(
          ProgressMother.otherGame,
          ProgressMother.levels({'a': ProgressMother.attempt(moves: 5)}),
        )
        ..thenTheGuestHas(
          ProgressMother.otherGame,
          ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
        )
        ..thenTheImportTook(0, saved: 0);
    });

    test('should_leave_the_levels_with_the_guest_when_the_account_has_nothing'
        '_in_a_game_without_a_rule_of_the_best_attempt', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheGameHasNoRuleOfTheBestAttempt(ProgressMother.otherGame)
          .givenTheGuestHas(
            ProgressMother.otherGame,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
          );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheAccountHasNothingIn(ProgressMother.otherGame)
        ..thenTheGuestHas(
          ProgressMother.otherGame,
          ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
        )
        ..thenTheImportTook(0, saved: 0);
    });
  });

  group('RN-COM-81', () {
    test('should_import_nothing_when_nobody_signed_in', () async {
      // Arrange
      final api = GuestImportTestApi().givenNobodySignedIn().givenTheGuestHas(
        ProgressMother.game,
        ProgressMother.record(),
      );

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api
        ..thenTheGuestHas(ProgressMother.game, ProgressMother.record())
        ..thenTheImportTook(0, saved: 0);
    });
  });

  group('RN-ECO-35', () {
    final guestBought = SpendEntryMother.purchase(ShopMother.avatar, jars: 40);
    final guestUsed = SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35);
    final accountUsed = SpendEntryMother.powerFromInventory(ShopMother.hammer);

    test('should_move_the_guest_spends_to_the_account_pending_to_send_when'
        '_the_progress_is_imported', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheGuestHas(ProgressMother.game, ProgressMother.record())
          .givenTheAccountSpent([accountUsed])
          .givenTheGuestSpent([guestBought, guestUsed]);

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      await api.thenTheAccountSpendsAre(
        [accountUsed, guestBought, guestUsed],
        pending: [guestBought, guestUsed],
      );
    });

    test('should_leave_the_guest_without_spends_when_the_progress_is'
        '_imported', () async {
      // Arrange
      final api = GuestImportTestApi()
          .givenTheGuestHas(ProgressMother.game, ProgressMother.record())
          .givenTheGuestSpent([guestBought]);

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      await api.thenTheGuestSpendsAre([]);
    });

    test(
      'should_leave_the_spends_with_the_guest_when_nobody_signed_in',
      () async {
        // Arrange
        final api = GuestImportTestApi()
            .givenNobodySignedIn()
            .givenTheGuestSpent([guestBought]);

        // Act
        await api.whenTheGuestProgressIsImported();

        // Assert
        await api.thenTheGuestSpendsAre([guestBought]);
      },
    );
  });

  group('D-158', () {
    test('should_let_the_failure_come_through_and_keep_nothing_when_the_guest'
        '_progress_cannot_be_forgotten', () async {
      // Arrange
      const failure = PersistenceException();
      final api = GuestImportTestApi()
          .givenTheGuestHas(ProgressMother.game, ProgressMother.record())
          .givenTheGuestProgressCannotBeForgotten(failure);

      // Act
      await api.whenTheGuestProgressIsImported();

      // Assert
      api.thenTheFailureComesThroughAndNothingIsKept(failure);
    });
  });
}

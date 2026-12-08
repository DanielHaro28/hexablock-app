import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const account = ProfileId('account-1');
  const game = GameKey('game-a', 'shape-a');

  group('D-49', () {
    test('should_keep_a_record_not_pending_when_the_same_record_is_saved'
        '_again', () async {
      // Arrange
      final outbox = FakeSyncOutbox();
      final record = ProgressMother.record(score: 100);
      outbox.keep(account, game, record, pending: false);

      // Act
      await outbox.repository.save(account, game, record);

      // Assert
      expect(outbox.pendingOf(account, game), isEmpty);
    });

    test('should_mark_a_record_pending_when_a_new_record_is_saved', () async {
      // Arrange
      final outbox = FakeSyncOutbox();
      outbox.keep(
        account,
        game,
        ProgressMother.record(score: 100),
        pending: false,
      );

      // Act
      await outbox.repository.save(
        account,
        game,
        ProgressMother.record(score: 250),
      );

      // Assert
      expect(outbox.pendingOf(account, game), {const ResultKey.record()});
    });
  });
}

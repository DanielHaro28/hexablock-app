import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-HL-70', () {
    test('should_return_the_saved_record_when_there_is_one', () async {
      // Arrange
      final record = ProgressMother.record(score: 1240);
      final progress = ProgressTestApi().givenTheGuestHas(record);

      // Act
      await progress.whenTheProgressIsRead();

      // Assert
      progress.thenTheProgressReadIs(record);
    });

    test('should_return_null_when_the_game_was_never_finished', () async {
      // Arrange
      final progress = ProgressTestApi();

      // Act
      await progress.whenTheProgressIsRead();

      // Assert
      progress.thenNoProgressIsRead();
    });

    test('should_ignore_other_profiles_when_reading_the_record', () async {
      // Arrange
      final progress = ProgressTestApi().givenAnotherProfileHas(
        ProgressMother.record(score: 900),
      );

      // Act
      await progress.whenTheProgressIsRead();

      // Assert
      progress.thenNoProgressIsRead();
    });
  });

  group('RN-COM-80', () {
    test(
      'should_read_from_the_active_profile_when_an_account_is_active',
      () async {
        // Arrange
        final accountRecord = ProgressMother.record(score: 2500);
        final progress = ProgressTestApi()
            .givenTheGuestHas(ProgressMother.record(score: 100))
            .givenAnActiveAccount(progress: accountRecord);

        // Act
        await progress.whenTheProgressIsRead();

        // Assert
        progress.thenTheProgressReadIs(accountRecord);
      },
    );

    test('should_return_levels_progress_when_levels_were_saved', () async {
      // Arrange
      final levels = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(moves: 3, stars: 3, timeMs: 25000),
      });
      final progress = ProgressTestApi().givenTheGuestHas(levels);

      // Act
      await progress.whenTheProgressIsRead();

      // Assert
      progress.thenTheProgressReadIs(levels);
    });
  });
}

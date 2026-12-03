import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-77', () {
    test('should_be_the_last_page_when_it_is_not_full', () {
      // Arrange
      final page = LevelPage(
        levels: [LevelMother.level()],
        nextCursor: 'c1',
        rejected: LevelPage.maxLevels - 2,
      );

      // Act
      final isLast = page.isLast;

      // Assert
      expect(isLast, isTrue);
    });

    test('should_not_be_the_last_page_when_rejected_levels_fill_it', () {
      // Arrange
      final page = LevelPage(
        levels: [LevelMother.level()],
        nextCursor: 'c1',
        rejected: LevelPage.maxLevels - 1,
      );

      // Act
      final isLast = page.isLast;

      // Assert
      expect(isLast, isFalse);
    });

    test('should_throw_when_the_page_has_more_levels_than_the_contract', () {
      // Arrange
      LevelPage build() => LevelPage(
        levels: [LevelMother.level()],
        nextCursor: 'c1',
        rejected: LevelPage.maxLevels,
      );

      // Act / Assert
      expect(build, throwsArgumentError);
    });

    test('should_throw_when_the_cursor_is_empty', () {
      // Arrange
      LevelPage build() => LevelPage(levels: const [], nextCursor: '');

      // Act / Assert
      expect(build, throwsArgumentError);
    });

    test('should_throw_when_the_cursor_is_longer_than_the_contract', () {
      // Arrange
      LevelPage build() => LevelPage(
        levels: const [],
        nextCursor: 'c' * (LevelPage.maxCursorLength + 1),
      );

      // Act / Assert
      expect(build, throwsArgumentError);
    });

    test('should_throw_when_the_rejected_count_is_negative', () {
      // Arrange
      LevelPage build() =>
          LevelPage(levels: const [], nextCursor: 'c1', rejected: -1);

      // Act / Assert
      expect(build, throwsArgumentError);
    });
  });
}

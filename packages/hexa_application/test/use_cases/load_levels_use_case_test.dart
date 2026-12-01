import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-72', () {
    test('should_list_the_levels_by_order_when_they_are_loaded', () async {
      // Arrange
      final levels = LevelsTestApi().givenTheBundledLevels([
        LevelMother.level(id: 'lvl-003', order: 3),
        LevelMother.level(id: 'lvl-001', order: 1),
        LevelMother.level(id: 'lvl-002', order: 2),
      ]);

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels.thenTheLevelsAre(['lvl-001', 'lvl-002', 'lvl-003']);
    });

    test('should_join_the_downloaded_levels_when_they_are_loaded', () async {
      // Arrange
      final levels = LevelsTestApi()
          .givenTheBundledLevels([LevelMother.level(id: 'lvl-001', order: 1)])
          .givenTheDownloadedLevels([
            LevelMother.level(id: 'lvl-002', order: 2),
          ]);

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels.thenTheLevelsAre(['lvl-001', 'lvl-002']);
    });

    test('should_keep_the_higher_version_when_a_level_is_in_both', () async {
      // Arrange
      final levels = LevelsTestApi()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 2),
          ])
          .givenTheDownloadedLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 1),
          ]);

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels
        ..thenTheLevelsAre(['lvl-001'])
        ..thenTheVersionOf('lvl-001', 2);
    });

    test('should_keep_the_downloaded_level_when_it_is_newer', () async {
      // Arrange
      final levels = LevelsTestApi()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 1),
          ])
          .givenTheDownloadedLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 3),
          ]);

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels.thenTheVersionOf('lvl-001', 3);
    });

    test('should_list_nothing_when_the_game_has_no_levels', () async {
      // Arrange
      final levels = LevelsTestApi();

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels.thenTheLevelsAre([]);
    });
  });

  group('RN-HS-72', () {
    test(
      'should_mark_a_level_completed_when_the_profile_completed_it',
      () async {
        // Arrange
        final levels = LevelsTestApi()
            .givenTheBundledLevels([
              LevelMother.level(id: 'lvl-001', order: 1),
              LevelMother.level(id: 'lvl-002', order: 2),
            ])
            .givenTheActiveProfileCompleted({'lvl-001'});

        // Act
        await levels.whenTheLevelsAreLoaded();

        // Assert
        levels
          ..thenTheStatusOf('lvl-001', LevelStatus.completed)
          ..thenTheStatusOf('lvl-002', isNot(LevelStatus.completed));
      },
    );

    test(
      'should_not_count_the_levels_of_another_profile_when_loading',
      () async {
        // Arrange
        final levels = LevelsTestApi()
            .givenTheBundledLevels([LevelMother.level(id: 'lvl-001', order: 1)])
            .givenAnotherProfileCompleted({'lvl-001'});

        // Act
        await levels.whenTheLevelsAreLoaded();

        // Assert
        levels.thenTheStatusOf('lvl-001', isNot(LevelStatus.completed));
      },
    );
  });

  group('RN-COM-74', () {
    test('should_stay_completed_when_the_level_has_a_new_version', () async {
      // Arrange: completed on version 1, the device now has version 2.
      final levels = LevelsTestApi()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1, version: 2),
          ])
          .givenTheActiveProfileCompleted({'lvl-001'});

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels.thenTheStatusOf('lvl-001', LevelStatus.completed);
    });
  });
}

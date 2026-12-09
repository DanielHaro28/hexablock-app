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
          ..thenTheLevelIsNotCompleted('lvl-002');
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
        levels.thenTheLevelIsNotCompleted('lvl-001');
      },
    );
  });

  group('RN-HF-72', () {
    test('should_give_the_stars_when_the_level_is_completed', () async {
      // Arrange
      final levels = LevelsTestApi()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1),
            LevelMother.level(id: 'lvl-002', order: 2),
          ])
          .givenTheActiveProfileWonStars({'lvl-001': 2});

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels
        ..thenTheStarsOf('lvl-001', 2)
        ..thenTheStarsOf('lvl-002', null);
    });

    test('should_give_no_stars_when_the_attempt_has_none', () async {
      // Arrange
      final levels = LevelsTestApi()
          .givenTheBundledLevels([LevelMother.level(id: 'lvl-001', order: 1)])
          .givenTheActiveProfileCompleted({'lvl-001'});

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels.thenTheStarsOf('lvl-001', null);
    });
  });

  group('RN-COM-73', () {
    test(
      'should_lock_every_level_but_the_first_when_the_player_is_new',
      () async {
        // Arrange
        final levels = LevelsTestApi().givenTheBundledLevels([
          LevelMother.level(id: 'lvl-001', order: 1),
          LevelMother.level(id: 'lvl-002', order: 2),
          LevelMother.level(id: 'lvl-003', order: 3),
        ]);

        // Act
        await levels.whenTheLevelsAreLoaded();

        // Assert
        levels
          ..thenTheStatusOf('lvl-001', LevelStatus.available)
          ..thenTheStatusOf('lvl-002', LevelStatus.locked)
          ..thenTheStatusOf('lvl-003', LevelStatus.locked);
      },
    );

    test('should_unlock_the_next_level_when_level_n_is_completed', () async {
      // Arrange
      final levels = LevelsTestApi()
          .givenTheBundledLevels([
            LevelMother.level(id: 'lvl-001', order: 1),
            LevelMother.level(id: 'lvl-002', order: 2),
            LevelMother.level(id: 'lvl-003', order: 3),
          ])
          .givenTheActiveProfileCompleted({'lvl-001'});

      // Act
      await levels.whenTheLevelsAreLoaded();

      // Assert
      levels
        ..thenTheStatusOf('lvl-001', LevelStatus.completed)
        ..thenTheStatusOf('lvl-002', LevelStatus.available)
        ..thenTheStatusOf('lvl-003', LevelStatus.locked);
    });

    test(
      'should_unlock_the_first_level_by_order_when_the_ids_disagree',
      () async {
        // Arrange: the order decides, not the id or the file order.
        final levels = LevelsTestApi().givenTheBundledLevels([
          LevelMother.level(id: 'lvl-001', order: 2),
          LevelMother.level(id: 'lvl-002', order: 1),
        ]);

        // Act
        await levels.whenTheLevelsAreLoaded();

        // Assert
        levels
          ..thenTheStatusOf('lvl-002', LevelStatus.available)
          ..thenTheStatusOf('lvl-001', LevelStatus.locked);
      },
    );

    test(
      'should_never_lock_a_completed_level_when_the_one_before_is_new',
      () async {
        // Arrange: a new level appeared before one already completed.
        final levels = LevelsTestApi()
            .givenTheBundledLevels([
              LevelMother.level(id: 'lvl-001', order: 1),
              LevelMother.level(id: 'lvl-003', order: 3),
              LevelMother.level(id: 'lvl-004', order: 4),
            ])
            .givenTheDownloadedLevels([
              LevelMother.level(id: 'lvl-002', order: 2),
            ])
            .givenTheActiveProfileCompleted({'lvl-003'});

        // Act
        await levels.whenTheLevelsAreLoaded();

        // Assert
        levels
          ..thenTheStatusOf('lvl-003', LevelStatus.completed)
          ..thenTheStatusOf('lvl-004', LevelStatus.available);
      },
    );

    test(
      'should_say_the_level_before_opens_it_when_a_level_is_locked',
      () async {
        // Arrange
        final levels = LevelsTestApi()
            .givenTheBundledLevels([
              LevelMother.level(id: 'lvl-001', order: 1),
              LevelMother.level(id: 'lvl-002', order: 2),
              LevelMother.level(id: 'lvl-003', order: 3),
            ])
            .givenTheActiveProfileCompleted({'lvl-001'});

        // Act
        await levels.whenTheLevelsAreLoaded();

        // Assert
        levels
          ..thenTheLevelIsOpenedBy('lvl-003', 'lvl-002')
          ..thenTheLevelIsOpenedBy('lvl-002', null)
          ..thenTheLevelIsOpenedBy('lvl-001', null);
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

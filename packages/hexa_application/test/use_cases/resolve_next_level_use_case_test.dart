import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-72 · D-228', () {
    test(
      'should_return_next_level_in_catalog_order_when_not_last',
      () async {
        // Arrange: downloaded v2 overrides bundled v1; order sorts before id.
        final api = NextLevelTestApi()
            .givenTheBundledLevels([
              LevelMother.level(id: 'lvl-a', order: 2, version: 1),
              LevelMother.level(id: 'lvl-b', order: 1, version: 1),
            ])
            .givenTheDownloadedLevels([
              LevelMother.level(id: 'lvl-a', order: 2, version: 2),
              LevelMother.level(id: 'lvl-c', order: 3, version: 1),
            ]);

        // Act
        await api.whenResolvingNextLevelAfter('lvl-b');

        // Assert
        api.thenTheNextLevelIs('lvl-a');
      },
    );

    test('should_return_last_level_reached_when_current_is_last', () async {
      // Arrange
      final api = NextLevelTestApi().givenTheBundledLevels([
        LevelMother.level(id: 'lvl-001', order: 1),
        LevelMother.level(id: 'lvl-002', order: 2),
      ]);

      // Act
      await api.whenResolvingNextLevelAfter('lvl-002');

      // Assert
      api.thenItIsTheLastLevel();
    });

    test(
      'should_return_current_level_missing_when_id_is_not_in_catalog',
      () async {
        // Arrange
        final api = NextLevelTestApi().givenTheBundledLevels([
          LevelMother.level(id: 'lvl-001', order: 1),
        ]);

        // Act
        await api.whenResolvingNextLevelAfter('lvl-999');

        // Assert
        api.thenTheCurrentLevelIsMissing();
      },
    );

    test('should_read_bundled_and_downloaded_only_once_when_resolving', () async {
      // Arrange
      final api = NextLevelTestApi().givenTheBundledLevels([
        LevelMother.level(id: 'lvl-001', order: 1),
      ]);

      // Act
      await api.whenResolvingNextLevelAfter('lvl-001');

      // Assert
      api.thenEachSourceWasRead(1);
    });
  });

  group('D-161', () {
    test(
      'should_return_left_failure_and_log_when_repository_throws_under_aspects',
      () async {
        // Arrange
        final api = NextLevelTestApi()
            .givenWrappedInAspects()
            .givenTheStorageFails();

        // Act
        await api.whenResolvingNextLevelAfter('lvl-001');

        // Assert
        api.thenResolvingFailedAndLogged();
      },
    );
  });
}

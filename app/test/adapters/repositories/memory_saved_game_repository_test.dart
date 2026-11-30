import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../support/persistence_test_api.dart';

/// `MemorySavedGameRepository` keeps one saved game per game, the last save
/// wins and a deletion goes after any save (RN-COM-33, RN-COM-35, D-110).
void main() {
  const lines = GameKey('hexa-lines', 'hex');
  const merge = GameKey('hexa-merge', 'hex');

  group('RN-COM-33', () {
    test('should_load_the_last_game_saved_when_saved_twice', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'first')
          .givenTheGameWasSaved(lines, 'second');

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedGameIs('second');
    });

    test('should_keep_one_game_per_key_when_saving_two_games', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheGameWasSaved(merge, 'merge');

      // Act
      await persistence.whenTheGameIsLoaded(merge);

      // Assert
      persistence.thenTheLoadedGameIs('merge');
      await persistence.thenTheGuestHasASavedGame(exists: true);
    });
  });

  group('RN-COM-35', () {
    test('should_load_nothing_when_the_game_was_deleted', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheGameWasDeleted(lines)
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedGameIs(null);
      await persistence.thenTheGuestHasASavedGame(exists: false);
    });
  });
}

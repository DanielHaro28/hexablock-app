import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_state.dart';

import '../../support/level_exits_test_api.dart';

void main() {
  group('T-37 · D-228', () {
    test('should_start_loading_when_created', () async {
      // Arrange
      final exits = LevelExitsTestApi();
      addTearDown(exits.dispose);

      // Act
      exits.whenCreated();

      // Assert
      exits.thenStateIs(const LevelExitsLoading());
    });

    test('should_emit_next_available_when_next_level_exists', () async {
      // Arrange
      final exits = LevelExitsTestApi().givenNextLevelIs('fit-hex-002');
      addTearDown(exits.dispose);

      // Act
      await exits.whenLoaded();

      // Assert
      exits.thenStateIs(const LevelExitsNextAvailable('fit-hex-002'));
    });

    test('should_emit_last_level_when_current_is_confirmed_last', () async {
      // Arrange
      final exits = LevelExitsTestApi().givenCurrentLevelIsLast();
      addTearDown(exits.dispose);

      // Act
      await exits.whenLoaded();

      // Assert
      exits.thenStateIs(const LevelExitsLastLevel());
    });

    test('should_emit_level_missing_when_current_id_is_absent', () async {
      // Arrange
      final exits = LevelExitsTestApi().givenCurrentLevelIsMissing();
      addTearDown(exits.dispose);

      // Act
      await exits.whenLoaded();

      // Assert
      exits.thenStateIs(const LevelExitsLevelMissing());
    });

    test('should_emit_catalog_error_when_resolution_fails', () async {
      // Arrange
      final exits = LevelExitsTestApi().givenCatalogFails();
      addTearDown(exits.dispose);

      // Act
      await exits.whenLoaded();

      // Assert
      exits.thenStateIs(const LevelExitsCatalogError());
    });

    test(
      'should_ignore_late_result_when_closed_before_resolution_finishes',
      () async {
        // Arrange
        final exits = LevelExitsTestApi().givenPendingResolution();
        addTearDown(exits.dispose);

        // Act
        await exits.whenClosedBeforeResolutionFinishes();

        // Assert
        exits.thenNoStateWasEmitted();
      },
    );

    test('should_read_catalog_once_when_opening_new_game_and_repository_fails_later', () async {
      // Arrange
      final exits = LevelExitsTestApi()
          .givenCatalogMutatesOrFailsAfterFirstRead();
      addTearDown(exits.dispose);

      // Act
      await exits.whenOpeningNewGameFlow();

      // Assert
      exits
        ..thenGameStartSucceeded()
        ..thenRepositoryReadCountIs(1)
        ..thenStateIs(const LevelExitsNextAvailable('fit-hex-002'));
    });

    test(
      'should_restore_saved_game_even_when_independent_exits_catalog_fails',
      () async {
        // Arrange
        final exits = LevelExitsTestApi().givenSavedGameWithFailingCatalog();
        addTearDown(exits.dispose);

        // Act
        await exits.whenContinuingSavedGameFlow();

        // Assert
        exits
          ..thenGameStartSucceeded()
          ..thenRepositoryReadCountIs(1)
          ..thenStateIs(const LevelExitsCatalogError());
      },
    );
  });
}

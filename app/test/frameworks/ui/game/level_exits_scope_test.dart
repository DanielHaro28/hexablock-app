import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../../support/level_exits_scope_driver.dart';

void main() {
  group('T-37 · D-228 · #359', () {
    testWidgets(
      'should_hide_to_levels_and_mark_not_last_when_loading',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(tester).givenPendingResolution();
        addTearDown(scope.dispose);

        // Act
        await scope.whenMounted();

        // Assert
        scope
          ..thenIsLastLevelIs(false)
          ..thenToLevelsIsAvailable(false)
          ..thenToNextLevelIsAvailable(false);
      },
    );

    testWidgets(
      'should_expose_is_last_level_true_only_when_last_level_confirmed',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(
          tester,
        ).givenResolution(const Right(LastLevelReached()));
        addTearDown(scope.dispose);

        // Act
        await scope.whenMounted();

        // Assert
        scope
          ..thenIsLastLevelIs(true)
          ..thenToLevelsIsAvailable(true)
          ..thenToNextLevelIsAvailable(false);
      },
    );

    testWidgets(
      'should_keep_to_levels_and_mark_not_last_when_catalog_fails',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(
          tester,
        ).givenResolution(const Left(PersistenceFailure()));
        addTearDown(scope.dispose);

        // Act
        await scope.whenMounted();

        // Assert
        scope
          ..thenIsLastLevelIs(false)
          ..thenToLevelsIsAvailable(true)
          ..thenToNextLevelIsAvailable(false);
      },
    );

    testWidgets(
      'should_keep_to_levels_and_mark_not_last_when_level_id_is_missing',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(
          tester,
        ).givenResolution(const Right(CurrentLevelMissing()));
        addTearDown(scope.dispose);

        // Act
        await scope.whenMounted();

        // Assert
        scope
          ..thenIsLastLevelIs(false)
          ..thenToLevelsIsAvailable(true)
          ..thenToNextLevelIsAvailable(false);
      },
    );

    testWidgets(
      'should_expose_next_level_and_not_last_when_next_level_available',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(
          tester,
        ).givenResolution(const Right(NextLevelAvailable('fit-hex-002')));
        addTearDown(scope.dispose);

        // Act
        await scope.whenMounted();

        // Assert
        scope
          ..thenIsLastLevelIs(false)
          ..thenToLevelsIsAvailable(true)
          ..thenToNextLevelIsAvailable(true);
      },
    );

    testWidgets(
      'should_replace_with_level_selection_once_when_opened_without_selection',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(tester)
            .givenNoLevelSelectionUnderneath()
            .givenResolution(const Right(LastLevelReached()));
        addTearDown(scope.dispose);
        await scope.whenMounted();

        // Act
        await scope.whenAllLevelsTappedTwice();

        // Assert
        scope.thenNavigatedToLevelSelection();
      },
    );
  });
}

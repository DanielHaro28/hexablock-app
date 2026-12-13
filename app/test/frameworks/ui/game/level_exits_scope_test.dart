import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../../support/level_exits_scope_driver.dart';

void main() {
  group('T-37 · D-228 · #359', () {
    testWidgets('should_hide_to_levels_and_mark_not_last_when_loading', (
      tester,
    ) async {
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
    });

    testWidgets(
      'should_expose_is_last_level_true_only_when_last_level_confirmed',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(tester)
            .givenResolution(const Right(LastLevelReached()));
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

    testWidgets('should_keep_to_levels_and_mark_not_last_when_catalog_fails', (
      tester,
    ) async {
      // Arrange
      final scope = LevelExitsScopeDriver(tester)
          .givenResolution(const Left(PersistenceFailure()));
      addTearDown(scope.dispose);

      // Act
      await scope.whenMounted();

      // Assert
      scope
        ..thenIsLastLevelIs(false)
        ..thenToLevelsIsAvailable(true)
        ..thenToNextLevelIsAvailable(false);
    });

    testWidgets(
      'should_keep_to_levels_and_mark_not_last_when_level_id_is_missing',
      (tester) async {
        // Arrange
        final scope = LevelExitsScopeDriver(tester)
            .givenResolution(const Right(CurrentLevelMissing()));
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
        final scope = LevelExitsScopeDriver(tester)
            .givenResolution(const Right(NextLevelAvailable('fit-hex-002')));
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
        final scope = await LevelExitsScopeDriver(tester)
            .givenNoLevelSelectionUnderneath()
            .givenResolution(const Right(LastLevelReached()))
            .givenMounted();
        addTearDown(scope.dispose);

        // Act
        await scope.whenAllLevelsTappedTwice();

        // Assert
        scope.thenNavigatedToLevelSelection();
      },
    );

    testWidgets('should_replace_with_same_level_when_retry_is_tapped', (
      tester,
    ) async {
      // Arrange
      final scope = await LevelExitsScopeDriver(tester)
          .givenResolution(const Right(LastLevelReached()))
          .givenMounted();
      addTearDown(scope.dispose);

      // Act
      await scope.whenRetryTapped();

      // Assert
      scope.thenNavigatedToGame('fit-hex-001');
    });

    testWidgets('should_navigate_home_when_menu_is_tapped', (tester) async {
      // Arrange
      final scope = await LevelExitsScopeDriver(tester)
          .givenResolution(const Right(LastLevelReached()))
          .givenMounted();
      addTearDown(scope.dispose);

      // Act
      await scope.whenMenuTapped();

      // Assert
      scope.thenNavigatedToHome();
    });

    testWidgets(
      'should_reset_leaving_flag_and_allow_retry_when_navigator_back_returns_false',
      (tester) async {
        // Arrange
        final scope = await LevelExitsScopeDriver(tester)
            .givenMountedAsRootRoute()
            .givenResolution(const Right(LastLevelReached()))
            .givenMounted();
        addTearDown(scope.dispose);

        // Act
        await scope.whenLevelsFailsToPopAndRetryIsTapped();

        // Assert
        scope.thenNavigatedToGame('fit-hex-001');
      },
    );

    testWidgets('should_block_sign_in_and_shop_when_already_leaving', (
      tester,
    ) async {
      // Arrange
      final scope = await LevelExitsScopeDriver(tester)
          .givenResolution(const Right(LastLevelReached()))
          .givenMounted();
      addTearDown(scope.dispose);

      // Act
      await scope.whenLeavingToMenuBlocksSignInAndShop();

      // Assert
      scope
        ..thenSignInAndShopWereNotOpened()
        ..thenNavigatedToHome();
    });

    for (final (locale, expected) in const [
      (Locale('es'), '¡Completaste los 18 niveles!'),
      (Locale('en'), 'You cleared all 18 levels!'),
    ]) {
      testWidgets(
        'should_show_collection_fit_victory_title_in_${locale.languageCode}_when_last_level_confirmed',
        (tester) async {
          // Arrange
          final scope = LevelExitsScopeDriver(tester)
              .givenLocale(locale)
              .givenLevelOrder(18)
              .givenResolution(const Right(LastLevelReached()));
          addTearDown(scope.dispose);

          // Act
          await scope.whenMounted();

          // Assert
          scope.thenFitVictoryTitleIs(expected);
        },
      );
    }

    for (final (locale, expected) in const [
      (Locale('es'), '¡Nivel superado!'),
      (Locale('en'), 'Level cleared!'),
    ]) {
      for (final (name, setup) in [
        (
          'catalog_error',
          (LevelExitsScopeDriver d) =>
              d.givenResolution(const Left(PersistenceFailure())),
        ),
        ('loading', (LevelExitsScopeDriver d) => d.givenPendingResolution()),
        (
          'next_level_available',
          (LevelExitsScopeDriver d) =>
              d.givenResolution(const Right(NextLevelAvailable('fit-hex-002'))),
        ),
        (
          'level_missing',
          (LevelExitsScopeDriver d) =>
              d.givenResolution(const Right(CurrentLevelMissing())),
        ),
      ]) {
        testWidgets(
          'should_show_regular_fit_victory_title_in_${locale.languageCode}_when_$name',
          (tester) async {
            // Arrange
            final scope = setup(
              LevelExitsScopeDriver(tester).givenLocale(locale),
            );
            addTearDown(scope.dispose);

            // Act
            await scope.whenMounted();

            // Assert
            scope.thenFitVictoryTitleIs(expected);
          },
        );
      }
    }
  });
}

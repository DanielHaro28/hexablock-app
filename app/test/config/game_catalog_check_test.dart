import 'package:flutter_test/flutter_test.dart';

import '../support/game_catalog_test_api.dart';

/// The home cards and the registered variants agree, or the app stops at
/// startup (#373, D-232, RNF-03).
void main() {
  group('D-232', () {
    test('should_accept_the_catalog_when_the_cards_and_modules_agree', () {
      // Arrange
      final catalog = GameCatalogTestApi();

      // Act
      catalog.whenTheCatalogIsChecked();

      // Assert
      catalog.thenTheCatalogIsAccepted();
    });

    test('should_refuse_the_catalog_when_a_card_has_no_module', () {
      // Arrange
      final catalog = GameCatalogTestApi().givenACardWithoutItsModule();

      // Act
      catalog.whenTheCatalogIsChecked();

      // Assert
      catalog.thenTheCatalogIsRefusedBecause('has a home card but no module');
    });

    test('should_refuse_the_catalog_when_a_module_has_no_card', () {
      // Arrange
      final catalog = GameCatalogTestApi().givenAModuleWithoutItsCard();

      // Act
      catalog.whenTheCatalogIsChecked();

      // Assert
      catalog.thenTheCatalogIsRefusedBecause('has a module but no home card');
    });

    test('should_refuse_the_catalog_when_a_game_has_two_cards', () {
      // Arrange
      final catalog = GameCatalogTestApi().givenTheSameCardTwice();

      // Act
      catalog.whenTheCatalogIsChecked();

      // Assert
      catalog.thenTheCatalogIsRefusedBecause('has two home cards');
    });

    test(
      'should_refuse_the_catalog_when_a_card_by_levels_has_no_level_module',
      () {
        // Arrange
        final catalog = GameCatalogTestApi()
            .givenACardByLevelsWithoutALevelModule();

        // Act
        catalog.whenTheCatalogIsChecked();

        // Assert
        catalog.thenTheCatalogIsRefusedBecause('its module is not');
      },
    );

    test(
      'should_refuse_the_catalog_when_a_game_by_levels_lacks_its_validator',
      () {
        // Arrange
        final catalog = GameCatalogTestApi()
            .givenAGameByLevelsWithoutItsValidator();

        // Act
        catalog.whenTheCatalogIsChecked();

        // Assert
        catalog.thenTheCatalogIsRefusedBecause('validator');
      },
    );
  });

  group('RNF-03', () {
    for (final byLevels in [false, true]) {
      test('should_show_and_open_a_fifth_game_when_only_registered_with_'
          '${byLevels ? 'levels' : 'no_levels'}', () {
        // Arrange
        final catalog = GameCatalogTestApi().givenAFifthGame(
          byLevels: byLevels,
        );

        // Act
        catalog.whenTheFifthGameIsOpened();

        // Assert
        catalog
          ..thenTheCatalogIsAccepted()
          ..thenTheFifthGameIsTheLastCard()
          ..thenTheFifthGameOpened();
      });
    }
  });
}

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-TND-20', () {
    test('should_keep_the_theme_when_it_is_in_the_inventory', () async {
      // Arrange
      final api = ThemeTestApi().givenTheAccountBought(ShopMother.theme);

      // Act
      await api.whenTheThemeIsSelected(ShopMother.theme);

      // Assert
      api
        ..thenTheThemeIs(ShopMother.theme)
        ..thenTheAccountKeeps(ShopMother.theme);
    });

    test('should_reject_the_theme_when_it_is_not_in_the_inventory', () async {
      // Arrange
      final api = ThemeTestApi();

      // Act
      await api.whenTheThemeIsSelected(ShopMother.theme);

      // Assert
      api
        ..thenItIsRejectedWith(SelectThemeUseCase.themeNotOwned)
        ..thenTheAccountKeeps(null);
    });

    test('should_reject_the_item_when_it_is_not_a_theme', () async {
      // Arrange
      final api = ThemeTestApi().givenTheAccountBought(ShopMother.avatar);

      // Act
      await api.whenTheThemeIsSelected(ShopMother.avatar);

      // Assert
      api.thenItIsRejectedWith(SelectThemeUseCase.themeNotOwned);
    });

    test('should_go_back_to_the_default_theme_when_it_is_selected', () async {
      // Arrange
      final api = ThemeTestApi()
          .givenTheAccountBought(ShopMother.theme)
          .givenTheAccountChose(ShopMother.theme);

      // Act
      await api.whenTheThemeIsSelected(null);

      // Assert
      api
        ..thenTheThemeIs(null)
        ..thenTheAccountKeeps(null);
    });

    test('should_fail_when_the_device_cannot_keep_the_theme', () async {
      // Arrange
      final api = ThemeTestApi()
          .givenTheAccountBought(ShopMother.theme)
          .givenTheDeviceCannotKeepTheTheme();

      // Act
      await api.whenTheThemeIsSelected(ShopMother.theme);

      // Assert
      api.thenItFailsToKeep();
    });
  });
}

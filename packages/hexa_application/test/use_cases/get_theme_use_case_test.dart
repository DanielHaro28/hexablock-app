import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-TND-20', () {
    test('should_show_the_default_theme_when_nothing_was_chosen', () async {
      // Arrange
      final api = ThemeTestApi().givenTheAccountBought(ShopMother.theme);

      // Act
      await api.whenTheThemeIsRead();

      // Assert
      api
        ..thenTheThemeIs(null)
        ..thenTheOwnedThemesAre([ShopMother.theme]);
    });

    test('should_show_the_chosen_theme_when_the_profile_owns_it', () async {
      // Arrange
      final api = ThemeTestApi()
          .givenTheAccountBought(ShopMother.theme)
          .givenTheAccountChose(ShopMother.theme);

      // Act
      await api.whenTheThemeIsRead();

      // Assert
      api.thenTheThemeIs(ShopMother.theme);
    });

    test(
      'should_show_the_default_theme_when_the_chosen_one_is_not_owned',
      () async {
        // Arrange
        final api = ThemeTestApi().givenTheAccountChose(ShopMother.theme);

        // Act
        await api.whenTheThemeIsRead();

        // Assert
        api
          ..thenTheThemeIs(null)
          ..thenTheOwnedThemesAre([]);
      },
    );

    test('should_not_show_the_account_theme_when_the_guest_plays', () async {
      // Arrange
      final api = ThemeTestApi()
          .givenTheAccountBought(ShopMother.theme)
          .givenTheAccountChose(ShopMother.theme)
          .givenTheGuestPlays();

      // Act
      await api.whenTheThemeIsRead();

      // Assert
      api
        ..thenTheThemeIs(null)
        ..thenTheOwnedThemesAre([])
        ..thenTheAccountKeeps(ShopMother.theme);
    });
  });

  group('RN-TND-13', () {
    test('should_keep_a_bought_theme_when_it_is_no_longer_sold', () async {
      // Arrange
      final api = ThemeTestApi()
          .givenTheAccountBought(ShopMother.retiredTheme)
          .givenTheAccountChose(ShopMother.retiredTheme);

      // Act
      await api.whenTheThemeIsRead();

      // Assert
      api.thenTheThemeIs(ShopMother.retiredTheme);
    });
  });
}

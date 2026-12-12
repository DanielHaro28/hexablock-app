import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/theme_cubit_test_api.dart';

void main() {
  group('RN-TND-20', () {
    test('should_show_the_chosen_theme_when_it_is_loaded', () async {
      // Arrange
      final api = ThemeCubitTestApi()
          .givenTheAccountBought(ShopMother.theme)
          .givenTheAccountChose(ShopMother.theme);

      // Act
      await api.whenTheThemeIsLoaded();

      // Assert
      api
        ..thenTheThemeShownIs(ShopMother.theme)
        ..thenTheOfferedThemesAre([ShopMother.theme]);
    });

    test('should_show_the_new_theme_when_the_player_chooses_it', () async {
      // Arrange
      final api = ThemeCubitTestApi().givenTheAccountBought(ShopMother.theme);

      // Act
      await api.whenThePlayerChooses(ShopMother.theme);

      // Assert
      api.thenTheThemeShownIs(ShopMother.theme);
    });

    test('should_say_it_failed_when_the_choice_cannot_be_kept', () async {
      // Arrange
      final api = ThemeCubitTestApi()
          .givenTheAccountBought(ShopMother.theme)
          .givenTheDeviceCannotKeepTheTheme();

      // Act
      await api.whenThePlayerChooses(ShopMother.theme);

      // Assert
      api.thenTheChoiceFailed();
    });

    test(
      'should_not_show_the_other_profile_theme_when_a_read_ends_late',
      () async {
        // Arrange
        final api = ThemeCubitTestApi()
            .givenTheAccountBought(ShopMother.theme)
            .givenTheAccountChose(ShopMother.theme);

        // Act
        await api.whenTheGuestPlaysDuringASlowRead();

        // Assert
        api
          ..thenTheThemeShownIs(null)
          ..thenItNeverShowedAgain(ShopMother.theme);
      },
    );

    test(
      'should_not_keep_the_choice_for_the_profile_that_plays_next',
      () async {
        // Arrange
        final api = ThemeCubitTestApi()
            .givenTheAccountBought(ShopMother.theme)
            .givenTheGuestBought(ShopMother.theme);

        // Act
        await api.whenTheGuestPlaysBeforeTheChoiceRuns(ShopMother.theme);

        // Assert
        api
          ..thenTheGuestKeepsNoTheme()
          ..thenTheThemeShownIs(null);
      },
    );
  });
}

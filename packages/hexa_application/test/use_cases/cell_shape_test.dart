import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-TOP-30', () {
    test('should_have_no_shape_when_the_player_never_chose', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheCellShapeIsRead();

      // Assert
      settings.thenTheCellShapeIs(null, locked: false);
    });

    test('should_keep_the_chosen_shape_when_the_app_opens_again', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.withCellShape('square'),
      );

      // Act
      await settings.whenTheCellShapeIsRead();

      // Assert
      settings.thenTheCellShapeIs('square', locked: false);
    });

    test('should_save_the_shape_when_no_game_is_in_progress', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheCellShapeIsChosen('square');

      // Assert
      settings.thenTheSavedSettingsAre(SettingsMother.withCellShape('square'));
    });
  });

  group('RN-TOP-31', () {
    test('should_lock_the_shape_when_a_game_is_in_progress', () async {
      // Arrange
      final settings = SettingsTestApi()
          .givenTheDeviceKeeps(SettingsMother.withCellShape('hex'))
          .givenAGameInProgressOn('hex');

      // Act
      await settings.whenTheCellShapeIsRead();

      // Assert
      settings.thenTheCellShapeIs('hex', locked: true);
    });

    test('should_refuse_the_change_when_a_game_is_in_progress', () async {
      // Arrange
      final settings = SettingsTestApi().givenAGameInProgressOn('hex');

      // Act
      await settings.whenTheCellShapeIsChosen('square');

      // Assert
      settings
        ..thenTheCellShapeCannotChange()
        ..thenTheSavedSettingsAre(SettingsMother.untouched());
    });

    test('should_use_the_shape_of_the_saved_game_when_it_differs', () async {
      // Arrange
      final settings = SettingsTestApi()
          .givenTheDeviceKeeps(SettingsMother.withCellShape('hex'))
          .givenAGameInProgressOn('square');

      // Act
      await settings.whenTheCellShapeIsRead();

      // Assert
      settings.thenTheCellShapeIs('square', locked: true);
    });

    test('should_stay_unlocked_when_only_another_profile_has_a_game', () async {
      // Arrange
      final settings = SettingsTestApi()
          .givenTheGuestHasAGameOn('square')
          .givenAnAccountSignedIn();

      // Act
      await settings.whenTheCellShapeIsRead();

      // Assert
      settings.thenTheCellShapeIs(null, locked: false);
    });
  });
}

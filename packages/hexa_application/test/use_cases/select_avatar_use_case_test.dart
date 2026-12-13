import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-TND-21', () {
    test('should_keep_the_avatar_in_the_profile_when_it_is_owned', () async {
      // Arrange
      final api = AvatarTestApi().givenTheAccountBought(ShopMother.avatar);

      // Act
      await api.whenTheAvatarIsSelected(ShopMother.avatar);

      // Assert
      api
        ..thenTheAvatarIs(ShopMother.avatar)
        ..thenTheAccountKeeps(ShopMother.avatar);
    });

    test('should_reject_the_avatar_when_it_is_not_in_the_inventory', () async {
      // Arrange
      final api = AvatarTestApi();

      // Act
      await api.whenTheAvatarIsSelected(ShopMother.avatar);

      // Assert
      api
        ..thenItIsRejectedWith(SelectAvatarUseCase.avatarNotOwned)
        ..thenTheAccountKeeps(null);
    });

    test('should_reject_the_item_when_it_is_not_an_avatar', () async {
      // Arrange
      final api = AvatarTestApi().givenTheAccountBought(ShopMother.theme);

      // Act
      await api.whenTheAvatarIsSelected(ShopMother.theme);

      // Assert
      api.thenItIsRejectedWith(SelectAvatarUseCase.avatarNotOwned);
    });

    test('should_take_the_avatar_off_when_none_is_selected', () async {
      // Arrange
      final api = AvatarTestApi()
          .givenTheAccountBought(ShopMother.avatar)
          .givenTheAccountChose(ShopMother.avatar);

      // Act
      await api.whenTheAvatarIsSelected(null);

      // Assert
      api
        ..thenTheAvatarIs(null)
        ..thenTheAccountKeeps(null);
    });
  });
}

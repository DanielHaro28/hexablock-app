import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-TND-21', () {
    test('should_show_no_avatar_when_nothing_was_chosen', () async {
      // Arrange
      final api = AvatarTestApi().givenTheAccountBought(ShopMother.avatar);

      // Act
      await api.whenTheAvatarIsRead();

      // Assert
      api
        ..thenTheAvatarIs(null)
        ..thenTheOwnedAvatarsAre([ShopMother.avatar]);
    });

    test('should_show_the_chosen_avatar_when_the_profile_owns_it', () async {
      // Arrange
      final api = AvatarTestApi()
          .givenTheAccountBought(ShopMother.avatar)
          .givenTheAccountChose(ShopMother.avatar);

      // Act
      await api.whenTheAvatarIsRead();

      // Assert
      api.thenTheAvatarIs(ShopMother.avatar);
    });

    test('should_show_no_avatar_when_the_chosen_one_is_not_owned', () async {
      // Arrange
      final api = AvatarTestApi().givenTheAccountChose(ShopMother.avatar);

      // Act
      await api.whenTheAvatarIsRead();

      // Assert
      api.thenTheAvatarIs(null);
    });

    test('should_not_show_the_account_avatar_when_the_guest_plays', () async {
      // Arrange
      final api = AvatarTestApi()
          .givenTheAccountBought(ShopMother.avatar)
          .givenTheAccountChose(ShopMother.avatar)
          .givenTheGuestPlays();

      // Act
      await api.whenTheAvatarIsRead();

      // Assert
      api
        ..thenTheAvatarIs(null)
        ..thenTheOwnedAvatarsAre([])
        ..thenTheAccountKeeps(ShopMother.avatar);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/shop/shop_state.dart';

import '../../support/shop_cubit_test_api.dart';

void main() {
  group('RN-TND-02', () {
    test(
      'should_list_the_items_on_sale_in_order_when_the_shop_opens',
      () async {
        // Arrange
        final shop = ShopCubitTestApi().givenTheBalanceIs(300);

        // Act
        await shop.whenTheShopIsOpened();

        // Assert: the retired theme is not listed.
        shop
          ..thenTheShopLists([
            ShopMother.hammer,
            ShopMother.bomb,
            ShopMother.theme,
            ShopMother.hammerPack,
            ShopMother.avatar,
          ])
          ..thenTheBalanceIs(300);
      },
    );
  });

  group('RN-ECO-40', () {
    test('should_show_the_new_balance_when_an_item_is_bought', () async {
      // Arrange
      final shop = ShopCubitTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemIsBought(ShopMother.theme);

      // Assert
      shop
        ..thenThePurchaseIsNotRejected()
        ..thenTheBalanceIs(180);
    });
  });

  group('RN-TND-12', () {
    test('should_mark_the_theme_as_owned_when_it_was_bought', () async {
      // Arrange
      final shop = ShopCubitTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemIsBought(ShopMother.theme);

      // Assert
      shop
        ..thenTheItemIsOwned(ShopMother.theme)
        ..thenTheItemIsNotOwned(ShopMother.avatar);
    });

    test('should_not_sell_the_theme_again_when_it_is_already_owned', () async {
      // Arrange
      final shop = ShopCubitTestApi()
          .givenTheBalanceIs(300)
          .givenTheAccountSpent([
            SpendEntryMother.purchase(ShopMother.theme, jars: 120),
          ]);

      // Act
      await shop.whenTheItemIsBought(ShopMother.theme);

      // Assert
      shop
        ..thenThePurchaseIsRejectedBecause(ShopRejection.alreadyOwned)
        ..thenTheBalanceIs(180);
    });
  });

  group('RN-ECO-22', () {
    test('should_say_it_cannot_pay_when_the_balance_is_not_enough', () async {
      // Arrange
      final shop = ShopCubitTestApi().givenTheBalanceIs(100);

      // Act
      await shop.whenTheItemIsBought(ShopMother.theme);

      // Assert
      shop
        ..thenThePurchaseIsRejectedBecause(ShopRejection.cannotPay)
        ..thenTheBalanceIs(100);
    });
  });

  group('RN-TND-03', () {
    test('should_say_it_is_not_sold_when_the_item_is_retired', () async {
      // Arrange
      final shop = ShopCubitTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemIsBought(ShopMother.retiredTheme);

      // Assert
      shop
        ..thenThePurchaseIsRejectedBecause(ShopRejection.retired)
        ..thenTheBalanceIs(300);
    });
  });

  group('RNF-35', () {
    test('should_show_nothing_when_the_history_cannot_be_read', () async {
      // Arrange
      final shop = ShopCubitTestApi().givenTheHistoryCannotBeRead();

      // Act
      await shop.whenTheShopIsOpened();

      // Assert
      shop.thenTheShopShowsNothing();
    });
  });
}

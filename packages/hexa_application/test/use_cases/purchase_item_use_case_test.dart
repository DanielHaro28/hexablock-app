import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('E-TND-1', () {
    test('should_sell_a_theme_only_once_when_it_is_bought_twice', () async {
      // Arrange
      final shop = PurchaseTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemsAreBought([ShopMother.theme, ShopMother.theme]);

      // Assert
      shop
        ..thenItIsRejectedWith('already-owned')
        ..thenTheBalanceIs(180)
        ..thenTheUnitsOf(ShopMother.theme, 1);
    });
  });

  group('E-TND-2', () {
    test('should_sell_a_pack_again_when_it_is_bought_twice', () async {
      // Arrange
      final shop = PurchaseTestApi()
          .givenTheBalanceIs(180)
          .givenTheShopSellsTheEyePack();

      // Act
      await shop.whenTheItemsAreBought([
        ShopMother.eyePack,
        ShopMother.eyePack,
      ]);

      // Assert
      shop
        ..thenNothingIsRejected()
        ..thenTheBalanceIs(100)
        ..thenTheUnitsOf(ShopMother.eye, 6);
    });
  });

  group('RN-TND-12', () {
    test('should_sell_an_avatar_only_once_when_it_is_bought_twice', () async {
      // Arrange
      final shop = PurchaseTestApi().givenTheBalanceIs(100);

      // Act
      await shop.whenTheItemsAreBought([ShopMother.avatar, ShopMother.avatar]);

      // Assert
      shop
        ..thenItIsRejectedWith('already-owned')
        ..thenTheBalanceIs(60);
    });
  });

  group('RN-TND-03', () {
    test('should_reject_the_purchase_when_the_item_is_retired', () async {
      // Arrange
      final shop = PurchaseTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemsAreBought([ShopMother.retiredTheme]);

      // Assert
      shop
        ..thenItIsRejectedWith('item-retired')
        ..thenTheBalanceIs(300);
    });

    test('should_reject_the_purchase_when_the_item_is_unknown', () async {
      // Arrange
      final shop = PurchaseTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemsAreBought(['theme-fantasma']);

      // Assert
      shop
        ..thenItIsRejectedWith('unknown-item')
        ..thenTheBalanceIs(300);
    });
  });

  group('RN-ECO-22', () {
    test('should_reject_the_purchase_when_the_balance_is_not_enough', () async {
      // Arrange
      final shop = PurchaseTestApi().givenTheBalanceIs(119);

      // Act
      await shop.whenTheItemsAreBought([ShopMother.theme]);

      // Assert
      shop
        ..thenItIsRejectedWith('cannot-pay')
        ..thenTheBalanceIs(119)
        ..thenTheUnitsOf(ShopMother.theme, 0);
    });

    test(
      'should_sell_the_item_when_the_balance_is_exactly_the_price',
      () async {
        // Arrange
        final shop = PurchaseTestApi().givenTheBalanceIs(120);

        // Act
        await shop.whenTheItemsAreBought([ShopMother.theme]);

        // Assert
        shop
          ..thenNothingIsRejected()
          ..thenTheBalanceIs(0);
      },
    );
  });

  group('RN-TND-11', () {
    test('should_keep_the_spend_to_send_when_the_purchase_is_made', () async {
      // Arrange: the local balance is all there is without a connection.
      final shop = PurchaseTestApi().givenTheBalanceIs(300);

      // Act
      await shop.whenTheItemsAreBought([ShopMother.theme]);

      // Assert
      await shop.thenTheSpendWaitsToBeSent();
    });
  });

  group('RN-TND-10', () {
    test('should_undo_the_unit_when_the_spend_cannot_be_written', () async {
      // Arrange
      final shop = PurchaseTestApi()
          .givenTheBalanceIs(300)
          .givenTheDeviceCannotWriteTheSpend();

      // Act
      await shop.whenTheItemsAreBought([ShopMother.theme]);

      // Assert
      shop
        ..thenItFailsAndTheUnitIsUndone()
        ..thenTheBalanceIs(300);
    });
  });
}

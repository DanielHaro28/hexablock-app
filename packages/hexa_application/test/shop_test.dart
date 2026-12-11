import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The catalog and its items are values (RN-TND-02), built directly with
/// [ShopMother] (D-176: no Testing API for values).
void main() {
  group('RN-TND-02', () {
    test('should_list_the_items_on_sale_in_their_order', () {
      // Arrange
      final catalog = ShopMother.catalog();

      // Act
      final ids = [for (final item in catalog.items) item.id];

      // Assert
      expect(ids, [
        ShopMother.hammer,
        ShopMother.bomb,
        ShopMother.theme,
        ShopMother.hammerPack,
        ShopMother.avatar,
      ]);
    });

    test('should_fail_when_two_items_share_an_id', () {
      // Arrange
      final items = [ShopMother.item('theme-a'), ShopMother.item('theme-a')];

      // Act
      ShopCatalog catalog() => ShopCatalog(items);

      // Assert
      expect(catalog, throwsArgumentError);
    });

    test('should_fail_when_a_pack_has_no_power', () {
      // Arrange
      const kind = ShopItemKind.pack;

      // Act
      ShopItem item() => ShopMother.item('pack-x', kind: kind, units: 3);

      // Assert
      expect(item, throwsArgumentError);
    });

    test('should_fail_when_a_theme_names_a_power', () {
      // Arrange
      const power = ShopMother.hammer;

      // Act
      ShopItem item() => ShopMother.item('theme-x', power: power);

      // Assert
      expect(item, throwsArgumentError);
    });

    test('should_fail_when_the_price_is_not_positive', () {
      // Arrange
      const price = 0;

      // Act
      ShopItem item() => ShopMother.item('theme-x', price: price);

      // Assert
      expect(item, throwsArgumentError);
    });
  });

  group('RN-TND-03', () {
    test('should_find_a_retired_item_when_it_is_looked_up_by_id', () {
      // Arrange
      final catalog = ShopMother.catalog();

      // Act
      final item = catalog.byId(ShopMother.retiredTheme);

      // Assert
      expect(item?.retired, isTrue);
    });

    test('should_not_list_a_retired_item_when_the_shop_is_shown', () {
      // Arrange
      final catalog = ShopMother.catalog();

      // Act
      final ids = catalog.items.map((item) => item.id);

      // Assert
      expect(ids, isNot(contains(ShopMother.retiredTheme)));
    });
  });

  group('RN-POD-11', () {
    test('should_give_the_price_of_one_use_when_the_power_is_sold_alone', () {
      // Arrange
      final catalog = ShopMother.catalog();

      // Act
      final price = catalog.priceOfPower(ShopMother.bomb);

      // Assert
      expect(price, 35);
    });

    test('should_give_no_price_when_the_power_is_not_sold_alone', () {
      // Arrange
      final catalog = ShopMother.catalog();

      // Act
      final price = catalog.priceOfPower(EconomyMother.broom);

      // Assert
      expect(price, isNull);
    });
  });

  group('RN-ECO-21', () {
    test('should_add_a_pack_to_its_power_when_it_is_counted', () {
      // Arrange
      final catalog = ShopMother.catalog();

      // Act
      final key = catalog.inventoryKeyOf(ShopMother.hammerPack);

      // Assert
      expect(key, ShopMother.hammer);
    });
  });
}

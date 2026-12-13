import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/shop/shop_state.dart';
import 'package:hexablock_app/frameworks/ui/screens/shop/shop_screen.dart';

import '../../../support/shop_view_driver.dart';

void main() {
  group('RN-TND-02', () {
    testWidgets('should_list_the_items_in_order_when_the_shop_opens', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 300);

      // Act
      await shop.whenItIsShown();

      // Assert: it opens on the powers, loose and in packs.
      shop.thenItListsTheItems([
        ShopMother.hammer,
        ShopMother.bomb,
        ShopMother.hammerPack,
      ]);
    });

    testWidgets('should_show_the_price_of_each_item_when_the_shop_opens', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300)
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenThePriceOfIs(ShopMother.theme, '120');
    });
  });

  group('D-286', () {
    testWidgets('should_list_only_the_themes_when_themes_is_chosen', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 300);

      // Act
      await shop.whenThePlayerChooses(ShopCategory.themes);

      // Assert: the retired theme is not listed.
      shop.thenItListsTheItems([ShopMother.theme]);
    });

    testWidgets('should_list_only_the_avatars_when_avatars_is_chosen', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 300);

      // Act
      await shop.whenThePlayerChooses(ShopCategory.avatars);

      // Assert
      shop.thenItListsTheItems([ShopMother.avatar]);
    });

    testWidgets('should_stay_on_the_themes_when_the_theme_is_bought', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300)
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenTheShopChanges(balance: 180, units: {ShopMother.theme: 1});

      // Assert
      shop.thenTheButtonOfSays(ShopMother.theme, 'Usar');
    });
  });

  group('D-291', () {
    testWidgets('should_draw_the_avatar_beside_it_when_avatars_is_chosen', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300)
          .givenThePlayerLooksAt(ShopCategory.avatars);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheThumbnailOfIs(
        ShopMother.avatar,
        'assets/avatars/abi-taza.svg',
      );
    });

    testWidgets('should_draw_the_power_beside_it_when_the_shop_opens', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 300);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheThumbnailOfIs(ShopMother.hammer, 'assets/powers/hammer.svg');
    });

    testWidgets('should_draw_the_power_of_the_pack_when_the_shop_opens', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 300);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheThumbnailOfIs(
        ShopMother.hammerPack,
        'assets/powers/hammer.svg',
      );
    });

    testWidgets('should_draw_nothing_beside_a_theme_when_themes_is_chosen', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300)
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheThumbnailOfIs(ShopMother.theme, null);
    });
  });

  group('RN-ECO-40', () {
    testWidgets('should_show_the_jar_counter_when_the_shop_opens', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 1234);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheJarCounterShows('1\u00a0234');
    });
  });

  group('RN-TND-10', () {
    testWidgets('should_ask_to_buy_when_the_player_taps_buy', (tester) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300)
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenThePlayerTapsTheButtonOf(ShopMother.theme);

      // Assert
      shop
        ..thenTheButtonOfSays(ShopMother.theme, 'Comprar')
        ..thenItAsked(['buy ${ShopMother.theme}']);
    });
  });

  group('RN-TND-12', () {
    testWidgets('should_offer_to_use_the_theme_when_it_is_already_owned', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, units: {ShopMother.theme: 1})
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenItIsShown();

      // Assert: it is not sold again.
      shop
        ..thenTheButtonOfSays(ShopMother.theme, 'Usar')
        ..thenTheButtonOfIsEnabled(ShopMother.theme);
    });

    testWidgets('should_ask_to_use_the_theme_when_use_is_tapped', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, units: {ShopMother.theme: 1})
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenThePlayerTapsTheButtonOf(ShopMother.theme);

      // Assert
      shop.thenItAsked(['use ${ShopMother.theme}']);
    });

    testWidgets('should_say_in_use_when_the_theme_is_the_one_in_use', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, units: {ShopMother.theme: 1})
          .givenTheItemInUseIs(ShopMother.theme)
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop
        ..thenTheButtonOfSays(ShopMother.theme, 'En uso')
        ..thenTheButtonOfIsDisabled(ShopMother.theme);
    });

    testWidgets('should_sell_the_pack_again_when_it_is_already_owned', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, units: {ShopMother.hammer: 3});

      // Act
      await shop.whenItIsShown();

      // Assert
      shop
        ..thenTheButtonOfSays(ShopMother.hammerPack, 'Comprar')
        ..thenTheButtonOfIsEnabled(ShopMother.hammerPack);
    });
  });

  group('RN-TND-20', () {
    testWidgets('should_say_so_when_the_theme_cannot_be_kept', (tester) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, units: {ShopMother.theme: 1})
          .givenTheChoiceCouldNotBeKept();

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheNoticeSays('No pudimos guardar el cambio. Prueba de nuevo.');
    });
  });

  group('RN-TND-21', () {
    testWidgets('should_ask_to_use_the_avatar_when_use_is_tapped', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, units: {ShopMother.avatar: 1})
          .givenThePlayerLooksAt(ShopCategory.avatars);

      // Act
      await shop.whenThePlayerTapsTheButtonOf(ShopMother.avatar);

      // Assert
      shop.thenItAsked(['use ${ShopMother.avatar}']);
    });
  });

  group('RN-ECO-22', () {
    testWidgets(
      'should_disable_buy_when_the_balance_does_not_reach_the_price',
      (tester) async {
        // Arrange
        final shop = ShopViewDriver(tester).givenTheShopShows(balance: 74);

        // Act
        await shop.whenItIsShown();

        // Assert: the pack costs 75, the hammer 30.
        shop
          ..thenTheButtonOfIsDisabled(ShopMother.hammerPack)
          ..thenTheButtonOfIsEnabled(ShopMother.hammer);
      },
    );

    testWidgets('should_say_it_cannot_pay_when_the_purchase_was_rejected', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 119, rejected: ShopRejection.cannotPay);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheNoticeSays('No te alcanza la miel para esto.');
    });
  });

  group('RN-TND-03', () {
    testWidgets('should_say_the_item_is_not_sold_when_it_is_retired', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300, rejected: ShopRejection.retired);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenTheNoticeSays('Este artículo ya no se vende');
    });

    testWidgets('should_say_nothing_when_the_purchase_was_not_rejected', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopShows(balance: 300);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop.thenThereIsNoNotice();
    });
  });

  group('RN-ECO-37', () {
    testWidgets('should_disable_every_purchase_when_playing_without_saving', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheShopShows(balance: 300)
          .givenThePlayerPlaysWithoutSaving();

      // Act
      await shop.whenThePlayerTapsTheButtonOf(ShopMother.hammer);

      // Assert
      shop
        ..thenTheButtonOfIsDisabled(ShopMother.hammer)
        ..thenTheNoticeSays(
          'Jugando sin guardar no puedes comprar: no se puede escribir el gasto.',
        )
        ..thenItAsked([]);
    });
  });

  group('RNF-35', () {
    testWidgets('should_offer_to_try_again_when_the_shop_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester).givenTheShopCannotBeRead();

      // Act
      await shop.whenThePlayerTapsTryAgain();

      // Assert
      shop
        ..thenTheScreenSays('No pudimos abrir la tienda.')
        ..thenItAsked(['retry']);
    });
  });

  group('RNF-50', () {
    testWidgets('should_write_the_texts_in_english_when_the_device_is', (
      tester,
    ) async {
      // Arrange
      final shop = ShopViewDriver(tester)
          .givenTheDeviceLanguageIs('en')
          .givenTheShopShows(balance: 300, rejected: ShopRejection.retired)
          .givenThePlayerLooksAt(ShopCategory.themes);

      // Act
      await shop.whenItIsShown();

      // Assert
      shop
        ..thenTheButtonOfSays(ShopMother.theme, 'Buy')
        ..thenTheNoticeSays('This item is no longer sold');
    });
  });
}

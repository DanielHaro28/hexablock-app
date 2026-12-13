import 'package:flutter_test/flutter_test.dart';

import '../../../support/power_bar_driver.dart';

/// The bar of the three powers of a game (POD-03, RN-POD-40, 41). It knows
/// no variant: it shows what it is given.
void main() {
  group('RN-POD-40', () {
    testWidgets('should_show_the_units_when_the_inventory_has_the_power', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)..givenThePower('a', units: 2);

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenTheUnitsOfAre('a', '2');
    });

    testWidgets('should_show_the_price_when_there_are_no_units', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)..givenThePower('a', price: 35);

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenItShows('35');
    });

    testWidgets('should_say_the_uses_left_when_shown', (tester) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', units: 1)
        ..givenTheUsesLeft(2);

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenItShows('Te quedan 2 usos');
    });
  });

  group('RN-POD-41', () {
    testWidgets('should_show_the_instruction_when_a_power_is_marked', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', units: 1)
        ..givenTheMarkedPower('a', 'Elige una celda para la bomba.');

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenItShows('Elige una celda para la bomba.');
    });

    testWidgets('should_say_that_the_power_is_marked_when_a_reader_is_on', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', units: 1)
        ..givenTheMarkedPower('a', 'Elige una celda para la bomba.');

      // Act
      await bar.whenItIsShown();

      // Assert
      await bar.thenAScreenReaderHearsAsMarked('a');
    });

    testWidgets(
      'should_ask_for_the_power_again_when_the_marked_one_is_tapped',
      (tester) async {
        // Arrange
        final bar = PowerBarDriver(tester)
          ..givenThePower('a', units: 1)
          ..givenTheMarkedPower('a', 'Elige una celda para la bomba.');

        // Act
        await bar.whenThePlayerTaps('a');

        // Assert: the screen cancels it without charging.
        bar.thenThePowersAskedAre(['a']);
      },
    );
  });

  group('RN-POD-11', () {
    testWidgets('should_ignore_the_tap_when_the_power_cannot_be_paid', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)..givenThePower('a', available: false);

      // Act
      await bar.whenThePlayerTaps('a');

      // Assert
      bar
        ..thenThePowersAskedAre([])
        ..thenTheShopIsOffered(true);
    });

    testWidgets('should_ask_for_the_shop_when_its_link_is_tapped', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)..givenThePower('a', available: false);

      // Act
      await bar.whenThePlayerTapsTheShopLink();

      // Assert
      bar.thenTheShopWasAsked(1);
    });

    testWidgets('should_not_offer_the_shop_when_every_power_can_be_used', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)..givenThePower('a', units: 1);

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenTheShopIsOffered(false);
    });
  });

  group('RN-POD-10', () {
    testWidgets('should_ignore_the_tap_and_explain_when_no_use_is_left', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', units: 5)
        ..givenTheUsesLeft(0);

      // Act
      await bar.whenThePlayerTaps('a');

      // Assert
      bar
        ..thenThePowersAskedAre([])
        ..thenItShows('Ya usaste los 3 poderes de esta partida.')
        ..thenTheShopIsOffered(false);
    });
  });

  group('RN-ECO-41', () {
    testWidgets('should_show_the_jar_counter_when_the_balance_is_negative', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', available: false)
        ..givenTheBalance(-20);

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenTheCounterShows(-20);
    });
  });

  group('RNF-50', () {
    testWidgets('should_speak_english_when_the_app_does', (tester) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', units: 1)
        ..givenTheUsesLeft(1)
        ..givenTheLanguageIs('en');

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenItShows('1 use left');
    });

    testWidgets('should_say_the_name_and_price_when_a_reader_is_on', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)..givenThePower('a', price: 35);

      // Act
      await bar.whenItIsShown();

      // Assert
      await bar.thenAScreenReaderReads('Bomba, cuesta 35 tarros de miel');
    });
  });

  group('RNF-51', () {
    testWidgets('should_fit_when_the_phone_is_narrow_and_the_text_large', (
      tester,
    ) async {
      // Arrange
      final bar = PowerBarDriver(tester)
        ..givenThePower('a', name: 'Bandeja nueva', units: 1)
        ..givenThePower('b', name: 'Intercambio', price: 25)
        ..givenThePower('c', name: 'Reloj de arena', available: false)
        ..givenTheBalance(1250)
        ..givenANarrowPhoneWithTextScale(2);

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenEverythingFits();
    });
  });
}

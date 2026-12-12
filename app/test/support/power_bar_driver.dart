import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_jar_counter.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_power_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The power bar as the player reads it (RN-POD-40, 41, D-176).
///
/// `given…` add the powers of a game and what the player has; without a
/// `given…` of uses, the three of the game are left.
final class PowerBarDriver extends ComponentDriver {
  /// A driver of the bar on the screen of [tester].
  PowerBarDriver(super.tester);

  final _powers = <PowerChoice>[];
  final _tapped = <String>[];
  int _shopOpened = 0;
  int _usesLeft = 3;
  int? _balance;
  String? _selected;
  String? _instruction;
  Locale _locale = const Locale('es');
  double _textScale = 1;

  /// The power [id], named [name], with [units] in the inventory, that costs
  /// [price] jars and can or cannot be used now.
  PowerBarDriver givenThePower(
    String id, {
    String name = 'Bomba',
    int units = 0,
    int price = 35,
    bool available = true,
  }) {
    _powers.add(
      PowerChoice(
        id: id,
        name: name,
        units: units,
        price: price,
        available: available,
      ),
    );
    return this;
  }

  /// [uses] of the three powers of the game are left (RN-POD-10).
  PowerBarDriver givenTheUsesLeft(int uses) {
    _usesLeft = uses;
    return this;
  }

  /// The profile has [jars] (RN-ECO-40).
  PowerBarDriver givenTheBalance(int jars) {
    _balance = jars;
    return this;
  }

  /// The power [id] waits for its target, with [instruction] (RN-POD-41).
  PowerBarDriver givenTheMarkedPower(String id, String instruction) {
    _selected = id;
    _instruction = instruction;
    return this;
  }

  /// The app speaks [code].
  PowerBarDriver givenTheLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// A phone 360 dp wide with the text at [scale] times its size.
  PowerBarDriver givenANarrowPhoneWithTextScale(double scale) {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(360 * 3, 740 * 3);
    addTearDown(tester.view.reset);
    _textScale = scale;
    return this;
  }

  @override
  Widget build() => Builder(
    builder: (context) => Localizations.override(
      context: context,
      locale: _locale,
      delegates: AppLocalizations.localizationsDelegates,
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(_textScale)),
          child: SingleChildScrollView(
            child: HexaPowerBar(
              powers: _powers,
              usesLeft: _usesLeft,
              maxUses: 3,
              balance: _balance,
              selectedId: _selected,
              instruction: _instruction,
              onPower: _tapped.add,
              onShop: () => _shopOpened++,
            ),
          ),
        ),
      ),
    ),
  );

  /// The player taps the power [id].
  Future<void> whenThePlayerTaps(String id) async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.powerButton(id)));
    await tester.pump();
  }

  /// The player taps the way to the shop.
  Future<void> whenThePlayerTapsTheShopLink() async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.powerShop));
    await tester.pump();
  }

  /// The bar shows [text].
  void thenItShows(String text) => expect(find.text(text), findsOneWidget);

  /// The button of [id] carries the [count] of units.
  void thenTheUnitsOfAre(String id, String count) => expect(
    find.descendant(
      of: find.byKey(ComponentKeys.powerButton(id)),
      matching: find.text(count),
    ),
    findsOneWidget,
  );

  /// The bar asked for these powers, in order.
  void thenThePowersAskedAre(List<String> ids) => expect(_tapped, ids);

  /// The bar asked for the shop [times] times.
  void thenTheShopWasAsked(int times) => expect(_shopOpened, times);

  /// The way to the shop is [shown].
  void thenTheShopIsOffered(bool shown) => expect(
    find.byKey(ComponentKeys.powerShop),
    shown ? findsOneWidget : findsNothing,
  );

  /// The counter shows [jars].
  void thenTheCounterShows(int jars) => expect(
    tester.widget<HexaJarCounter>(find.byType(HexaJarCounter)).balance,
    jars,
  );

  /// A screen reader reads [label].
  Future<void> thenAScreenReaderReads(Pattern label) => withScreenReader(() {
    expect(find.bySemanticsLabel(label), findsWidgets);
  });

  /// A screen reader hears the button of [id] as selected.
  Future<void> thenAScreenReaderHearsAsMarked(String id) =>
      withScreenReader(() {
        expect(
          tester.getSemantics(find.byKey(ComponentKeys.powerButton(id))),
          isSemantics(isButton: true, isSelected: true),
        );
      });

  /// Nothing overflows.
  void thenEverythingFits() => expect(tester.takeException(), isNull);
}

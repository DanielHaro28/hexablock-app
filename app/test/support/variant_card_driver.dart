import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_menu.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_variant_card.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The card of a game as the player sees and touches it.
final class VariantCardDriver extends ComponentDriver {
  /// A driver of a card titled «Hexa Lines», with short texts.
  VariantCardDriver(super.tester);

  static const _card = ValueKey<String>('variant-card-under-test');

  /// The title of the card.
  static const title = 'Hexa Lines';

  String _description = 'Completa líneas en 3 direcciones';
  HexaVariantCardFooter? _footer;
  double _width = 163;
  double _textScale = 1;
  bool _saved = false;
  final _actions = <String>[];

  /// The card describes the game with [description].
  VariantCardDriver givenTheDescription(String description) {
    _description = description;
    return this;
  }

  /// The footer says [text].
  VariantCardDriver givenTheFooter(String text) {
    _footer = HexaCardMeta(text);
    return this;
  }

  /// The game was never played: the footer is the badge [label].
  VariantCardDriver givenItIsNew(String label) {
    _footer = HexaCardNew(label);
    return this;
  }

  /// There is a saved game: the card continues it and its menu starts one.
  VariantCardDriver givenASavedGame() {
    _saved = true;
    _footer = const HexaCardMeta('Continuar', icon: HexaIconName.play);
    return this;
  }

  /// The card is [width] wide.
  VariantCardDriver givenAWidthOf(double width) {
    _width = width;
    return this;
  }

  /// The player reads at [scale] times the normal text size.
  VariantCardDriver givenATextScaleOf(double scale) {
    _textScale = scale;
    return this;
  }

  @override
  Widget build() => MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(_textScale)),
    child: _roomToSpare(
      child: SizedBox(
        width: _width,
        child: HexaVariantCard(
          key: _card,
          title: title,
          description: _description,
          artwork: 'assets/games/hexa-lines.svg',
          onTap: () => _actions.add('tap'),
          footer: _footer,
          menu: _saved
              ? HexaMenu(
                  label: 'Más opciones',
                  elevated: false,
                  align: HexaMenuAlign.start,
                  items: [
                    HexaMenuItem(
                      label: 'Nueva partida',
                      onSelected: () => _actions.add('new'),
                    ),
                  ],
                )
              : null,
        ),
      ),
    ),
  );

  /// Large texts scroll; otherwise the card sits in a parent that leaves it
  /// all the height of the screen, where it must not stretch.
  Widget _roomToSpare({required Widget child}) =>
      _textScale == 1 ? child : SingleChildScrollView(child: child);

  /// The player taps the card.
  Future<void> whenThePlayerTapsIt() async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.cardTitle));
    await tester.pumpAndSettle();
  }

  /// The player opens the menu and chooses its first action.
  Future<void> whenThePlayerChoosesTheFirstMenuAction() async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.menuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ComponentKeys.menuItem(0)));
    await tester.pumpAndSettle();
  }

  /// The card shows its title, description and [footer].
  void thenItShows({required String footer}) {
    expect(find.text(title), findsOneWidget);
    expect(find.text(_description), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(ComponentKeys.cardFooter),
        matching: find.text(footer),
      ),
      findsOneWidget,
    );
  }

  /// Only [actions] ran, in order: `tap` for the card, `new` for its menu.
  void thenTheActionsRunAre(List<String> actions) {
    expect(_actions, actions);
  }

  /// The card has exactly the minimum height of the design.
  void thenItHasTheMinimumHeight() {
    expect(_height, HexaVariantCard.minHeight);
  }

  /// The card grew past the minimum height to hold its footer, and nothing
  /// overflows.
  void thenItGrew() {
    expect(tester.takeException(), isNull);
    expect(_height, greaterThan(HexaVariantCard.minHeight));
    expect(
      tester.getRect(find.byKey(ComponentKeys.cardFooter)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(_card)).bottom),
    );
  }

  /// A screen reader hears one button that says the title and [footer].
  Future<void> thenItIsReadAsOneButtonWith(String footer) =>
      withScreenReader(() {
        final node = tester.getSemantics(find.byKey(ComponentKeys.cardTitle));
        expect(node.label, contains(title));
        expect(node.label, contains(footer));
        expect(node.flagsCollection.isButton, isTrue);
      });

  double get _height => tester.getSize(find.byKey(_card)).height;
}

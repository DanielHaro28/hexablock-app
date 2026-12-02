import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_menu.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// A «more» menu as the player opens and closes it.
final class MenuDriver extends ComponentDriver {
  /// A driver of a menu with one item, «Nueva partida».
  MenuDriver(super.tester);

  static const _label = 'Más opciones';
  static const _item = 'Nueva partida';
  static const _screen = Size(360, 640);

  bool _enabled = true;
  bool _opened = false;
  HexaMenuAlign _align = HexaMenuAlign.end;
  Alignment _position = Alignment.center;
  bool _narrow = false;
  int _chosen = 0;

  /// The item cannot be chosen.
  MenuDriver givenTheItemIsDisabled() {
    _enabled = false;
    return this;
  }

  /// The menu opens towards the end of the screen.
  MenuDriver givenItOpensTowardsTheEnd() {
    _align = HexaMenuAlign.start;
    return this;
  }

  /// The button is in the top right corner of a narrow screen.
  MenuDriver givenItIsAtTheRightEdge() {
    _position = Alignment.topRight;
    _narrow = true;
    return this;
  }

  /// The player already opened the menu.
  MenuDriver givenItIsOpen() {
    _opened = true;
    return this;
  }

  @override
  Widget build() => Align(
    alignment: _position,
    child: HexaMenu(
      label: _label,
      align: _align,
      items: [
        HexaMenuItem(
          label: _item,
          icon: HexaIconName.retry,
          onSelected: _enabled ? () => _chosen++ : null,
        ),
      ],
    ),
  );

  @override
  Future<void> show() async {
    if (_narrow) {
      await tester.binding.setSurfaceSize(_screen);
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await super.show();
    if (_opened) {
      _opened = false;
      await _tapButton();
    }
  }

  /// The player taps the «more» button.
  Future<void> whenThePlayerTapsTheButton() async {
    await show();
    await _tapButton();
  }

  /// The player chooses the item.
  Future<void> whenThePlayerChoosesTheItem() async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.menuItem(0)));
    await tester.pumpAndSettle();
  }

  /// The player taps a corner of the screen, away from the menu.
  Future<void> whenThePlayerTapsOutside() async {
    await show();
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  }

  /// The player presses Escape.
  Future<void> whenThePlayerPressesEscape() async {
    await show();
    await press(LogicalKeyboardKey.escape);
  }

  /// The player goes back with the system's button or gesture.
  Future<void> whenThePlayerGoesBack() async {
    await show();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// The item is on the display.
  void thenItIsOpen() {
    expect(find.text(_item), findsOneWidget);
  }

  /// The item is gone.
  void thenItIsClosed() {
    expect(find.text(_item), findsNothing);
  }

  /// The item was chosen [times] times.
  void thenTheItemWasChosen(int times) {
    expect(_chosen, times);
  }

  /// The whole item is inside the screen.
  void thenTheItemIsOnScreen() {
    final item = tester.getRect(find.text(_item));
    expect(item.left, greaterThanOrEqualTo(0));
    expect(item.right, lessThanOrEqualTo(_screen.width));
  }

  /// The menu grew from the button towards the start.
  void thenItGrewTowardsTheStart() {
    expect(_itemRect.right, lessThanOrEqualTo(_buttonRect.right));
  }

  /// The menu grew from the button towards the end.
  void thenItGrewTowardsTheEnd() {
    expect(_itemRect.left, greaterThanOrEqualTo(_buttonRect.left));
  }

  /// The item's text is drawn in `ink-soft`.
  void thenTheItemIsInkSoft() {
    final text = tester.element(find.text(_item));
    expect(DefaultTextStyle.of(text).style.color, HexaColors.crema.inkSoft);
  }

  /// A screen reader says that the menu is expanded, or collapsed.
  Future<void> thenTheButtonIsReadAs({required bool expanded}) =>
      withScreenReader(
        () => expect(
          tester.getSemantics(find.bySemanticsLabel(_label)),
          isSemantics(hasExpandedState: true, isExpanded: expanded),
        ),
      );

  Future<void> _tapButton() async {
    await tester.tap(find.byKey(ComponentKeys.menuButton));
    await tester.pumpAndSettle();
  }

  Rect get _itemRect => tester.getRect(find.byKey(ComponentKeys.menuItem(0)));

  Rect get _buttonRect => tester.getRect(find.byKey(ComponentKeys.menuButton));
}

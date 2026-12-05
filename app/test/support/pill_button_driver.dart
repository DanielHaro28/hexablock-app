import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_pill_button.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// A pill button as the player sees and touches it.
final class PillButtonDriver extends ComponentDriver {
  /// A driver of a primary button that says «Jugar».
  PillButtonDriver(super.tester);

  static const _button = ValueKey<String>('pill-button-under-test');
  static const _colors = HexaColors.crema;

  String _text = 'Jugar';
  HexaPillVariant _variant = HexaPillVariant.primary;
  HexaIconName? _icon;
  double _width = 342;
  bool _enabled = true;
  int _taps = 0;

  /// The button says [text].
  PillButtonDriver givenTheText(String text) {
    _text = text;
    return this;
  }

  /// The button is the secondary action.
  PillButtonDriver givenItIsSecondary() {
    _variant = HexaPillVariant.secondary;
    return this;
  }

  /// The button has an icon.
  PillButtonDriver givenAnIcon() {
    _icon = HexaIconName.play;
    return this;
  }

  /// There are at most [width] dp for the button.
  PillButtonDriver givenAWidthOf(double width) {
    _width = width;
    return this;
  }

  /// The button has no action.
  PillButtonDriver givenItIsDisabled() {
    _enabled = false;
    return this;
  }

  @override
  Widget build() => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: _width),
    child: HexaPillButton(
      key: _button,
      text: _text,
      variant: _variant,
      icon: _icon,
      onPressed: _enabled ? () => _taps++ : null,
    ),
  );

  /// The player taps the button.
  Future<void> whenThePlayerTapsIt() async {
    await show();
    await tester.tap(find.byKey(_button));
    await tester.pumpAndSettle();
  }

  /// The action ran [times] times.
  void thenItsActionRan(int times) {
    expect(_taps, times);
  }

  /// The button is at least as big as the design asks: 120×56.
  void thenItHasTheSmallestSizeOfTheDesign() {
    expect(tester.getSize(find.byKey(_button)), const Size(120, 56));
  }

  /// The text is whole, on more than one line, and the button grew.
  void thenItGrewWithItsText() {
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(_button)).height, greaterThan(56));
  }

  /// The fill is lilac.
  void thenItIsFilledWithPrimary() {
    expect(_decoration.color, _colors.primary);
  }

  /// The fill is peach.
  void thenItIsFilledWithSecondary() {
    expect(_decoration.color, _colors.secondary);
  }

  /// The fill is `bg` and the text is `ink-soft`.
  void thenItLooksDisabled() {
    expect(_decoration.color, _colors.bg);
    final text = tester.widget<Text>(find.text(_text));
    expect(text.style?.color, _colors.inkSoft);
  }

  /// It shows its icon.
  void thenItShowsItsIcon() {
    expect(find.byKey(ComponentKeys.icon), findsOneWidget);
  }

  /// A screen reader hears an enabled button that says its text.
  Future<void> thenItIsReadAsAnEnabledButton() => withScreenReader(
    () => expect(
      tester.getSemantics(find.bySemanticsLabel(_text)),
      matchesSemantics(
        label: _text,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    ),
  );

  BoxDecoration get _decoration {
    final surface = find.descendant(
      of: find.byKey(_button),
      matching: find.byKey(ComponentKeys.surface),
    );
    return tester.widget<DecoratedBox>(surface).decoration as BoxDecoration;
  }
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/theme/hexa_shadows.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_round_icon_button.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// A round icon button as the player sees and touches it, and with it the
/// states that every tappable component shares (`HexaTappable`).
final class RoundButtonDriver extends ComponentDriver {
  /// A driver of a button labelled «Deshacer».
  RoundButtonDriver(super.tester);

  static const _button = ValueKey<String>('round-button-under-test');
  static const _label = 'Deshacer';
  static const _colors = HexaColors.crema;

  bool _enabled = true;
  bool _compact = false;
  int? _badge;
  String? _badgeLabel;
  int _taps = 0;
  Offset _restingAt = Offset.zero;

  /// The button has no action.
  RoundButtonDriver givenItIsDisabled() {
    _enabled = false;
    return this;
  }

  /// The button has the size of a top bar.
  RoundButtonDriver givenItIsCompact() {
    _compact = true;
    return this;
  }

  /// The button counts [count], read aloud as [label].
  RoundButtonDriver givenABadge(int count, {required String label}) {
    _badge = count;
    _badgeLabel = label;
    return this;
  }

  @override
  Widget build() => HexaRoundIconButton(
    key: _button,
    icon: HexaIconName.undo,
    label: _label,
    onPressed: _enabled ? () => _taps++ : null,
    size: _compact
        ? HexaRoundIconButton.compactSize
        : const HexaRoundIconButton(
            icon: HexaIconName.undo,
            label: _label,
            onPressed: null,
          ).size,
    badge: _badge,
    badgeLabel: _badgeLabel,
  );

  /// The player taps the button.
  Future<void> whenThePlayerTapsIt() async {
    await show();
    await tester.tap(find.byKey(_button));
    await tester.pumpAndSettle();
  }

  /// The player puts a finger on the button and keeps it there.
  Future<void> whenThePlayerHoldsItDown() async {
    await show();
    _restingAt = tester.getTopLeft(_surface);
    final gesture = await tester.startGesture(tester.getCenter(_surface));
    addTearDown(gesture.up);
    await tester.pumpAndSettle();
  }

  /// The player reaches the button with the keyboard.
  Future<void> whenThePlayerFocusesItWithTab() async {
    await show();
    await press(LogicalKeyboardKey.tab);
  }

  /// The action ran [times] times.
  void thenItsActionRan(int times) {
    expect(_taps, times);
  }

  /// The button is [side] wide and high.
  void thenItMeasures(double side) {
    expect(tester.getSize(find.byKey(_button)), Size.square(side));
  }

  /// The icon is drawn in `ink-soft`.
  void thenItsIconIsInkSoft() {
    final icon = find.ancestor(
      of: find.byKey(ComponentKeys.icon),
      matching: find.byWidgetPredicate((widget) => widget is HexaIcon),
    );
    expect((tester.widget(icon) as HexaIcon).color, _colors.inkSoft);
  }

  /// The fill is `bg` with a dashed `ink-soft` border, and no shadow.
  void thenItLooksDisabled() {
    expect(_decoration.color, _colors.bg);
    expect(_decoration.boxShadow, isNull);
    expect(
      _surface,
      paints..path(color: _colors.inkSoft, style: PaintingStyle.stroke),
    );
  }

  /// It lost its outer shadow, shows the inner one and moved 2 dp down.
  void thenItLooksPressed() {
    expect(_decoration.boxShadow, isNull);
    expect(
      _surface,
      paints..path(color: HexaShadows.standard.pressed.first.color),
    );
    expect(tester.getTopLeft(_surface), _restingAt + const Offset(0, 2));
  }

  /// A 3 dp `ink` ring surrounds it.
  void thenItShowsTheFocusRing() {
    expect(
      find.byKey(_button),
      paints..something((method, arguments) {
        if (method != #drawRRect) return false;
        final paint = arguments[1] as Paint;
        return paint.style == PaintingStyle.stroke &&
            paint.strokeWidth == 3 &&
            paint.color.toARGB32() == _colors.ink.toARGB32();
      }),
    );
  }

  /// The badge shows [count].
  void thenTheBadgeShows(String count) {
    expect(
      find.descendant(
        of: find.byKey(ComponentKeys.badge),
        matching: find.text(count),
      ),
      findsOneWidget,
    );
  }

  /// A screen reader hears an enabled button with its label.
  Future<void> thenItIsReadAsAnEnabledButton() => withScreenReader(
    () => expect(
      tester.getSemantics(find.bySemanticsLabel(_label)),
      matchesSemantics(
        label: _label,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    ),
  );

  /// A screen reader hears a disabled button with its label.
  Future<void> thenItIsReadAsADisabledButton() => withScreenReader(
    () => expect(
      tester.getSemantics(find.bySemanticsLabel(_label)),
      matchesSemantics(label: _label, isButton: true, hasEnabledState: true),
    ),
  );

  /// A screen reader says [value] after the label.
  Future<void> thenTheBadgeIsRead(String value) => withScreenReader(
    () =>
        expect(tester.getSemantics(find.bySemanticsLabel(_label)).value, value),
  );

  Finder get _surface => find.descendant(
    of: find.byKey(_button),
    matching: find.byKey(ComponentKeys.surface),
  );

  BoxDecoration get _decoration =>
      (tester.widget(_surface) as DecoratedBox).decoration as BoxDecoration;
}

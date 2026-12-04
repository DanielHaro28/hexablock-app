import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_level_bubble.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The bubble of a level as the player sees and touches it.
final class LevelBubbleDriver extends ComponentDriver {
  /// A driver of the bubble of the level 4, available.
  LevelBubbleDriver(super.tester);

  static const _bubble = ValueKey<String>('level-bubble-under-test');
  static const _label = 'Nivel 4';
  static const _colors = HexaColors.crema;

  HexaLevelBubbleState _state = HexaLevelBubbleState.available;
  bool _selected = false;
  int _taps = 0;

  /// The level is locked.
  LevelBubbleDriver givenItIsLocked() {
    _state = HexaLevelBubbleState.locked;
    return this;
  }

  /// The level was completed.
  LevelBubbleDriver givenItIsDone() {
    _state = HexaLevelBubbleState.done;
    return this;
  }

  /// The level is the one to play.
  LevelBubbleDriver givenItIsSelected() {
    _selected = true;
    return this;
  }

  @override
  Widget build() => HexaLevelBubble(
    key: _bubble,
    level: 4,
    state: _state,
    label: _label,
    selected: _selected,
    onTap: () => _taps++,
  );

  /// The player taps the bubble.
  Future<void> whenThePlayerTapsIt() async {
    await show();
    await tester.tap(find.byKey(_bubble));
    await tester.pumpAndSettle();
  }

  /// The action ran [times] times.
  void thenItsActionRan(int times) {
    expect(_taps, times);
  }

  /// It is as big as the design asks (62×72), so a finger reaches it
  /// (RNF-51).
  void thenItHasTheDesignSize() {
    expect(tester.getSize(find.byKey(_bubble)), const Size(62, 72));
  }

  /// It is lilac with a 3 dp `ink` outline, and shows its number.
  void thenItLooksAvailable() {
    expect(_hexagon, _paintsAFill(_colors.primary, outlined: true));
    _thenItShowsItsNumber();
  }

  /// It is mint, with no outline, and shows its number.
  void thenItLooksDone() {
    expect(_hexagon, _paintsAFill(_colors.success));
    expect(_hexagon, isNot(_paintsAFill(_colors.success, outlined: true)));
    _thenItShowsItsNumber();
  }

  /// It is mint with the `ink` outline of the level to play.
  void thenItLooksDoneAndSelected() {
    expect(_hexagon, _paintsAFill(_colors.success, outlined: true));
  }

  /// It is `cell-locked` with a padlock instead of its number, and no
  /// outline.
  void thenItLooksLocked() {
    expect(_hexagon, _paintsAFill(_colors.cellLocked));
    expect(_hexagon, isNot(_paintsAFill(_colors.cellLocked, outlined: true)));
    expect(find.byKey(ComponentKeys.icon), findsOneWidget);
    expect(find.text('4'), findsNothing);
  }

  /// A screen reader hears a button with its label, and that it is the
  /// selected one only if [selected].
  Future<void> thenItIsReadAsAButton({required bool selected}) =>
      withScreenReader(
        () => expect(
          tester.getSemantics(find.bySemanticsLabel(_label)),
          matchesSemantics(
            label: _label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasSelectedState: true,
            isSelected: selected,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        ),
      );

  void _thenItShowsItsNumber() {
    expect(find.text('4'), findsOneWidget);
    expect(find.byKey(ComponentKeys.icon), findsNothing);
  }

  Finder get _hexagon => find.byKey(ComponentKeys.hexagon);

  PaintPattern _paintsAFill(Color fill, {bool outlined = false}) {
    final pattern = paints..path(color: fill, style: PaintingStyle.fill);
    if (outlined) {
      pattern.path(
        color: _colors.ink,
        style: PaintingStyle.stroke,
        strokeWidth: 3,
      );
    }
    return pattern;
  }
}

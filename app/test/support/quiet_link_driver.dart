import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_quiet_link.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// A quiet link of a sheet, «Volver al menú», as the player sees and
/// touches it (`victoria-sort`, `victoria-merge`).
final class QuietLinkDriver extends ComponentDriver {
  /// A driver of a link that says «Volver al menú».
  QuietLinkDriver(super.tester);

  static const _link = ValueKey<String>('quiet-link-under-test');
  static const _text = 'Volver al menú';

  int _taps = 0;
  Offset? _restingAt;

  @override
  Widget build() =>
      HexaQuietLink(key: _link, text: _text, onTap: () => _taps++);

  /// The player presses the link and keeps the finger on it.
  Future<void> whenThePlayerHoldsIt() async {
    await show();
    _restingAt = tester.getTopLeft(find.text(_text));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text(_text)),
    );
    addTearDown(gesture.up);
    await tester.pumpAndSettle();
  }

  /// The player reaches the link with the keyboard.
  Future<void> whenThePlayerFocusesItWithTab() async {
    await show();
    await press(LogicalKeyboardKey.tab);
  }

  /// The player reaches the link with the keyboard and presses enter.
  Future<void> whenThePlayerActivatesItWithTheKeyboard() async {
    await whenThePlayerFocusesItWithTab();
    await press(LogicalKeyboardKey.enter);
  }

  /// The action ran [times] times.
  void thenItsActionRan(int times) {
    expect(_taps, times);
  }

  /// Its text moved 2 dp down, as a pressed control does.
  void thenItLooksPressed() {
    expect(
      tester.getTopLeft(find.text(_text)),
      _restingAt! + const Offset(0, 2),
    );
  }

  /// A 3 dp `ink` ring surrounds it.
  void thenItShowsTheFocusRing() {
    expect(
      find.byKey(_link),
      paints..something((method, arguments) {
        if (method != #drawRRect) return false;
        final paint = arguments[1] as Paint;
        return paint.style == PaintingStyle.stroke &&
            paint.strokeWidth == 3 &&
            paint.color.toARGB32() == HexaColors.crema.ink.toARGB32();
      }),
    );
  }
}

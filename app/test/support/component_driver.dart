import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

/// What the drivers of the design system components share (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): one component centred in a themed Material app,
/// the way the screens use it.
///
/// A driver keeps what its `given…` describe and shows the component on the
/// first `when…`.
abstract base class ComponentDriver {
  /// A driver of a component on the screen of [tester].
  ComponentDriver(this.tester);

  /// The tester of the running test.
  final WidgetTester tester;

  bool _shown = false;

  /// The component, as the `given…` described it.
  Widget build();

  /// The component is on the display.
  Future<void> whenItIsShown() => show();

  /// Shows the component, once.
  Future<void> show() async {
    if (_shown) return;
    _shown = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: HexaTheme.crema(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: Center(child: build())),
      ),
    );
  }

  /// Presses [key] on the keyboard and lets the screen settle.
  Future<void> press(LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  /// Runs [check] with the semantics tree that a screen reader reads.
  Future<void> withScreenReader(void Function() check) async {
    final handle = tester.ensureSemantics();
    await tester.pump();
    check();
    handle.dispose();
  }
}

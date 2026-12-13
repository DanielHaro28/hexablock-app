import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shared mouse pointer helpers for widget tests (DRY, WEB-01).
extension MouseGestures on WidgetTester {
  /// Clicks at [location] using a mouse pointer.
  Future<void> clickWithMouse(Offset location) async {
    final gesture = await createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: location);
    addTearDown(gesture.removePointer);
    await gesture.down(location);
    await gesture.up();
    await pump();
  }

  /// Drags from [start] by [delta] using a mouse pointer.
  Future<void> dragWithMouse(Offset start, Offset delta) async {
    final gesture = await createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: start);
    addTearDown(gesture.removePointer);
    await gesture.down(start);
    await gesture.moveBy(delta);
    await gesture.up();
    await pump();
  }
}

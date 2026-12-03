import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

/// A wait that never ends unless the test lets it pass (D-56), so a time
/// limit measured with [IDelay] only runs out in the test that wants it,
/// and no test waits for real time.
final class HeldDelay implements IDelay {
  /// A wait that only ends once [passes] is `true`.
  HeldDelay();

  /// Whether every wait ends at once.
  bool passes = false;

  @override
  Future<void> wait(Duration duration) =>
      passes ? Future<void>.value() : Completer<void>().future;
}

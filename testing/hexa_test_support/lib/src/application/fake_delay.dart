import 'package:hexa_application/hexa_application.dart';

import '../engine/fake_clock.dart';

/// A wait that returns at once and moves [_clock] by what it waited (D-56),
/// so a retry takes time on the clock and no test waits for real time.
final class FakeDelay implements IDelay {
  /// A wait that moves [_clock].
  FakeDelay(this._clock);

  final FakeClock _clock;

  /// What was waited, oldest first.
  final List<Duration> waits = [];

  @override
  Future<void> wait(Duration duration) async {
    waits.add(duration);
    _clock.advance(duration);
  }
}

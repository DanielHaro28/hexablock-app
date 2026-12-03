import 'package:hexa_application/hexa_application.dart';

/// The wait of the device between two attempts of a use case that uses the
/// network (ARQ-03 §4, D-162): a timer of the Dart runtime.
final class SystemDelay implements IDelay {
  /// A wait on the device's timers.
  const SystemDelay();

  @override
  Future<void> wait(Duration duration) => Future<void>.delayed(duration);
}

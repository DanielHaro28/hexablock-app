/// Waits between two attempts of a use case that uses the network (ARQ-03
/// §4, D-162).
///
/// `RetryAspect` waits through this port and not with `Future.delayed`, so
/// the tests move a fake clock instead of waiting for real time. Its
/// adapter is `SystemDelay`, in the platform of the app.
abstract interface class IDelay {
  /// Completes once [duration] has passed.
  Future<void> wait(Duration duration);
}

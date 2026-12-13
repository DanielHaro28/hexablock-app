import 'package:hexa_application/hexa_application.dart';

/// How the start of the app goes (PRG-05): loading, failed or ready with [T],
/// what the app needs to open.
sealed class BootState<T> {
  const BootState({this.language});

  /// The language the player chose, once the device said it (RN-COM-110);
  /// `null` follows the device.
  final AppLanguage? language;
}

/// The device is being read.
final class BootLoading<T> extends BootState<T> {
  /// Reading, [progress] done out of 1.
  const BootLoading({this.progress = 0, super.language});

  /// How much is done, from 0 to 1.
  final double progress;
}

/// The device could not be read, or took too long.
final class BootFailed<T> extends BootState<T> {
  /// The read failed.
  const BootFailed({super.language});
}

/// The app can open with [value].
final class BootReady<T> extends BootState<T> {
  /// Ready with [value].
  const BootReady(this.value, {super.language});

  /// What the app opens with.
  final T value;
}

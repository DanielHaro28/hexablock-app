import 'package:hexa_application/hexa_application.dart';

/// What the settings screen shows.
final class SettingsState {
  /// The settings shown, and the [failure] of the last attempt, if any,
  /// with the change that could not be made.
  const SettingsState({
    this.settings = const Settings(),
    this.failure,
    this.failedChange,
  });

  /// What the player chose so far.
  final Settings settings;

  /// Why the last change did not work, or `null`; its text comes from the
  /// ARB files.
  final AppFailure? failure;

  /// The change that failed, so the screen says it next to its control, or
  /// `null`.
  final SettingsChange? failedChange;

  @override
  bool operator ==(Object other) =>
      other is SettingsState &&
      other.settings == settings &&
      other.failure == failure &&
      other.failedChange == failedChange;

  @override
  int get hashCode => Object.hash(settings, failure, failedChange);
}

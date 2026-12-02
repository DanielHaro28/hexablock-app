import 'package:hexa_application/hexa_application.dart';

/// What the settings screen shows.
final class SettingsState {
  /// The settings shown, and the [failure] of the last attempt, if any.
  const SettingsState({this.settings = const Settings(), this.failure});

  /// What the player chose so far.
  final Settings settings;

  /// Why the last read or change did not work, or `null`; its text comes
  /// from the ARB files.
  final AppFailure? failure;

  @override
  bool operator ==(Object other) =>
      other is SettingsState &&
      other.settings == settings &&
      other.failure == failure;

  @override
  int get hashCode => Object.hash(settings, failure);
}

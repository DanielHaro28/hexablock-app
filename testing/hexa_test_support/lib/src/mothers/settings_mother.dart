import 'package:hexa_application/hexa_application.dart';

/// Valid settings for the tests, built in one place (D-176; Khorikov,
/// p. 45).
abstract final class SettingsMother {
  /// A player who never chose anything: the app follows the device.
  static Settings untouched() => const Settings();

  /// A player who chose [language] (Spanish by default).
  static Settings inLanguage([AppLanguage language = AppLanguage.es]) =>
      Settings(language: language);
}

/// The languages of the app (RN-COM-110).
enum AppLanguage {
  /// Spanish.
  es,

  /// English.
  en;

  /// The language of a device whose language code is [code] (`es`, `en`,
  /// `fr`…): Spanish or English if the device uses one of them, English
  /// otherwise (RN-COM-110).
  static AppLanguage ofSystem(String? code) => fromCode(code) ?? AppLanguage.en;

  /// The language whose code is [code], or `null` if the app does not have
  /// it.
  static AppLanguage? fromCode(String? code) {
    for (final language in values) {
      if (language.name == code) return language;
    }
    return null;
  }
}

/// What the player chose in the settings (RF-02 to RF-04, ARQ-03 §4).
///
/// A value stays `null` while the player never chose it, so the app can
/// keep following the device until then.
final class Settings {
  /// The settings with the language [language] chosen, if any.
  const Settings({this.language});

  /// The language the player chose, or `null` if they never did.
  final AppLanguage? language;

  /// The language the app shows on a device whose language code is
  /// [systemLanguageCode]: the chosen one, or the device's (RN-COM-110).
  AppLanguage languageOn(String? systemLanguageCode) =>
      language ?? AppLanguage.ofSystem(systemLanguageCode);

  @override
  bool operator ==(Object other) =>
      other is Settings && other.language == language;

  @override
  int get hashCode => language.hashCode;

  @override
  String toString() => 'Settings(language: $language)';
}

/// One change the player makes in the settings.
sealed class SettingsChange {
  const SettingsChange();

  /// [settings] with this change made.
  Settings applyTo(Settings settings);
}

/// The player chooses [language] (RN-COM-110).
final class LanguageChange extends SettingsChange {
  /// A change to [language].
  const LanguageChange(this.language);

  /// The language chosen.
  final AppLanguage language;

  @override
  Settings applyTo(Settings settings) => Settings(language: language);

  @override
  bool operator ==(Object other) =>
      other is LanguageChange && other.language == language;

  @override
  int get hashCode => language.hashCode;
}

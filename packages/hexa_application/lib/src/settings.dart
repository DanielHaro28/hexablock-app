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
/// The language stays `null` while the player never chose it, so the app
/// can keep following the device until then. The sound effects and the
/// music are on until the player turns them off (RN-COM-111).
final class Settings {
  /// The settings with the language [language] chosen, if any, and the
  /// sounds the player hears.
  const Settings({
    this.language,
    this.soundEffectsOn = true,
    this.musicOn = true,
  });

  /// The language the player chose, or `null` if they never did.
  final AppLanguage? language;

  /// Whether the player hears the sound effects.
  final bool soundEffectsOn;

  /// Whether the player hears the music.
  final bool musicOn;

  /// These settings with the values given, and the rest as they are.
  Settings copyWith({
    AppLanguage? language,
    bool? soundEffectsOn,
    bool? musicOn,
  }) => Settings(
    language: language ?? this.language,
    soundEffectsOn: soundEffectsOn ?? this.soundEffectsOn,
    musicOn: musicOn ?? this.musicOn,
  );

  /// The language the app shows on a device whose language code is
  /// [systemLanguageCode]: the chosen one, or the device's (RN-COM-110).
  AppLanguage languageOn(String? systemLanguageCode) =>
      language ?? AppLanguage.ofSystem(systemLanguageCode);

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.language == language &&
      other.soundEffectsOn == soundEffectsOn &&
      other.musicOn == musicOn;

  @override
  int get hashCode => Object.hash(language, soundEffectsOn, musicOn);

  @override
  String toString() =>
      'Settings(language: $language, soundEffectsOn: $soundEffectsOn, '
      'musicOn: $musicOn)';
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
  Settings applyTo(Settings settings) => settings.copyWith(language: language);

  @override
  bool operator ==(Object other) =>
      other is LanguageChange && other.language == language;

  @override
  int get hashCode => language.hashCode;
}

/// The player turns the sound effects on or off (RN-COM-111).
final class SoundEffectsChange extends SettingsChange {
  /// A change that leaves the sound effects [on] or off.
  const SoundEffectsChange({required this.on});

  /// Whether they are heard after the change.
  final bool on;

  @override
  Settings applyTo(Settings settings) => settings.copyWith(soundEffectsOn: on);

  @override
  bool operator ==(Object other) =>
      other is SoundEffectsChange && other.on == on;

  @override
  int get hashCode => Object.hash(SoundEffectsChange, on);
}

/// The player turns the music on or off (RN-COM-111).
final class MusicChange extends SettingsChange {
  /// A change that leaves the music [on] or off.
  const MusicChange({required this.on});

  /// Whether it is heard after the change.
  final bool on;

  @override
  Settings applyTo(Settings settings) => settings.copyWith(musicOn: on);

  @override
  bool operator ==(Object other) => other is MusicChange && other.on == on;

  @override
  int get hashCode => Object.hash(MusicChange, on);
}

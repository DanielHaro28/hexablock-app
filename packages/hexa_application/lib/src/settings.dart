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
/// can keep following the device until then. The cell shape stays `null`
/// too, and the app plays with its default one (RN-TOP-30). The sound
/// effects and the music are on until the player turns them off
/// (RN-COM-111), and the tiles carry their symbol until the player hides it
/// (RN-COM-117).
final class Settings {
  /// The settings with the language [language] and the cell shape
  /// [cellShape] chosen, if any, the sounds the player hears and whether the
  /// tiles carry a symbol.
  const Settings({
    this.language,
    this.cellShape,
    this.soundEffectsOn = true,
    this.musicOn = true,
    this.tileSymbolsOn = true,
  });

  /// The language the player chose, or `null` if they never did.
  final AppLanguage? language;

  /// The id of the topology the player chose (`GridTopology.id`), or `null`
  /// if they never did.
  final String? cellShape;

  /// Whether the player hears the sound effects.
  final bool soundEffectsOn;

  /// Whether the player hears the music.
  final bool musicOn;

  /// Whether each tile color also shows its symbol (RNF-51).
  final bool tileSymbolsOn;

  /// These settings with the values given, and the rest as they are.
  Settings copyWith({
    AppLanguage? language,
    String? cellShape,
    bool? soundEffectsOn,
    bool? musicOn,
    bool? tileSymbolsOn,
  }) => Settings(
    language: language ?? this.language,
    cellShape: cellShape ?? this.cellShape,
    soundEffectsOn: soundEffectsOn ?? this.soundEffectsOn,
    musicOn: musicOn ?? this.musicOn,
    tileSymbolsOn: tileSymbolsOn ?? this.tileSymbolsOn,
  );

  /// The language the app shows on a device whose language code is
  /// [systemLanguageCode]: the chosen one, or the device's (RN-COM-110).
  AppLanguage languageOn(String? systemLanguageCode) =>
      language ?? AppLanguage.ofSystem(systemLanguageCode);

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.language == language &&
      other.cellShape == cellShape &&
      other.soundEffectsOn == soundEffectsOn &&
      other.musicOn == musicOn &&
      other.tileSymbolsOn == tileSymbolsOn;

  @override
  int get hashCode =>
      Object.hash(language, cellShape, soundEffectsOn, musicOn, tileSymbolsOn);

  @override
  String toString() =>
      'Settings(language: $language, cellShape: $cellShape, '
      'soundEffectsOn: $soundEffectsOn, musicOn: $musicOn, '
      'tileSymbolsOn: $tileSymbolsOn)';
}

/// The cell shape to play with, and whether the player can change it now.
final class CellShapeChoice {
  /// The shape [id], which cannot change while [locked].
  const CellShapeChoice(this.id, {required this.locked});

  /// The id of the topology, or `null` while the player never chose one.
  final String? id;

  /// Whether a game in progress or paused keeps it as it is (RN-TOP-31).
  final bool locked;

  @override
  bool operator ==(Object other) =>
      other is CellShapeChoice && other.id == id && other.locked == locked;

  @override
  int get hashCode => Object.hash(id, locked);

  @override
  String toString() => 'CellShapeChoice($id, locked: $locked)';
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

/// The player shows the symbols on the tiles or hides them (RN-COM-117).
final class TileSymbolsChange extends SettingsChange {
  /// A change that leaves the symbols [on] or off.
  const TileSymbolsChange({required this.on});

  /// Whether they are drawn after the change.
  final bool on;

  @override
  Settings applyTo(Settings settings) => settings.copyWith(tileSymbolsOn: on);

  @override
  bool operator ==(Object other) =>
      other is TileSymbolsChange && other.on == on;

  @override
  int get hashCode => Object.hash(TileSymbolsChange, on);
}

/// The player chooses the cell shape [shape] (RN-TOP-30).
final class CellShapeChange extends SettingsChange {
  /// A change to [shape].
  const CellShapeChange(this.shape);

  /// The id of the topology chosen.
  final String shape;

  @override
  Settings applyTo(Settings settings) => settings.copyWith(cellShape: shape);

  @override
  bool operator ==(Object other) =>
      other is CellShapeChange && other.shape == shape;

  @override
  int get hashCode => Object.hash(CellShapeChange, shape);
}

import 'package:hexa_application/hexa_application.dart';

/// Valid settings for the tests, built in one place (D-176; Khorikov,
/// p. 45).
abstract final class SettingsMother {
  /// A player who never chose anything: the app follows the device.
  static Settings untouched() => const Settings();

  /// A player who chose [language] (Spanish by default).
  static Settings inLanguage([AppLanguage language = AppLanguage.es]) =>
      Settings(language: language);

  /// A player who chose the cell shape [shape].
  static Settings withCellShape(String shape) => Settings(cellShape: shape);

  /// A player who chose which sounds to hear (both on by default), and
  /// [language] if any.
  static Settings withAudio({
    bool soundEffectsOn = true,
    bool musicOn = true,
    AppLanguage? language,
  }) => Settings(
    language: language,
    soundEffectsOn: soundEffectsOn,
    musicOn: musicOn,
  );

  /// A player who chose to see the symbols on the tiles, or not (hidden by
  /// default, since shown is what an untouched player has).
  static Settings withTileSymbols({bool on = false}) =>
      Settings(tileSymbolsOn: on);
}

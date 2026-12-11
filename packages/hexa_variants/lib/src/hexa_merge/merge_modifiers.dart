/// The thresholds and chances of the Hexa Merge modifiers (RN-HM-100 to
/// 103), read from the configuration (RN-COM-04, RN-MOD-03).
///
/// A game without them (`MergeConfig.modifiers` is `null`) never shows a
/// modifier and draws from its generator exactly as before.
final class MergeModifiers {
  /// The modifiers with their thresholds and chances.
  ///
  /// Throws an [ArgumentError] if a chance is not a percentage, a threshold
  /// is not positive, the stones are negative, a tile sleeps for no slide
  /// or the flower does not multiply, so a bad configuration fails where
  /// the factory is registered.
  MergeModifiers({
    required this.stoneFromTile,
    required this.maxStones,
    required this.stoneChance,
    required this.sleepFromTile,
    required this.sleepChance,
    required this.sleepSlides,
    required this.flowerFromScore,
    required this.flowerMultiplier,
  }) {
    for (final (name, percent) in [
      ('stoneChance', stoneChance),
      ('sleepChance', sleepChance),
    ]) {
      if (percent < 0 || percent > 100) {
        throw ArgumentError.value(percent, name, 'must be from 0 to 100');
      }
    }
    for (final (name, value) in [
      ('stoneFromTile', stoneFromTile),
      ('sleepFromTile', sleepFromTile),
      ('flowerFromScore', flowerFromScore),
      ('sleepSlides', sleepSlides),
    ]) {
      if (value <= 0) throw ArgumentError.value(value, name, 'must be > 0');
    }
    if (maxStones < 0) {
      throw ArgumentError.value(maxStones, 'maxStones', 'must not be < 0');
    }
    if (flowerMultiplier < 2) {
      throw ArgumentError.value(flowerMultiplier, 'flowerMultiplier', '< 2');
    }
  }

  /// A stone may appear once a tile of at least this value was on the
  /// board (256, RN-HM-100).
  final int stoneFromTile;

  /// The most stones a board has (2, RN-HM-101).
  final int maxStones;

  /// The chance of a stone after each new tile, in percent (10, RN-HM-101).
  final int stoneChance;

  /// A new tile may be born asleep once a tile of at least this value was
  /// on the board (128, RN-HM-100).
  final int sleepFromTile;

  /// The chance of a new tile being born asleep, in percent (10,
  /// RN-HM-102).
  final int sleepChance;

  /// How many valid slides a tile sleeps (3, RN-HM-102).
  final int sleepSlides;

  /// The flower may appear from this score on (2 000, RN-HM-100).
  final int flowerFromScore;

  /// How many times its points a merge on the flower scores (×2,
  /// RN-HM-103).
  final int flowerMultiplier;
}

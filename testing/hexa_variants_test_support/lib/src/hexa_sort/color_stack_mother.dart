import 'package:hexa_variants/hexa_variants.dart';

/// Valid Hexa Sort stacks for the tests, written in the notation of
/// 02-RN-HEXA-SORT (D-176; Khorikov, p. 45).
///
/// A stack is a string of letters from bottom to top, as the examples write
/// it: `GRR` is green at the bottom, then red, then red on top (RN-HS-01).
abstract final class ColorStackMother {
  /// Red.
  static const red = TileColor('red');

  /// Green.
  static const green = TileColor('green');

  /// Blue.
  static const blue = TileColor('blue');

  /// Yellow.
  static const yellow = TileColor('yellow');

  /// Purple.
  static const purple = TileColor('purple');

  /// The color of each letter of the notation.
  static const _byLetter = {
    'R': red,
    'G': green,
    'B': blue,
    'Y': yellow,
    'P': purple,
  };

  /// The stack written as [notation], from bottom to top (`GRR`).
  ///
  /// Throws an [ArgumentError] for a letter that is not R, G, B, Y or P.
  static ColorStack of(String notation) => ColorStack([
    for (final letter in notation.split(''))
      _byLetter[letter] ??
          (throw ArgumentError.value(letter, 'notation', 'not R, G, B, Y, P')),
  ]);

  /// A stack of [count] tiles of [color].
  static ColorStack tower(TileColor color, int count) =>
      ColorStack(List.filled(count, color));
}

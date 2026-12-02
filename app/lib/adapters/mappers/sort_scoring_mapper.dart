import 'package:hexa_variants/hexa_variants.dart';

/// Reads the scoring values of Hexa Sort from
/// `assets/config/hexa-sort.json` (RNF-11, D-191): its `scoring` section,
/// shared by every cell shape and every level (RN-HS-60; 1 and 100 in
/// D-12).
///
/// A section that does not have this shape fails with a
/// [FormatException], and a value out of range with the [ArgumentError] of
/// the domain, so a bad configuration fails when the game opens and not in
/// the middle of it. Its errors name no value, as the level mappers'
/// (SEC-MOB-06).
final class SortScoringMapper {
  /// The mapper.
  const SortScoringMapper();

  /// The scoring values in [json].
  SortScoringConfig scoringOf(Map<String, Object?> json) =>
      switch (json['scoring']) {
        {
          'pointsPerTile': final int pointsPerTile,
          'pointsPerGoal': final int pointsPerGoal,
        } =>
          SortScoringConfig(
            pointsPerTile: pointsPerTile,
            pointsPerGoal: pointsPerGoal,
          ),
        _ => throw const FormatException('malformed scoring'),
      };
}

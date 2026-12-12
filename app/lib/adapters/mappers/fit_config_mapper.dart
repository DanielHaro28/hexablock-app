/// Reads the values of Hexa Fit from `assets/config/hexa-fit.json`
/// (RN-COM-04): the `powers` section, which has the seconds the Hourglass
/// stops the time (RN-HF-92).
///
/// A section that does not have this shape, or a duration that is not a
/// whole number of seconds above zero, fails with a [FormatException] that
/// names no value, so a bad configuration fails when the app starts and not
/// in the middle of a game.
final class FitConfigMapper {
  /// The mapper.
  const FitConfigMapper();

  /// How long the Hourglass stops the time (RN-HF-92).
  Duration hourglassDurationOf(Map<String, Object?> json) =>
      switch (json['powers']) {
        {'hourglassSeconds': final int seconds} when seconds > 0 => Duration(
          seconds: seconds,
        ),
        _ => throw const FormatException('malformed powers'),
      };
}

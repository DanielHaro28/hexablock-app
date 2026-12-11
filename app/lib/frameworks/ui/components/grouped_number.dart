import '../../l10n/app_localizations.dart';

/// A score, a record or a number of moves as the design system writes it,
/// with its thousands grouped in the language of [texts] («12 850» in
/// Spanish, «12,850» in English).
String scoreText(AppLocalizations texts, int value) =>
    groupedNumber(value, texts.homeNumberGroupSeparator);

/// [value] with its thousands grouped by [separator] («12 850»).
String groupedNumber(int value, String separator) {
  if (value < 0) return '-${groupedNumber(-value, separator)}';
  final digits = '$value';
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

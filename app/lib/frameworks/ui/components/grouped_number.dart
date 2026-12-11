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

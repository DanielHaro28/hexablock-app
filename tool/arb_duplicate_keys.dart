// Finds keys that an ARB file repeats at its top level (#284).
//
// `jsonDecode` keeps the last value of a repeated key and drops the others
// without a warning, so the check reads the source text instead.

/// A top-level key that appears again in an ARB file.
typedef DuplicateArbKey = ({String key, int line, int firstLine});

/// The top-level keys of the JSON object in [source] that repeat an earlier
/// key, with the 1-based line of the repetition and of the first appearance.
/// Keys of nested objects (the `@key` metadata) are not compared. Keys are
/// compared as written, so `"a"` and `"a"` count as different ones, which
/// no ARB of the app does.
List<DuplicateArbKey> duplicateArbKeys(String source) {
  final firstLines = <String, int>{};
  final duplicates = <DuplicateArbKey>[];
  var depth = 0;
  var line = 1;
  var i = 0;
  while (i < source.length) {
    final char = source[i];
    if (char == '\n') line++;
    if (char == '{' || char == '[') depth++;
    if (char == '}' || char == ']') depth--;
    if (char != '"') {
      i++;
      continue;
    }
    final start = line;
    final key = StringBuffer();
    i++;
    while (i < source.length && source[i] != '"') {
      if (source[i] == r'\' && i + 1 < source.length) {
        key.write(source[i]);
        i++;
      }
      if (source[i] == '\n') line++;
      key.write(source[i]);
      i++;
    }
    i++;
    if (depth == 1 && _isFollowedByColon(source, i)) {
      final name = key.toString();
      final first = firstLines[name];
      if (first == null) {
        firstLines[name] = start;
      } else {
        duplicates.add((key: name, line: start, firstLine: first));
      }
    }
  }
  return duplicates;
}

bool _isFollowedByColon(String source, int from) {
  for (var i = from; i < source.length; i++) {
    final char = source[i];
    if (char == ':') return true;
    if (char.trim().isNotEmpty) return false;
  }
  return false;
}

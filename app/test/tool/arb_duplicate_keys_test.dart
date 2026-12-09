import 'package:flutter_test/flutter_test.dart';

// The check runs from tool/ in the CI; its test lives here because the app
// tests are the ones the CI runs with Flutter (#284).
import '../../../tool/arb_duplicate_keys.dart';

void main() {
  group('T-25', () {
    test('should_report_the_repeated_key_and_its_lines_when_an_arb_repeats_'
        'it', () {
      // Arrange
      const arb = '''
{
  "@@locale": "es",
  "backToMenuAction": "Volver al menú",
  "playAction": "Jugar",
  "backToMenuAction": "Ir al menú"
}
''';

      // Act
      final duplicates = duplicateArbKeys(arb);

      // Assert
      expect(duplicates, [(key: 'backToMenuAction', line: 5, firstLine: 3)]);
    });

    test('should_report_nothing_when_only_the_metadata_repeats_a_nested_'
        'key', () {
      // Arrange
      const arb = r'''
{
  "scoreLabel": "Puntaje: {score}",
  "@scoreLabel": {"description": "Score", "placeholders": {"score": {}}},
  "movesLabel": "Movimientos \"{moves}\"",
  "@movesLabel": {"description": "Moves", "placeholders": {"moves": {}}}
}
''';

      // Act
      final duplicates = duplicateArbKeys(arb);

      // Assert
      expect(duplicates, isEmpty);
    });

    test('should_report_the_repeated_key_when_brackets_and_backslashes_come_'
        'before_it', () {
      // Arrange
      const arb = r'''
{
  "pathLabel": "C:\\levels\\",
  "@pathLabel": {"description": "Path {not a placeholder} [x]"},
  "hintLabel": "Use {braces} and [brackets]",
  "pathLabel": "D:\\"
}
''';

      // Act
      final duplicates = duplicateArbKeys(arb);

      // Assert
      expect(duplicates, [(key: 'pathLabel', line: 5, firstLine: 2)]);
    });

    test('should_report_a_repeated_metadata_key_when_an_arb_repeats_it', () {
      // Arrange
      const arb = '''
{
  "playAction": "Jugar",
  "@playAction": {"description": "Play"},
  "@playAction": {"description": "Play again"}
}
''';

      // Act
      final duplicates = duplicateArbKeys(arb);

      // Assert
      expect(duplicates, [(key: '@playAction', line: 4, firstLine: 3)]);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_preview.dart';

void main() {
  final extra = LinesExtraVisual(
    tray: const [],
    flowers: const {},
    wax: const {},
    ice: const {},
  );
  const red = LinesColorVisual('red');

  group('HL-02', () {
    test('should_take_the_cells_and_color_of_the_piece_when_it_is_valid', () {
      // Arrange
      final preview = MovePreviewViewModel(
        move: LinesPreviewVisual(cells: const ['[0,0]', '[1,0]'], color: red),
      );

      // Act
      final drawn = linesPreviewOf(extra, preview);

      // Assert
      expect(drawn?.cells, ['[0,0]', '[1,0]']);
      expect(drawn?.content, red);
      expect(drawn?.valid, isTrue);
    });

    test('should_be_invalid_when_the_check_gives_a_reason', () {
      // Arrange
      final preview = MovePreviewViewModel(
        move: LinesPreviewVisual(cells: const ['[0,0]', '[1,0]'], color: red),
        rejection: RejectionViewModel('invalid'),
      );

      // Act
      final drawn = linesPreviewOf(extra, preview);

      // Assert
      expect(drawn?.valid, isFalse);
    });

    test('should_draw_nothing_when_no_cell_is_on_the_board', () {
      // Arrange
      final preview = MovePreviewViewModel(
        move: LinesPreviewVisual(cells: const [], color: red),
      );

      // Act
      final drawn = linesPreviewOf(extra, preview);

      // Assert
      expect(drawn, isNull);
    });
  });
}

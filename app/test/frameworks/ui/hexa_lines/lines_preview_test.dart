import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_preview.dart';

/// What the board draws for the preview of a move is a pure function of the
/// state and the preview, so it is called directly, with the states of
/// [LinesStateMother] (D-176: no Testing API for pure functions).
void main() {
  final domino = LinesPieceMother.domino();

  group('HL-02', () {
    test('should_take_the_cells_and_color_of_the_piece_when_it_is_valid', () {
      // Arrange
      final state = LinesStateMother.state(tray: [domino, null, null]);
      const preview = MovePreviewViewModel(
        move: PlacePiece(0, HexCoord(0, 0)),
      );

      // Act
      final drawn = linesPreviewOf(state, preview);

      // Assert
      expect(drawn?.cells, {const HexCoord(0, 0), const HexCoord(1, 0)});
      expect(drawn?.content, domino.color);
      expect(drawn?.valid, isTrue);
    });

    test('should_be_invalid_when_the_check_gives_a_reason', () {
      // Arrange
      final state = LinesStateMother.state(tray: [domino, null, null]);
      final preview = MovePreviewViewModel(
        move: const PlacePiece(0, HexCoord(0, 0)),
        rejection: RejectionViewModel('invalid'),
      );

      // Act
      final drawn = linesPreviewOf(state, preview);

      // Assert
      expect(drawn?.valid, isFalse);
    });

    test('should_draw_nothing_when_the_slot_is_empty', () {
      // Arrange
      final state = LinesStateMother.state(tray: [null, domino, null]);
      const preview = MovePreviewViewModel(
        move: PlacePiece(0, HexCoord(0, 0)),
      );

      // Act
      final drawn = linesPreviewOf(state, preview);

      // Assert
      expect(drawn, isNull);
    });

    test('should_draw_nothing_when_the_slot_does_not_exist', () {
      // Arrange
      final state = LinesStateMother.state(tray: [domino, null, null]);
      const preview = MovePreviewViewModel(
        move: PlacePiece(3, HexCoord(0, 0)),
      );

      // Act
      final drawn = linesPreviewOf(state, preview);

      // Assert
      expect(drawn, isNull);
    });

    test('should_draw_nothing_when_no_cell_is_on_the_board', () {
      // Arrange
      final state = LinesStateMother.state(tray: [domino, null, null]);
      const preview = MovePreviewViewModel(
        move: PlacePiece(0, HexCoord(5, 0)),
      );

      // Act
      final drawn = linesPreviewOf(state, preview);

      // Assert
      expect(drawn, isNull);
    });
  });
}

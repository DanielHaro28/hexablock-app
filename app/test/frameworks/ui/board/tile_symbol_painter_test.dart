import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/board/tile_symbol_painter.dart';

import '../../../support/tile_symbol_test_api.dart';

void main() {
  /// The colors of the contract, in the order of the design's symbols.
  const colors = [
    'pink',
    'blue',
    'yellow',
    'orange',
    'teal',
    'purple',
    'green',
    'red',
  ];

  group('RNF-51', () {
    test('should_give_each_color_its_symbol_when_the_design_names_one', () {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      api.whenAskingTheSymbolsOf(colors);

      // Assert
      api
        ..thenTheSymbolIs('pink', TileSymbol.circle)
        ..thenTheSymbolIs('blue', TileSymbol.drop)
        ..thenTheSymbolIs('yellow', TileSymbol.star)
        ..thenTheSymbolIs('orange', TileSymbol.triangle)
        ..thenTheSymbolIs('teal', TileSymbol.leaf)
        ..thenTheSymbolIs('purple', TileSymbol.rhombus)
        ..thenTheSymbolIs('green', TileSymbol.square)
        ..thenTheSymbolIs('red', TileSymbol.flower);
    });

    test('should_have_a_symbol_for_every_color_a_level_may_name', () {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      api.whenAskingTheSymbolsOfTheContractColors();

      // Assert
      api.thenEveryColorHasItsOwnSymbol();
    });

    test('should_draw_eight_different_shapes_when_the_colors_differ', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingTheSymbolsOf(colors);

      // Assert
      api.thenEverySymbolLooksDifferent();
    });

    test('should_draw_nothing_when_the_color_is_unknown', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingTheSymbolsOf(['black']);

      // Assert
      api.thenNothingIsDrawn();
    });

    test('should_show_a_symbol_when_a_lines_cell_is_filled', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingALinesCell('teal');

      // Assert
      api.thenTheCellShowsASymbol();
    });

    test('should_stay_plain_when_a_lines_cell_is_empty', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingALinesCell(null);

      // Assert
      api.thenTheCellIsPlain();
    });

    test('should_show_a_symbol_when_a_piece_covers_a_fit_cell', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingAFitCell('purple');

      // Assert
      api.thenTheCellShowsASymbol();
    });

    test('should_stay_plain_when_a_fit_cell_is_empty', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingAFitCell(null);

      // Assert
      api.thenTheCellIsPlain();
    });

    test('should_show_a_symbol_when_a_sort_stack_is_on_the_board', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingASortStack('yellow');

      // Assert
      api.thenTheStackShowsASymbol();
    });

    test('should_show_a_symbol_when_a_sort_stack_is_drawn_flat', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingAFlatSortStack('orange');

      // Assert
      api.thenTheStackShowsASymbol();
    });

    test('should_show_a_symbol_when_a_sort_tile_is_flying', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingAFlyingSortTile('blue');

      // Assert
      api.thenTheAnimatedTileShowsASymbol();
    });

    test('should_show_a_symbol_when_a_sort_goal_is_leaving', () async {
      // Arrange
      final api = TileSymbolTestApi();

      // Act
      await api.whenDrawingACompletedSortGoal('red');

      // Assert
      api.thenTheAnimatedTileShowsASymbol();
    });
  });

  group('RN-COM-117', () {
    test('should_leave_a_lines_cell_plain_when_symbols_are_hidden', () async {
      // Arrange
      final api = TileSymbolTestApi().givenTheSymbolsAreHidden();

      // Act
      await api.whenDrawingALinesCell('teal');

      // Assert
      api.thenTheCellIsPlain();
    });

    test('should_leave_a_fit_cell_plain_when_symbols_are_hidden', () async {
      // Arrange
      final api = TileSymbolTestApi().givenTheSymbolsAreHidden();

      // Act
      await api.whenDrawingAFitCell('purple');

      // Assert
      api.thenTheCellIsPlain();
    });

    test('should_leave_a_sort_stack_plain_when_symbols_are_hidden', () async {
      // Arrange
      final api = TileSymbolTestApi().givenTheSymbolsAreHidden();

      // Act
      await api.whenDrawingASortStack('yellow');

      // Assert
      api.thenTheStackShowsNoSymbol();
    });
  });
}

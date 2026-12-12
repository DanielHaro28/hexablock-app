import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/app_colors.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';

void main() {
  group('D-131', () {
    test('should_use_the_design_pastels_when_a_piece_color_is_named', () {
      // Arrange
      const names = [
        'red',
        'orange',
        'yellow',
        'green',
        'teal',
        'blue',
        'purple',
        'pink',
      ];
      const colors = HexaColors.crema;

      // Act
      final pieces = names.map((name) => AppColors.piece(colors, name));

      // Assert
      expect(pieces, [
        colors.coral,
        colors.peach,
        colors.butter,
        colors.sage,
        colors.mint,
        colors.sky,
        colors.lilac,
        colors.rose,
      ]);
    });
  });
}

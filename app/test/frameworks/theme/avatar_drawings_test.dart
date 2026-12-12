import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/avatar_drawings.dart';

void main() {
  group('RN-TND-04', () {
    test('should_have_a_drawing_for_every_avatar_look_of_the_app', () {
      // Arrange
      const looks = avatarLooks;

      // Act
      final drawn = avatarAssets.keys.toSet();

      // Assert
      expect(drawn, looks);
    });
  });
}

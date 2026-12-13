import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/avatar_drawings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RN-TND-04', () {
    test('should_have_a_drawing_for_every_avatar_look_of_the_app', () {
      // Arrange
      const looks = avatarLooks;

      // Act
      final drawn = avatarAssets.keys.toSet();

      // Assert
      expect(drawn, looks);
    });

    test('should_ship_every_drawing_when_the_app_is_built', () async {
      // Arrange
      final assets = avatarAssets.values;

      // Act
      final drawings = await Future.wait(assets.map(rootBundle.loadString));

      // Assert
      expect(drawings, everyElement(startsWith('<svg')));
    });
  });
}

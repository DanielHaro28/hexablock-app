import 'package:flutter_test/flutter_test.dart';

import '../../support/hexablock_app_driver.dart';

void main() {
  group('HexaBlockApp', () {
    testWidgets('should_show_the_home_screen_when_the_app_starts', (
      tester,
    ) async {
      // Arrange
      final app = HexaBlockAppDriver(tester);

      // Act
      await app.whenTheAppStarts();

      // Assert
      app.thenTheFirstScreenIsShown();
    });
  });

  group('D-152', () {
    testWidgets('should_give_the_screens_the_design_tokens_when_it_starts', (
      tester,
    ) async {
      // Arrange
      final app = HexaBlockAppDriver(tester);

      // Act
      await app.whenTheAppStarts();

      // Assert
      app.thenTheScreenHasTheDesignTokens();
    });

    testWidgets('should_set_the_weight_of_every_text_role_when_it_starts', (
      tester,
    ) async {
      // Arrange
      final app = HexaBlockAppDriver(tester);

      // Act
      await app.whenTheAppStarts();

      // Assert
      app.thenEveryTextRoleSetsItsWeight();
    });

    testWidgets(
      'should_load_the_material_texts_in_spanish_when_the_device_is_in_spanish',
      (tester) async {
        // Arrange
        final app = HexaBlockAppDriver(tester)..givenTheDeviceLanguageIs('es');

        // Act
        await app.whenTheAppStarts();

        // Assert
        app.thenTheTextsAreIn('es', back: 'Atrás');
      },
    );
  });

  group('D-148', () {
    testWidgets('should_write_in_ink_without_underline_when_a_screen_has_'
        'no_material', (tester) async {
      // Arrange
      final app = HexaBlockAppDriver(tester);

      // Act
      await app.whenTheAppStarts();

      // Assert
      app.thenTheTextIsInkWithoutUnderline();
    });
  });
}

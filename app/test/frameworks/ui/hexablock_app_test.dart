import 'package:flutter/widgets.dart';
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

  group('WEB-01 · responsive shell and mouse scrolling', () {
    testWidgets(
      'should_constrain_app_width_when_viewport_is_desktop_1366x768',
      (tester) async {
        // Arrange
        final app = HexaBlockAppDriver(tester)
          ..givenTheViewportIs(const Size(1366, 768));

        // Act
        await app.whenTheAppStarts();

        // Assert
        app.thenTheContentWidthMatchesDesktopShell();
      },
    );

    testWidgets('should_fill_full_width_when_viewport_is_mobile_360x800', (
      tester,
    ) async {
      // Arrange
      final app = HexaBlockAppDriver(tester)
        ..givenTheViewportIs(const Size(360, 800));

      // Act
      await app.whenTheAppStarts();

      // Assert
      app.thenTheContentWidthIs(360);
    });

    testWidgets('should_scroll_list_when_dragged_with_mouse_pointer', (
      tester,
    ) async {
      // Arrange
      final app = HexaBlockAppDriver(tester)
        ..givenTheViewportIs(const Size(1366, 768))
        ..givenAScrollableList();
      await app.whenTheAppStarts();

      // Act
      await app.whenThePlayerDragsWithMouse();

      // Assert
      app.thenTheListScrolled();
    });
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_abi.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';

import '../../../support/picture_driver.dart';

void main() {
  group('HexaIcon', () {
    test('should_have_a_bundled_svg_when_any_icon_is_named', () {
      // Arrange
      const names = HexaIconName.values;

      // Act
      final missing = [
        for (final name in names)
          if (!File(name.asset).existsSync()) name.asset,
      ];

      // Assert
      expect(missing, isEmpty);
    });

    test('should_point_to_the_kebab_case_file_when_the_name_has_two_words', () {
      // Arrange
      const name = HexaIconName.starFilled;

      // Act
      final asset = name.asset;

      // Assert
      expect(asset, 'assets/icons/star-filled.svg');
    });

    testWidgets('should_be_skipped_by_screen_readers_when_it_has_no_label', (
      tester,
    ) async {
      // Arrange
      final picture = PictureDriver(tester);

      // Act
      await picture.whenItIsShown();

      // Assert
      await picture.thenNothingIsReadAloud();
    });

    testWidgets('should_be_announced_when_it_stands_alone_with_a_label', (
      tester,
    ) async {
      // Arrange
      final picture = PictureDriver(tester)..givenAnIconLabelled('Error');

      // Act
      await picture.whenItIsShown();

      // Assert
      await picture.thenItIsReadAs('Error');
    });

    testWidgets('should_tint_the_strokes_when_a_disabled_color_is_given', (
      tester,
    ) async {
      // Arrange
      final picture = PictureDriver(tester)..givenADisabledIcon();

      // Act
      await picture.whenItIsShown();

      // Assert
      picture.thenTheStrokesAreInkSoft();
    });
  });

  group('HexaAbi', () {
    test('should_have_a_bundled_svg_when_any_pose_is_used', () {
      // Arrange
      const poses = AbiPose.values;

      // Act
      final missing = [
        for (final pose in poses)
          if (!File(pose.asset).existsSync()) pose.asset,
      ];

      // Assert
      expect(missing, isEmpty);
    });

    testWidgets('should_draw_the_waving_pose_in_its_size_when_on_home', (
      tester,
    ) async {
      // Arrange
      final picture = PictureDriver(tester)..givenAbiWaving('Abi saludando');

      // Act
      await picture.whenItIsShown();

      // Assert
      picture.thenAbiHasTheDefaultSize();
    });

    testWidgets('should_describe_abi_when_read_aloud', (tester) async {
      // Arrange
      final picture = PictureDriver(tester)..givenAbiWaving('Abi saludando');

      // Act
      await picture.whenItIsShown();

      // Assert
      await picture.thenItIsReadAs('Abi saludando');
    });
  });
}

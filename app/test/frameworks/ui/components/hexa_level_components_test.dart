import 'package:flutter_test/flutter_test.dart';

import '../../../support/level_bubble_driver.dart';
import '../../../support/pill_button_driver.dart';
import '../../../support/stat_chip_driver.dart';

/// The components that the level selection adds to the design system
/// (HS-01, HF-01): LevelBubble, StatChip and PillButton.
void main() {
  group('HexaPillButton', () {
    testWidgets('should_call_its_action_when_tapped', (tester) async {
      // Arrange
      final button = PillButtonDriver(tester);

      // Act
      await button.whenThePlayerTapsIt();

      // Assert
      button.thenItsActionRan(1);
    });

    testWidgets('should_do_nothing_when_tapped_while_disabled', (tester) async {
      // Arrange
      final button = PillButtonDriver(tester)..givenItIsDisabled();

      // Act
      await button.whenThePlayerTapsIt();

      // Assert
      button.thenItsActionRan(0);
    });

    testWidgets('should_look_disabled_when_it_has_no_action', (tester) async {
      // Arrange
      final button = PillButtonDriver(tester)..givenItIsDisabled();

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItLooksDisabled();
    });

    testWidgets('should_be_lilac_when_it_is_the_primary_action', (
      tester,
    ) async {
      // Arrange
      final button = PillButtonDriver(tester);

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItIsFilledWithPrimary();
    });

    testWidgets('should_be_peach_when_it_is_the_secondary_action', (
      tester,
    ) async {
      // Arrange
      final button = PillButtonDriver(tester)..givenItIsSecondary();

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItIsFilledWithSecondary();
    });

    testWidgets('should_show_its_icon_when_it_has_one', (tester) async {
      // Arrange
      final button = PillButtonDriver(tester)..givenAnIcon();

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItShowsItsIcon();
    });

    testWidgets('should_measure_120_by_56_when_its_text_is_short', (
      tester,
    ) async {
      // Arrange
      final button = PillButtonDriver(tester)..givenTheText('Ir');

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItHasTheSmallestSizeOfTheDesign();
    });

    testWidgets('should_grow_instead_of_cutting_when_its_text_is_long', (
      tester,
    ) async {
      // Arrange
      final button = PillButtonDriver(tester)
        ..givenTheText('Back to the level selection')
        ..givenAWidthOf(200);

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItGrewWithItsText();
    });

    testWidgets('should_be_announced_as_a_button_with_its_text_when_shown', (
      tester,
    ) async {
      // Arrange
      final button = PillButtonDriver(tester);

      // Act
      await button.whenItIsShown();

      // Assert
      await button.thenItIsReadAsAnEnabledButton();
    });
  });

  group('HexaStatChip', () {
    testWidgets('should_take_the_color_of_its_figure_when_shown', (
      tester,
    ) async {
      // Arrange
      final chip = StatChipDriver(tester);

      // Act
      await chip.whenItIsShown();

      // Assert
      chip.thenItsBorderHasTheColorOfTheFigure();
    });

    testWidgets('should_show_its_icon_when_it_has_one', (tester) async {
      // Arrange
      final chip = StatChipDriver(tester)..givenAnIcon();

      // Act
      await chip.whenItIsShown();

      // Assert
      chip.thenItShowsItsIcon();
    });

    testWidgets('should_measure_40_high_when_its_text_fits_one_line', (
      tester,
    ) async {
      // Arrange
      final chip = StatChipDriver(tester);

      // Act
      await chip.whenItIsShown();

      // Assert
      chip.thenItHasTheDesignHeight();
    });

    testWidgets('should_grow_instead_of_cutting_when_its_text_is_long', (
      tester,
    ) async {
      // Arrange
      final chip = StatChipDriver(tester)
        ..givenTheText('Your session expired. Sign in to sync.')
        ..givenAWidthOf(200);

      // Act
      await chip.whenItIsShown();

      // Assert
      chip.thenItGrewWithItsText();
    });
  });

  group('RN-HS-72 · HexaLevelBubble', () {
    testWidgets('should_show_a_padlock_when_the_level_is_locked', (
      tester,
    ) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester)..givenItIsLocked();

      // Act
      await bubble.whenItIsShown();

      // Assert
      bubble.thenItLooksLocked();
    });

    testWidgets('should_show_its_number_outlined_when_the_level_is_available', (
      tester,
    ) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester);

      // Act
      await bubble.whenItIsShown();

      // Assert
      bubble.thenItLooksAvailable();
    });

    testWidgets('should_be_mint_when_the_level_is_completed', (tester) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester)..givenItIsDone();

      // Act
      await bubble.whenItIsShown();

      // Assert
      bubble.thenItLooksDone();
    });

    testWidgets('should_not_be_outlined_when_a_locked_level_is_selected', (
      tester,
    ) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester)
        ..givenItIsLocked()
        ..givenItIsSelected();

      // Act
      await bubble.whenItIsShown();

      // Assert
      bubble.thenItLooksLocked();
    });

    testWidgets('should_be_outlined_when_a_completed_level_is_selected', (
      tester,
    ) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester)
        ..givenItIsDone()
        ..givenItIsSelected();

      // Act
      await bubble.whenItIsShown();

      // Assert
      bubble.thenItLooksDoneAndSelected();
    });

    testWidgets('should_call_its_action_when_a_locked_level_is_tapped', (
      tester,
    ) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester)..givenItIsLocked();

      // Act
      await bubble.whenThePlayerTapsIt();

      // Assert
      bubble.thenItsActionRan(1);
    });

    testWidgets('should_measure_62_by_72_when_shown', (tester) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester);

      // Act
      await bubble.whenItIsShown();

      // Assert
      bubble.thenItHasTheDesignSize();
    });

    testWidgets('should_be_announced_as_a_button_when_shown', (tester) async {
      // Arrange
      final bubble = LevelBubbleDriver(tester);

      // Act
      await bubble.whenItIsShown();

      // Assert
      await bubble.thenItIsReadAsAButton(selected: false);
    });

    testWidgets(
      'should_be_announced_as_selected_when_it_is_the_level_to_play',
      (tester) async {
        // Arrange
        final bubble = LevelBubbleDriver(tester)..givenItIsSelected();

        // Act
        await bubble.whenItIsShown();

        // Assert
        await bubble.thenItIsReadAsAButton(selected: true);
      },
    );
  });
}

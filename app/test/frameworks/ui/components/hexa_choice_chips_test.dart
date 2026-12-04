import 'package:flutter_test/flutter_test.dart';

import '../../../support/choice_chips_driver.dart';

void main() {
  group('ChoiceChips', () {
    testWidgets('should_tell_the_screen_the_chip_when_the_player_taps_it', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester);

      // Act
      await chips.whenThePlayerTapsTheSquares();

      // Assert
      chips
        ..thenTheScreenWasToldTheyChose(['square'])
        ..thenTheSquaresAreSelected();
    });

    testWidgets(
      'should_tell_the_screen_again_when_the_player_taps_the_chosen',
      (tester) async {
        // Arrange
        final chips = ChoiceChipsDriver(tester);

        // Act
        await chips.whenThePlayerTapsTheHexagons();

        // Assert
        chips
          ..thenTheScreenWasToldTheyChose(['hex'])
          ..thenTheHexagonsAreSelected();
      },
    );

    testWidgets('should_choose_the_chip_when_the_player_uses_the_keyboard', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester);

      // Act
      await chips.whenThePlayerChoosesTheSquaresWithTheKeyboard();

      // Assert
      chips.thenTheScreenWasToldTheyChose(['square']);
    });

    testWidgets('should_show_the_selection_in_fill_border_and_check', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester);

      // Act
      await chips.whenItIsShown();

      // Assert
      chips.thenTheSelectionShowsInFillBorderAndCheck();
    });

    testWidgets('should_make_every_chip_a_touch_target_when_it_is_shown', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester);

      // Act
      await chips.whenItIsShown();

      // Assert
      chips.thenEveryChipIsATouchTarget();
    });

    testWidgets('should_read_the_selection_when_a_screen_reader_is_on', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester);

      // Act
      await chips.whenItIsShown();

      // Assert
      await chips.thenAScreenReaderReadsTheSelection();
    });
  });

  group('ChoiceChips locked', () {
    testWidgets('should_ignore_the_tap_when_the_group_is_locked', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester)
        ..givenItIsLockedBecause('Termina o cierra tu partida.');

      // Act
      await chips.whenThePlayerTapsTheSquares();

      // Assert
      chips
        ..thenTheScreenWasToldNothing()
        ..thenTheHexagonsAreSelected();
    });

    testWidgets('should_say_why_when_the_group_is_locked', (tester) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester)
        ..givenItIsLockedBecause('Termina o cierra tu partida.');

      // Act
      await chips.whenItIsShown();

      // Assert
      chips.thenTheNoteSays('Termina o cierra tu partida.');
    });

    testWidgets('should_draw_every_chip_locked_when_the_group_is_locked', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester)
        ..givenItIsLockedBecause('Termina o cierra tu partida.');

      // Act
      await chips.whenItIsShown();

      // Assert
      chips.thenEveryChipIsDrawnLocked();
    });

    testWidgets('should_read_the_chips_as_disabled_when_it_is_locked', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester)
        ..givenItIsLockedBecause('Termina o cierra tu partida.');

      // Act
      await chips.whenItIsShown();

      // Assert
      await chips.thenAScreenReaderReadsThemAsDisabled();
    });

    testWidgets('should_show_no_note_when_the_group_is_not_locked', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester);

      // Act
      await chips.whenItIsShown();

      // Assert
      chips.thenThereIsNoNote();
    });
  });

  group('ChoiceChips layout', () {
    testWidgets('should_scroll_sideways_when_the_row_is_narrow', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester)..givenAWidthOf(200);

      // Act
      await chips.whenItIsShown();

      // Assert
      chips
        ..thenTheRowScrollsSideways()
        ..thenNoLabelIsCut();
    });

    testWidgets('should_wrap_the_chips_when_the_screen_asks_for_it', (
      tester,
    ) async {
      // Arrange
      final chips = ChoiceChipsDriver(tester)
        ..givenTheChipsWrap()
        ..givenAWidthOf(200);

      // Act
      await chips.whenItIsShown();

      // Assert
      chips.thenTheChipsAreOnTwoLines();
    });
  });
}

import 'package:flutter_test/flutter_test.dart';

import '../../../support/menu_driver.dart';
import '../../../support/variant_card_driver.dart';

void main() {
  group('HexaMenu', () {
    testWidgets('should_show_its_items_when_the_more_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester);

      // Act
      await menu.whenThePlayerTapsTheButton();

      // Assert
      menu.thenItIsOpen();
    });

    testWidgets('should_run_the_item_when_an_item_is_chosen', (tester) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsOpen();

      // Act
      await menu.whenThePlayerChoosesTheItem();

      // Assert
      menu.thenTheItemWasChosen(1);
    });

    testWidgets('should_close_when_an_item_is_chosen', (tester) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsOpen();

      // Act
      await menu.whenThePlayerChoosesTheItem();

      // Assert
      menu.thenItIsClosed();
    });

    testWidgets('should_close_without_choosing_when_tapping_outside', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsOpen();

      // Act
      await menu.whenThePlayerTapsOutside();

      // Assert
      menu
        ..thenItIsClosed()
        ..thenTheItemWasChosen(0);
    });

    testWidgets('should_close_without_choosing_when_escape_is_pressed', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsOpen();

      // Act
      await menu.whenThePlayerPressesEscape();

      // Assert
      menu
        ..thenItIsClosed()
        ..thenTheItemWasChosen(0);
    });

    testWidgets('should_close_without_choosing_when_the_player_goes_back', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsOpen();

      // Act
      await menu.whenThePlayerGoesBack();

      // Assert
      menu
        ..thenItIsClosed()
        ..thenTheItemWasChosen(0);
    });

    testWidgets('should_be_read_as_collapsed_when_it_is_closed', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester);

      // Act
      await menu.whenItIsShown();

      // Assert
      await menu.thenTheButtonIsReadAs(expanded: false);
    });

    testWidgets('should_be_read_as_expanded_when_it_opens', (tester) async {
      // Arrange
      final menu = MenuDriver(tester);

      // Act
      await menu.whenThePlayerTapsTheButton();

      // Assert
      await menu.thenTheButtonIsReadAs(expanded: true);
    });

    testWidgets('should_be_read_as_collapsed_when_it_closes_again', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsOpen();

      // Act
      await menu.whenThePlayerTapsOutside();

      // Assert
      await menu.thenTheButtonIsReadAs(expanded: false);
    });

    testWidgets('should_stay_on_screen_when_it_opens_from_the_right_edge', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItIsAtTheRightEdge();

      // Act
      await menu.whenThePlayerTapsTheButton();

      // Assert
      menu.thenTheItemIsOnScreen();
    });

    testWidgets('should_open_towards_the_start_when_aligned_to_the_end', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester);

      // Act
      await menu.whenThePlayerTapsTheButton();

      // Assert
      menu.thenItGrewTowardsTheStart();
    });

    testWidgets('should_open_towards_the_end_when_aligned_to_the_start', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenItOpensTowardsTheEnd();

      // Act
      await menu.whenThePlayerTapsTheButton();

      // Assert
      menu.thenItGrewTowardsTheEnd();
    });

    testWidgets('should_show_an_item_in_ink_soft_when_it_is_disabled', (
      tester,
    ) async {
      // Arrange
      final menu = MenuDriver(tester)..givenTheItemIsDisabled();

      // Act
      await menu.whenThePlayerTapsTheButton();

      // Assert
      menu.thenTheItemIsInkSoft();
    });
  });

  group('HexaVariantCard', () {
    testWidgets('should_show_its_title_description_and_footer_when_shown', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)..givenTheFooter('Récord 12 850');

      // Act
      await card.whenItIsShown();

      // Assert
      card.thenItShows(footer: 'Récord 12 850');
    });

    testWidgets('should_show_the_new_badge_when_the_game_was_never_played', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)..givenItIsNew('Nuevo');

      // Act
      await card.whenItIsShown();

      // Assert
      card.thenItShows(footer: 'Nuevo');
    });

    testWidgets('should_call_its_action_when_tapped', (tester) async {
      // Arrange
      final card = VariantCardDriver(tester);

      // Act
      await card.whenThePlayerTapsIt();

      // Assert
      card.thenTheActionsRunAre(['tap']);
    });

    testWidgets('should_measure_212_high_when_its_texts_are_short', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)..givenTheDescription('Líneas');

      // Act
      await card.whenItIsShown();

      // Assert
      card.thenItHasTheMinimumHeight();
    });

    testWidgets('should_grow_instead_of_cutting_when_the_text_is_30_percent_'
        'longer', (tester) async {
      // Arrange
      final card = VariantCardDriver(tester)
        ..givenAWidthOf(148)
        ..givenTheDescription(
          'Complete lines in three directions across the board',
        )
        ..givenTheFooter('Best 12,850 points so far');

      // Act
      await card.whenItIsShown();

      // Assert
      card.thenItGrew();
    });

    testWidgets('should_continue_the_game_when_a_saved_card_is_tapped', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)..givenASavedGame();

      // Act
      await card.whenThePlayerTapsIt();

      // Assert
      card.thenTheActionsRunAre(['tap']);
    });

    testWidgets('should_offer_a_new_game_in_its_menu_when_the_card_is_saved', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)..givenASavedGame();

      // Act
      await card.whenThePlayerChoosesTheFirstMenuAction();

      // Assert
      card.thenTheActionsRunAre(['new']);
    });

    testWidgets('should_be_one_button_that_says_its_texts_when_read_aloud', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)..givenTheFooter('Récord 12 850');

      // Act
      await card.whenItIsShown();

      // Assert
      await card.thenItIsReadAsOneButtonWith('Récord 12 850');
    });

    testWidgets('should_grow_instead_of_cutting_when_the_text_is_enlarged', (
      tester,
    ) async {
      // Arrange
      final card = VariantCardDriver(tester)
        ..givenATextScaleOf(2)
        ..givenTheFooter('Récord 12 850');

      // Act
      await card.whenItIsShown();

      // Assert
      card.thenItGrew();
    });
  });
}

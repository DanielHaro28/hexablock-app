import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_metrics.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_round_icon_button.dart';

import '../../../support/quiet_link_driver.dart';
import '../../../support/round_button_driver.dart';
import '../../../support/top_bar_driver.dart';

void main() {
  group('HexaRoundIconButton', () {
    testWidgets('should_call_its_action_when_tapped', (tester) async {
      // Arrange
      final button = RoundButtonDriver(tester);

      // Act
      await button.whenThePlayerTapsIt();

      // Assert
      button.thenItsActionRan(1);
    });

    testWidgets('should_be_announced_as_a_button_with_its_label_when_shown', (
      tester,
    ) async {
      // Arrange
      final button = RoundButtonDriver(tester);

      // Act
      await button.whenItIsShown();

      // Assert
      await button.thenItIsReadAsAnEnabledButton();
    });

    testWidgets('should_measure_56_when_no_size_is_given', (tester) async {
      // Arrange
      final button = RoundButtonDriver(tester);

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItMeasures(HexaSizes.button);
    });

    testWidgets('should_measure_48_when_it_is_compact', (tester) async {
      // Arrange
      final button = RoundButtonDriver(tester)..givenItIsCompact();

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItMeasures(HexaSizes.touch);
    });

    testWidgets('should_show_an_ink_soft_icon_when_disabled', (tester) async {
      // Arrange
      final button = RoundButtonDriver(tester)..givenItIsDisabled();

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItsIconIsInkSoft();
    });

    testWidgets('should_be_announced_as_disabled_when_it_has_no_action', (
      tester,
    ) async {
      // Arrange
      final button = RoundButtonDriver(tester)..givenItIsDisabled();

      // Act
      await button.whenItIsShown();

      // Assert
      await button.thenItIsReadAsADisabledButton();
    });

    testWidgets('should_show_the_count_when_it_has_a_badge', (tester) async {
      // Arrange
      final button = RoundButtonDriver(tester)
        ..givenABadge(5, label: '5 pasos');

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenTheBadgeShows('5');
    });

    testWidgets('should_announce_the_badge_when_it_has_one', (tester) async {
      // Arrange
      final button = RoundButtonDriver(tester)
        ..givenABadge(5, label: '5 pasos');

      // Act
      await button.whenItIsShown();

      // Assert
      await button.thenTheBadgeIsRead('5 pasos');
    });

    test('should_refuse_a_badge_when_it_has_no_spoken_label', () {
      // Arrange
      const count = 5;

      // Act
      HexaRoundIconButton build() => HexaRoundIconButton(
        icon: HexaIconName.undo,
        label: 'Deshacer',
        onPressed: null,
        badge: count,
      );

      // Assert
      expect(build, throwsAssertionError);
    });
  });

  group('HexaTappable', () {
    testWidgets('should_draw_bg_with_a_dashed_border_when_disabled', (
      tester,
    ) async {
      // Arrange
      final button = RoundButtonDriver(tester)..givenItIsDisabled();

      // Act
      await button.whenItIsShown();

      // Assert
      button.thenItLooksDisabled();
    });

    testWidgets('should_sink_with_an_inner_shadow_when_pressed', (
      tester,
    ) async {
      // Arrange
      final button = RoundButtonDriver(tester);

      // Act
      await button.whenThePlayerHoldsItDown();

      // Assert
      button.thenItLooksPressed();
    });

    testWidgets('should_show_a_ring_when_focused_with_the_keyboard', (
      tester,
    ) async {
      // Arrange
      final button = RoundButtonDriver(tester);

      // Act
      await button.whenThePlayerFocusesItWithTab();

      // Assert
      button.thenItShowsTheFocusRing();
    });
  });

  group('HexaTopBar', () {
    testWidgets('should_go_back_when_the_leading_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final bar = TopBarDriver(tester)..givenItsThreeButtons();

      // Act
      await bar.whenThePlayerTapsTheLeadingButton();

      // Assert
      bar.thenTheActionsRunAre(['back']);
    });

    testWidgets('should_open_the_help_when_its_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final bar = TopBarDriver(tester)..givenItsThreeButtons();

      // Act
      await bar.whenThePlayerTapsTheHelpButton();

      // Assert
      bar.thenTheActionsRunAre(['help']);
    });

    testWidgets('should_open_the_settings_when_the_trailing_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final bar = TopBarDriver(tester)..givenItsThreeButtons();

      // Act
      await bar.whenThePlayerTapsTheTrailingButton();

      // Assert
      bar.thenTheActionsRunAre(['settings']);
    });

    testWidgets('should_measure_72_high_when_the_title_fits_one_line', (
      tester,
    ) async {
      // Arrange
      final bar = TopBarDriver(tester)..givenTheTitle('Ajustes');

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenItHasTheDesignHeight();
    });

    testWidgets('should_wrap_instead_of_cutting_when_the_title_is_long', (
      tester,
    ) async {
      // Arrange
      final bar = TopBarDriver(tester)
        ..givenItsThreeButtons()
        ..givenAWidthOf(360)
        ..givenTheTitle('Leaderboard · Hexagons');

      // Act
      await bar.whenItIsShown();

      // Assert
      bar.thenTheTitleWraps();
    });
  });

  group('HexaQuietLink', () {
    testWidgets('should_sink_when_pressed', (tester) async {
      // Arrange
      final link = QuietLinkDriver(tester);

      // Act
      await link.whenThePlayerHoldsIt();

      // Assert
      link.thenItLooksPressed();
    });

    testWidgets('should_show_a_ring_when_focused_with_the_keyboard', (
      tester,
    ) async {
      // Arrange
      final link = QuietLinkDriver(tester);

      // Act
      await link.whenThePlayerFocusesItWithTab();

      // Assert
      link.thenItShowsTheFocusRing();
    });

    testWidgets('should_run_its_action_when_activated_with_the_keyboard', (
      tester,
    ) async {
      // Arrange
      final link = QuietLinkDriver(tester);

      // Act
      await link.whenThePlayerActivatesItWithTheKeyboard();

      // Assert
      link.thenItsActionRan(1);
    });
  });
}

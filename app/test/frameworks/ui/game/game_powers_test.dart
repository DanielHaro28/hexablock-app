import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/power_screen_driver.dart';
import '../../../support/sort_power_screen_driver.dart';

/// The powers on the game screen (POD-03): the bar, their targets, the
/// rescue and the notice for the ranking.
void main() {
  const center = HexCoord(0, -4);

  /// A board with something for the bomb to empty.
  PowerScreenDriver screen(WidgetTester tester) =>
      PowerScreenDriver(tester).givenTheGame(LinesStateMother.exampleHl1());

  group('RN-POD-40', () {
    testWidgets('should_offer_each_power_with_its_price_and_the_uses_left', (
      tester,
    ) async {
      // Arrange
      final game = screen(tester).givenAUnitOf(PowerScreenDriver.drop);

      // Act
      await game.whenTheScreenOpens();

      // Assert
      game
        ..thenThePowerReads(
          PowerScreenDriver.bomb,
          'Bomba, cuesta 35 tarros de miel',
        )
        ..thenThePowerReads(PowerScreenDriver.drop, 'Gota, tienes 1')
        ..thenItShows('Te quedan 3 usos')
        ..thenTheJarCounterReads(100);
    });
  });

  group('RN-POD-41', () {
    testWidgets('should_use_the_bomb_when_the_cell_is_tapped_second', (
      tester,
    ) async {
      // Arrange
      final game = screen(tester);
      await game.whenThePlayerTapsThePower(PowerScreenDriver.bomb);
      game
        ..thenThePowersUsedAre(0)
        ..thenItShows('Elige una celda para la bomba.');

      // Act
      await game.whenThePlayerTapsTheCell(center);

      // Assert
      game
        ..thenTheCellIsEmpty(center)
        ..thenThePowersUsedAre(1)
        ..thenTheJarCounterReads(65)
        ..thenItDoesNotShow('Elige una celda para la bomba.')
        ..thenItShows('Te quedan 2 usos');
    });

    testWidgets('should_cancel_without_charging_when_the_power_is_tapped', (
      tester,
    ) async {
      // Arrange
      final game = screen(tester);
      await game.whenThePlayerTapsThePower(PowerScreenDriver.bomb);

      // Act
      await game.whenThePlayerTapsThePower(PowerScreenDriver.bomb);
      await game.whenThePlayerTapsTheCell(center);

      // Assert
      game
        ..thenItDoesNotShow('Elige una celda para la bomba.')
        ..thenTheCellIsEmpty(center, empty: false)
        ..thenThePowersUsedAre(0)
        ..thenTheJarCounterReads(100);
    });
  });

  group('RN-POD-41 two cells', () {
    const left = HexCoord(0, 0);
    const right = HexCoord(2, 0);

    testWidgets('should_swap_the_stacks_when_the_second_cell_is_tapped', (
      tester,
    ) async {
      // Arrange
      final game = SortPowerScreenDriver(tester)
          .givenTheStacks({left: 'RR', right: 'BB'});
      await game.whenThePlayerTapsThePower(SortPowerScreenDriver.swap);
      await game.whenThePlayerTapsTheCell(left);
      game
        ..thenThePowersUsedAre(0)
        ..thenItShows('Ahora elige la otra celda.');

      // Act
      await game.whenThePlayerTapsTheCell(right);

      // Assert
      game
        ..thenTheCellHolds(left, 'BB')
        ..thenTheCellHolds(right, 'RR')
        ..thenThePowersUsedAre(1);
    });
  });

  group('RN-POD-11', () {
    testWidgets('should_spend_the_unit_and_keep_the_jars_when_it_has_one', (
      tester,
    ) async {
      // Arrange
      final game = screen(tester).givenAUnitOf(PowerScreenDriver.drop);

      // Act
      await game.whenThePlayerTapsThePower(PowerScreenDriver.drop);

      // Assert
      game
        ..thenThePowersUsedAre(1)
        ..thenTheJarCounterReads(100)
        ..thenThePowerReads(
          PowerScreenDriver.drop,
          'Gota, cuesta 25 tarros de miel',
        );
    });

    testWidgets('should_offer_the_shop_when_a_power_cannot_be_paid', (
      tester,
    ) async {
      // Arrange
      final game = screen(tester).givenJars(22);
      await game.whenTheScreenOpens();

      // Act
      await game.whenThePlayerOpensTheShop();

      // Assert
      game
        ..thenTheShopWasOpened()
        ..thenThePowersUsedAre(0);
    });
  });

  group('RN-POD-10', () {
    testWidgets('should_stop_offering_powers_after_three_uses', (tester) async {
      // Arrange
      final game = screen(tester).givenJars(200);
      await game.whenThePlayerTapsThePower(PowerScreenDriver.tray);
      await game.whenThePlayerTapsThePower(PowerScreenDriver.tray);
      await game.whenThePlayerTapsThePower(PowerScreenDriver.tray);

      // Act
      await game.whenThePlayerTapsThePower(PowerScreenDriver.tray);

      // Assert
      game
        ..thenThePowersUsedAre(3)
        ..thenTheJarCounterReads(140)
        ..thenItShows('Ya usaste los 3 poderes de esta partida.');
    });
  });

  /// The last turn: the mono fills the board and nothing else fits.
  PowerScreenDriver aboutToRunOut(WidgetTester tester) =>
      PowerScreenDriver(tester).givenTheGame(
        LinesStateMother.beforeExampleHl4(
          tray: [
            LinesPieceMother.mono(),
            LinesPieceMother.domino(),
            LinesPieceMother.lineOf3(),
          ],
        ),
      );
  const lastCell = LinesStateMother.exampleHl4LastCell;

  group('RN-POD-20', () {
    testWidgets('should_offer_the_rescue_when_no_piece_fits', (tester) async {
      // Arrange
      final game = aboutToRunOut(tester);

      // Act
      await game.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      game.thenTheRescueIsOffered();
    });

    testWidgets('should_end_the_game_when_the_player_declines', (tester) async {
      // Arrange
      final game = aboutToRunOut(tester);
      await game.whenThePlayerPlaces(0, at: lastCell);

      // Act
      await game.whenThePlayerFinishes();

      // Assert
      game
        ..thenTheRescueIsOffered(offered: false)
        ..thenTheGameIsOver()
        ..thenItDoesNotShow(
          'Usaste poderes: esta partida no cuenta para el ranking',
        );
    });

    testWidgets('should_show_the_board_for_a_targeted_power_and_come_back', (
      tester,
    ) async {
      // Arrange
      final game = aboutToRunOut(tester);
      await game.whenThePlayerPlaces(0, at: lastCell);
      await game.whenThePlayerTapsThePower(PowerScreenDriver.bomb);
      game.thenTheRescueIsOffered(offered: false);

      // Act: tapping the power again cancels.
      await game.whenThePlayerTapsThePower(PowerScreenDriver.bomb);

      // Assert
      game
        ..thenTheRescueIsOffered()
        ..thenThePowersUsedAre(0);
    });
  });

  group('RN-POD-31', () {
    testWidgets('should_warn_that_the_game_does_not_count_for_the_ranking', (
      tester,
    ) async {
      // Arrange: the three uses are spent, so no rescue is offered.
      final state = LinesStateMother.beforeExampleHl4(
        tray: [
          LinesPieceMother.mono(),
          LinesPieceMother.domino(),
          LinesPieceMother.lineOf3(),
        ],
      ).copyWith(powersUsed: 3);
      final game = PowerScreenDriver(tester).givenTheGame(state);

      // Act
      await game.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      game
        ..thenTheGameIsOver()
        ..thenItShows('Usaste poderes: esta partida no cuenta para el ranking');
    });
  });

  group('RNF-51', () {
    testWidgets('should_not_overflow_on_a_small_phone', (tester) async {
      // Arrange
      final game = screen(tester).givenAScreenOf(const Size(360, 640));

      // Act
      await game.whenThePlayerTapsThePower(PowerScreenDriver.bomb);

      // Assert
      game
        ..thenNothingOverflows()
        ..thenThePowersUsedAre(0);
    });
  });

  group('RN-ECO-37', () {
    testWidgets('should_disable_every_power_when_playing_without_saving', (
      tester,
    ) async {
      // Arrange
      final game = screen(tester)
          .givenAUnitOf(PowerScreenDriver.drop)
          .givenTheAppDoesNotSave();

      // Act
      await game.whenTheScreenOpens();

      // Assert
      game.thenEveryPowerIsDisabled();
      game.thenItShows('Jugando sin guardar no puedes usar poderes.');
    });
  });
}

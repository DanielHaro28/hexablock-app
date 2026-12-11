import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';

void main() {
  const center = HexCoord(0, 0);
  const rowAnchor = HexCoord(3, -4);
  const frozen = HexCoord(1, -4);
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final modifiers = LinesModifiers(
    flower: LinesModifierSpawn(fromScore: 300, max: 2, chance: 25),
    wax: LinesModifierSpawn(fromScore: 1000, max: 3, chance: 20),
    ice: LinesModifierSpawn(fromScore: 2000, max: 2, chance: 15),
    flowerPoints: 20,
  );

  group('E-HL-7', () {
    test('should_keep_the_frozen_cell_and_score_27_when_its_line_clears', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.exampleHl1(tray: [domino, mono, mono])
            .copyWith(ice: {frozen}),
      );

      // Act
      game.whenThePlayerPlaces(0, at: rowAnchor);

      // Assert
      game
        ..thenTheOccupiedCellsAre([frozen])
        ..thenTheNumberOfClearedCellsIs(4)
        ..thenTheScoreIs(27)
        ..thenTheModifiersAre()
        ..thenTheModifierChangesAre([(LinesModifier.ice, frozen, false)]);
    });
  });

  group('E-HL-8', () {
    test('should_draw_the_original_tray_when_the_score_stays_below_300', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenTheModifiers(modifiers)
          .givenTheGame(
            LinesStateMother.state(tray: [mono, null, null], score: 298),
          );

      // Act
      game.whenThePlayerPlaces(0, at: center);

      // Assert
      game
        ..thenANewTrayIsDrawnFromTheGenerator()
        ..thenTheModifiersAre();
    });
  });

  group('RN-HL-100', () {
    test('should_draw_flower_wax_and_ice_in_order_when_all_rolls_pass', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenTheModifiers(modifiers)
          .givenTheGame(
            LinesStateMother.state(
              tray: [mono, null, null],
              score: 1999,
              random: Xorshift32(303),
            ),
          );

      // Act
      game.whenThePlayerPlaces(0, at: center);

      // Assert
      game
        ..thenTheModifierChangesAre([
          (LinesModifier.flower, const HexCoord(0, -2), true),
          (LinesModifier.wax, const HexCoord(1, 1), true),
          (LinesModifier.ice, center, true),
        ])
        ..thenTheGeneratorIs(Xorshift32(3579130850));
    });

    test('should_skip_all_modifier_rolls_when_their_limits_are_reached', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenTheModifiers(modifiers)
          .givenTheGame(
            LinesStateMother.state(
              occupied: const [HexCoord(1, 0), HexCoord(2, 0)],
              tray: [mono, null, null],
              score: 2200,
            ).copyWith(
              flowers: {const HexCoord(0, -4), const HexCoord(1, -4)},
              wax: {
                const HexCoord(2, -4),
                const HexCoord(3, -4),
                const HexCoord(4, -4),
              },
              ice: {const HexCoord(1, 0), const HexCoord(2, 0)},
            ),
          );

      // Act
      game.whenThePlayerPlaces(0, at: center);

      // Assert
      game.thenANewTrayIsDrawnFromTheGenerator();
    });
  });

  group('RN-HL-101', () {
    test('should_add_flower_points_once_when_two_lines_cross_on_it', () {
      // Arrange
      const flower = HexCoord(4, -4);
      final game = HexaLinesTestApi.onHexagons()
          .givenTheModifiers(modifiers)
          .givenTheGame(
            LinesStateMother.exampleHl2(
              tray: [mono, mono, null],
              streak: 1,
            ).copyWith(flowers: {flower}),
          );

      // Act
      game.whenThePlayerPlaces(0, at: flower);

      // Assert
      game
        ..thenTheScoreIs(171)
        ..thenTheModifiersAre()
        ..thenTheModifierChangesAre([(LinesModifier.flower, flower, false)]);
    });
  });

  group('RN-HL-102', () {
    final board = LinesStateMother.state(
      occupied: const [HexCoord(0, -4), HexCoord(2, -4)],
      tray: [domino, mono, null],
    ).copyWith(wax: {frozen});

    test('should_reject_a_placement_when_wax_is_in_its_way', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(board);

      // Act
      game.whenThePlayerChecks(1, at: frozen);

      // Assert
      game.thenTheMoveDoesNotFit();
    });

    test('should_clear_wax_when_it_completes_the_line', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(board);

      // Act
      game.whenThePlayerPlaces(0, at: rowAnchor);

      // Assert
      game
        ..thenTheBoardIsEmpty()
        ..thenTheScoreIs(27)
        ..thenTheModifiersAre()
        ..thenTheModifierChangesAre([(LinesModifier.wax, frozen, false)]);
    });
  });

  group('RN-HL-91', () {
    test('should_remove_all_modifiers_without_scoring_when_bomb_hits_wax', () {
      // Arrange
      const flower = HexCoord(1, 0);
      const ice = HexCoord(0, 1);
      final game = HexaLinesTestApi.onHexagons()
          .givenTheModifiers(modifiers)
          .givenThePowerLimit(1)
          .givenTheGame(
            LinesStateMother.state(occupied: const [ice])
                .copyWith(flowers: {flower}, wax: {center}, ice: {ice}),
          );

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenTheScoreIs(0)
        ..thenTheBoardIsEmpty()
        ..thenTheModifiersAre()
        ..thenTheModifierChangesAre([
          (LinesModifier.flower, flower, false),
          (LinesModifier.wax, center, false),
          (LinesModifier.ice, ice, false),
        ]);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/hexa_lines_screen_driver.dart';

void main() {
  const frozen = HexCoord(1, -4);
  const flower = HexCoord(0, 0);
  const wax = HexCoord(1, 0);

  group('RN-MOD-04', () {
    testWidgets('should_show_all_marks_when_the_board_has_modifiers', (
      tester,
    ) async {
      // Arrange
      final screen = HexaLinesScreenDriver(tester).givenTheGame(
        LinesStateMother.exampleHl1().copyWith(
          flowers: {flower},
          wax: {wax},
          ice: {frozen},
        ),
      );

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenTheModifierIsVisible(LinesModifier.flower, flower)
        ..thenTheModifierIsVisible(LinesModifier.wax, wax)
        ..thenTheModifierIsVisible(LinesModifier.ice, frozen);
    });
  });

  group('E-HL-7', () {
    testWidgets(
      'should_announce_broken_ice_when_the_piece_stays_on_the_board',
      (tester) async {
        // Arrange
        final screen = HexaLinesScreenDriver(tester)
            .givenTheLanguage('es')
            .givenTheGame(
              LinesStateMother.exampleHl1(
                tray: [
                  LinesPieceMother.domino(),
                  LinesPieceMother.mono(),
                  null,
                ],
              ).copyWith(ice: {frozen}),
            );

        // Act
        await screen.whenThePlayerPlaces(0, at: const HexCoord(3, -4));

        // Assert
        screen
          ..thenItShows('Se rompió el hielo.')
          ..thenTheModifierIsGone(LinesModifier.ice, frozen)
          ..thenTheCellShows(frozen, LinesStateMother.filling);
      },
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/fit_power_screen_driver.dart';

/// The powers of Hexa Fit on screen (POD-03, RN-HF-91, RN-HF-93).
void main() {
  group('RN-HF-91', () {
    testWidgets('should_say_it_goes_well_when_the_eye_finds_nothing', (
      tester,
    ) async {
      // Arrange: A is placed as in the solution.
      final fit = FitPowerScreenDriver(tester)
          .givenTheGame(FitStateMother.afterStep4());

      // Act
      await fit.whenThePlayerTapsThePower(FitPowerScreenDriver.eye);

      // Assert
      fit
        ..thenItShows('Vas bien')
        ..thenThePowersUsedAre(1);
    });

    testWidgets('should_mark_in_red_the_pieces_the_eye_found', (tester) async {
      // Arrange
      final start = FitStateMother.start();
      final fit = FitPowerScreenDriver(tester).givenTheGame(
        start.copyWith(
          board: start.board.withCells({
            const HexCoord(0, 0): FitStateMother.pieceA,
          }),
          eye: FitEyeReading(FitEyeVerdict.marks, {FitStateMother.pieceA}),
        ),
      );

      // Act
      await fit.whenTheScreenOpens();

      // Assert
      fit
        ..thenThePieceIsMarked(FitStateMother.pieceA)
        ..thenItShows('1 pieza en rojo no está en ninguna solución.');
    });
  });

  group('RN-HF-93', () {
    testWidgets('should_melt_the_tray_piece_tapped_after_the_power', (
      tester,
    ) async {
      // Arrange
      final fit = FitPowerScreenDriver(tester);
      await fit.whenThePlayerTapsThePower(FitPowerScreenDriver.melt);
      fit.thenThePowersUsedAre(0);

      // Act
      await fit.whenThePlayerTapsThePiece(FitStateMother.pieceB);

      // Assert
      fit
        ..thenThePieceIsMelted(FitStateMother.pieceB)
        ..thenThePowersUsedAre(1);
    });
  });
}

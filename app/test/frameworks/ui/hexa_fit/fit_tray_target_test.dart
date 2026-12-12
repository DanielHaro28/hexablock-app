import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../../support/fit_tray_driver.dart';

/// The tray while a marked power waits for a piece (POD-03, RN-HF-93).
void main() {
  group('RN-POD-41', () {
    testWidgets('should_give_the_tapped_piece_to_the_power', (tester) async {
      // Arrange
      final tray = FitTrayDriver(tester)..givenAPowerWaitsForAPiece();

      // Act
      await tray.whenThePlayerTaps(FitStateMother.pieceA);

      // Assert
      tray.thenThePowerTook([FitStateMother.pieceA]);
    });

    testWidgets('should_not_use_the_power_when_a_piece_is_dragged', (
      tester,
    ) async {
      // Arrange
      final tray = FitTrayDriver(tester)..givenAPowerWaitsForAPiece();

      // Act
      await tray.whenThePlayerDrags(FitStateMother.pieceA);

      // Assert
      tray
        ..thenThePowerTook(const [])
        ..thenTheSelectedWas([FitStateMother.pieceA]);
    });
  });
}

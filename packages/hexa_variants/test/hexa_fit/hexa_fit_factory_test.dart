import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  group('D-116', () {
    final level = FitLevelMother.threeSingles();
    checkVariantFamilyContract(
      () => HexaFitTestApi.onHexagons().givenTheCatalog([level]).variant(),
      NewGameOptions(seed: 0, levelId: level.id),
      usesChance: false,
      levelBased: true,
    );
  });

  group('RN-HF-20', () {
    test('should_offer_every_piece_when_a_level_opens', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheCatalog([
        FitLevelMother.level(),
      ]);

      // Act
      fit.whenTheLevelOpens(FitLevelMother.id);

      // Assert
      fit
        ..thenTheTrayHas([FitStateMother.pieceA, FitStateMother.pieceB])
        ..thenTheMovesAre(0)
        ..thenTheGameIs(FitStateMother.start());
    });
  });

  group('D-165', () {
    test('should_keep_the_saved_level_when_the_catalog_changed', () {
      // Arrange: the catalog now has another level under the same id.
      final fit = HexaFitTestApi.onHexagons()
          .givenASavedGame(FitStateMother.start())
          .givenTheCatalog([
            FitLevelMother.threeSingles(id: FitLevelMother.id),
          ]);

      // Act
      fit.whenTheSavedGameContinues();

      // Assert
      fit.thenTheGameIs(FitStateMother.start());
    });
  });

  group('D-125', () {
    test('should_reject_the_catalog_when_a_key_is_not_the_level_id', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheCatalogFilesALevelUnder(
        'fit-hex-999',
        FitLevelMother.level(),
      );

      // Act
      fit.whenTheVariantIsConfigured();

      // Assert
      fit.thenTheConfigurationIsRejected();
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';

import '../../support/variant_presenters_test_api.dart';

void main() {
  group('T-35 · Variant Presenters & CoordKeyCodec', () {
    test('should_roundtrip_and_cache_coord_keys_when_encoded_and_decoded', () {
      // Arrange
      final api = VariantPresentersTestApi();
      const coord = HexCoord(2, -1);

      // Act
      api.whenCoordRoundTrips(coord);

      // Assert
      api.thenCoordRoundTripped(coord);
    });

    test(
      'should_mark_lines_preview_invalid_when_piece_overlaps_occupied_cell',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenLinesGame(
          LinesStateMother.state(
            tray: [LinesPieceMother.domino(), null, null],
            occupied: const [HexCoord(0, 0)],
          ),
        );

        // Act
        await api.whenLinesPreviews(0, const HexCoord(0, 0));

        // Assert
        api.thenLinesPreviewIs(
          expectedCells: {const HexCoord(0, 0), const HexCoord(1, 0)},
          expectedValid: false,
        );
      },
    );

    test(
      'should_clip_lines_preview_to_board_and_mark_invalid_when_over_edge',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenLinesGame(
          LinesStateMother.state(tray: [LinesPieceMother.domino(), null, null]),
        );

        // Act
        await api.whenLinesPreviews(0, const HexCoord(4, 0));

        // Assert
        api.thenLinesPreviewIs(
          expectedCells: {const HexCoord(4, 0)},
          expectedValid: false,
        );
      },
    );

    test(
      'should_compute_fit_stars_and_valid_preview_when_placement_fits',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenFitGame(
          FitStateMother.afterStep4(),
          activeTime: const Duration(seconds: 5),
        );

        // Act
        await api.whenFitPreviewsPlace(
          FitStateMother.pieceB.value,
          const HexCoord(0, 0),
        );

        // Assert
        api
          ..thenFitPreviewIs(
            expectedCells: {
              const HexCoord(0, 0),
              const HexCoord(1, 0),
              const HexCoord(0, 1),
            },
            expectedValid: true,
          )
          ..thenFitStarsAre(expectedCount: 3, forMoves: true, forTime: true);
      },
    );

    test(
      'should_mark_fit_preview_invalid_when_piece_overlaps_placed_piece',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenFitGame(
          FitStateMother.afterStep4(),
        );

        // Act
        await api.whenFitPreviewsPlace(
          FitStateMother.pieceB.value,
          const HexCoord(2, -1),
        );

        // Assert
        api.thenFitPreviewIs(
          expectedCells: {const HexCoord(2, -1), const HexCoord(2, 0)},
          expectedValid: false,
        );
      },
    );

    test(
      'should_clip_fit_preview_and_mark_invalid_when_piece_over_edge',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenFitGame(
          FitStateMother.afterStep4(),
        );

        // Act
        await api.whenFitPreviewsPlace(
          FitStateMother.pieceB.value,
          const HexCoord(2, 0),
        );

        // Assert
        api.thenFitPreviewIs(
          expectedCells: {const HexCoord(2, 0)},
          expectedValid: false,
        );
      },
    );

    test('should_return_fit_piece_to_tray_when_removed_from_board', () async {
      // Arrange
      final api = await VariantPresentersTestApi().givenFitGame(
        FitStateMother.afterStep4(),
      );

      // Act
      await api.whenFitRemovesPiece(FitStateMother.pieceA.value);

      // Assert
      api.thenFitPieceIsInTray(FitStateMother.pieceA.value);
    });

    test(
      'should_preserve_sort_cascade_order_when_stack_triggers_transfer',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenSortGame(
          SortStateMother.state(
            stacks: {const HexCoord(1, 0): ColorStackMother.of('GR')},
            tray: ColorStackMother.of('BR'),
          ),
        );

        // Act
        await api.whenSortPlacesAt(const HexCoord(0, 0));

        // Assert
        api.thenSortEventsStartWithPlacementFollowedByTransfer();
      },
    );

    test(
      'should_expose_six_directions_and_reject_blocked_slide_when_sliding_east',
      () async {
        // Arrange
        final api = await VariantPresentersTestApi().givenMergeGame(
          MergeStateMother.state(tiles: {const HexCoord(2, 0): 2}),
        );

        // Act
        await api.whenMergeSlides(HexTopology.east.id);

        // Assert
        api
          ..thenMergeExposesSixDirections()
          ..thenMergeSlideWasRejected();
      },
    );
    test('should_ignore_second_swipe_when_a_turn_is_pending', () async {
      // Arrange
      final api = await VariantPresentersTestApi().givenMergeGame(
        MergeStateMother.state(tiles: {const HexCoord(0, 0): 2}),
      );

      // Act
      await api.whenMergeSlidesTwice(HexTopology.east.id);

      // Assert
      api.thenSecondSlideWasIgnored();
    });
  });
}

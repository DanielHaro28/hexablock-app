import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

/// The value types of the powers of Hexa Fit (HF-07): moves, events, the
/// answer of the Bee eye and the freeze of the Hourglass. They are compared
/// by value, because the undo history, the saved game and the screen
/// compare states and events (D-176: value objects are built directly).
void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;
  const wrongArc = HexCoord(0, 0);

  group('RN-HF-90', () {
    test('should_be_equal_when_two_power_moves_have_the_same_values', () {
      // Arrange
      const eye = FitEye<HexCoord>();
      const hourglass = FitHourglass<HexCoord>(Duration(seconds: 10));
      const melt = FitMelt<HexCoord>(b);

      // Act
      const sameEye = FitEye<HexCoord>();
      const sameHourglass = FitHourglass<HexCoord>(Duration(seconds: 10));
      const sameMelt = FitMelt<HexCoord>(b);

      // Assert
      expect(sameEye, eye);
      expect(sameEye.hashCode, eye.hashCode);
      expect(sameHourglass, hourglass);
      expect(sameHourglass.hashCode, hourglass.hashCode);
      expect(sameMelt, melt);
      expect(sameMelt.hashCode, melt.hashCode);
    });

    test('should_differ_when_the_power_moves_have_other_values', () {
      // Arrange
      const hourglass = FitHourglass<HexCoord>(Duration(seconds: 10));
      const melt = FitMelt<HexCoord>(b);

      // Act
      const otherHourglass = FitHourglass<HexCoord>(Duration(seconds: 11));
      const otherMelt = FitMelt<HexCoord>(a);

      // Assert
      expect(otherHourglass, isNot(hourglass));
      expect(otherMelt, isNot(melt));
      expect(const FitEye<HexCoord>(), isNot(melt));
    });

    test('should_describe_the_power_moves_when_they_are_printed', () {
      // Arrange
      const moves = <FitMove<HexCoord>>[
        FitEye(),
        FitHourglass(Duration(seconds: 10)),
        FitMelt(b),
      ];

      // Act
      final texts = [for (final move in moves) '$move'];

      // Assert
      expect(texts, ['FitEye()', 'FitHourglass(0:00:10.000000)', 'FitMelt(1)']);
    });

    test('should_name_the_power_of_each_move_when_the_rules_are_asked', () {
      // Arrange
      const rules = HexaFitRules<HexCoord>(maxPowers: 3);
      final state = FitStateMother.start();

      // Act
      final names = [
        rules.powerOf(const FitEye()),
        rules.powerOf(const FitHourglass(Duration.zero)),
        rules.powerOf(const FitMelt(b)),
        rules.powerOf(const PlaceFitPiece(a, wrongArc)),
      ];

      // Assert
      expect(names, [
        FitPowerSpecs.eye,
        FitPowerSpecs.hourglass,
        FitPowerSpecs.melt,
        null,
      ]);
      expect(rules.maxPowers(state), 3);
      expect(rules.availablePowers(state), FitPowerSpecs.all);
    });

    test('should_build_the_move_of_each_power_when_the_screen_chooses_it', () {
      // Arrange
      Duration? timer() => const Duration(seconds: 7);
      FitMove<HexCoord>? build(String id, [Object? target]) =>
          fitPowerMoveOf<HexCoord>(id, target, activeTime: timer);

      // Act
      final moves = [
        build('fit-eye'),
        build('fit-hourglass'),
        build('fit-melt', 1),
        build('fit-melt'),
        build('fit-unknown'),
      ];

      // Assert
      expect(moves, [
        const FitEye<HexCoord>(),
        const FitHourglass<HexCoord>(Duration(seconds: 7)),
        const FitMelt<HexCoord>(b),
        null,
        null,
      ]);
    });
  });

  group('E-HF-5', () {
    test('should_be_equal_when_two_readings_say_the_same', () {
      // Arrange
      final reading = FitEyeReading(FitEyeVerdict.marks, {a});

      // Act
      final same = FitEyeReading(FitEyeVerdict.marks, {a});
      final other = FitEyeReading(FitEyeVerdict.onTrack, const {});

      // Assert
      expect(same, reading);
      expect(same.hashCode, reading.hashCode);
      expect(other, isNot(reading));
      expect('$reading', 'FitEyeReading(FitEyeVerdict.marks, {0})');
    });

    test('should_be_equal_when_two_events_report_the_same_power', () {
      // Arrange
      final reading = FitEyeReading(FitEyeVerdict.onTrack, const {});
      final event = FitPowerApplied<HexCoord>(FitPowerSpecs.eye, eye: reading);

      // Act
      final same = FitPowerApplied<HexCoord>(FitPowerSpecs.eye, eye: reading);
      final other = FitPowerApplied<HexCoord>(
        FitPowerSpecs.melt,
        singles: const [PieceId(2)],
      );

      // Assert
      expect(same, event);
      expect(same.hashCode, event.hashCode);
      expect(other, isNot(event));
      expect('$other', contains('fit-melt'));
    });

    test('should_mark_nothing_when_the_anchored_piece_is_the_only_one', () {
      // Arrange: the first single is anchored on its cell and the second is
      // placed on its own, so the figure is not covered yet
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.withAnchoredSingle())
          .givenThePlayerPlaced(const PieceId(1), const HexCoord(1, 0));

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RN-HF-100): the anchored piece is in every solution
      fit
        ..thenTheEyeMarks(const {})
        ..thenTheEyeSays(FitEyeVerdict.onTrack);
    });

    test('should_say_on_track_when_the_piece_that_cannot_turn_is_placed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.withNoRotateB())
          .givenThePlayerPlaced(b, wrongArc);

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert (RN-HF-102): B only goes in its initial orientation
      fit.thenTheEyeSays(FitEyeVerdict.onTrack);
    });

    test('should_search_the_whole_level_when_few_pieces_are_placed', () {
      // Arrange: only the domino on the cells 3-4 is placed, so the solver
      // has to try the other pieces and go back
      final fit = HexaFitTestApi.onHexagons()
          .givenTheLevelIsOpen(FitLevelMother.rowOfThreePieces())
          .givenThePlayerPlaced(const PieceId(1), const HexCoord(1, 0));

      // Act
      fit.whenThePlayerUsesTheEye();

      // Assert
      fit.thenTheEyeSays(FitEyeVerdict.onTrack);
    });
  });

  group('RN-HF-92', () {
    test('should_compare_and_describe_the_freeze_when_it_has_started', () {
      // Arrange
      const freeze = FitFreeze.of(
        closed: Duration(seconds: 20),
        startedAt: Duration(seconds: 50),
        length: Duration(seconds: 20),
      );

      // Act
      const same = FitFreeze.of(
        closed: Duration(seconds: 20),
        startedAt: Duration(seconds: 50),
        length: Duration(seconds: 20),
      );

      // Assert
      expect(same, freeze);
      expect(same.hashCode, freeze.hashCode);
      expect(freeze, isNot(const FitFreeze()));
      expect(freeze.closed, const Duration(seconds: 20));
      expect(freeze.startedAt, const Duration(seconds: 50));
      expect(freeze.length, const Duration(seconds: 20));
      expect('$freeze', contains('0:00:50'));
    });

    test('should_take_only_the_closed_time_when_the_use_has_not_started', () {
      // Arrange
      const freeze = FitFreeze.of(
        closed: Duration(seconds: 20),
        startedAt: Duration(seconds: 50),
        length: Duration(seconds: 20),
      );

      // Act
      final before = freeze.taken(const Duration(seconds: 30));
      final during = freeze.taken(const Duration(seconds: 60));
      final after = freeze.taken(const Duration(seconds: 100));

      // Assert: no time is taken before the use, and never more than 20 s
      // of it
      expect(before, const Duration(seconds: 20));
      expect(during, const Duration(seconds: 30));
      expect(after, const Duration(seconds: 40));
    });

    test('should_add_the_last_use_when_another_hourglass_is_used', () {
      // Arrange
      const first = FitFreeze.of(
        closed: Duration.zero,
        startedAt: Duration(seconds: 10),
        length: Duration(seconds: 20),
      );

      // Act
      final second = first.startedAtTime(
        const Duration(seconds: 40),
        const Duration(seconds: 20),
      );

      // Assert
      expect(
        second.taken(const Duration(seconds: 70)),
        const Duration(seconds: 40),
      );
    });
  });

  group('RN-POD-16', () {
    test('should_be_equal_when_two_states_have_the_same_powers_and_melts', () {
      // Arrange
      final state = FitStateMother.afterMeltingB();

      // Act
      final same = FitStateMother.afterMeltingB();

      // Assert
      expect(same, state);
      expect(same.hashCode, state.hashCode);
      expect('$same', startsWith('FitState('));
    });

    test('should_differ_when_the_states_have_other_powers_or_melts', () {
      // Arrange
      final state = FitStateMother.afterMeltingB();

      // Act
      final others = [
        state.copyWith(powersUsed: 1),
        state.copyWith(freeze: const FitFreeze()),
        state.copyWith(melted: const {}),
        state.copyWith(eye: FitEyeReading(FitEyeVerdict.onTrack, const {})),
        state.copyWith(
          singles: state.singles.sublist(0, 2),
          shapes: state.shapes.sublist(0, 4),
        ),
      ];

      // Assert
      for (final other in others) {
        expect(other == state, isFalse);
      }
    });

    test('should_refuse_a_negative_count_when_the_state_is_built', () {
      // Arrange
      final state = FitStateMother.start();

      // Act
      FitState<HexCoord> build() => state.copyWith(powersUsed: -1);

      // Assert
      expect(build, throwsArgumentError);
    });
  });
}

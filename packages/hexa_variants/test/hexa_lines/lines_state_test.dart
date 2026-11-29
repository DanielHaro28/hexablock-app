import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// The state is a value object, so it is built directly with
/// [LinesStateMother] (D-176: no Testing API for value objects). The tests of
/// its validation call the constructor, because a Mother only gives valid
/// states.
void main() {
  final mono = LinesPieceMother.mono();

  /// A state built with the constructor, to check what it rejects.
  LinesState<HexCoord> build({
    List<LinesPiece<HexCoord>?>? tray,
    int streak = 0,
  }) => LinesState(
    board: Board.of(LinesPieceMother.topology, LinesStateMother.board),
    tray: tray ?? [mono, mono, mono],
    random: Xorshift32(LinesStateMother.seed),
    seed: LinesStateMother.seed,
    streak: streak,
  );

  group('RN-HL-20', () {
    test('should_throw_when_the_tray_does_not_have_3_slots', () {
      // Act
      LinesState<HexCoord> invalid() => build(tray: [mono, mono]);

      // Assert
      expect(invalid, throwsArgumentError);
    });
  });

  group('D-133', () {
    test('should_be_equal_when_the_same_slots_are_empty', () {
      // Arrange
      final state = LinesStateMother.state(tray: [mono, null, mono]);

      // Act
      final same = LinesStateMother.state(tray: [mono, null, mono]);

      // Assert
      expect(same, state);
      expect(same.hashCode, state.hashCode);
    });

    test('should_differ_when_another_slot_is_empty', () {
      // Arrange
      final state = LinesStateMother.state(tray: [mono, null, mono]);

      // Act
      final other = LinesStateMother.state(tray: [null, mono, mono]);

      // Assert
      expect(other, isNot(state));
    });
  });

  group('RN-HL-63', () {
    test('should_throw_when_the_streak_is_negative', () {
      // Act
      LinesState<HexCoord> invalid() => build(streak: -1);

      // Assert
      expect(invalid, throwsArgumentError);
    });

    test('should_differ_when_the_streak_differs', () {
      // Arrange
      final state = LinesStateMother.state(streak: 1);

      // Act
      final other = LinesStateMother.state(streak: 2);

      // Assert
      expect(other, isNot(state));
    });
  });
}

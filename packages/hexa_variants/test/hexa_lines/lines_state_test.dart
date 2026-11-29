import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// The state is a value object, so it is built directly with
/// [LinesStateMother] (D-176: no Testing API for value objects).
void main() {
  final mono = LinesPieceMother.mono();

  group('RN-HL-20', () {
    test('should_throw_when_the_tray_does_not_have_3_slots', () {
      // Act
      LinesState<HexCoord> build() =>
          LinesStateMother.state(tray: [mono, mono]);

      // Assert
      expect(build, throwsArgumentError);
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
      LinesState<HexCoord> build() => LinesStateMother.state(streak: -1);

      // Assert
      expect(build, throwsArgumentError);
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

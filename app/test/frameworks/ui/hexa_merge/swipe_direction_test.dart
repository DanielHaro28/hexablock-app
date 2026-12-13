import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_presentation_models.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/swipe_direction.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

/// `SwipeDirection` turns a swipe into the nearest direction of the
/// topology (HM-01). It is a pure function of the swipe, so it is built
/// directly (ESTRATEGIA-PRUEBAS §5.1, exception).
void main() {
  const topology = HexTopology();
  final codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  final keyedLayout = KeyedTopologyLayout<HexCoord>(const HexLayout(), codec);
  const center = HexCoord(0, 0);
  final samples = [
    for (final direction in topology.directions)
      MergeDirectionSample(
        id: direction.id,
        fromKey: codec.encode(center),
        toKey: codec.encode(topology.step(center, direction)),
      ),
  ];
  final directions = SwipeDirection(keyedLayout, samples);

  Offset at(double degrees) => Offset(
    math.cos(degrees * math.pi / 180),
    math.sin(degrees * math.pi / 180),
  );

  group('HM-01', () {
    // On screen y grows down, so north-east is at -60 degrees.
    for (final (degrees, direction) in [
      (0.0, HexTopology.east),
      (60.0, HexTopology.southEast),
      (120.0, HexTopology.southWest),
      (180.0, HexTopology.west),
      (-120.0, HexTopology.northWest),
      (-60.0, HexTopology.northEast),
    ]) {
      test(
        'should_give_${direction.id}_when_the_swipe_is_at_${degrees.round()}_degrees',
        () {
          // Act
          final nearest = directions.of(at(degrees));

          // Assert
          expect(nearest, direction.id);
        },
      );
    }

    test('should_give_the_nearest_direction_when_the_swipe_is_between_two', () {
      // Act: 25 degrees is nearer east (0) than south-east (60)
      final nearest = directions.of(at(25));

      // Assert
      expect(nearest, HexTopology.east.id);
    });

    test('should_give_west_when_the_swipe_turns_past_minus_180_degrees', () {
      // Act: 190 degrees is -170, 10 degrees from west
      final nearest = directions.of(at(190));

      // Assert
      expect(nearest, HexTopology.west.id);
    });

    test('should_throw_when_the_board_has_no_directions', () {
      // Act
      SwipeDirection build() => SwipeDirection(keyedLayout, const []);

      // Assert
      expect(build, throwsStateError);
    });

    test('should_give_no_direction_when_the_swipe_has_no_length', () {
      // Act
      final nearest = directions.of(Offset.zero);

      // Assert
      expect(nearest, isNull);
    });
  });
}

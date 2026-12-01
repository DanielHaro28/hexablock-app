import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:test/test.dart';

import '../support/hex_mother.dart';

void main() {
  const topology = HexMother.topology;

  /// Each axis with the coordinate that stays constant along its lines.
  final constantOf = {
    HexTopology.axisR: (HexCoord c) => c.r,
    HexTopology.axisQ: (HexCoord c) => c.q,
    HexTopology.axisS: (HexCoord c) => c.s,
  };

  List<int> lengths(Iterable<List<HexCoord>> lines) => [
    for (final line in lines) line.length,
  ];

  group('RN-HEX-02', () {
    test('should_add_the_direction_offset_when_stepping_from_a_cell', () {
      // Arrange
      const from = HexCoord(1, 1);
      final expected = {
        HexTopology.east: const HexCoord(2, 1),
        HexTopology.west: const HexCoord(0, 1),
        HexTopology.northEast: const HexCoord(2, 0),
        HexTopology.southWest: const HexCoord(0, 2),
        HexTopology.northWest: const HexCoord(1, 0),
        HexTopology.southEast: const HexCoord(1, 2),
      };

      // Act
      final reached = {
        for (final direction in expected.keys)
          direction: topology.step(from, direction),
      };

      // Assert
      expect(reached, expected);
    });

    test('should_run_east_southeast_and_southwest_when_going_forward', () {
      // Arrange
      final forward = topology.directions.where((d) => d.forward);

      // Act
      final byAxis = {for (final d in forward) d.axis: d};

      // Assert
      expect(byAxis, {
        HexTopology.axisR: HexTopology.east,
        HexTopology.axisQ: HexTopology.southEast,
        HexTopology.axisS: HexTopology.southWest,
      });
    });

    test('should_throw_when_stepping_in_a_direction_of_another_topology', () {
      // Arrange
      const foreign = Direction('N', axis: Axis('columns'), forward: false);

      // Act
      HexCoord act() => topology.step(const HexCoord(0, 0), foreign);

      // Assert
      expect(act, throwsArgumentError);
    });
  });

  group('RN-HEX-03', () {
    test('should_list_six_neighbors_when_the_cell_is_inside_the_board', () {
      // Arrange
      final board = HexMother.board(radius: 2);

      // Act
      final neighbors = board.neighbors(const HexCoord(0, 0));

      // Assert
      expect(neighbors, hasLength(6));
    });

    test('should_list_four_neighbors_when_the_cell_is_on_an_edge', () {
      // Arrange
      final board = HexMother.board(radius: 2);

      // Act
      final neighbors = board.neighbors(const HexCoord(1, -2));

      // Assert
      expect(neighbors, const [
        HexCoord(2, -2),
        HexCoord(1, -1),
        HexCoord(0, -1),
        HexCoord(0, -2),
      ]);
    });

    test('should_list_three_neighbors_when_the_cell_is_a_corner', () {
      // Arrange
      final board = HexMother.board(radius: 2);

      // Act
      final neighbors = board.neighbors(const HexCoord(2, -2));

      // Assert
      expect(neighbors, const [
        HexCoord(2, -1),
        HexCoord(1, -1),
        HexCoord(1, -2),
      ]);
    });
  });

  group('RN-HEX-04', () {
    test('should_list_the_axes_r_q_and_s_in_that_order_when_asked', () {
      // Act
      final axes = topology.axes;

      // Assert
      expect(axes, const [
        HexTopology.axisR,
        HexTopology.axisQ,
        HexTopology.axisS,
      ]);
    });

    test('should_read_rows_west_to_east_when_listing_lines_of_axis_r', () {
      // Arrange
      final cells = HexMother.cells(radius: 2);

      // Act
      final first = topology.lines(cells, HexTopology.axisR).first;

      // Assert
      expect(first, const [HexCoord(0, -2), HexCoord(1, -2), HexCoord(2, -2)]);
    });

    test('should_read_northwest_to_southeast_when_listing_lines_of_axis_q', () {
      // Arrange
      final cells = HexMother.cells(radius: 2);

      // Act
      final first = topology.lines(cells, HexTopology.axisQ).first;

      // Assert
      expect(first, const [HexCoord(-2, 0), HexCoord(-2, 1), HexCoord(-2, 2)]);
    });

    test('should_read_northeast_to_southwest_when_listing_lines_of_axis_s', () {
      // Arrange
      final cells = HexMother.cells(radius: 2);

      // Act
      final first = topology.lines(cells, HexTopology.axisS).first;

      // Assert
      expect(first, const [HexCoord(2, 0), HexCoord(1, 1), HexCoord(0, 2)]);
    });

    for (final MapEntry(key: axis, value: constant) in constantOf.entries) {
      test(
        'should_keep_${axis.id}_constant_when_listing_the_lines_of_axis_${axis.id}',
        () {
          // Arrange
          final cells = HexMother.cells(radius: 2);

          // Act
          final lines = topology.lines(cells, axis);

          // Assert
          expect([
            for (final line in lines) line.map(constant).toSet().length,
          ], everyElement(1));
        },
      );
    }
  });

  group('RN-HEX-05', () {
    // 3R(R + 1) + 1 cells for radius R.
    for (final (radius, count) in const [
      (0, 1),
      (1, 7),
      (2, 19),
      (3, 37),
      (4, 61),
    ]) {
      test('should_have_${count}_cells_when_the_radius_is_$radius', () {
        // Arrange
        final spec = HexMother.spec(radius: radius);

        // Act
        final cells = topology.cellsOf(spec);

        // Assert
        expect(cells, hasLength(count));
      });
    }

    test(
      'should_keep_every_cell_within_the_radius_when_building_a_hexagon',
      () {
        // Arrange
        const radius = 4;
        final spec = HexMother.spec(radius: radius);

        // Act
        final cells = topology.cellsOf(spec);

        // Assert
        expect(
          cells,
          everyElement(
            predicate<HexCoord>(
              (c) =>
                  [c.q.abs(), c.r.abs(), c.s.abs()].every((v) => v <= radius),
              'within radius $radius',
            ),
          ),
        );
      },
    );

    for (final axis in topology.axes) {
      test(
        'should_have_lines_of_3_4_5_4_3_on_axis_${axis.id}_when_the_radius_is_2',
        () {
          // Arrange
          final cells = HexMother.cells(radius: 2);

          // Act
          final lines = topology.lines(cells, axis);

          // Assert
          expect(lengths(lines), const [3, 4, 5, 4, 3]);
        },
      );

      test(
        'should_have_lines_of_5_to_9_and_back_on_axis_${axis.id}_when_the_radius_is_4',
        () {
          // Arrange
          final cells = HexMother.cells(radius: 4);

          // Act
          final lines = topology.lines(cells, axis);

          // Assert
          expect(lengths(lines), const [5, 6, 7, 8, 9, 8, 7, 6, 5]);
        },
      );
    }

    for (final (radius, count) in const [(2, 15), (4, 27)]) {
      test('should_have_${count}_lines_when_the_radius_is_$radius', () {
        // Arrange
        final board = HexMother.board(radius: radius);

        // Act
        final lines = board.lines();

        // Assert
        expect(lines, hasLength(count));
      });
    }

    final invalid = {
      'the_shape_is_not_a_hexagon': ShapeSpec('rectangle', [2]),
      'the_hexagon_has_no_radius': ShapeSpec(HexTopology.hexagon, []),
      'the_hexagon_has_two_radii': ShapeSpec(HexTopology.hexagon, [2, 2]),
      'the_radius_is_negative': ShapeSpec(HexTopology.hexagon, [-1]),
    };
    for (final MapEntry(key: condition, value: spec) in invalid.entries) {
      test('should_throw_when_$condition', () {
        // Act
        Set<HexCoord> act() => topology.cellsOf(spec);

        // Assert
        expect(act, throwsArgumentError);
      });
    }
  });

  group('RN-HEX-06', () {
    test(
      'should_map_q_r_s_to_minus_r_minus_s_minus_q_when_rotating_a_cell',
      () {
        // Arrange
        const cell = HexCoord(1, 1);

        // Act
        final turned = topology.rotateCell(cell, HexTopology.clockwise);

        // Assert
        expect(turned, const HexCoord(-1, 2));
      },
    );

    test('should_turn_east_into_southeast_when_rotating_clockwise', () {
      // Arrange: the east neighbor of (0, 0); its southeast one is (0, 1)
      const east = HexCoord(1, 0);

      // Act
      final turned = topology.rotateCell(east, HexTopology.clockwise);

      // Assert
      expect(turned, const HexCoord(0, 1));
    });

    test('should_return_the_cell_when_rotating_six_times', () {
      // Arrange
      const start = HexCoord(3, -1);
      var cell = start;

      // Act
      for (var i = 0; i < 6; i++) {
        cell = topology.rotateCell(cell, HexTopology.clockwise);
      }

      // Assert
      expect(cell, start);
    });

    test('should_have_one_basic_rotation_when_the_grid_is_2d', () {
      // Act
      final rotations = topology.basicRotations;

      // Assert
      expect(rotations, const [HexTopology.clockwise]);
    });
  });

  group('RN-HEX-08', () {
    test('should_go_clockwise_from_northeast_when_listing_neighbors', () {
      // Arrange
      const cell = HexCoord(0, 0);

      // Act
      final neighbors = topology.neighbors(cell);

      // Assert: NE, E, SE, SW, W, NW.
      expect(neighbors, const [
        HexCoord(1, -1),
        HexCoord(1, 0),
        HexCoord(0, 1),
        HexCoord(-1, 1),
        HexCoord(-1, 0),
        HexCoord(0, -1),
      ]);
    });

    test('should_list_directions_in_the_neighbor_order_when_asked', () {
      // Act
      final directions = topology.directions;

      // Assert
      expect(directions, const [
        HexTopology.northEast,
        HexTopology.east,
        HexTopology.southEast,
        HexTopology.southWest,
        HexTopology.west,
        HexTopology.northWest,
      ]);
    });
  });

  group('RN-COM-16', () {
    test('should_sort_by_r_then_q_when_putting_cells_in_reading_order', () {
      // Arrange
      const cells = [HexCoord(0, 1), HexCoord(1, 0), HexCoord(2, -1)];

      // Act
      final sorted = topology.inReadingOrder(cells);

      // Assert
      expect(sorted, const [HexCoord(2, -1), HexCoord(1, 0), HexCoord(0, 1)]);
    });
  });

  group('RN-COM-15', () {
    test('should_use_the_origin_when_normalizing_any_cell', () {
      // Arrange
      const first = HexCoord(-3, 2);

      // Act
      final origin = topology.normalizationOrigin(first);

      // Assert
      expect(origin, const HexCoord(0, 0));
    });

    test(
      'should_move_by_the_vector_from_one_cell_to_another_when_translating',
      () {
        // Arrange
        const cell = HexCoord(1, 1);

        // Act
        final moved = topology.translate(
          cell,
          const HexCoord(0, 0),
          const HexCoord(-2, 3),
        );

        // Assert
        expect(moved, const HexCoord(-1, 4));
      },
    );
  });

  group('E-HEX-1', () {
    test('should_give_the_arc_0_0_0_1_minus1_2_when_rotating_it_once', () {
      // Arrange
      final arc = HexMother.arc();

      // Act
      final turned = topology.rotate(arc, HexTopology.clockwise);

      // Assert
      expect(turned.cells, {
        const HexCoord(0, 0),
        const HexCoord(0, 1),
        const HexCoord(-1, 2),
      });
    });

    test('should_return_the_arc_when_rotating_it_six_times', () {
      // Arrange
      final arc = HexMother.arc();
      var shape = arc;

      // Act
      for (var i = 0; i < 6; i++) {
        shape = topology.rotate(shape, HexTopology.clockwise);
      }

      // Assert
      expect(shape, arc);
    });

    test('should_find_six_orientations_when_the_arc_has_no_symmetry', () {
      // Arrange
      final arc = HexMother.arc();

      // Act
      final orientations = topology.orientations(arc);

      // Assert
      expect(orientations, hasLength(6));
    });
  });

  group('D-29', () {
    test('should_be_called_hex_when_registering_the_topology', () {
      // Act
      final id = topology.id;

      // Assert: saved with each game and used as the registry key.
      expect(id, 'hex');
    });

    test(
      'should_build_a_hex_board_when_visiting_a_topology_stored_as_any_coord',
      () {
        // Arrange
        const GridTopology<Coord> stored = HexTopology();

        // Act
        final board = stored.accept(_BoardBuilder(HexMother.spec(radius: 2)));

        // Assert
        expect(board, isA<HexBoard<FakeCell>>());
        expect(board.cells, hasLength(19));
      },
    );
  });

  group('contract (RN-COM-10 to 17), radius 2', () {
    checkTopologyContract(topology, HexMother.spec(radius: 2));
  });

  group('contract (RN-COM-10 to 17), radius 4', () {
    checkTopologyContract(topology, HexMother.spec(radius: 4));
  });
}

/// Builds an empty board with the real coordinate type of the visited
/// topology, as the composition root does (D-29).
final class _BoardBuilder implements TopologyVisitor<Board<Coord, FakeCell>> {
  _BoardBuilder(this.spec);

  final ShapeSpec spec;

  @override
  Board<Coord, FakeCell> visit<C extends Coord>(GridTopology<C> topology) =>
      Board<C, FakeCell>.of(topology, spec);
}

import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const red = FakeCell('red');
  const blue = FakeCell('blue');

  // Most tests use a 3 × 2 board, `BoardMother.empty(width: 3, height: 2)`:
  //   (0,0) (1,0) (2,0)
  //   (0,1) (1,1) (2,1)

  group('RN-COM-10', () {
    test('should_create_every_cell_empty_when_built_from_a_shape_spec', () {
      // Arrange
      final spec = BoardMother.spec(width: 3, height: 2);

      // Act
      final board = Board<FakeCoord, FakeCell>.of(BoardMother.topology, spec);

      // Assert
      expect(board.cells, hasLength(6));
      expect(board.emptyCells, hasLength(6));
    });

    test(
      'should_keep_the_cells_in_reading_order_when_built_from_unordered_cells',
      () {
        // Arrange
        const cells = [FakeCoord(1, 1), FakeCoord(0, 0), FakeCoord(0, 1)];

        // Act
        final board = Board<FakeCoord, FakeCell>(BoardMother.topology, cells);

        // Assert
        expect(board.cells, const [
          FakeCoord(0, 0),
          FakeCoord(0, 1),
          FakeCoord(1, 1),
        ]);
      },
    );

    test('should_throw_when_built_without_cells', () {
      // Arrange
      const cells = <FakeCoord>[];

      // Act
      Board<FakeCoord, FakeCell> create() => Board(BoardMother.topology, cells);

      // Assert
      expect(create, throwsArgumentError);
    });

    test('should_return_null_when_the_cell_is_empty', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      final content = board.cell(const FakeCoord(1, 1));

      // Assert
      expect(content, isNull);
    });

    test('should_contain_a_coordinate_when_it_belongs_to_the_board', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      final inside = board.contains(const FakeCoord(2, 1));

      // Assert
      expect(inside, isTrue);
    });

    test('should_not_contain_a_coordinate_when_it_is_off_the_board', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      final outside = board.contains(const FakeCoord(3, 1));

      // Assert
      expect(outside, isFalse);
    });

    test('should_return_the_content_when_the_cell_was_filled', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      final filled = board.withCells({const FakeCoord(1, 0): red});

      // Assert
      expect(filled.cell(const FakeCoord(1, 0)), red);
    });

    test('should_empty_the_cell_when_the_change_is_null', () {
      // Arrange
      final board = BoardMother.empty(
        width: 3,
        height: 2,
      ).withCells({const FakeCoord(1, 0): red});

      // Act
      final cleared = board.withCells({const FakeCoord(1, 0): null});

      // Assert
      expect(cleared.cell(const FakeCoord(1, 0)), isNull);
    });

    test(
      'should_list_occupied_cells_in_reading_order_when_asked_for_contents',
      () {
        // Arrange
        final board = BoardMother.empty(
          width: 3,
          height: 2,
        ).withCells({const FakeCoord(0, 1): blue, const FakeCoord(2, 0): red});

        // Act
        final contents = board.contents;

        // Assert
        expect(contents.keys, const [FakeCoord(2, 0), FakeCoord(0, 1)]);
        expect(contents.values, const [red, blue]);
      },
    );

    test('should_list_only_empty_cells_when_asked_for_empty_cells', () {
      // Arrange
      final board = BoardMother.empty(
        width: 3,
        height: 2,
      ).withCells({const FakeCoord(0, 0): red, const FakeCoord(1, 1): blue});

      // Act
      final empty = board.emptyCells;

      // Assert
      expect(empty, const [
        FakeCoord(1, 0),
        FakeCoord(2, 0),
        FakeCoord(0, 1),
        FakeCoord(2, 1),
      ]);
    });

    test('should_not_be_full_when_a_cell_is_empty', () {
      // Arrange
      final board = BoardMother.empty(width: 2)
          .withCells({const FakeCoord(0, 0): red});

      // Act
      final full = board.isFull;

      // Assert
      expect(full, isFalse);
    });

    test('should_be_full_when_every_cell_is_occupied', () {
      // Arrange
      final board = BoardMother.empty(width: 2)
          .withCells({const FakeCoord(0, 0): red, const FakeCoord(1, 0): blue});

      // Act
      final full = board.isFull;

      // Assert
      expect(full, isTrue);
    });
  });

  group('D-30', () {
    test('should_leave_the_original_board_unchanged_when_cells_change', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      board.withCells({const FakeCoord(1, 0): red});

      // Assert
      expect(board.cell(const FakeCoord(1, 0)), isNull);
    });

    test('should_be_equal_when_boards_have_the_same_cells_and_contents', () {
      // Arrange
      final a = BoardMother.empty(
        width: 3,
        height: 2,
      ).withCells({const FakeCoord(0, 0): red});
      final b = BoardMother.empty(
        width: 3,
        height: 2,
      ).withCells({const FakeCoord(0, 0): red});

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isTrue);
      expect(a.hashCode, b.hashCode);
    });

    test('should_be_equal_when_each_board_has_its_own_topology_instance', () {
      // Arrange: a registry might build a second, non-const instance
      final spec = BoardMother.spec(width: 2);
      // ignore: prefer_const_constructors
      final a = Board<FakeCoord, FakeCell>.of(FakeTopology(), spec);
      // ignore: prefer_const_constructors
      final b = Board<FakeCoord, FakeCell>.of(FakeTopology(), spec);

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isTrue);
      expect(a.hashCode, b.hashCode);
    });

    test('should_not_be_equal_when_contents_differ', () {
      // Arrange
      final a = BoardMother.empty(
        width: 3,
        height: 2,
      ).withCells({const FakeCoord(0, 0): red});
      final b = BoardMother.empty(
        width: 3,
        height: 2,
      ).withCells({const FakeCoord(0, 0): blue});

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isFalse);
    });
  });

  group('D-91', () {
    test('should_throw_when_reading_a_cell_outside_the_board', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      FakeCell? read() => board.cell(const FakeCoord(5, 0));

      // Assert
      expect(read, throwsArgumentError);
    });

    test('should_throw_when_changing_a_cell_outside_the_board', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      Board<FakeCoord, FakeCell> change() =>
          board.withCells({const FakeCoord(-1, 0): red});

      // Assert
      expect(change, throwsArgumentError);
    });

    test(
      'should_throw_when_asking_for_neighbors_of_a_cell_outside_the_board',
      () {
        // Arrange
        final board = BoardMother.empty(width: 3, height: 2);

        // Act
        List<FakeCoord> neighbors() => board.neighbors(const FakeCoord(9, 9));

        // Assert
        expect(neighbors, throwsArgumentError);
      },
    );

    test('should_throw_when_the_ray_starts_outside_the_board', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      Iterable<FakeCoord> ray() =>
          board.ray(const FakeCoord(7, 0), FakeTopology.west);

      // Assert
      expect(ray, throwsArgumentError);
    });
  });

  group('RN-COM-11', () {
    test(
      'should_drop_neighbors_outside_the_board_when_the_cell_is_on_the_border',
      () {
        // Arrange
        final board = BoardMother.empty(width: 3, height: 2);

        // Act
        final neighbors = board.neighbors(const FakeCoord(0, 0));

        // Assert
        expect(neighbors, const [FakeCoord(1, 0), FakeCoord(0, 1)]);
      },
    );
  });

  group('RN-COM-17', () {
    test(
      'should_list_neighbors_in_the_topology_order_when_the_cell_is_inside',
      () {
        // Arrange
        final board = BoardMother.empty(width: 3, height: 3);

        // Act
        final neighbors = board.neighbors(const FakeCoord(1, 1));

        // Assert: north, east, south, west (clockwise from 12 o'clock)
        expect(neighbors, const [
          FakeCoord(1, 0),
          FakeCoord(2, 1),
          FakeCoord(1, 2),
          FakeCoord(0, 1),
        ]);
      },
    );
  });

  group('RN-COM-12', () {
    test('should_return_the_lines_of_every_axis_when_asked_for_all_lines', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      final lines = board.lines();

      // Assert: 2 rows of 3, then 3 columns of 2
      expect(lines, const [
        [FakeCoord(0, 0), FakeCoord(1, 0), FakeCoord(2, 0)],
        [FakeCoord(0, 1), FakeCoord(1, 1), FakeCoord(2, 1)],
        [FakeCoord(0, 0), FakeCoord(0, 1)],
        [FakeCoord(1, 0), FakeCoord(1, 1)],
        [FakeCoord(2, 0), FakeCoord(2, 1)],
      ]);
    });

    test(
      'should_return_only_the_lines_of_that_axis_when_asked_for_one_axis',
      () {
        // Arrange
        final board = BoardMother.empty(width: 3, height: 2);

        // Act
        final lines = board.linesAlong(FakeTopology.columns);

        // Assert
        expect(lines, hasLength(3));
      },
    );
  });

  group('RN-COM-13', () {
    test('should_stop_the_ray_at_the_border_when_cast_from_a_board_cell', () {
      // Arrange
      final board = BoardMother.empty(width: 3, height: 2);

      // Act
      final ray = board.ray(const FakeCoord(0, 1), FakeTopology.east);

      // Assert
      expect(ray, const [FakeCoord(1, 1), FakeCoord(2, 1)]);
    });
  });
}

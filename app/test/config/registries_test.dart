import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/adapters/mappers/level_family.dart';
import 'package:hexablock_app/config/registries.dart';
import 'package:hexablock_app/config/topology_entry.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';

/// Tells the coordinate type an entry is visited with.
final class _CoordType implements TopologyEntryVisitor<Type> {
  const _CoordType();

  @override
  Type visit<C extends Coord>(TopologyEntry<C> entry) => C;
}

List<int> _cell(HexCoord cell) => [cell.q, cell.r];

HexCoord _hex(List<int> cell) => HexCoord(cell[0], cell[1]);

void main() {
  group('ARQ-02 §3.1', () {
    test('should_visit_with_the_real_coordinate_when_added_without_a_type', () {
      // Arrange
      final registry = TopologyRegistry()
        ..add(const TopologyEntry(HexTopology(), HexLayout(), _hex, _cell));

      // Act
      final type = registry['hex'].accept(const _CoordType());

      // Assert
      expect(type, HexCoord);
    });

    test('should_throw_a_state_error_when_the_topology_is_not_registered', () {
      // Arrange
      final registry = TopologyRegistry();

      // Act
      TopologyEntry<Coord> find() => registry['square'];

      // Assert
      expect(find, throwsStateError);
    });

    test('should_throw_a_state_error_when_a_topology_is_added_twice', () {
      // Arrange
      final registry = TopologyRegistry()
        ..add(const TopologyEntry(HexTopology(), HexLayout(), _hex, _cell));

      // Act
      void addAgain() => registry.add(
        const TopologyEntry(HexTopology(), HexLayout(), _hex, _cell),
      );

      // Assert
      expect(addAgain, throwsStateError);
    });

    test('should_throw_a_state_error_when_the_variant_is_not_registered', () {
      // Arrange
      final registry = VariantRegistry();

      // Act
      void find() => registry['hexa-x'];

      // Assert
      expect(find, throwsStateError);
    });
  });

  group('NAV-01', () {
    test('should_not_contain_a_variant_when_it_is_not_registered', () {
      // Arrange
      final registry = VariantRegistry();

      // Act
      final contains = registry.contains('hexa-x');

      // Assert
      expect(contains, isFalse);
    });
  });

  group('D-205', () {
    test('should_throw_a_state_error_when_a_validator_is_added_twice', () {
      // Arrange
      final registry = LevelValidatorRegistry()
        ..add('hexa-sort', const FakeLevelValidator());

      // Act
      void addAgain() => registry.add('hexa-sort', const FakeLevelValidator());

      // Assert
      expect(addAgain, throwsStateError);
    });
  });

  group('D-213', () {
    test('should_throw_a_state_error_when_a_rule_is_added_twice', () {
      // Arrange
      final registry = ProgressModelRegistry()
        ..add('hexa-sort', ProgressMother.fewestMoves);

      // Act
      void addAgain() => registry.add('hexa-sort', ProgressMother.fewestMoves);

      // Assert
      expect(addAgain, throwsStateError);
    });

    test('should_have_no_rule_when_the_game_is_not_played_by_levels', () {
      // Arrange
      final registry = ProgressModelRegistry()
        ..add('hexa-sort', ProgressMother.fewestMoves);

      // Act
      final rule = registry.of('hexa-lines');

      // Assert
      expect(rule, isNull);
    });
  });

  group('D-232', () {
    test('should_throw_a_state_error_when_a_level_family_is_added_twice', () {
      // Arrange
      final registry = LevelFamilyRegistry()
        ..add('hexa-sort', const LevelFamily('sort', anyTopology: true));

      // Act
      void addAgain() => registry.add(
        'hexa-sort',
        const LevelFamily('sorts', anyTopology: true),
      );

      // Assert
      expect(addAgain, throwsStateError);
    });

    test('should_throw_a_state_error_when_two_games_share_a_prefix', () {
      // Arrange
      final registry = LevelFamilyRegistry()
        ..add('hexa-sort', const LevelFamily('sort', anyTopology: true));

      // Act
      void addAnother() => registry.add(
        'hexa-fill',
        const LevelFamily('sort', anyTopology: true),
      );

      // Assert
      expect(addAnother, throwsStateError);
    });

    test('should_throw_an_argument_error_when_the_prefix_is_not_letters', () {
      // Arrange
      final registry = LevelFamilyRegistry();

      // Act
      void add() => registry.add(
        'hexa-fill',
        const LevelFamily('fill-', anyTopology: true),
      );

      // Assert
      expect(add, throwsArgumentError);
    });

    test('should_have_no_family_when_the_game_is_not_played_by_levels', () {
      // Arrange
      final registry = LevelFamilyRegistry()
        ..add('hexa-sort', const LevelFamily('sort', anyTopology: true))
        ..seal();

      // Act
      final family = registry.of('hexa-lines');

      // Assert
      expect(family, isNull);
    });
  });

  group('D-282', () {
    test('should_throw_a_state_error_when_read_before_it_is_sealed', () {
      // Arrange
      final registry = LevelFamilyRegistry()
        ..add('hexa-sort', const LevelFamily('sort', anyTopology: true));

      // Act
      void read() => registry.of('hexa-sort');

      // Assert
      expect(read, throwsStateError);
    });

    test('should_throw_a_state_error_when_a_family_is_added_after_sealing', () {
      // Arrange
      final registry = LevelFamilyRegistry()..seal();

      // Act
      void add() => registry.add(
        'hexa-fill',
        const LevelFamily('fill', anyTopology: true),
      );

      // Assert
      expect(add, throwsStateError);
    });
  });
}

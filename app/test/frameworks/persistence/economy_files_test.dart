import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/economy_files_test_api.dart';

/// The economy configuration and the shop catalog that ship are the
/// tables of the rules (RN-COM-04): the same files the API reads.
void main() {
  group('E-ECO-1', () {
    test('should_earn_134_jars_when_the_example_profile_is_read_with_the_shipped_economy', () async {
      // Arrange
      final files = EconomyFilesTestApi();

      // Act
      await files.whenTheFilesAreRead();

      // Assert: S1 (2 goals) and S2 (3) of Sort, F1 2★ and F2 3★ of Fit, and
      // Lines records of 12 850 on hexagons and 2 400 on squares, which
      // reaches the achievement of the Bomb (RN-ECO-14).
      files.thenTheProfileEarns(
        {
          const GameKey('hexa-sort', 'hex'): ProgressMother.levels({
            's1': ProgressMother.attempt(),
            's2': ProgressMother.attempt(),
          }),
          const GameKey('hexa-fit', 'hex'): ProgressMother.levels({
            'f1': ProgressMother.attempt(stars: 2),
            'f2': ProgressMother.attempt(stars: 3),
          }),
          const GameKey('hexa-lines', 'hex'): ProgressMother.record(
            score: 12850,
          ),
          const GameKey('hexa-lines', 'square'): ProgressMother.record(
            score: 2400,
          ),
        },
        levels: [
          LevelMother.level(
            id: 's1',
            game: 'hexa-sort',
            shape: 'hex',
            variant: {'goals': 2},
          ),
          LevelMother.level(
            id: 's2',
            order: 2,
            game: 'hexa-sort',
            shape: 'hex',
            variant: {'goals': 3},
          ),
          LevelMother.level(id: 'f1', game: 'hexa-fit', shape: 'hex'),
          LevelMother.level(id: 'f2', order: 2, game: 'hexa-fit', shape: 'hex'),
        ],
        earned: 134,
        gifts: {'lines-bomb': 1},
      );
    });
  });

  group('RN-ECO-14', () {
    test(
      'should_give_one_sort_hammer_when_level_5_of_hexa_sort_is_completed',
      () async {
        // Arrange
        final files = EconomyFilesTestApi();

        // Act
        await files.whenTheFilesAreRead();

        // Assert: 50 + 10 + 5 goals.
        files.thenTheProfileEarns(
          {
            const GameKey('hexa-sort', 'hex'): ProgressMother.levels({
              'sort-any-005': ProgressMother.attempt(),
            }),
          },
          levels: [
            LevelMother.level(
              id: 'sort-any-005',
              order: 5,
              game: 'hexa-sort',
              shape: 'any',
              variant: {'goals': 5},
            ),
          ],
          earned: 65,
          gifts: {'sort-hammer': 1},
        );
      },
    );

    test(
      'should_give_one_bee_eye_when_level_5_of_hexa_fit_is_completed',
      () async {
        // Arrange
        final files = EconomyFilesTestApi();

        // Act
        await files.whenTheFilesAreRead();

        // Assert: 50 + 10 + 5 × 1 star.
        files.thenTheProfileEarns(
          {
            const GameKey('hexa-fit', 'hex'): ProgressMother.levels({
              'fit-hex-005': ProgressMother.attempt(stars: 1),
            }),
          },
          levels: [
            LevelMother.level(
              id: 'fit-hex-005',
              order: 5,
              game: 'hexa-fit',
              shape: 'hex',
            ),
          ],
          earned: 65,
          gifts: {'fit-eye': 1},
        );
      },
    );

    test('should_give_one_broom_when_hexa_merge_reaches_5000', () async {
      // Arrange
      final files = EconomyFilesTestApi();

      // Act
      await files.whenTheFilesAreRead();

      // Assert: 50 + 5.
      files.thenTheProfileEarns(
        {
          const GameKey('hexa-merge', 'hex'): ProgressMother.record(
            score: 5000,
          ),
        },
        levels: const [],
        earned: 55,
        gifts: {'merge-broom': 1},
      );
    });
  });

  group('RN-ECO-11', () {
    test('should_pay_at_most_25_when_a_record_is_very_high', () async {
      // Arrange
      final files = EconomyFilesTestApi();

      // Act
      await files.whenTheFilesAreRead();

      // Assert: 50 + 25, not 50 + 30; and the Bomb of its 5 000.
      files.thenTheProfileEarns(
        {
          const GameKey('hexa-lines', 'hex'): ProgressMother.record(
            score: 30000,
          ),
        },
        levels: const [],
        earned: 75,
        gifts: {'lines-bomb': 1},
      );
    });
  });

  group('RN-POD-10', () {
    test('should_allow_3_powers_per_game_when_the_economy_is_read', () async {
      // Arrange
      final files = EconomyFilesTestApi();

      // Act
      await files.whenTheFilesAreRead();

      // Assert
      files.thenThePowersPerGameAre(3);
    });
  });

  group('RN-POD-11', () {
    test(
      'should_price_every_power_of_the_rules_when_the_catalog_is_read',
      () async {
        // Arrange
        final files = EconomyFilesTestApi();

        // Act
        await files.whenTheFilesAreRead();

        // Assert: the table of 02-RN-PODERES §5.
        for (final (power, price) in const [
          ('sort-hammer', 30),
          ('sort-swap', 25),
          ('sort-reroll', 15),
          ('lines-bomb', 35),
          ('lines-tray', 20),
          ('lines-drop', 15),
          ('merge-hammer', 30),
          ('merge-swap', 25),
          ('merge-broom', 30),
          ('fit-eye', 15),
          ('fit-hourglass', 15),
          ('fit-melt', 20),
        ]) {
          files.thenThePriceOfThePowerIs(power, price);
        }
      },
    );
  });

  group('RN-TND-02', () {
    test('should_have_the_initial_catalog_when_the_catalog_is_read', () async {
      // Arrange
      final files = EconomyFilesTestApi();

      // Act
      await files.whenTheFilesAreRead();

      // Assert: the table of 02-RN-TIENDA §1.
      files
        ..thenTheItemIs(
          'pack-sort-hammer-3',
          price: 75,
          key: 'sort-hammer',
          units: 3,
        )
        ..thenTheItemIs(
          'pack-lines-bomb-3',
          price: 90,
          key: 'lines-bomb',
          units: 3,
        )
        ..thenTheItemIs(
          'pack-merge-broom-3',
          price: 75,
          key: 'merge-broom',
          units: 3,
        )
        ..thenTheItemIs('pack-fit-eye-3', price: 40, key: 'fit-eye', units: 3)
        ..thenTheItemIs('theme-lavanda', price: 120, key: 'theme-lavanda')
        ..thenTheItemIs('theme-menta', price: 120, key: 'theme-menta')
        ..thenTheItemIs('theme-noche', price: 150, key: 'theme-noche')
        ..thenTheItemIs('avatar-abi-taza', price: 40, key: 'avatar-abi-taza')
        ..thenTheItemIs(
          'avatar-abi-celebrando',
          price: 40,
          key: 'avatar-abi-celebrando',
        )
        ..thenTheItemIs('avatar-avispa', price: 60, key: 'avatar-avispa')
        ..thenTheItemIs('avatar-flor', price: 40, key: 'avatar-flor')
        ..thenTheItemIs('avatar-tarro', price: 40, key: 'avatar-tarro')
        ..thenTheItemIs('avatar-panal', price: 40, key: 'avatar-panal')
        ..thenTheItemIs('avatar-mariquita', price: 60, key: 'avatar-mariquita')
        ..thenTheItemIs('avatar-caracol', price: 60, key: 'avatar-caracol')
        ..thenTheItemIs('avatar-oruga', price: 60, key: 'avatar-oruga')
        ..thenTheItemIs('avatar-mariposa', price: 60, key: 'avatar-mariposa')
        ..thenEveryItemHasItsNames();
    });
  });

  group('RN-COM-04', () {
    for (final (what, file) in const [
      ('the economy is not an object', '[]'),
      (
        'a reward has an unknown kind',
        '{"startingGift": 50, "powersPerGame": 3, "rewards": {"g": {"kind": "time"}}, "achievements": []}',
      ),
      (
        'a reward pays negative honey',
        '{"startingGift": 50, "powersPerGame": 3, "rewards": {"g": {"kind": "levels", "perLevel": -1}}, "achievements": []}',
      ),
      (
        'an achievement needs nothing',
        '{"startingGift": 50, "powersPerGame": 3, "rewards": {}, "achievements": [{"gameId": "g", "item": "x"}]}',
      ),
    ]) {
      test('should_fail_when_$what', () async {
        // Arrange
        final files = EconomyFilesTestApi().givenTheEconomyFile(file);

        // Act
        await files.whenTheFilesAreRead();

        // Assert
        files.thenReadingFails();
      });
    }

    for (final (what, file) in const [
      ('the catalog has no items', '{}'),
      (
        'an item has an unknown kind',
        '{"items": [{"id": "x", "kind": "car", "price": 5, "order": 1, "name": {}}]}',
      ),
      (
        'a pack has no power',
        '{"items": [{"id": "x", "kind": "pack", "units": 3, "price": 5, "order": 1, "name": {}}]}',
      ),
      (
        'two items share an id',
        '{"items": [{"id": "x", "kind": "theme", "look": "a", "price": 5, "order": 1, "name": {}}, {"id": "x", "kind": "theme", "look": "b", "price": 5, "order": 2, "name": {}}]}',
      ),
    ]) {
      test('should_fail_when_$what', () async {
        // Arrange
        final files = EconomyFilesTestApi().givenTheCatalogFile(file);

        // Act
        await files.whenTheFilesAreRead();

        // Assert
        files.thenReadingFails();
      });
    }
  });

  group('RN-TND-04', () {
    const power =
        '{"id": "p", "kind": "power", "power": "pw", "price": 5, "order": 1, "name": {"es": "a", "en": "a"}}';
    String pack(int units, {String name = '{"es": "a", "en": "a"}'}) =>
        '{"id": "k", "kind": "pack", "power": "pw", "units": $units, "price": 5, "order": 2, "name": $name}';
    String theme(String look) =>
        '{"id": "t", "kind": "theme", "look": "$look", "price": 5, "order": 3, "name": {"es": "a", "en": "a"}}';
    String avatar(String look) =>
        '{"id": "v", "kind": "avatar", "look": "$look", "price": 5, "order": 4, "name": {"es": "a", "en": "a"}}';

    for (final (what, items) in [
      ('a pack brings one unit', [power, pack(1)]),
      ('a pack brings eleven units', [power, pack(11)]),
      ('a pack is of a power nobody sells', [pack(3)]),
      ('an item has no name in english', [power, pack(3, name: '{"es": "a"}')]),
      (
        'an item has an empty name',
        [power, pack(3, name: '{"es": "a", "en": " "}')],
      ),
      (
        'a price is zero',
        [
          '{"id": "p", "kind": "power", "power": "pw", "price": 0, "order": 1, "name": {"es": "a", "en": "a"}}',
        ],
      ),
    ]) {
      test('should_fail_when_$what', () async {
        // Arrange
        final files = EconomyFilesTestApi().givenTheCatalogFile(
          '{"items": [${items.join(',')}]}',
        );

        // Act
        await files.whenTheFilesAreRead();

        // Assert
        files.thenReadingFails();
      });
    }

    for (final (what, items) in [
      ('a theme names a set of tokens the app lacks', [theme('rosa')]),
      ('an avatar names a drawing the app lacks', [avatar('perro')]),
    ]) {
      test('should_fail_when_$what', () async {
        // Arrange
        final files = EconomyFilesTestApi()
            .givenTheCatalogFile('{"items": [${items.join(',')}]}')
            .givenTheAppHas(themes: {'lavanda'}, avatars: {'abi-taza'});

        // Act
        await files.whenTheFilesAreRead();

        // Assert
        files.thenReadingFails();
      });
    }

    test('should_read_the_catalog_when_it_passes_every_check', () async {
      // Arrange
      final files = EconomyFilesTestApi()
          .givenTheCatalogFile(
            '{"items": [$power, ${pack(3)}, ${theme('lavanda')}, ${avatar('abi-taza')}]}',
          )
          .givenTheAppHas(themes: {'lavanda'}, avatars: {'abi-taza'});

      // Act
      await files.whenTheFilesAreRead();

      // Assert
      files.thenTheItemIs('k', price: 5, key: 'pw', units: 3);
    });
  });

  group('RN-POD-42', () {
    test(
      'should_have_a_drawing_for_every_power_when_the_catalog_is_read',
      () async {
        // Arrange
        final files = EconomyFilesTestApi();

        // Act
        await files.whenTheFilesAreRead();

        // Assert
        await files.thenEveryPowerHasItsIcon();
      },
    );
  });
}

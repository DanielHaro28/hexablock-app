import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The wallet is a pure function of the reward, the spend history and the
/// catalog (RN-ECO-21), so it is built directly with the values of
/// [EconomyMother], [SpendEntryMother] and [ShopMother] (D-176: no Testing
/// API for pure functions).
void main() {
  Wallet walletOf(
    int earned,
    List<SpendEntry> entries, {
    Map<String, int> gifts = const {},
  }) => Wallet.of(
    earnings: EconomyMother.earnings(earned, gifts),
    entries: entries,
    catalog: ShopMother.catalog(),
  );

  group('E-ECO-2', () {
    // The profile of E-ECO-1: 134 jars and the Bomb of its Lines record.
    const gifts = {EconomyMother.bomb: 1};
    final bought = [
      SpendEntryMother.purchase(ShopMother.hammerPack, jars: 75, units: 3),
      SpendEntryMother.powerFromInventory(ShopMother.bomb),
      SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35),
    ];

    test('should_leave_24_jars_3_hammers_and_no_bomb_when_a_pack_and_two'
        '_bombs_are_spent', () {
      // Arrange
      final entries = bought;

      // Act
      final wallet = walletOf(134, entries, gifts: gifts);

      // Assert
      expect(
        (
          wallet.balance,
          wallet.units(ShopMother.hammer),
          wallet.units(ShopMother.bomb),
        ),
        (24, 3, 0),
      );
    });

    test('should_not_pay_a_theme_of_120_when_24_jars_are_left', () {
      // Arrange
      final wallet = walletOf(134, bought, gifts: gifts);

      // Act
      final canPay = wallet.canPay(120);

      // Assert
      expect(canPay, isFalse);
    });

    test('should_keep_24_jars_and_leave_2_hammers_when_one_is_used_from_the'
        '_inventory', () {
      // Arrange
      final entries = [
        ...bought,
        SpendEntryMother.powerFromInventory(ShopMother.hammer),
      ];

      // Act
      final wallet = walletOf(134, entries, gifts: gifts);

      // Assert
      expect((wallet.balance, wallet.units(ShopMother.hammer)), (24, 2));
    });
  });

  group('RN-ECO-21', () {
    test('should_add_the_gifts_to_the_inventory_when_there_are_no_entries', () {
      // Arrange
      const gifts = {EconomyMother.hammer: 1};

      // Act
      final wallet = walletOf(60, const [], gifts: gifts);

      // Assert
      expect(wallet.inventory, gifts);
    });

    test('should_keep_a_bought_theme_in_the_inventory_when_it_is_paid', () {
      // Arrange
      final entries = [SpendEntryMother.purchase(ShopMother.theme, jars: 120)];

      // Act
      final wallet = walletOf(200, entries);

      // Assert
      expect((wallet.spent, wallet.units(ShopMother.theme)), (120, 1));
    });

    test('should_count_an_item_the_catalog_does_not_know_as_itself', () {
      // Arrange
      final entries = [SpendEntryMother.purchase('avatar-new', jars: 10)];

      // Act
      final wallet = walletOf(50, entries);

      // Assert
      expect(wallet.units('avatar-new'), 1);
    });
  });

  group('RN-ECO-22', () {
    test('should_pay_when_the_price_leaves_the_balance_at_zero', () {
      // Arrange
      final wallet = walletOf(40, const []);

      // Act
      final canPay = wallet.canPay(40);

      // Assert
      expect(canPay, isTrue);
    });
  });

  group('RN-ECO-32', () {
    test('should_count_an_entry_once_when_it_arrives_twice', () {
      // Arrange
      final entry = SpendEntryMother.purchase(ShopMother.avatar, jars: 40);

      // Act
      final wallet = walletOf(60, [entry, entry]);

      // Assert
      expect(wallet.balance, 20);
    });

    test('should_pay_nothing_when_the_balance_is_negative', () {
      // Arrange
      final entries = [
        SpendEntryMother.purchase(ShopMother.avatar, jars: 40, id: 'a1'),
        SpendEntryMother.powerPaid(ShopMother.bomb, jars: 35, id: 'b1'),
      ];
      final wallet = walletOf(60, entries);

      // Act
      final canPay = wallet.canPay(0);

      // Assert
      expect((wallet.balance, canPay), (-15, false));
    });

    test('should_not_use_a_power_when_its_inventory_is_negative', () {
      // Arrange
      final entries = [
        SpendEntryMother.powerFromInventory(ShopMother.hammer, id: 'a'),
        SpendEntryMother.powerFromInventory(ShopMother.hammer, id: 'b'),
      ];
      final wallet = walletOf(50, entries, gifts: {ShopMother.hammer: 1});

      // Act
      final canUse = wallet.canUse(ShopMother.hammer);

      // Assert
      expect((wallet.units(ShopMother.hammer), canUse), (-1, false));
    });
  });

  group('RN-ECO-31', () {
    WalletSnapshot snapshotOf({int earned = 134, int spent = 110}) =>
        WalletSnapshot(
          earned: earned,
          spent: spent,
          inventory: const {ShopMother.hammer: 3},
          updatedAt: ProgressMother.now,
        );

    test('should_give_the_balance_of_the_server_when_a_snapshot_is_read', () {
      // Arrange
      final snapshot = snapshotOf();

      // Act
      final balance = snapshot.balance;

      // Assert
      expect(balance, 24);
    });

    test('should_be_equal_when_two_snapshots_have_the_same_values', () {
      // Arrange
      final snapshot = snapshotOf();

      // Act
      final same = snapshotOf();

      // Assert
      expect(same, snapshot);
    });

    test('should_not_change_its_inventory_when_someone_tries_to', () {
      // Arrange
      final snapshot = snapshotOf();

      // Act
      void change() => snapshot.inventory[ShopMother.hammer] = 9;

      // Assert
      expect(change, throwsUnsupportedError);
    });
  });
}

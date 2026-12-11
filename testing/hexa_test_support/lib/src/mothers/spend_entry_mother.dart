import 'package:hexa_application/hexa_application.dart';

import 'progress_mother.dart';

/// Valid entries of the spend history for the tests, built in one place
/// (D-176; Khorikov, p. 45), made at [ProgressMother.now] unless a test
/// says when.
abstract final class SpendEntryMother {
  /// Buying [item] for [jars], which adds [units] to the inventory.
  static SpendEntry purchase(
    String item, {
    required int jars,
    int units = 1,
    String? id,
    DateTime? at,
  }) => SpendEntry(
    id: id ?? 'buy-$item-$jars',
    kind: SpendKind.purchase,
    item: item,
    jars: jars,
    units: units,
    createdAt: at ?? ProgressMother.now,
  );

  /// Using the power [item] paying [jars] of honey (RN-POD-11).
  static SpendEntry powerPaid(String item, {required int jars, String? id}) =>
      SpendEntry(
        id: id ?? 'paid-$item',
        kind: SpendKind.power,
        item: item,
        jars: jars,
        units: 0,
        createdAt: ProgressMother.now,
      );

  /// Using the power [item] from the inventory: no honey, one unit less
  /// (RN-POD-11).
  static SpendEntry powerFromInventory(String item, {String? id}) => SpendEntry(
    id: id ?? 'used-$item',
    kind: SpendKind.power,
    item: item,
    jars: 0,
    units: -1,
    createdAt: ProgressMother.now,
  );
}

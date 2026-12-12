import 'package:hexa_application/hexa_application.dart';

/// The cosmetic of one kind the profile uses and the ones it can choose.
final class CosmeticState {
  /// The [choice], and whether the last one the player made [failed].
  const CosmeticState({
    this.choice = const CosmeticChoice(),
    this.failed = false,
  });

  /// The item in use and the ones in the inventory (RN-TND-20, 21).
  final CosmeticChoice choice;

  /// Whether the last choice could not be kept.
  final bool failed;

  @override
  bool operator ==(Object other) =>
      other is CosmeticState &&
      other.choice == choice &&
      other.failed == failed;

  @override
  int get hashCode => Object.hash(choice, failed);
}

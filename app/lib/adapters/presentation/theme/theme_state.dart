import 'package:hexa_application/hexa_application.dart';

/// The theme the app shows and the ones the player can choose.
final class ThemeState {
  /// The [choice], and whether the last one the player made [failed].
  const ThemeState({this.choice = const ThemeChoice(), this.failed = false});

  /// The theme in use and the ones in the inventory (RN-TND-20).
  final ThemeChoice choice;

  /// Whether the last choice could not be kept.
  final bool failed;

  @override
  bool operator ==(Object other) =>
      other is ThemeState && other.choice == choice && other.failed == failed;

  @override
  int get hashCode => Object.hash(choice, failed);
}

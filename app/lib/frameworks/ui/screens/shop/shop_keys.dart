import 'package:flutter/widgets.dart';

/// The stable keys of the shop screen (#174): a test finds what the player
/// sees by them, not by the type or the position of a widget.
abstract final class ShopKeys {
  /// The jar counter (RN-ECO-40).
  static const jarCounter = ValueKey<String>('shop-jar-counter');

  /// The notice that says why a purchase was not made, or why nothing can
  /// be bought (RN-TND-03, RN-ECO-37).
  static const notice = ValueKey<String>('shop-notice');

  /// The button to read the shop again (RNF-35).
  static const retry = ValueKey<String>('shop-retry');

  /// The chips that choose what the shop lists (D-286).
  static const categories = ValueKey<String>('shop-categories');

  /// The row of the item [id].
  static ValueKey<String> item(String id) => ValueKey<String>('shop-item-$id');

  /// The drawing beside the item [id] (D-291).
  static ValueKey<String> thumbnail(String id) =>
      ValueKey<String>('shop-thumbnail-$id');

  /// The button of the item [id]: «Buy» or «Use».
  static ValueKey<String> action(String id) =>
      ValueKey<String>('shop-action-$id');
}

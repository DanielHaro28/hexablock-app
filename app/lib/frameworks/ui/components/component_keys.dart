import 'package:flutter/widgets.dart';

/// The keys of the parts inside the design system components, so a test finds
/// them without knowing which widgets draw them (D-176).
///
/// A key only has to be unique among siblings: two components on the same
/// screen share them, and the caller tells them apart with the component's
/// own key.
abstract final class ComponentKeys {
  /// The fill and shadow of a tappable control.
  static const surface = ValueKey<String>('hexa-surface');

  /// The picture of an icon.
  static const icon = ValueKey<String>('hexa-icon');

  /// The picture of Abi.
  static const abi = ValueKey<String>('hexa-abi');

  /// The painted hexagon of a level bubble.
  static const hexagon = ValueKey<String>('hexa-hexagon');

  /// The button of the power [id] in the bar.
  static ValueKey<String> powerButton(String id) =>
      ValueKey<String>('hexa-power-$id');

  /// The way to the shop of the power bar.
  static const powerShop = ValueKey<String>('hexa-power-shop');

  /// The count badge of a round button.
  static const badge = ValueKey<String>('hexa-badge');

  /// The «more» button of a menu.
  static const menuButton = ValueKey<String>('hexa-menu-button');

  /// The item of a menu in the position [index].
  static ValueKey<String> menuItem(int index) =>
      ValueKey<String>('hexa-menu-item-$index');

  /// The left button of a top bar.
  static const topBarLeading = ValueKey<String>('hexa-top-bar-leading');

  /// The «?» button of a top bar.
  static const topBarHelp = ValueKey<String>('hexa-top-bar-help');

  /// The right button of a top bar.
  static const topBarTrailing = ValueKey<String>('hexa-top-bar-trailing');

  /// The title of a top bar.
  static const topBarTitle = ValueKey<String>('hexa-top-bar-title');

  /// The title of a variant card.
  static const cardTitle = ValueKey<String>('hexa-card-title');

  /// The description of a variant card.
  static const cardDescription = ValueKey<String>('hexa-card-description');

  /// The footer of a variant card.
  static const cardFooter = ValueKey<String>('hexa-card-footer');

  /// The chip of the choice that stands for [value].
  static ValueKey<String> chip(Object? value) =>
      ValueKey<String>('hexa-chip-$value');

  /// The note that says why a group of chips is locked.
  static const chipsNote = ValueKey<String>('hexa-chips-note');

  /// The star at [index] of a star row, first to last.
  static ValueKey<String> star(int index) =>
      ValueKey<String>('hexa-star-$index');

  /// The input of a text field.
  static const fieldInput = ValueKey<String>('hexa-field-input');

  /// The hint under a text field, shown while it has no error.
  static const fieldHint = ValueKey<String>('hexa-field-hint');

  /// The error under a text field.
  static const fieldError = ValueKey<String>('hexa-field-error');

  /// The button that shows or hides a password.
  static const fieldReveal = ValueKey<String>('hexa-field-reveal');

  /// The quiet chip that tells the player their session expired and opens
  /// sign-in when tapped (RN-COM-87, DIS-12).
  static const sessionExpiredNotice = ValueKey<String>(
    'hexa-session-expired-notice',
  );
}

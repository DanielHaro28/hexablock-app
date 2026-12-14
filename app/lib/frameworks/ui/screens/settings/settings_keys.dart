import 'package:flutter/widgets.dart';

/// The keys of the parts of the settings screen, so a test finds them
/// without knowing which widgets draw them (D-176).
abstract final class SettingsKeys {
  /// The top bar.
  static const topBar = ValueKey<String>('settings-top-bar');

  /// The switch of the sound effects (NAV-02).
  static const soundEffects = ValueKey<String>('settings-sound-effects');

  /// The switch of the music (NAV-02).
  static const music = ValueKey<String>('settings-music');

  /// The chips of the language (NAV-03).
  static const languageChips = ValueKey<String>('settings-language-chips');

  /// The theme section (TND-02).
  static const theme = ValueKey<String>('settings-theme');

  /// The chips of the themes (RN-TND-20).
  static const themeChips = ValueKey<String>('settings-theme-chips');

  /// The chips of the avatars (RN-TND-21).
  static const avatarChips = ValueKey<String>('settings-avatar-chips');

  /// The drawing of the avatar in use.
  static const avatar = ValueKey<String>('settings-avatar');

  /// The chips of the cell shape (NAV-08).
  static const cellShapeChips = ValueKey<String>('settings-cell-shape-chips');

  /// The note that a change could not be kept.
  static const saveFailed = ValueKey<String>('settings-save-failed');

  /// The account section (NAV-06).
  static const account = ValueKey<String>('settings-account');

  /// The button that opens the sign in (NAV-06).
  static const signIn = ValueKey<String>('settings-sign-in');

  /// The link that opens the account screen to create an account (NAV-06).
  static const createAccount = ValueKey<String>('settings-create-account');

  /// «Sesión iniciada como …», once an account signed in (API-02).
  static const signedInAs = ValueKey<String>('settings-signed-in-as');

  /// «Cerrar sesión», next to the account signed in (API-07).
  static const signOut = ValueKey<String>('settings-sign-out');

  /// The note that signing out did not work (API-07).
  static const signOutFailed = ValueKey<String>('settings-sign-out-failed');

  /// The version of the app.
  static const version = ValueKey<String>('settings-version');

  /// The chips that show or hide the symbols on the tiles.
  static const tileSymbolChips = ValueKey<String>('settings-tile-symbols');
}

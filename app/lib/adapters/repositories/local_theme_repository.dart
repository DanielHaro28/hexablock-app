import 'package:hexa_application/hexa_application.dart';

import 'stores/key_value_store.dart';

/// Per-profile theme choice persisted over [KeyValueStore] (RN-TND-20,
/// ADR-001). Only the shop item id is stored.
final class LocalThemeRepository implements IThemeRepository {
  /// Creates a theme repository backed by [_store].
  const LocalThemeRepository(this._store);

  /// Preference key for [profile]'s chosen theme.
  static String keyOf(ProfileId profile) => 'settings.theme.${profile.value}';

  final KeyValueStore _store;

  @override
  Future<String?> themeOf(ProfileId profile) =>
      _store.getString(keyOf(profile));

  @override
  Future<void> keep(ProfileId profile, String? itemId) => itemId == null
      ? _store.remove(keyOf(profile))
      : _store.setString(keyOf(profile), itemId);
}

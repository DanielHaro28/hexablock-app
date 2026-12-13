import 'package:hexa_application/hexa_application.dart';

/// The theme of each profile in memory for tests (D-56). While [failing],
/// every call throws a [PersistenceException] (D-39).
final class InMemoryThemeRepository implements IThemeRepository {
  final _chosen = <ProfileId, String>{};

  /// Whether the storage fails.
  bool failing = false;

  /// What [keep] does, at once, for the `given…` of a test.
  void seed(ProfileId profile, String itemId) => _chosen[profile] = itemId;

  /// What [profile] has kept, for the `then…` of a test.
  String? kept(ProfileId profile) => _chosen[profile];

  @override
  Future<String?> themeOf(ProfileId profile) async {
    _failIfAsked();
    return _chosen[profile];
  }

  @override
  Future<void> keep(ProfileId profile, String? itemId) async {
    _failIfAsked();
    if (itemId == null) {
      _chosen.remove(profile);
    } else {
      _chosen[profile] = itemId;
    }
  }

  void _failIfAsked() {
    if (failing) throw const PersistenceException();
  }
}

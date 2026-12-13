import 'package:hexa_application/hexa_application.dart';

/// The chosen themes while the app does not save (RN-COM-114).
final class MemoryThemeRepository implements IThemeRepository {
  final _chosen = <ProfileId, String>{};

  @override
  Future<String?> themeOf(ProfileId profile) async => _chosen[profile];

  @override
  Future<void> keep(ProfileId profile, String? itemId) async {
    if (itemId == null) {
      _chosen.remove(profile);
    } else {
      _chosen[profile] = itemId;
    }
  }
}

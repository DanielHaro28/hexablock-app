import 'package:hexa_application/hexa_application.dart';

/// A server of levels in memory for the use case tests (D-56): it answers
/// each cursor with the page it was given for it, or drops the connection
/// after the cursors in [dropsAfter], and counts the pages it was asked
/// for: the server is out of the app's hands, so how often the app calls
/// it is part of what the app does (Khorikov, cap. 8).
final class FakeLevelGateway implements ILevelGateway {
  /// A server with a page after each cursor of [pages] (`null`: the first
  /// page).
  FakeLevelGateway(Map<String?, LevelPage> pages) : _pages = Map.of(pages);

  final Map<String?, LevelPage> _pages;

  /// The cursors after which the connection drops.
  final Set<String?> dropsAfter = {};

  /// How many pages it was asked for.
  int get requests => _requests;
  var _requests = 0;

  @override
  Future<LevelPage> fetchPublished(GameKey game, {String? since}) async {
    _requests++;
    if (dropsAfter.contains(since)) throw const NetworkException();
    return _pages[since] ?? (throw StateError('no page after $since'));
  }
}

/// A validator for the use case tests (D-56): every level is valid except
/// the ones whose id is in [invalid].
final class FakeLevelValidator implements ILevelValidator {
  /// A validator that rejects the levels [invalid].
  const FakeLevelValidator([this.invalid = const {}]);

  /// The ids of the levels that break the rules of their variant.
  final Set<String> invalid;

  @override
  bool accepts(LevelDefinition level, GameKey game) =>
      !invalid.contains(level.id);
}

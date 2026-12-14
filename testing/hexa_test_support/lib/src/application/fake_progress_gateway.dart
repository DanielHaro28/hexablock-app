import 'package:hexa_application/hexa_application.dart';

/// The progress API in memory, for the use case tests (D-56).
///
/// By default it answers each section as it was sent, as the server does
/// when it has nothing better (RN-COM-83). A test sets in [consolidated]
/// what the server keeps for a game and shape after consolidating, and the
/// answer takes from it the results that were sent.
final class FakeProgressGateway implements IProgressGateway {
  /// What the server answers for each game and shape, instead of what was
  /// sent.
  final consolidated = <GameKey, VariantProgress>{};

  /// What reached the API, in order.
  final pushed = <GameProgress>[];

  /// All the progress the account has in the API, as [pullAll] gives it.
  final stored = <GameProgress>[];

  /// What [push] and [pullAll] throw, if set; nothing reaches the API
  /// then.
  AppException? failure;

  /// The games whose request throws [failure]; every game when empty.
  final failingGames = <String>{};

  /// If set, only the [failOnPush]-th `push` call (1-based) throws [failure].
  int? failOnPush;

  int _pushCount = 0;

  /// Runs while a request travels, before the API answers: what the player
  /// does on the device in that time.
  void Function()? whilePushing;

  /// Runs while [pullAll] travels, before the API answers.
  Future<void> Function()? whilePulling;

  @override
  Future<GameProgress> push(GameProgress update) async {
    _pushCount++;
    if (failure case final failure?
        when failOnPush != null
            ? _pushCount == failOnPush
            : (failingGames.isEmpty || failingGames.contains(update.gameId))) {
      throw failure;
    }
    pushed.add(update);
    whilePushing?.call();
    return GameProgress(update.gameId, {
      for (final MapEntry(:key, :value) in update.sections.entries)
        key: _answer(value, consolidated[GameKey(update.gameId, key)]),
    });
  }

  @override
  Future<List<GameProgress>> pullAll() async {
    if (failure case final failure?) throw failure;
    await whilePulling?.call();
    return List.unmodifiable(stored);
  }

  /// What the server answers for [sent] when it keeps [kept]: the value it
  /// keeps of each result that was sent, and only of those (RN-COM-86).
  static VariantProgress _answer(VariantProgress sent, VariantProgress? kept) =>
      switch ((sent, kept)) {
        (final LevelsProgress sent, final LevelsProgress kept) =>
          _answeredLevels(sent, kept),
        (HighScoreProgress(), final HighScoreProgress best) => best,
        _ => sent,
      };

  static LevelsProgress _answeredLevels(
    LevelsProgress sent,
    LevelsProgress kept,
  ) {
    final ranked = <String, LevelAttempt>{};
    for (final id in sent.levels.keys) {
      final source = kept.levels.containsKey(id) ? kept : sent;
      if (source.ranked[id] case final attempt?) ranked[id] = attempt;
    }
    return LevelsProgress({
      for (final MapEntry(:key, :value) in sent.levels.entries)
        key: kept.levels[key] ?? value,
    }, ranked: ranked);
  }
}

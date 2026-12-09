import 'package:hexa_application/hexa_application.dart';

/// The rankings of the API, in memory for tests (D-56): it answers what the
/// test says and keeps what it was asked for.
final class FakeLeaderboardGateway implements ILeaderboardGateway {
  /// What `fetch` answers, if it does not fail.
  LeaderboardPage? answer;

  /// What `fetch` throws instead of answering, as the real adapter does
  /// without a connection (D-39).
  AppException? failure;

  /// What happens while `fetch` runs, before it answers: a test uses it
  /// to change the profile while a ranking is on its way (H-04, D-246).
  void Function()? whileFetching;

  final List<LeaderboardQuery> _asked = [];

  /// The rankings asked for, in order.
  List<LeaderboardQuery> get asked => List.unmodifiable(_asked);

  @override
  Future<LeaderboardPage> fetch(LeaderboardQuery query) async {
    _asked.add(query);
    whileFetching?.call();
    if (failure case final failure?) throw failure;
    return answer ?? (throw StateError('Say what the API answers'));
  }
}

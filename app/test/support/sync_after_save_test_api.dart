import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/config/sync_after_save.dart';

/// The save of the progress of a game that asks for a sync, as a test sees
/// it (D-176, ESTRATEGIA-PRUEBAS §5.1, D-223).
///
/// A test only says what happens: `given…` sets how the save ends and
/// returns this API so the calls chain; a single `when…` saves; and
/// `then…` checks what the save answered and how many syncs were asked
/// for. The save is a stub that answers what the test says (D-56).
final class SyncAfterSaveTestApi {
  final _save = _StubSave();
  int _syncs = 0;
  Either<AppFailure, int>? _result;

  /// The save fails with [failure].
  SyncAfterSaveTestApi givenTheSaveFails(AppFailure failure) {
    _save.answer = Left(failure);
    return this;
  }

  /// A game that ended saves its progress.
  Future<void> whenTheProgressIsSaved() async {
    if (_result != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _result = await SyncAfterSave(_save, () => _syncs++).execute(());
  }

  /// A sync was asked for [times] times.
  void thenASyncWasAsked(int times) => expect(_syncs, times);

  /// The save answered [result], as if nothing came after it.
  void thenTheSaveAnswered(Either<AppFailure, int> result) =>
      expect(_result, result);
}

/// A save that answers [answer].
final class _StubSave implements ICommandService<(), int> {
  Either<AppFailure, int> answer = const Right(1);

  @override
  Future<Either<AppFailure, int>> execute(() command) async => answer;
}

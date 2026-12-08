import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/config/sync_after_import.dart';

/// The import of the guest's progress that asks for a sync, as a test sees
/// it (D-176, ESTRATEGIA-PRUEBAS §5.1, RN-COM-88).
///
/// A test only says what happens: `given…` sets how the import ends and
/// returns this API so the calls chain; a single `when…` imports; and
/// `then…` checks what the import answered and how many syncs were asked
/// for. The import is a stub that answers what the test says (D-56).
final class SyncAfterImportTestApi {
  final _import = _StubImport();
  int _syncs = 0;
  Either<AppFailure, GuestImport>? _result;

  /// The import takes [taken] games and shapes of the guest, and [saved]
  /// of them change the account's progress.
  SyncAfterImportTestApi givenTheImportTakes(int taken, {required int saved}) {
    _import.answer = Right(GuestImport(taken: taken, saved: saved));
    return this;
  }

  /// The import fails with [failure].
  SyncAfterImportTestApi givenTheImportFails(AppFailure failure) {
    _import.answer = Left(failure);
    return this;
  }

  /// The player accepts to import the guest's progress.
  Future<void> whenTheGuestProgressIsImported() async {
    if (_result != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _result = await SyncAfterImport(
      _import,
      () => _syncs++,
    ).execute(const ImportGuestProgress());
  }

  /// A sync was asked for [times] times.
  void thenASyncWasAsked(int times) => expect(_syncs, times);

  /// The import answered [result], as if nothing came after it.
  void thenTheImportAnswered(Either<AppFailure, GuestImport> result) =>
      expect(_result, result);
}

/// An import that answers [answer].
final class _StubImport
    implements ICommandService<ImportGuestProgress, GuestImport> {
  Either<AppFailure, GuestImport> answer = const Right(GuestImport.nothing);

  @override
  Future<Either<AppFailure, GuestImport>> execute(
    ImportGuestProgress command,
  ) async => answer;
}

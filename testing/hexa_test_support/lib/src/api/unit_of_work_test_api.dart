import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_unit_of_work.dart';

/// A unit of work whose work returns an `Either`, as a test sees it (D-171,
/// D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// `when…` runs one unit with `runEither`; `then…` checks what came back and
/// whether the database keeps or undoes what the unit wrote. The unit of
/// work is the in-memory one (D-56), which tells the units that ended with
/// an error: the ones a database rolls back.
final class UnitOfWorkTestApi {
  final _unitOfWork = FakeUnitOfWork();

  Either<AppFailure, int>? _result;
  Object? _error;

  /// The work of the unit returns [result].
  Future<void> whenTheWorkReturns(Either<AppFailure, int> result) =>
      _run(() async => result);

  /// The work of the unit throws [error].
  Future<void> whenTheWorkThrows(Object error) => _run(() async => throw error);

  /// The unit gave back [result], unchanged.
  void thenTheResultIs(Either<AppFailure, int> result) {
    expect(_error, isNull, reason: 'the unit threw $_error');
    expect(_result, result);
  }

  /// What the work threw came out of the unit unchanged.
  void thenTheErrorComesThrough(Object error) {
    expect(_error, same(error));
  }

  /// The unit ended normally: the database keeps what it wrote.
  void thenTheUnitIsKept() {
    expect(_unitOfWork.failed, 0);
  }

  /// The unit ended with an error: the database undoes what it wrote.
  void thenTheUnitIsUndone() {
    expect(_unitOfWork.failed, 1);
  }

  Future<void> _run(Future<Either<AppFailure, int>> Function() work) async {
    try {
      _result = await _unitOfWork.runEither(work);
    } on Object catch (error) {
      _error = error;
    }
  }
}

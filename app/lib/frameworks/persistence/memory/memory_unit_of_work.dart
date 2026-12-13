import 'dart:async';

import 'package:hexa_application/hexa_application.dart';

/// Units of work over memory, for «Jugar sin guardar» (RN-COM-114).
///
/// They run one at a time, as the Drift transactions do (D-158); a unit
/// started inside another one joins it. Nothing is rolled back.
final class MemoryUnitOfWork implements IUnitOfWork {
  // Created with the first unit, so it runs in the zone of its caller.
  Future<void>? _queue;

  @override
  Future<T> run<T>(Future<T> Function() work) {
    if (Zone.current[this] == true) return work();
    Future<T> inside() => runZoned(work, zoneValues: {this: true});
    final before = _queue;
    final result = before == null ? inside() : before.then((_) => inside());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

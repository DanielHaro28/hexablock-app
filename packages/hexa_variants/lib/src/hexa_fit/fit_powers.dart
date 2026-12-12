import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';

/// What the Bee Eye says (RN-HF-91).
enum FitEyeVerdict {
  /// Some placed pieces are in no solution: they are marked.
  marks,

  /// No piece is marked and a solution has all the placed pieces: «Vas
  /// bien».
  onTrack,

  /// No piece is marked, but no solution has all the placed pieces at once:
  /// «Así no se puede terminar».
  stuck,
}

/// The answer of the Bee Eye, which lasts until the next move (RN-HF-91).
///
/// It only says yes or no about what the player already placed: it never
/// carries a cell of a solution (RN-HF-13).
final class FitEyeReading {
  /// An answer with [verdict] that marks [marked].
  FitEyeReading(this.verdict, Set<PieceId> marked)
    : marked = Set.unmodifiable(marked);

  /// What the Eye concluded.
  final FitEyeVerdict verdict;

  /// The placed pieces that are in no solution: red on the screen.
  final Set<PieceId> marked;

  @override
  bool operator ==(Object other) =>
      other is FitEyeReading &&
      other.verdict == verdict &&
      other.marked.length == marked.length &&
      other.marked.containsAll(marked);

  @override
  int get hashCode => Object.hash(verdict, Object.hashAllUnordered(marked));

  @override
  String toString() => 'FitEyeReading($verdict, $marked)';
}

/// The time the Hourglass stopped (RN-HF-92).
///
/// The game keeps no clock: each use stores the active time at which it
/// started, which the screen reads from the timer and puts in the move. So
/// the rules stay deterministic and the saved game keeps the freeze as it
/// is. [taken] is what to subtract from the active time to get the time the
/// player is credited with.
final class FitFreeze {
  /// No freeze has run.
  const FitFreeze()
    : _closed = Duration.zero,
      _startedAt = null,
      _length = Duration.zero;

  const FitFreeze._(this._closed, this._startedAt, this._length);

  /// A freeze with [closed] time of uses already over, and a last one that
  /// started at [startedAt] and lasts [length].
  const FitFreeze.of({
    required Duration closed,
    required Duration startedAt,
    required Duration length,
  }) : this._(closed, startedAt, length);

  final Duration _closed;
  final Duration? _startedAt;
  final Duration _length;

  /// The active time the last use started at, if any.
  Duration? get startedAt => _startedAt;

  /// How long the last use stops the time.
  Duration get length => _length;

  /// The time of the uses that were already over before the last one.
  Duration get closed => _closed;

  /// Whether a use that started before is still stopping the time at
  /// [activeTime].
  bool isRunningAt(Duration activeTime) {
    final start = _startedAt;
    return start != null && activeTime < start + _length;
  }

  /// This freeze after a new use at [activeTime] that lasts [length]: the
  /// last one counts whole, since it was over (RN-HF-92).
  FitFreeze startedAtTime(Duration activeTime, Duration length) => FitFreeze._(
    _closed + (_startedAt == null ? Duration.zero : _length),
    activeTime,
    length,
  );

  /// The time stopped by [activeTime]: never more than the length of each use,
  /// and none of it before the use.
  Duration taken(Duration activeTime) {
    final start = _startedAt;
    if (start == null) return _closed;
    final running = activeTime - start;
    if (running <= Duration.zero) return _closed;
    return _closed + (running < _length ? running : _length);
  }

  @override
  bool operator ==(Object other) =>
      other is FitFreeze &&
      other._closed == _closed &&
      other._startedAt == _startedAt &&
      other._length == _length;

  @override
  int get hashCode => Object.hash(_closed, _startedAt, _length);

  @override
  String toString() => 'FitFreeze($_closed, $_startedAt, $_length)';
}

/// The power moves know which [PowerSpec] they are, written once here so the
/// catalog id lives in `hexa_variants` and not in the engine (D-266).
abstract final class FitPowerSpecs {
  /// Bee Eye: marks the placed pieces that are in no solution (RN-HF-91).
  static const eye = PowerSpec('fit-eye', changesBoard: false);

  /// Hourglass: stops the time for a while (RN-HF-92).
  static const hourglass = PowerSpec('fit-hourglass', changesBoard: false);

  /// Melt: changes a piece of the tray for single cells (RN-HF-93).
  static const melt = PowerSpec('fit-melt', target: PowerTarget.trayPiece);

  /// The three powers of Hexa Fit, in the order of the bar (RN-POD-40).
  static const all = [eye, hourglass, melt];
}

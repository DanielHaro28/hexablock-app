import 'package:hexa_application/hexa_application.dart';

/// The cell shape the app plays with now (RN-TOP-30 to 32): the one every
/// screen builds its games, levels and rankings with.
///
/// The screens are built without waiting, so the home screen, which every
/// game is opened from, calls [refresh] each time it reads its cards, and
/// the others read [id].
final class ActiveCellShape {
  /// Asks [_getCellShape] for the shape, among the ids of [available]; the
  /// app plays with [fallback] while the player never chose one.
  ActiveCellShape(
    this._getCellShape, {
    required this._available,
    required this._fallback,
  }) : _id = _fallback;

  final ICommandService<(), CellShapeChoice> _getCellShape;
  final Iterable<String> Function() _available;
  final String _fallback;

  /// The topology id of the shape, as of the last [refresh].
  String get id => _id;
  String _id;

  /// Generation counter so an older [refresh] finishing late never overwrites
  /// a newer one.
  int _generation = 0;
  Future<String>? _pending;

  /// Reads the shape again and returns its id. A shape the app does not offer
  /// reads as the default one; if it cannot be read, it stays as it was.
  ///
  /// When a newer [refresh] supersedes this call, it awaits and returns the
  /// newer result so displaced callers do not act on a stale shape.
  Future<String> refresh() {
    final token = ++_generation;
    final run = _refreshRun(token);
    _pending = run;
    return run;
  }

  Future<String> _refreshRun(int token) async {
    final result = await _getCellShape.execute(());
    if (token != _generation) {
      final latest = _pending;
      if (latest != null) return latest;
      return _id;
    }
    if (result case Right(:final value)) {
      final chosen = value.id;
      _id = chosen != null && _available().contains(chosen)
          ? chosen
          : _fallback;
    }
    return _id;
  }
}

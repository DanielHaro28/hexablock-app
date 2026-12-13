import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'cosmetic_state.dart';

/// The presenter of a cosmetic of the shop, the theme or the avatar
/// (RN-TND-20, 21, ARQ-03 §4). It holds no rules: what can be chosen comes
/// from the use cases.
///
/// [TSelect] is the command of the use case that keeps a choice.
abstract base class CosmeticCubit<TSelect> extends Cubit<CosmeticState> {
  /// A presenter that reads with [_read] and keeps with [_keep] the command
  /// [_command] makes of an item id, both already wrapped by their aspects.
  CosmeticCubit(this._read, this._keep, this._command)
    : super(const CosmeticState());

  final ICommandService<(), CosmeticChoice> _read;
  final ICommandService<TSelect, CosmeticChoice> _keep;
  final TSelect Function(String? itemId) _command;

  /// Grows each time the active profile changes, so an answer asked for the
  /// profile before is never shown.
  int _profile = 0;

  /// The last task asked for that is not done yet, or `null`.
  Future<void>? _queue;

  /// Reads the choice again: at startup, and when the wallet may have changed.
  /// If it cannot be read, the app keeps what it showed.
  Future<void> load() {
    final profile = _profile;
    return _inOrder(() async {
      final result = await _read.execute(());
      if (isClosed || profile != _profile) return;
      if (result case Right(:final value)) emit(CosmeticState(choice: value));
    });
  }

  /// Another profile plays now: nothing chosen shows until its own is
  /// read (RN-ECO-36).
  Future<void> profileChanged() {
    _profile++;
    if (!isClosed) emit(const CosmeticState());
    return load();
  }

  /// The player chooses the item [itemId], or none with `null`.
  Future<void> choose(String? itemId) {
    final profile = _profile;
    return _inOrder(() async {
      // The choice was of the profile before: the use case must not run.
      if (profile != _profile) return;
      final result = await _keep.execute(_command(itemId));
      if (isClosed || profile != _profile) return;
      emit(switch (result) {
        Right(:final value) => CosmeticState(choice: value),
        Left() => CosmeticState(choice: state.choice, failed: true),
      });
    });
  }

  /// Runs [task] once the ones asked for before are done, so a late read
  /// does not show what was there before a choice.
  Future<void> _inOrder(Future<void> Function() task) {
    final before = _queue;
    final done = before == null ? task() : before.then((_) => task());
    late final Future<void> settled;
    settled = done.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_queue, settled)) _queue = null;
    });
    _queue = settled;
    return done;
  }
}

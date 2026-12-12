import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'theme_state.dart';

/// The presenter of the theme (RN-TND-20, ARQ-03 §4): the whole app listens
/// to it, so a new theme shows at once. It holds no rules: what can be
/// chosen comes from [GetThemeUseCase] and [SelectThemeUseCase].
final class ThemeCubit extends Cubit<ThemeState> {
  /// A presenter over [getTheme] and [selectTheme], already wrapped by their
  /// aspects.
  ThemeCubit({required this._getTheme, required this._selectTheme})
    : super(const ThemeState());

  final ICommandService<(), ThemeChoice> _getTheme;
  final ICommandService<SelectTheme, ThemeChoice> _selectTheme;

  /// Grows each time the active profile changes, so an answer asked for the
  /// profile before is never shown.
  int _profile = 0;

  /// The last task asked for that is not done yet, or `null`.
  Future<void>? _queue;

  /// Reads the theme again: at startup, and when the wallet may have changed.
  /// If it cannot be read, the app keeps what it showed.
  Future<void> load() {
    final profile = _profile;
    return _inOrder(() async {
      final result = await _getTheme.execute(());
      if (isClosed || profile != _profile) return;
      if (result case Right(:final value)) emit(ThemeState(choice: value));
    });
  }

  /// Another profile plays now: the default theme shows until its own is
  /// read (RN-ECO-36).
  Future<void> profileChanged() {
    _profile++;
    if (!isClosed) emit(const ThemeState());
    return load();
  }

  /// The player chooses the theme [itemId], or the default one with `null`.
  Future<void> choose(String? itemId) {
    final profile = _profile;
    return _inOrder(() async {
      // The choice was of the profile before: the use case must not run.
      if (profile != _profile) return;
      final result = await _selectTheme.execute(SelectTheme(itemId));
      if (isClosed || profile != _profile) return;
      emit(switch (result) {
        Right(:final value) => ThemeState(choice: value),
        Left() => ThemeState(choice: state.choice, failed: true),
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

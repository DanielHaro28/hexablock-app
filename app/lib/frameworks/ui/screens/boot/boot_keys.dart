import 'package:flutter/widgets.dart';

/// The keys of the loading and read error screens, for the tests.
abstract final class BootKeys {
  /// The progress bar of the loading screen.
  static const progress = ValueKey<String>('boot-progress');

  /// The read error screen.
  static const error = ValueKey<String>('boot-error');

  /// «Reintentar».
  static const retry = ValueKey<String>('boot-retry');

  /// «Jugar sin guardar».
  static const playWithoutSaving = ValueKey<String>('boot-without-saving');

  /// The loading screen.
  static const loading = ValueKey<String>('boot-loading');
}

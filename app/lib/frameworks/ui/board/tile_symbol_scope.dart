import 'package:flutter/widgets.dart';

import 'tile_symbol_painter.dart';

/// Gives the screens below it the [TileSymbolPainter] that follows what the
/// player chose in the settings (RN-COM-117). A variant asks for it here, so
/// it never reads the setting itself.
class TileSymbolScope extends InheritedWidget {
  /// The symbols of the tiles of [child], drawn or not as [visible] says.
  const TileSymbolScope({
    required this.visible,
    required super.child,
    super.key,
  });

  /// Whether the tiles carry their symbol.
  final bool visible;

  /// The painter for [context]. With no scope above, as in the test of one
  /// screen, the symbols are drawn: it is the default (RN-COM-117).
  static TileSymbolPainter painterOf(BuildContext context) => TileSymbolPainter(
    visible:
        context
            .dependOnInheritedWidgetOfExactType<TileSymbolScope>()
            ?.visible ??
        true,
  );

  @override
  bool updateShouldNotify(TileSymbolScope oldWidget) =>
      oldWidget.visible != visible;
}

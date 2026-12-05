import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_stat_chip.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// A chip with one figure, as the player reads it.
final class StatChipDriver extends ComponentDriver {
  /// A driver of a chip of Hexa Sort that says «Metas 5».
  StatChipDriver(super.tester);

  static const _colors = HexaColors.crema;

  String _text = 'Metas 5';
  HexaIconName? _icon;
  double _width = 342;

  /// The chip says [text].
  StatChipDriver givenTheText(String text) {
    _text = text;
    return this;
  }

  /// The chip has an icon.
  StatChipDriver givenAnIcon() {
    _icon = HexaIconName.goal;
    return this;
  }

  /// There are at most [width] dp for the chip.
  StatChipDriver givenAWidthOf(double width) {
    _width = width;
    return this;
  }

  @override
  Widget build() => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: _width),
    child: HexaStatChip(text: _text, color: _colors.gameSort, icon: _icon),
  );

  /// The chip is as high as the design asks: 40.
  void thenItHasTheDesignHeight() {
    expect(tester.getSize(_chip).height, 40);
  }

  /// The text is whole, on more than one line, and the chip grew.
  void thenItGrewWithItsText() {
    expect(tester.takeException(), isNull);
    expect(tester.getSize(_chip).height, greaterThan(40));
  }

  /// It is `surface` with a 2 dp border in the color of its figure.
  void thenItsBorderHasTheColorOfTheFigure() {
    final decoration =
        tester.widget<Container>(_chip).decoration as BoxDecoration?;
    expect(decoration?.color, _colors.surface);
    expect(decoration?.border, Border.all(color: _colors.gameSort, width: 2));
  }

  /// It shows its icon.
  void thenItShowsItsIcon() {
    expect(find.byKey(ComponentKeys.icon), findsOneWidget);
  }

  Finder get _chip => find.byKey(ComponentKeys.surface);
}

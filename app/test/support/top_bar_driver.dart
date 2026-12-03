import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_metrics.dart';
import 'package:hexablock_app/frameworks/theme/hexa_typography.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The bar on top of a screen as the player sees and touches it.
final class TopBarDriver extends ComponentDriver {
  /// A driver of a bar with no title and no buttons yet.
  TopBarDriver(super.tester);

  String? _title;
  double _width = 390;
  bool _withButtons = false;
  final _tapped = <String>[];

  /// The bar is titled [title].
  TopBarDriver givenTheTitle(String title) {
    _title = title;
    return this;
  }

  /// The screen is [width] wide.
  TopBarDriver givenAWidthOf(double width) {
    _width = width;
    return this;
  }

  /// The bar has the back, help and settings buttons.
  TopBarDriver givenItsThreeButtons() {
    _withButtons = true;
    return this;
  }

  HexaTopBarAction? _action(String name) => _withButtons
      ? HexaTopBarAction(
          icon: HexaIconName.back,
          label: name,
          onPressed: () => _tapped.add(name),
        )
      : null;

  @override
  Widget build() => SizedBox(
    width: _width,
    child: HexaTopBar(
      title: _title,
      leading: _action('back'),
      help: _action('help'),
      trailing: _action('settings'),
    ),
  );

  /// The player taps the left button.
  Future<void> whenThePlayerTapsTheLeadingButton() =>
      _tap(ComponentKeys.topBarLeading);

  /// The player taps the «?» button.
  Future<void> whenThePlayerTapsTheHelpButton() =>
      _tap(ComponentKeys.topBarHelp);

  /// The player taps the right button.
  Future<void> whenThePlayerTapsTheTrailingButton() =>
      _tap(ComponentKeys.topBarTrailing);

  Future<void> _tap(Key key) async {
    await show();
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
  }

  /// Only the actions named [names] ran, in order.
  void thenTheActionsRunAre(List<String> names) {
    expect(_tapped, names);
  }

  /// The bar has the height of the design.
  void thenItHasTheDesignHeight() {
    final bar = find.byWidgetPredicate((widget) => widget is HexaTopBar);
    expect(tester.getSize(bar).height, HexaSizes.topBar);
  }

  /// The title takes more than one line, and nothing overflows.
  void thenTheTitleWraps() {
    const style = HexaTypography.subtitle;
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(ComponentKeys.topBarTitle)).height,
      greaterThan(style.fontSize! * style.height!),
    );
  }
}

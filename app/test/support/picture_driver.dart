import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_abi.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The pictures of the design system, an icon or Abi, as they are seen and
/// read aloud.
final class PictureDriver extends ComponentDriver {
  /// A driver of an icon with no label, until a `given…` says otherwise.
  PictureDriver(super.tester);

  Widget _picture = const HexaIcon(HexaIconName.play);

  /// The picture is an icon read as [label].
  PictureDriver givenAnIconLabelled(String label) {
    _picture = HexaIcon(HexaIconName.alert, label: label);
    return this;
  }

  /// The picture is an icon of a disabled control.
  PictureDriver givenADisabledIcon() {
    _picture = HexaIcon(HexaIconName.lock, color: HexaColors.crema.inkSoft);
    return this;
  }

  /// The picture is Abi waving, read as [label].
  PictureDriver givenAbiWaving(String label) {
    _picture = HexaAbi(pose: AbiPose.wave, label: label);
    return this;
  }

  @override
  Widget build() => _picture;

  /// The strokes are tinted with `ink-soft`.
  void thenTheStrokesAreInkSoft() {
    final svg = tester.widget(find.byKey(ComponentKeys.icon)) as SvgPicture;
    expect(
      svg.colorFilter,
      ColorFilter.mode(HexaColors.crema.inkSoft, BlendMode.srcIn),
    );
  }

  /// Abi has the size she has on the home screen.
  void thenAbiHasTheDefaultSize() {
    expect(
      tester.getSize(find.byKey(ComponentKeys.abi)),
      const Size.square(HexaAbi.defaultSize),
    );
  }

  /// A screen reader says nothing.
  Future<void> thenNothingIsReadAloud() => withScreenReader(
    () => expect(find.bySemanticsLabel(RegExp('.+')), findsNothing),
  );

  /// A screen reader says [label] once.
  Future<void> thenItIsReadAs(String label) => withScreenReader(
    () => expect(find.bySemanticsLabel(label), findsOneWidget),
  );
}

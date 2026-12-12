import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/ink_mapper.dart';

/// The icon of a modifier of a Hexa Fit piece, drawn as in the prototype of
/// «Poderes y miel» (RN-HF-100 to 102).
///
/// It is decorative: what it means is said in words next to it, or by the
/// label of what carries it.
final class FitModifierIcon extends StatelessWidget {
  /// The icon of [modifier] at [size].
  const FitModifierIcon(this.modifier, {required this.size, super.key});

  /// Which modifier.
  final FitModifier modifier;

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    switch (modifier) {
      FitModifier.anchored => 'assets/modifiers/anchored.svg',
      FitModifier.spare => 'assets/modifiers/spare.svg',
      FitModifier.noRotate => 'assets/modifiers/no-rotate.svg',
    },
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorMapper: inkMapperOf(context),
  );
}

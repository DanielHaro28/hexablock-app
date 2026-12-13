import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../theme/ink_mapper.dart';

/// The icon of a modifier of a Hexa Fit piece, drawn as in the prototype of
/// «Poderes y miel» (RN-HF-100 to 102, T-35).
final class FitModifierIcon extends StatelessWidget {
  /// The icon of [modifier] at [size].
  const FitModifierIcon(this.modifier, {required this.size, super.key});

  /// Which modifier.
  final FitModifierVisual modifier;

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    switch (modifier) {
      FitModifierVisual.anchored => 'assets/modifiers/anchored.svg',
      FitModifierVisual.spare => 'assets/modifiers/spare.svg',
      FitModifierVisual.noRotate => 'assets/modifiers/no-rotate.svg',
    },
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorMapper: inkMapperOf(context),
  );
}

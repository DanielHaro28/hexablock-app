import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'hexa_colors.dart';

/// Draws the drawings of `assets/`, made with the ink of «Crema», with the
/// ink of the theme (RN-TND-20), or `null` if they are the same.
ColorMapper? inkMapperOf(BuildContext context) {
  final ink = HexaColors.of(context).ink;
  return ink == HexaColors.crema.ink ? null : _InkMapper(ink);
}

final class _InkMapper extends ColorMapper {
  const _InkMapper(this.ink);

  final Color ink;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => color == HexaColors.crema.ink ? ink : color;

  @override
  bool operator ==(Object other) => other is _InkMapper && other.ink == ink;

  @override
  int get hashCode => ink.hashCode;
}

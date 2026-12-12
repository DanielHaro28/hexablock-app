import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import 'component_keys.dart';

/// The line icons of the design system (component Icon): a 24 grid with
/// 2.2 px round strokes in `ink`.
enum HexaIconName {
  play,
  retry,
  undo,
  redo,
  rotate,
  sound,
  soundOff,
  hint,
  shuffle,
  music,
  musicOff,
  stats,
  pause,
  home,
  back,
  settings,
  goal,
  check,
  moves,
  time,
  star,
  lock,
  help,
  more,
  alert,
  starFilled,
  close,
  eye,
  eyeOff,
  offline,
  trophy,
  jar,
  bag;

  /// The SVG of this icon, copied from the design system; `soundOff` and
  /// `musicOff`, from the prototype, since the system does not have them
  /// (DIS-27); `close`, `eye`, `eyeOff` and `offline`, drawn in the same
  /// style for the account screens, which show them (API-01), and `trophy`,
  /// the same way, for the leaderboard button of the home (NAV-07); and
  /// `jar`, from the prototype of powers and honey, for the jar counter
  /// (RN-ECO-40); and `bag`, from the same prototype, for the shop button of
  /// the home (TND-01).
  String get asset => switch (this) {
    starFilled => 'assets/icons/star-filled.svg',
    soundOff => 'assets/icons/sound-off.svg',
    musicOff => 'assets/icons/music-off.svg',
    eyeOff => 'assets/icons/eye-off.svg',
    offline => 'assets/icons/cloud-off.svg',
    _ => 'assets/icons/$name.svg',
  };
}

/// One icon of the design system (component Icon).
///
/// The SVGs are drawn in `ink`. Another [color] (`ink-soft` when disabled)
/// tints the strokes; `star-filled` and `jar` keep their honey fill unless
/// a color other than `ink` is given. With a [label] the icon is announced
/// on its own; without one it is decorative and screen readers skip it.
class HexaIcon extends StatelessWidget {
  /// The icon [name] at [size].
  const HexaIcon(
    this.name, {
    this.size = HexaSizes.icon,
    this.color,
    this.label,
    super.key,
  });

  /// Which icon.
  final HexaIconName name;

  /// 24 in buttons, 18 in chips, 16 in cards.
  final double size;

  /// A token color to tint the icon, or `null` for its own colors.
  final Color? color;

  /// What a screen reader says, only when the icon stands alone.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tint = color;
    final ink = HexaColors.of(context).ink;
    final picture = SvgPicture(
      SvgAssetLoader(
        name.asset,
        // The drawings use the ink of «Crema»: another theme draws them
        // with its own ink (RN-TND-20).
        colorMapper: ink == HexaColors.crema.ink ? null : _InkMapper(ink),
      ),
      key: ComponentKeys.icon,
      width: size,
      height: size,
      colorFilter: switch (tint) {
        null => null,
        _ when tint == ink => null,
        _ => ColorFilter.mode(tint, BlendMode.srcIn),
      },
      excludeFromSemantics: true,
    );
    return switch (label) {
      null => ExcludeSemantics(child: picture),
      final label => Semantics(label: label, image: true, child: picture),
    };
  }
}

/// Paints the ink of the drawings with the ink of the theme.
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

import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_top_bar.dart';
import '../screens/home/home_game.dart';
import 'how_to_play.dart';

/// "How to play" (NAV-05, D-257): a full screen with the TopBar of the
/// design system and, under the game's name, its rules, how to win and how
/// to lose. It knows no variant: it shows the [HowToPlay] it is given.
final class HowToPlayScreen extends StatelessWidget {
  /// The help of the game named by [gameTitle].
  const HowToPlayScreen({
    required this.gameTitle,
    required this.howToPlay,
    required this.onBack,
    super.key,
  });

  /// The game's name.
  final GameText gameTitle;

  /// What the screen explains.
  final HowToPlay howToPlay;

  /// Leaves the screen.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final sections = [
      (texts.howToPlayRulesHeading, howToPlay.rules(texts)),
      (texts.howToPlayWinHeading, howToPlay.win(texts)),
      (texts.howToPlayLoseHeading, howToPlay.lose(texts)),
    ];
    return ColoredBox(
      color: HexaColors.of(context).bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HexaTopBar(
              title: texts.howToPlayTitle,
              leading: HexaTopBarAction(
                icon: HexaIconName.back,
                label: texts.navigationBack,
                onPressed: onBack,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(HexaSpacing.s24),
                children: [
                  Text(
                    gameTitle(texts),
                    textAlign: TextAlign.center,
                    style: HexaTypography.title,
                  ),
                  for (final (heading, body) in sections) ...[
                    const SizedBox(height: HexaSpacing.s24),
                    Semantics(
                      header: true,
                      child: Text(heading, style: HexaTypography.subtitle),
                    ),
                    const SizedBox(height: HexaSpacing.s8),
                    Text(body, style: HexaTypography.body),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

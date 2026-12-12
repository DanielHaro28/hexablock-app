import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/levels/level_select_cubit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_motion.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_stat_chip.dart';
import '../../components/hexa_top_bar.dart';
import '../../navigation/app_navigator.dart';
import '../../navigation/app_route.dart';
import '../../sync/session_expired_notice.dart';
import '../home/home_game.dart';
import 'level_path.dart';
import 'level_select_keys.dart';

/// The level selection of any game played by levels (RF-02, RN-HS-72,
/// `niveles-sort`): the path of its levels with their status, and the button
/// that opens the chosen one.
///
/// It knows no game: its name, its color and the text of its chip come from
/// the [HomeGame] of the catalog (D-196). It reads the levels from the
/// [LevelSelectCubit] in its context, and reads them again when the player
/// comes back from a game: it may have completed the level, or said that it
/// is no longer there (D-197).
class LevelSelectScreen extends StatelessWidget {
  /// The level selection of [game], moving with [navigator].
  const LevelSelectScreen({
    required this.game,
    required this.navigator,
    super.key,
  });

  /// The game, as its catalog describes it.
  final HomeGame game;

  /// Opens the levels and goes back.
  final AppNavigator navigator;

  Future<void> _play(BuildContext context, LevelSummary level) async {
    // A second tap before the transition ends would open a second game.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final cubit = context.read<LevelSelectCubit>();
    await navigator.push(
      context,
      GameRoute(game.gameId, levelId: level.level.id, hasLevelSelection: true),
    );
    if (!cubit.isClosed) await cubit.load();
  }

  Future<void> _signIn(BuildContext context) async {
    final cubit = context.read<LevelSelectCubit>();
    await navigator.pushIfCurrent(context, const AccountRoute());
    if (!cubit.isClosed) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<LevelSelectCubit>();
    return ColoredBox(
      color: HexaColors.of(context).bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HexaTopBar(
              title: game.titleOf(texts),
              leading: HexaTopBarAction(
                icon: HexaIconName.back,
                label: texts.navigationBack,
                onPressed: () => navigator.back(context),
              ),
            ),
            SessionExpiredNotice(
              onSignIn: () => _signIn(context),
              padding: const EdgeInsets.symmetric(
                horizontal: HexaSpacing.s16,
                vertical: HexaSpacing.s8,
              ),
            ),
            Expanded(
              child: BlocBuilder<LevelSelectCubit, LevelSelectState>(
                builder: (context, state) => switch (state) {
                  LevelsLoading() => _Message(texts.levelsLoading),
                  LevelsShown(:final selected?) && final shown => _Levels(
                    game: game,
                    shown: shown,
                    selected: selected,
                    onSelect: cubit.select,
                    onPlay: () => _play(context, selected),
                  ),
                  // A game with no levels is an app badly packed: it is not
                  // told apart from levels that could not be read.
                  LevelsShown() || LevelsNotShown() => _Message(
                    texts.levelsNotShown,
                    onRetry: cubit.load,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A [text] instead of the levels, with a button to read them again if
/// [onRetry] is given.
final class _Message extends StatelessWidget {
  const _Message(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(HexaSpacing.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            key: LevelSelectKeys.message,
            textAlign: TextAlign.center,
            style: HexaTypography.body,
          ),
          if (onRetry case final onRetry?) ...[
            const SizedBox(height: HexaSpacing.s24),
            HexaPillButton(
              key: LevelSelectKeys.retry,
              text: AppLocalizations.of(context).levelsRetry,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    ),
  );
}

/// The chips, the path and the play button of the levels [shown].
final class _Levels extends StatefulWidget {
  const _Levels({
    required this.game,
    required this.shown,
    required this.selected,
    required this.onSelect,
    required this.onPlay,
  });

  final HomeGame game;
  final LevelsShown shown;
  final LevelSummary selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onPlay;

  @override
  State<_Levels> createState() => _LevelsState();
}

final class _LevelsState extends State<_Levels> {
  /// The level that opens the locked one just tapped, which the notice
  /// names, or `null` for no notice.
  LevelDefinition? _opener;
  Timer? _noticeEnd;

  @override
  void dispose() {
    _noticeEnd?.cancel();
    super.dispose();
  }

  void _tap(LevelSummary level) {
    _noticeEnd?.cancel();
    if (level.status == LevelStatus.locked) {
      _noticeEnd = Timer(
        AppMotion.notice,
        () => setState(() => _opener = null),
      );
      setState(() => _opener = level.unlockedBy);
    } else {
      setState(() => _opener = null);
      widget.onSelect(level.level.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final LevelsShown(:levels, :completed, :allCompleted) = widget.shown;
    final color = widget.game.colorOf(HexaColors.of(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
          child: Wrap(
            spacing: HexaSpacing.s8,
            runSpacing: HexaSpacing.s8,
            children: [
              HexaStatChip(
                key: LevelSelectKeys.progress,
                color: color,
                text: allCompleted
                    ? texts.levelsAllCompleted
                    : texts.levelsProgress(completed, levels.length),
              ),
              if (widget.game.levelChipOf?.call(texts, widget.shown)
                  case final text?)
                HexaStatChip(
                  key: LevelSelectKeys.gameChip,
                  color: color,
                  text: text,
                ),
            ],
          ),
        ),
        const SizedBox(height: HexaSpacing.s8),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              LevelPath(
                levels: levels,
                selected: widget.selected,
                celebrating: allCompleted,
                onTap: _tap,
              ),
              if (_opener case final opener?)
                Positioned(
                  left: HexaSpacing.s16,
                  right: HexaSpacing.s16,
                  bottom: HexaSpacing.s8,
                  // A tap goes through it, to the level it covers.
                  child: IgnorePointer(
                    child: Center(
                      // Announced: the player did not move to it (RNF-51).
                      child: Semantics(
                        liveRegion: true,
                        child: HexaStatChip(
                          key: LevelSelectKeys.lockedNotice,
                          icon: HexaIconName.lock,
                          color: HexaColors.of(context).cellLocked,
                          text: texts.levelsLockedNotice(opener.order),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            HexaSpacing.s16,
            HexaSpacing.s16,
            HexaSpacing.s16,
            HexaSpacing.s24,
          ),
          child: HexaPillButton(
            key: LevelSelectKeys.play,
            text: allCompleted
                ? texts.levelsPlayAgain
                : texts.levelsPlay(widget.selected.level.order),
            onPressed: widget.onPlay,
          ),
        ),
      ],
    );
  }
}

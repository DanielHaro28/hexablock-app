import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/leaderboard/leaderboard_cubit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_radii.dart';
import '../../../theme/hexa_shadows.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/failure_text.dart';
import '../../components/hexa_abi.dart';
import '../../components/hexa_choice_chips.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_leaderboard_row.dart';
import '../../components/hexa_pill_button.dart';
import '../../components/hexa_tappable.dart';
import '../../components/hexa_top_bar.dart';
import '../home/home_game.dart';
import 'leaderboard_keys.dart';
import 'leaderboard_podium.dart';
import 'leaderboard_result_text.dart';

/// The leaderboard (NAV-07, RF-74), as the `clasificacion` screens draw it:
/// a tab per game, the level selector of the games played by levels
/// (starting on all of them), the podium, the rows and, under them, the
/// player's own position even outside the list (RN-COM-106).
///
/// It knows no game: the tabs come from the catalog. It reads the ranking
/// from the [LeaderboardCubit] in its context. A guest sees the ranking
/// under an invitation to sign in (RN-COM-107); without a connection the
/// last ranking downloaded comes with a notice, and with none there is a
/// button to try again (D-212).
class LeaderboardScreen extends StatelessWidget {
  /// The leaderboard of [games] on the cell shape named by [shapeName].
  const LeaderboardScreen({
    required this.games,
    required this.shapeName,
    required this.signedIn,
    required this.onBack,
    required this.onSignIn,
    super.key,
  });

  /// The games, in the order of their tabs.
  final List<HomeGame> games;

  /// The name of the cell shape of the rankings, for the title.
  final GameText shapeName;

  /// Whether an account is signed in.
  final bool signedIn;

  /// Leaves the screen.
  final VoidCallback onBack;

  /// Opens the account screen, and completes when the player comes back.
  final Future<void> Function() onSignIn;

  Future<void> _signIn(LeaderboardCubit cubit) async {
    await onSignIn();
    // Signed in now, the ranking comes with their position.
    if (!cubit.isClosed) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<LeaderboardCubit>();
    return ColoredBox(
      color: HexaColors.of(context).bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HexaTopBar(
              title: texts.leaderboardTitle(shapeName(texts)),
              leading: HexaTopBarAction(
                icon: HexaIconName.back,
                label: texts.navigationBack,
                onPressed: onBack,
              ),
            ),
            Expanded(
              child: BlocBuilder<LeaderboardCubit, LeaderboardState>(
                builder: (context, state) {
                  final game = games.firstWhere(
                    (game) => game.gameId == state.gameId,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _GameTabs(
                        games: games,
                        selected: state.gameId,
                        onSelect: cubit.selectGame,
                      ),
                      if (game.byLevels) _LevelSelector(state, cubit),
                      Expanded(
                        child: switch (state.content) {
                          LeaderboardLoading() => const _Loading(),
                          LeaderboardNotShown(:final failure) => _NotShown(
                            failure: failure,
                            onRetry: cubit.load,
                          ),
                          LeaderboardShown(:final page) => _Ranking(
                            page: page,
                            signedIn: signedIn,
                            onSignIn: () => _signIn(cubit),
                          ),
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One pill per game; the chosen one takes the color of its game and an
/// `ink` border.
class _GameTabs extends StatelessWidget {
  const _GameTabs({
    required this.games,
    required this.selected,
    required this.onSelect,
  });

  final List<HomeGame> games;
  final String selected;
  final ValueChanged<String> onSelect;

  static const _dot = 12.0;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final pill = BorderRadius.circular(HexaRadii.of(context).pill);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HexaSpacing.s16,
        vertical: HexaSpacing.s8,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: HexaSpacing.s4,
        runSpacing: HexaSpacing.s8,
        children: [
          for (final game in games)
            MergeSemantics(
              child: Semantics(
                selected: game.gameId == selected,
                inMutuallyExclusiveGroup: true,
                child: HexaTappable(
                  key: LeaderboardKeys.game(game.gameId),
                  onTap: () => onSelect(game.gameId),
                  borderRadius: pill,
                  elevated: false,
                  color: game.gameId == selected
                      ? game.colorOf(colors)
                      : colors.surface,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: pill,
                      border: Border.all(
                        color: game.gameId == selected
                            ? colors.ink
                            : colors.track,
                        width: HexaBorders.chip,
                      ),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: HexaSizes.touch,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: HexaSpacing.s12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: game.gameId == selected
                                    ? colors.surface
                                    : game.colorOf(colors),
                                shape: BoxShape.circle,
                              ),
                              child: const SizedBox.square(dimension: _dot),
                            ),
                            const SizedBox(width: HexaSpacing.s4),
                            Text(
                              (game.shortTitleOf ?? game.titleOf)(texts),
                              style: HexaTypography.bodyStrong,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// «All levels», then one chip per level (ChoiceChips).
class _LevelSelector extends StatelessWidget {
  const _LevelSelector(this.state, this.cubit);

  final LeaderboardState state;
  final LeaderboardCubit cubit;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Padding(
      key: LeaderboardKeys.levels,
      padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
      child: HexaChoiceChips<String?>(
        label: texts.leaderboardLevelFilter,
        options: [
          HexaChoice(value: null, label: texts.leaderboardAllLevels),
          for (final level in state.levels)
            HexaChoice(
              value: level.id,
              label: texts.leaderboardLevel(level.order),
            ),
        ],
        value: state.levelId,
        onChange: cubit.selectLevel,
      ),
    );
  }
}

/// Grey rows where the ranking will be (`clasificacion-cargando`).
class _Loading extends StatelessWidget {
  const _Loading();

  static const _rows = 6;
  static const _barHeight = 16.0;
  static const _rowHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return Semantics(
      key: LeaderboardKeys.loading,
      liveRegion: true,
      label: AppLocalizations.of(context).leaderboardLoading,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HexaSpacing.s16),
        child: _Card(
          children: [
            for (var i = 0; i < _rows; i++)
              SizedBox(
                height: _rowHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HexaSpacing.s16,
                  ),
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.track,
                        borderRadius: BorderRadius.circular(
                          HexaRadii.of(context).pill,
                        ),
                      ),
                      child: const SizedBox(
                        height: _barHeight,
                        width: double.infinity,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Abi and a button to try again, when there is no ranking to draw
/// (`clasificacion-sin-conexion`).
class _NotShown extends StatelessWidget {
  const _NotShown({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HexaSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HexaAbi(pose: AbiPose.cup, label: texts.pauseAbiLabel),
            const SizedBox(height: HexaSpacing.s16),
            Text(
              switch (failure) {
                NetworkFailure(tooManyRequests: false) =>
                  texts.leaderboardNotShown,
                _ => failureText(texts, failure),
              },
              textAlign: TextAlign.center,
              style: HexaTypography.body,
            ),
            const SizedBox(height: HexaSpacing.s24),
            HexaPillButton(
              key: LeaderboardKeys.retry,
              text: texts.leaderboardRetry,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// The ranking [page]: the podium, the other rows and the player's own one.
/// A guest gets it under the invitation to sign in
/// (`clasificacion-sin-sesion`).
class _Ranking extends StatelessWidget {
  const _Ranking({
    required this.page,
    required this.signedIn,
    required this.onSignIn,
  });

  final LeaderboardPage page;
  final bool signedIn;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final rest = page.entries.skip(LeaderboardPodium.places).toList();
    final me = signedIn ? page.me : null;
    final ranking = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (page.cached) const _SavedNotice(),
        Expanded(
          child: page.entries.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(HexaSpacing.s24),
                    child: Text(
                      texts.leaderboardEmpty,
                      textAlign: TextAlign.center,
                      style: HexaTypography.body,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(HexaSpacing.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LeaderboardPodium(
                        kind: page.kind,
                        entries: page.entries
                            .take(LeaderboardPodium.places)
                            .toList(),
                      ),
                      if (rest.isNotEmpty) ...[
                        const SizedBox(height: HexaSpacing.s16),
                        _Card(
                          children: [
                            for (final entry in rest)
                              HexaLeaderboardRow(
                                key: LeaderboardKeys.position(entry.rank),
                                rank: entry.rank,
                                name: entry.displayName,
                                result: leaderboardResultText(
                                  texts,
                                  page.kind,
                                  entry,
                                ),
                                last: entry == rest.last,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
        ),
        if (me != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HexaSpacing.s16,
              0,
              HexaSpacing.s16,
              HexaSpacing.s16,
            ),
            child: HexaLeaderboardRow(
              key: LeaderboardKeys.me,
              rank: me.rank,
              name: texts.leaderboardYou,
              result: leaderboardResultText(texts, page.kind, me),
              you: true,
            ),
          ),
      ],
    );
    if (signedIn) return ranking;
    return Stack(
      fit: StackFit.expand,
      children: [
        ranking,
        ColoredBox(color: HexaColors.of(context).scrim),
        _Invitation(onSignIn: onSignIn),
      ],
    );
  }
}

/// «You're offline»: the ranking under it is the last one downloaded.
class _SavedNotice extends StatelessWidget {
  const _SavedNotice();

  @override
  Widget build(BuildContext context) => Padding(
    key: LeaderboardKeys.saved,
    padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
    child: Semantics(
      liveRegion: true,
      child: Row(
        children: [
          const HexaIcon(HexaIconName.offline, size: HexaSizes.chipIcon),
          const SizedBox(width: HexaSpacing.s8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).leaderboardSaved,
              style: HexaTypography.noteStrong,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The card that asks a guest to sign in to appear in the ranking.
class _Invitation extends StatelessWidget {
  const _Invitation({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        key: LeaderboardKeys.invitation,
        padding: const EdgeInsets.all(HexaSpacing.s24),
        child: _Card(
          children: [
            Padding(
              padding: const EdgeInsets.all(HexaSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    texts.leaderboardJoin,
                    textAlign: TextAlign.center,
                    style: HexaTypography.subtitle,
                  ),
                  const SizedBox(height: HexaSpacing.s16),
                  HexaPillButton(
                    key: LeaderboardKeys.signIn,
                    text: texts.settingsSignIn,
                    variant: HexaPillVariant.secondary,
                    onPressed: onSignIn,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A `surface` card with `radius-card` and a soft shadow.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: HexaColors.of(context).surface,
      borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
      boxShadow: HexaShadows.of(context).soft,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
  );
}

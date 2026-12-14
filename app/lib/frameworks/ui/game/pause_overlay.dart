import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../../adapters/presentation/settings/settings_cubit.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../components/grouped_number.dart';
import '../components/hexa_abi.dart';
import '../components/hexa_pill_button.dart';
import '../components/hexa_sheet_dialog.dart';
import '../components/hexa_tappable.dart';
import '../components/sheet_sections.dart';
import 'game_page_keys.dart';
import 'pause_help_button.dart';
import 'pause_sound_switches.dart';

/// What the confirmation to leave says about the record: the [record] is
/// `null` if it could not be read, and then nothing is compared (D-258).
typedef LeaveScores = ({int score, int? record});

/// The sheets of a paused game (D-215, D-216): the pause itself, with
/// continue, restart and back to the menu, and, in a game that keeps a
/// record, the confirmation to leave it (design system, «Salir de la
/// partida»).
///
/// It keeps only which of the two is open; what each action does comes from
/// the screen.
final class PauseOverlay extends StatefulWidget {
  /// The sheets of a game; [leaveScores] is `null` when leaving needs no
  /// confirmation, as in a game played by levels.
  const PauseOverlay({
    required this.restartText,
    required this.leaveScores,
    required this.onResume,
    required this.onRestart,
    required this.onLeave,
    required this.onHelp,
    super.key,
  });

  /// The text of the restart button: a new game, or the level again.
  final String restartText;

  /// The score and the record the confirmation names, or `null`.
  final LeaveScores? leaveScores;

  /// Goes on with the game.
  final VoidCallback onResume;

  /// Starts the game, or its level, again; `false` if it could not, and the
  /// game is still on screen (D-259).
  final Future<bool> Function() onRestart;

  /// Ends the game and goes to the menu; `false` if the game is still on
  /// screen because its record could not be saved.
  final Future<bool> Function() onLeave;

  /// Opens "How to play" over the pause (NAV-05).
  final VoidCallback onHelp;

  @override
  State<PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<PauseOverlay> {
  bool _confirming = false;
  bool _notSaved = false;
  bool _restartFailed = false;
  // Leaving or restarting: the other of the two waits.
  bool _busy = false;

  Future<void> _leave() async {
    if (_busy) return;
    _busy = true;
    final left = await widget.onLeave();
    _busy = false;
    if (mounted && !left) setState(() => _notSaved = true);
  }

  Future<void> _restart() async {
    if (_busy) return;
    _busy = true;
    final restarted = await widget.onRestart();
    _busy = false;
    if (mounted) setState(() => _restartFailed = !restarted);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final scores = widget.leaveScores;
    if (_confirming && scores != null) {
      return HexaSheetDialog(
        key: GamePageKeys.leaveSheet,
        title: texts.leaveGameTitle,
        sections: [
          SheetBody(switch (scores.record) {
            null => texts.leaveGameScoreOnly(scoreText(texts, scores.score)),
            final record when scores.score > record => texts.leaveGameNewRecord(
              scoreText(texts, scores.score),
            ),
            final record => texts.leaveGameKeepsRecord(
              scoreText(texts, scores.score),
              scoreText(texts, record),
            ),
          }),
        ],
        mascot: AbiPose.cup,
        mascotLabel: texts.pauseAbiLabel,
        notice: _notSaved ? texts.recordNotSaved : null,
        // The prototype: tapping outside continues the game.
        onDismiss: widget.onResume,
        actions: [
          HexaPillButton(
            key: GamePageKeys.stay,
            text: texts.keepPlayingAction,
            onPressed: widget.onResume,
          ),
          HexaPillButton(
            key: GamePageKeys.leave,
            text: texts.leaveAction,
            variant: HexaPillVariant.secondary,
            onPressed: _leave,
          ),
        ],
      );
    }
    // Without settings above, as in a test that is not about sound, the
    // sheet has no sound switches.
    final settings = context.watch<SettingsCubit?>();
    return HexaSheetDialog(
      key: GamePageKeys.pauseSheet,
      notice: _restartFailed
          ? texts.restartFailed
          : switch (settings?.state.failedChange) {
              SoundEffectsChange() || MusicChange() => texts.settingsSaveFailed,
              LanguageChange() ||
              TileSymbolsChange() ||
              CellShapeChange() ||
              null => null,
            },
      title: texts.pausedTitle,
      sections: [
        SheetBody(texts.pausedBody),
        SheetControls(
          Wrap(
            alignment: WrapAlignment.center,
            spacing: HexaSpacing.s16,
            runSpacing: HexaSpacing.s16,
            children: [
              if (settings != null) PauseSoundSwitches(settings: settings),
              PauseHelpButton(onPressed: widget.onHelp),
            ],
          ),
        ),
      ],
      mascot: AbiPose.cup,
      mascotLabel: texts.pauseAbiLabel,
      onDismiss: widget.onResume,
      actions: [
        HexaPillButton(
          key: GamePageKeys.resume,
          text: texts.resumeAction,
          onPressed: widget.onResume,
        ),
        HexaPillButton(
          key: GamePageKeys.restart,
          text: widget.restartText,
          variant: HexaPillVariant.secondary,
          onPressed: _restart,
        ),
        _TextAction(
          key: GamePageKeys.backToMenu,
          text: texts.backToMenuAction,
          onPressed: scores == null
              ? _leave
              : () => setState(() => _confirming = true),
        ),
      ],
    );
  }
}

/// The quiet action under the buttons of the sheet.
final class _TextAction extends StatelessWidget {
  const _TextAction({required this.text, required this.onPressed, super.key});

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HexaTappable(
    elevated: false,
    onTap: onPressed,
    borderRadius: BorderRadius.circular(HexaRadii.of(context).pill),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: HexaSizes.touch),
      child: Center(child: Text(text, style: HexaTypography.bodyStrong)),
    ),
  );
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_merge/merge_game_presenter.dart';
import '../../../adapters/presentation/hexa_merge/merge_presentation_models.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_surface.dart';
import '../board/topology_layout.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import 'merge_animation_painter.dart';
import 'merge_cell_painter.dart';
import 'merge_modifiers_layer.dart';
import 'merge_move_timeline.dart';
import 'swipe_direction.dart';

/// The game screen of Hexa Merge (HM-01 to HM-07, T-35).
final class MergeGameScreen extends StatefulWidget {
  /// The screen of a game drawn with [layout] and driven by [presenter].
  const MergeGameScreen({
    required this.presenter,
    required this.layout,
    required this.sounds,
    required this.howToPlay,
    this.flowerMultiplier,
    super.key,
  });

  /// Engine-independent presenter for Hexa Merge.
  final IMergeGamePresenter presenter;

  /// The multiplier for merges on the flower, or `null` if modifiers are off
  /// (RN-HM-100, RN-HM-103).
  final int? flowerMultiplier;

  /// What each event of the game sounds like (D-166).
  final EventSounds<MergeEventVisual> sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Where the topology draws each cell, keyed by opaque `coordKey`.
  final TopologyLayout<String> layout;

  @override
  State<MergeGameScreen> createState() => _MergeGameScreenState();
}

final class _MergeGameScreenState extends State<MergeGameScreen>
    with SingleTickerProviderStateMixin {
  SwipeDirection? _directions;

  late final AnimationController _nudgeController = AnimationController(
    vsync: this,
    duration: AppMotion.nudge,
  );
  Offset _nudgeDirection = Offset.zero;

  SwipeDirection _directionsOn(MergeExtraVisual extra) =>
      _directions ??= SwipeDirection(widget.layout, extra.directions);

  @override
  void didUpdateWidget(MergeGameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _directions = null;
  }

  @override
  void dispose() {
    _nudgeController.dispose();
    super.dispose();
  }

  Future<void> _handleSlide(String directionId, Offset swipeDelta) async {
    final result = await widget.presenter.slide(directionId);
    if (!mounted) return;
    if (result == MoveDisposition.rejected) {
      _triggerNudge(swipeDelta);
    }
  }

  void _triggerNudge(Offset swipeDelta) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) return;
    final distance = swipeDelta.distance;
    if (distance <= 0) return;
    _nudgeDirection = swipeDelta / distance;
    _nudgeController.forward(from: 0);
  }

  Offset _nudgeOffset() {
    if (!_nudgeController.isAnimating) return Offset.zero;
    final t = _nudgeController.value;
    final strength = math.sin(math.pi * Curves.easeOut.transform(t));
    return _nudgeDirection * (AppSizes.nudgeDistance * strength);
  }

  @override
  Widget build(BuildContext context) {
    final presenter = widget.presenter;
    final colors = HexaColors.of(context);
    final cellPainter = MergeCellPainter(colors);
    return GamePage<
      String,
      MergeTileVisual,
      MergePreviewVisual,
      MergeEventVisual,
      MergeExtraVisual
    >(
      presenter: presenter,
      titleOf: (texts) => texts.gameTitleHexaMerge,
      accent: colors.gameMerge,
      layout: widget.layout,
      boardSurfaceOf: (board, _) => BoardSurface.fromViewModel(board),
      soundOf: widget.sounds.soundOf,
      powerTexts: _mergePowerTexts,
      howToPlay: widget.howToPlay,
      cellPainter: cellPainter,
      showsRecord: true,
      overlayOf: (previousBoard, _, currentBoard, extra, events) {
        final timeline = MergeMoveTimeline.of(
          previousBoard,
          currentBoard,
          events,
        );
        if (timeline == null) return null;
        return MoveOverlay<
          String,
          MergeTileVisual,
          GameEventViewModel<MergeEventVisual>
        >(
          timeline: timeline,
          buildPainter: (geometry, progress) => MergeAnimationPainter(
            geometry: geometry,
            timeline: timeline,
            progress: progress,
            cellPainter: cellPainter,
            colors: colors,
          ),
        );
      },
      endings: GameEndings(
        defeatSectionsOf: (data) {
          final SheetData(:texts, :state, :score, :record, :newRecord) = data;
          return [
            SheetBody(switch ((newRecord, record)) {
              (true, _) => texts.mergeDefeatNewRecordBody(
                state.highestTile,
                scoreText(texts, score),
              ),
              (false, final record?) => texts.mergeDefeatBody(
                state.highestTile,
                scoreText(texts, record),
              ),
              (false, null) => texts.mergeDefeatUnknownRecordBody(
                state.highestTile,
              ),
            }),
            scoreStatsOf(data),
          ];
        },
      ),
      statusOf: switch (widget.flowerMultiplier) {
        null => null,
        final multiplier => (context, extra) => MergeModifiersStatus(
          extra: extra,
          flowerMultiplier: multiplier,
        ),
      },
      boardDecoratorOf: (context, extra, geometry, board) {
        final boardSurface = switch (presenter.viewState) {
          GameViewReady(:final board) => BoardSurface.fromViewModel(board),
          _ => BoardSurface<String, MergeTileVisual>.fromEntries(
            const [],
            (_) => null,
          ),
        };
        return AnimatedBuilder(
          animation: _nudgeController,
          builder: (context, child) =>
              Transform.translate(offset: _nudgeOffset(), child: child),
          child: _SwipeArea(
            directionOf: _directionsOn(extra).of,
            onSlide: _handleSlide,
            child: MergeModifiersLayer(
              extra: extra,
              boardSurface: boardSurface,
              geometry: geometry,
              board: board,
            ),
          ),
        );
      },
    );
  }
}

final class _SwipeArea extends StatefulWidget {
  const _SwipeArea({
    required this.directionOf,
    required this.onSlide,
    required this.child,
  });

  final String? Function(Offset swipe) directionOf;
  final void Function(String directionId, Offset delta) onSlide;
  final Widget child;

  @override
  State<_SwipeArea> createState() => _SwipeAreaState();
}

final class _SwipeAreaState extends State<_SwipeArea> {
  Offset? _start;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanDown: (details) => _start = details.globalPosition,
    onPanCancel: () => _start = null,
    onPanEnd: (details) {
      final start = _start;
      _start = null;
      if (start == null) return;
      final delta = details.globalPosition - start;
      if (widget.directionOf(delta) case final directionId?) {
        widget.onSlide(directionId, delta);
      }
    },
    child: widget.child,
  );
}

/// What the powers of this game are called (RN-POD-40, 41).
PowerText _mergePowerTexts(AppLocalizations texts, String id) => switch (id) {
  'merge-hammer' => (
    name: texts.powerMergeHammerName,
    instruction: texts.powerMergeHammerInstruction,
  ),
  'merge-swap' => (
    name: texts.powerMergeSwapName,
    instruction: texts.powerMergeSwapInstruction,
  ),
  'merge-broom' => (
    name: texts.powerMergeBroomName,
    instruction: texts.powerMergeBroomInstruction,
  ),
  _ => (name: id, instruction: ''),
};

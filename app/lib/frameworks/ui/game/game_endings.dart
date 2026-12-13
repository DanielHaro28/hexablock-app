import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../l10n/app_localizations.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import 'game_page_keys.dart';

/// What a sheet at the end of a game is built with (D-234): the [context]
/// of the screen, its [texts], the [state] of the game, the [accent] of the
/// variant, its saved [record], whether it announces a [newRecord], the
/// [time] the game took and the [bestAttempt] of its level.
///
/// A variant reads from it what its sections show, so a datum added later
/// breaks the signature of no variant.
final class SheetData<TState> {
  /// The data of a sheet over [state].
  const SheetData({
    required this.context,
    required this.texts,
    required this.state,
    required this.score,
    required this.accent,
    required this.record,
    this.newRecord = false,
    this.time,
    this.bestAttempt,
  });

  /// The context of the game screen, to read its colors.
  final BuildContext context;

  /// The texts, in the player's language.
  final AppLocalizations texts;

  /// The game as it ended.
  final TState state;

  /// The final score of the game.
  final int score;

  /// The color of the variant.
  final Color accent;

  /// The saved record (0 if none is saved yet), or `null` if the variant
  /// keeps none (RN-HL-70). The game only beats it once it ends (RN-HL-71,
  /// RN-HM-70), so a sheet may show a score above it (D-235).
  final int? record;

  /// Whether the sheet says that the score is a new record (D-235, D-239).
  final bool newRecord;

  /// The active time of the game, or `null` if it does not measure it
  /// (RN-COM-52).
  final Duration? time;

  /// The best attempt of the level just won (RN-HF-71), or `null` if the
  /// game has no levels or it is not saved yet.
  final LevelAttempt? bestAttempt;
}

/// What a variant says when its game ends (D-234; D-194, D-227): the title
/// and the body of the victory and defeat sheets; each is `null` for what
/// every game shows.
///
/// A variant passes one to `GamePage` instead of one parameter per sheet,
/// so a new ending changes no other variant.
final class GameEndings<TState> {
  /// The endings of a variant.
  const GameEndings({
    this.victoryTitleOf,
    this.victorySectionsOf,
    this.defeatTitleOf,
    this.defeatSectionsOf,
  });

  /// What the victory sheet says, or `null` for the common "You won!"
  /// (D-194).
  final String Function(SheetData<TState> data)? victoryTitleOf;

  /// The body of the victory sheet, top to bottom, or `null` for the score
  /// and the record (D-227). A variant picks the sections of the design
  /// system (`SheetStats`, `SheetStars`, `SheetChip`, `SheetNote`) or
  /// writes its own `SheetSection`: the sheet does not change.
  final List<SheetSection> Function(SheetData<TState> data)? victorySectionsOf;

  /// What the defeat sheet says, or `null` for the common "No moves left",
  /// or "New best!" after a new record (PRG-02).
  final String Function(SheetData<TState> data)? defeatTitleOf;

  /// The body of the defeat sheet, top to bottom, or `null` for a kind word,
  /// the score and the record (PRG-02).
  final List<SheetSection> Function(SheetData<TState> data)? defeatSectionsOf;
}

/// The score of [data] and, for a variant that keeps one, its saved record
/// beside it (D-227), with the chip «¡Nuevo récord!» under them when
/// [SheetData.newRecord] says so (D-235): what every game with a score
/// shows, and what a variant with sections of its own can show among them.
///
/// The record is the saved one, as the markers show it: it only changes
/// once the game ends (RN-HL-70, RN-HL-71, RN-HM-70), and the chip says
/// why the score is above it.
SheetStats scoreStatsOf(SheetData<Object?> data) {
  final SheetData(:texts, :score, :record, :newRecord) = data;
  return SheetStats(
    [
      SheetStat(
        label: texts.scoreLabel,
        value: scoreText(texts, score),
        valueKey: GamePageKeys.sheetScore,
      ),
      if (record != null)
        SheetStat(
          label: texts.recordLabel,
          value: scoreText(texts, record),
          valueKey: GamePageKeys.sheetRecord,
        ),
    ],
    chip: newRecord
        ? SheetChip(
            text: texts.newRecordChip,
            color: data.accent,
            key: GamePageKeys.newRecord,
          )
        : null,
  );
}

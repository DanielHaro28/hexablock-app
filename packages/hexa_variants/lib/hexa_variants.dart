/// Layer 1: the four variants, one folder each under `lib/src/`.
///
/// Rules work on the topology abstraction, so they run on any shape.
/// Variants implement the turn steps and never override `playTurn` (D-36).
library;

export 'src/hexa_fit/fit_attempt.dart';
export 'src/hexa_fit/fit_best_attempt.dart';
export 'src/hexa_fit/fit_level.dart';
export 'src/hexa_fit/fit_piece.dart';
export 'src/hexa_fit/fit_powers.dart';
export 'src/hexa_fit/fit_stars.dart';
export 'src/hexa_fit/fit_state.dart';
export 'src/hexa_fit/hexa_fit_factory.dart';
export 'src/hexa_fit/hexa_fit_rules.dart';
export 'src/hexa_lines/hexa_lines_factory.dart';
export 'src/hexa_lines/hexa_lines_rules.dart';
export 'src/hexa_lines/lines_modifiers.dart';
export 'src/hexa_lines/lines_piece.dart';
export 'src/hexa_lines/lines_piece_source.dart';
export 'src/hexa_lines/lines_scoring.dart';
export 'src/hexa_lines/lines_state.dart';
export 'src/hexa_merge/hexa_merge_factory.dart';
export 'src/hexa_merge/hexa_merge_rules.dart';
export 'src/hexa_merge/merge_modifiers.dart';
export 'src/hexa_merge/merge_moves.dart';
export 'src/hexa_merge/merge_powers.dart';
export 'src/hexa_merge/merge_scoring.dart';
export 'src/hexa_merge/merge_state.dart';
export 'src/hexa_merge/merge_tile_source.dart';
export 'src/hexa_merge/slide_merge_resolver.dart';
export 'src/hexa_merge/tile.dart';
export 'src/hexa_sort/color_stack.dart';
export 'src/hexa_sort/hexa_sort_factory.dart';
export 'src/hexa_sort/hexa_sort_rules.dart';
export 'src/hexa_sort/random_stack_source.dart';
export 'src/hexa_sort/sort_best_attempt.dart';
export 'src/hexa_sort/sort_level.dart';
export 'src/hexa_sort/sort_move.dart';
export 'src/hexa_sort/sort_scoring.dart';
export 'src/hexa_sort/sort_state.dart';

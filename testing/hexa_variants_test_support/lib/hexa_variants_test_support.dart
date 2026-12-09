/// The Object Mothers of the variants (D-176, D-177): valid states and
/// pieces, built in one place for the domain tests of `hexa_variants` and
/// the screen tests of the app.
///
/// Development only. This package lives in `testing/`, apart from the
/// production code of `packages/`, and is only ever a `dev_dependency`, so
/// building the app never compiles it (Martin, cap. 28, p. 253). The CI
/// checks both.
library;

export 'src/hexa_fit/fit_level_mother.dart';
export 'src/hexa_fit/fit_state_mother.dart';
export 'src/hexa_lines/lines_piece_mother.dart';
export 'src/hexa_lines/lines_state_mother.dart';
export 'src/hexa_merge/merge_state_mother.dart';
export 'src/hexa_sort/color_stack_mother.dart';
export 'src/hexa_sort/sort_level_mother.dart';
export 'src/hexa_sort/sort_state_mother.dart';

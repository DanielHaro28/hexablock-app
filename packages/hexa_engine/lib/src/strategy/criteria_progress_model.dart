import 'progress_model.dart';

/// One criterion of the best attempt: a value of the attempt and whether
/// fewer or more of it is better (D-230).
///
/// `TAttempt` has no constraint, like in [IProgressModel]: each variant
/// says which values of its attempt count.
final class Criterion<TAttempt> {
  /// The attempt with the lower [valueOf] is better (for example, fewer
  /// moves).
  const Criterion.fewer(this.valueOf) : _moreIsBetter = false;

  /// The attempt with the higher [valueOf] is better (for example, more
  /// stars).
  const Criterion.more(this.valueOf) : _moreIsBetter = true;

  /// The value of an attempt that this criterion compares.
  final int Function(TAttempt attempt) valueOf;

  final bool _moreIsBetter;

  /// Negative if [a] is better than [b] by this criterion, positive if it
  /// is worse, and 0 if they tie.
  int compare(TAttempt a, TAttempt b) {
    final order = valueOf(a).compareTo(valueOf(b));
    return _moreIsBetter ? -order : order;
  }
}

/// The progress model of a variant played by levels, built from its
/// [criteria] in order: the first one that is not a tie decides (D-99,
/// D-230).
///
/// It is one class for every variant: each variant only declares its
/// criteria, which are its rule of the best attempt (for example, fewer
/// moves and then the higher score). Two variants with the same rule
/// declare the same criteria. A rule that is not a list of numeric values
/// implements [IProgressModel] directly.
final class CriteriaProgressModel<TAttempt>
    implements IProgressModel<TAttempt> {
  /// A model that compares by [criteria], in order.
  CriteriaProgressModel(List<Criterion<TAttempt>> criteria)
    : criteria = List.unmodifiable(criteria);

  /// The criteria, from the one that decides first to the last tie-break.
  final List<Criterion<TAttempt>> criteria;

  @override
  int compare(TAttempt a, TAttempt b) {
    for (final criterion in criteria) {
      final order = criterion.compare(a, b);
      if (order != 0) return order;
    }
    return 0;
  }
}

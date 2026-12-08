import 'package:hexa_engine/hexa_engine.dart';

/// The best attempt of a level of Hexa Fit (RN-HF-71): more stars first,
/// then less time, then fewer moves, like the ranking by level
/// (RN-COM-102).
///
/// It reads the [stars], the [timeMs] and the [moves] of whatever attempt
/// the caller keeps, so the rule stays in the domain while the app keeps
/// its own attempt (D-213, D-230). It comes before the rest of the variant
/// so the app consolidates the progress of Hexa Fit that it downloads
/// (E-COM-2).
IProgressModel<TAttempt> fitBestAttempt<TAttempt>({
  required int Function(TAttempt attempt) stars,
  required int Function(TAttempt attempt) timeMs,
  required int Function(TAttempt attempt) moves,
}) => CriteriaProgressModel([
  Criterion.more(stars),
  Criterion.fewer(timeMs),
  Criterion.fewer(moves),
]);

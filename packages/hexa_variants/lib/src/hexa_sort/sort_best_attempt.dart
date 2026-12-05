import 'package:hexa_engine/hexa_engine.dart';

/// The best attempt of a level of Hexa Sort (RN-HS-71): fewer moves first,
/// and the higher score breaks a tie, like the ranking by level
/// (RN-COM-103).
///
/// It reads the [moves] and the [score] of whatever attempt the caller
/// keeps, so the rule stays in the domain while the app keeps its own
/// attempt (D-219).
IProgressModel<TAttempt> sortBestAttempt<TAttempt>({
  required int Function(TAttempt attempt) moves,
  required int Function(TAttempt attempt) score,
}) => CriteriaProgressModel([Criterion.fewer(moves), Criterion.more(score)]);

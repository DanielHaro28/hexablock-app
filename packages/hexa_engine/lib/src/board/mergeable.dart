/// Cell content that fuses with an equal one into a single content: the
/// constraint of `T extends Mergeable<T>` (D-30, ARQ-02 §4).
///
/// It is F-bounded so a content only merges with its own kind, without
/// casts: an algorithm that slides and merges needs nothing else to know,
/// so it works for any mergeable content, not only for powers of two
/// (enunciado §3.1).
abstract interface class Mergeable<T extends Mergeable<T>> {
  /// Whether this content and [other] fuse when they collide.
  bool canMergeWith(T other);

  /// The content [other] and this one fuse into. Call it only when
  /// [canMergeWith] is true.
  T mergedWith(T other);

  /// The points of producing this content by a merge: an integer ≥ 0
  /// (RN-COM-50).
  int get mergePoints;
}

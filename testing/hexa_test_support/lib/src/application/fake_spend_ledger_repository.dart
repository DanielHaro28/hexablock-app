import 'package:hexa_application/hexa_application.dart';

/// A spend history in memory for the use case tests (D-56): it keeps the
/// entries of each profile in the order they were added and which ones
/// are still pending, as `DriftSpendLedgerRepository` does. While [fails],
/// every call throws a [PersistenceException] (D-39).
final class FakeSpendLedgerRepository implements ISpendLedgerRepository {
  /// An empty history, or one where each profile already spent [spent],
  /// pending to send.
  FakeSpendLedgerRepository([Map<ProfileId, List<SpendEntry>> spent = const {}])
    : _entries = {
        for (final MapEntry(key: profile, value: entries) in spent.entries)
          profile: [for (final entry in entries) (entry, true)],
      };

  // Each profile's entries, with whether each is pending.
  final Map<ProfileId, List<(SpendEntry, bool)>> _entries;

  /// Whether the calls fail.
  bool fails = false;

  /// Whether only a write of a new entry fails.
  bool failAppends = false;

  /// What [append] does, at once, for the `given…` of a test: [profile]
  /// spent [entries], pending to send unless [pending] says they were
  /// already sent.
  void keep(
    ProfileId profile,
    Iterable<SpendEntry> entries, {
    bool pending = true,
  }) => _of(profile).addAll([for (final entry in entries) (entry, pending)]);

  @override
  Future<void> append(ProfileId profile, SpendEntry entry) async {
    _check();
    if (failAppends) throw const PersistenceException();
    _of(profile).add((entry, true));
  }

  @override
  Future<List<SpendEntry>> all(ProfileId profile) async {
    _check();
    return [for (final (entry, _) in _of(profile)) entry];
  }

  @override
  Future<List<SpendEntry>> pending(ProfileId profile) async {
    _check();
    return [
      for (final (entry, pending) in _of(profile))
        if (pending) entry,
    ];
  }

  @override
  Future<void> markSent(ProfileId profile, Iterable<String> ids) async {
    _check();
    final sent = ids.toSet();
    _entries[profile] = [
      for (final (entry, pending) in _of(profile))
        (entry, pending && !sent.contains(entry.id)),
    ];
  }

  @override
  Future<void> remove(ProfileId profile, Iterable<String> ids) async {
    _check();
    final rejected = ids.toSet();
    _of(profile).removeWhere((row) => rejected.contains(row.$1.id));
  }

  @override
  Future<void> merge(ProfileId profile, List<SpendEntry> entries) async {
    _check();
    final known = {for (final (entry, _) in _of(profile)) entry.id};
    _of(profile).addAll([
      for (final entry in entries)
        if (known.add(entry.id)) (entry, false),
    ]);
  }

  @override
  Future<void> moveTo(ProfileId from, ProfileId to) async {
    _check();
    if (from == to) return;
    final known = {for (final (entry, _) in _of(to)) entry.id};
    _of(to).addAll([
      for (final (entry, _) in _of(from))
        if (known.add(entry.id)) (entry, true),
    ]);
    _entries.remove(from);
  }

  List<(SpendEntry, bool)> _of(ProfileId profile) => _entries[profile] ??= [];

  void _check() {
    if (fails) throw const PersistenceException();
  }
}

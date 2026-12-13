import 'package:hexa_application/hexa_application.dart';

/// The spend history while the app does not save (RN-COM-114). Nothing can
/// be bought then (RN-ECO-37), so it stays empty in the app.
final class MemorySpendLedgerRepository implements ISpendLedgerRepository {
  final _entries = <ProfileId, Map<String, SpendEntry>>{};
  final _sent = <String>{};

  Map<String, SpendEntry> _of(ProfileId profile) =>
      _entries.putIfAbsent(profile, () => {});

  @override
  Future<void> append(ProfileId profile, SpendEntry entry) async =>
      _of(profile)[entry.id] = entry;

  @override
  Future<List<SpendEntry>> all(ProfileId profile) async => [
    ..._of(profile).values,
  ];

  @override
  Future<List<SpendEntry>> pending(ProfileId profile) async => [
    for (final entry in _of(profile).values)
      if (!_sent.contains(entry.id)) entry,
  ];

  @override
  Future<void> markSent(ProfileId profile, Iterable<String> ids) async =>
      _sent.addAll(ids);

  @override
  Future<void> remove(ProfileId profile, Iterable<String> ids) async {
    for (final id in ids) {
      _of(profile).remove(id);
    }
  }

  @override
  Future<void> merge(ProfileId profile, List<SpendEntry> entries) async {
    for (final entry in entries) {
      if (_of(profile).containsKey(entry.id)) continue;
      _of(profile)[entry.id] = entry;
      _sent.add(entry.id);
    }
  }

  @override
  Future<void> moveTo(ProfileId from, ProfileId to) async {
    final moved = _entries.remove(from);
    if (moved == null) return;
    _of(to).addAll(moved);
    _sent.removeAll(moved.keys);
  }
}

import '../game_keys.dart';
import '../wallet.dart';

/// The spend history of each profile, which is also the queue of entries
/// to send to the server (RN-ECO-20, 30, D-263).
///
/// Entries are only added (RN-ECO-20): [remove] is only for the ones the
/// server rejected (RN-ECO-33).
///
/// The adapters throw a `PersistenceException` if the device cannot be read
/// or written (D-39).
abstract interface class ISpendLedgerRepository {
  /// Adds [entry] to the history of [profile], pending to send. Only an
  /// account's entries are sent: the guest's wait until [moveTo] passes
  /// them to the account (RN-ECO-35).
  Future<void> append(ProfileId profile, SpendEntry entry);

  /// The whole history of [profile], in the order it was written.
  Future<List<SpendEntry>> all(ProfileId profile);

  /// The entries of [profile] not sent to the server yet (RN-ECO-30).
  Future<List<SpendEntry>> pending(ProfileId profile);

  /// Marks the entries [ids] of [profile] as sent.
  Future<void> markSent(ProfileId profile, Iterable<String> ids);

  /// Takes the entries [ids] the server rejected out of the history of
  /// [profile] (RN-ECO-33).
  Future<void> remove(ProfileId profile, Iterable<String> ids);

  /// Joins [entries] into the history of [profile] by id, as sent: an
  /// entry it already has stays as it is (RN-ECO-32, 34).
  Future<void> merge(ProfileId profile, List<SpendEntry> entries);

  /// Moves the whole history of [from] to [to], pending to send, when the
  /// guest's progress is imported (RN-ECO-35).
  Future<void> moveTo(ProfileId from, ProfileId to);
}

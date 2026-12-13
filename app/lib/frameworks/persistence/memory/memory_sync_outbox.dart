import 'package:hexa_application/hexa_application.dart';

/// The queue to the server while the app does not save (RN-COM-114): that
/// app does not sync, so nothing ever waits.
final class MemorySyncOutbox implements ISyncOutbox {
  @override
  Future<List<PendingProgress>> pending(ProfileId profile) async => const [];

  @override
  Future<int> markSent(
    ProfileId profile,
    PendingProgress sent,
    VariantProgress consolidated,
  ) async => 0;

  @override
  Future<int> keepConfirmed(
    ProfileId profile,
    GameKey game,
    VariantProgress results,
  ) async => 0;
}

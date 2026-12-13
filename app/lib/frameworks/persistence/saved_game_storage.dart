import 'package:hexa_application/hexa_application.dart';

/// Where the games in progress of every variant are kept (D-172).
abstract interface class SavedGameRepositoryFactory implements ISavedGameIndex {
  /// The saved games of the variant whose states [codec] writes.
  ISavedGameRepository<TState> repositoryFor<TState>(
    IGameStateCodec<TState> codec,
  );
}

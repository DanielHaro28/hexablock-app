import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';

/// The levels of a game in the order the level selection shows them, with
/// their status (RN-COM-72, 73), wrapped by the aspects.
///
/// The level selection and the leaderboard read them from here (D-228).
ICommandService<GameKey, List<LevelSummary>> loadLevelsOf(GetIt getIt) =>
    getIt<AspectChain>().wrap(
      LoadLevelsUseCase(
        getIt<ILevelRepository>(),
        getIt<IProgressRepository>(),
        getIt<IProfileRepository>(),
      ),
      name: 'LoadLevels',
    );

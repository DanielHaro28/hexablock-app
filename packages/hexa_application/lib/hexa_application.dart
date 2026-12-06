/// Layer 2: generic use cases, ports and aspects (ARQ-03-APP-DETALLE).
///
/// Depends only on `hexa_engine`: it cannot see variants or topologies, so
/// there is no use case per game (RNF-07).
library;

export 'src/account.dart';
export 'src/aspects/aspect.dart';
export 'src/aspects/aspect_chain.dart';
export 'src/aspects/command_describer.dart';
export 'src/aspects/exception_aspect.dart';
export 'src/aspects/level_download_describer.dart';
export 'src/aspects/logging_aspect.dart';
export 'src/aspects/metrics_aspect.dart';
export 'src/aspects/move_describer.dart';
export 'src/aspects/redactor.dart';
export 'src/aspects/retry_aspect.dart';
export 'src/aspects/retry_policy.dart';
export 'src/aspects/session_aspect.dart';
export 'src/command_service.dart';
export 'src/either.dart';
export 'src/errors.dart';
export 'src/game_keys.dart';
export 'src/leaderboard.dart';
export 'src/level.dart';
export 'src/ports/auth_gateway.dart';
export 'src/ports/clock.dart';
export 'src/ports/delay.dart';
export 'src/ports/leaderboard_gateway.dart';
export 'src/ports/level_gateway.dart';
export 'src/ports/level_repository.dart';
export 'src/ports/level_validator.dart';
export 'src/ports/logger.dart';
export 'src/ports/metrics.dart';
export 'src/ports/profile_repository.dart';
export 'src/ports/progress_repository.dart';
export 'src/ports/saved_game_repository.dart';
export 'src/ports/session_store.dart';
export 'src/ports/settings_repository.dart';
export 'src/ports/unit_of_work.dart';
export 'src/profile.dart';
export 'src/progress.dart';
export 'src/session.dart';
export 'src/settings.dart';
export 'src/use_cases/apply_move_use_case.dart';
export 'src/use_cases/check_move_use_case.dart';
export 'src/use_cases/continue_playing_use_case.dart';
export 'src/use_cases/download_levels_use_case.dart';
export 'src/use_cases/get_leaderboard_use_case.dart';
export 'src/use_cases/get_progress_use_case.dart';
export 'src/use_cases/get_settings_use_case.dart';
export 'src/use_cases/load_levels_use_case.dart';
export 'src/use_cases/login_use_case.dart';
export 'src/use_cases/logout_use_case.dart';
export 'src/use_cases/register_use_case.dart';
export 'src/use_cases/save_progress_use_case.dart';
export 'src/use_cases/start_game_use_case.dart';
export 'src/use_cases/undo_move_use_case.dart';
export 'src/use_cases/update_settings_use_case.dart';

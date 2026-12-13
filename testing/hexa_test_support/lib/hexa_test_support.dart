/// Hand-written test doubles and Testing APIs shared by every package (D-56,
/// D-176).
///
/// The Testing APIs (`src/api/`) let a test say only what happens, with
/// `given…`, `when…` and `then…`: `GameEngineTestApi` for the engine and
/// its rules, `GameUseCasesTestApi` for the game use cases,
/// `GuestModeTestApi` for playing and keeping progress without a session,
/// `LevelsTestApi` for the level selection, `NextLevelTestApi` for resolving
/// the next level, `LevelStartGameTestApi` for starting level-based games,
/// `LevelDownloadTestApi` for
/// downloading new levels, `ProgressTestApi` for reading and saving the progress,
/// `UnitOfWorkTestApi` for a unit whose work returns an `Either`,
/// `UndoTestApi` for undo and redo, `TimerTestApi` for the active time,
/// `SessionTestApi` for a game session and what it saves,
/// `SettingsTestApi` for reading and changing the settings,
/// `LeaderboardTestApi` for reading a ranking, `LeaderboardCacheTestApi`
/// for reading one with and without a connection, and
/// `AspectsTestApi` for a use case wrapped with its aspects, and
/// `WalletSyncTestApi` for syncing the honey of an account. They are, with
/// each package's `test/support/`, where a test builds a use case, a
/// `GameCubit` or a `GameEngine`; the doubles that start a game
/// (`StubStartGame`, `FakeVariantFamily`) build one too. The Object Mothers
/// (`src/mothers/`) build valid domain objects in one place:
/// `ProgressMother`, `ProfileMother`, `SettingsMother`, `LevelMother`,
/// `BoardMother`, `ShapeMother` and `SnapshotMother`.
///
/// In-memory repositories (`FakeSavedGameRepository`,
/// `FakeProgressRepository`, `FakeProfileRepository`,
/// `FakeLevelRepository`), a server of levels (`FakeLevelGateway`), the
/// rankings of the API and their last pages (`FakeLeaderboardGateway`,
/// `FakeLeaderboardCache`), the wallet of the API (`FakeWalletGateway`),
/// a level validator (`FakeLevelValidator`), a unit of work (`FakeUnitOfWork`), a session
/// store (`InMemorySessionStore`), a settings repository
/// (`InMemorySettingsRepository`), `.right` to read a service that
/// succeeded, a wait that only moves the clock
/// (`FakeDelay`), a logger and metrics that keep what
/// they get (`FakeLogger`, `FakeMetrics`), a fake clock, seeded randomness,
/// a start use case on a given state (`StubStartGame`), a piece source that
/// hands out given pieces (`StubPieceSource`), a gateway that answers with
/// the contract examples, the contract test every topology must pass
/// (`checkTopologyContract`), the one every variant factory must pass
/// (`checkVariantFamilyContract`), rules that implement only the steps of a
/// turn (`FakeRules`) and a variant family over them (`FakeVariantFamily`).
/// Only ever a `dev_dependency`.
library;

export 'src/api/account_test_api.dart';
export 'src/api/aspects_test_api.dart';
export 'src/api/avatar_test_api.dart';
export 'src/api/device_data_test_api.dart';
export 'src/api/game_engine_test_api.dart';
export 'src/api/game_lifecycle_coordinator_test_api.dart';
export 'src/api/game_progress_consolidator_test_api.dart';
export 'src/api/game_projection_test_api.dart';
export 'src/api/game_use_cases_test_api.dart';
export 'src/api/guarded_session_store_test_api.dart';
export 'src/api/guest_import_test_api.dart';
export 'src/api/guest_mode_test_api.dart';
export 'src/api/leaderboard_cache_test_api.dart';
export 'src/api/leaderboard_test_api.dart';
export 'src/api/level_download_test_api.dart';
export 'src/api/level_start_game_test_api.dart';
export 'src/api/levels_test_api.dart';
export 'src/api/next_level_test_api.dart';
export 'src/api/progress_test_api.dart';
export 'src/api/purchase_test_api.dart';
export 'src/api/session_test_api.dart';
export 'src/api/settings_test_api.dart';
export 'src/api/sync_test_api.dart';
export 'src/api/theme_test_api.dart';
export 'src/api/timer_test_api.dart';
export 'src/api/undo_test_api.dart';
export 'src/api/unit_of_work_test_api.dart';
export 'src/api/wallet_sync_test_api.dart';
export 'src/api/wallet_test_api.dart';
export 'src/application/either_values.dart';
export 'src/application/fake_auth_gateway.dart';
export 'src/application/fake_connectivity.dart';
export 'src/application/fake_delay.dart';
export 'src/application/fake_economy_files.dart';
export 'src/application/fake_leaderboard_cache.dart';
export 'src/application/fake_leaderboard_gateway.dart';
export 'src/application/fake_level_gateway.dart';
export 'src/application/fake_level_repository.dart';
export 'src/application/fake_logger.dart';
export 'src/application/fake_metrics.dart';
export 'src/application/fake_profile_repository.dart';
export 'src/application/fake_progress_gateway.dart';
export 'src/application/fake_progress_repository.dart';
export 'src/application/fake_saved_game_repository.dart';
export 'src/application/fake_spend_ledger_repository.dart';
export 'src/application/fake_sync_outbox.dart';
export 'src/application/fake_unit_of_work.dart';
export 'src/application/fake_wallet_gateway.dart';
export 'src/application/fake_wallet_reader.dart';
export 'src/application/fake_wallet_snapshot_repository.dart';
export 'src/application/in_memory_session_store.dart';
export 'src/application/in_memory_settings_repository.dart';
export 'src/application/in_memory_theme_repository.dart';
export 'src/application/stub_start_game.dart';
export 'src/engine/fake_cell.dart';
export 'src/engine/fake_clock.dart';
export 'src/engine/fake_coord.dart';
export 'src/engine/fake_rules.dart';
export 'src/engine/fake_seeded.dart';
export 'src/engine/fake_strategies.dart';
export 'src/engine/fake_topology.dart';
export 'src/engine/fake_variant_family.dart';
export 'src/engine/stub_piece_source.dart';
export 'src/engine/topology_contract.dart';
export 'src/engine/variant_family_contract.dart';
export 'src/mothers/account_mother.dart';
export 'src/mothers/board_mother.dart';
export 'src/mothers/economy_mother.dart';
export 'src/mothers/leaderboard_mother.dart';
export 'src/mothers/level_mother.dart';
export 'src/mothers/profile_mother.dart';
export 'src/mothers/progress_mother.dart';
export 'src/mothers/session_mother.dart';
export 'src/mothers/settings_mother.dart';
export 'src/mothers/shape_mother.dart';
export 'src/mothers/shop_mother.dart';
export 'src/mothers/snapshot_mother.dart';
export 'src/mothers/spend_entry_mother.dart';

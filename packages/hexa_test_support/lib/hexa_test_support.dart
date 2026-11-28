/// Hand-written test doubles shared by every package (D-56).
///
/// In-memory repositories (`FakeSavedGameRepository`,
/// `FakeProgressRepository`, `FakeProfileRepository`) and unit of work
/// (`FakeUnitOfWork`), a session store (`InMemorySessionStore`), `.right`
/// to read a service that succeeded, a logger and metrics that keep what
/// they get (`FakeLogger`, `FakeMetrics`), a fake clock, seeded randomness,
/// a start use case on
/// a given state (`StubStartGame`), a piece
/// source that hands out given pieces (`StubPieceSource`), a gateway that
/// answers with the contract examples, the contract test every topology must
/// pass (`checkTopologyContract`), the one every variant factory must pass
/// (`checkVariantFamilyContract`), rules that implement only the steps of a
/// turn (`FakeRules`) and a variant family over them (`FakeVariantFamily`).
/// Only ever a `dev_dependency`.
library;

export 'src/application/either_values.dart';
export 'src/application/fake_logger.dart';
export 'src/application/fake_metrics.dart';
export 'src/application/fake_profile_repository.dart';
export 'src/application/fake_progress_repository.dart';
export 'src/application/fake_saved_game_repository.dart';
export 'src/application/fake_unit_of_work.dart';
export 'src/application/in_memory_session_store.dart';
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

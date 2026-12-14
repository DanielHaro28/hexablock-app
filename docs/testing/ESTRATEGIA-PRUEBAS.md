# Estrategia de pruebas — app (Paso 6)

| Campo | Valor |
|---|---|
| Estado | Decidida por el equipo (D-36, D-56 a D-59, 20-11; arquitectura de pruebas, D-176 y D-177, 28-11). Migración de las pruebas a la arquitectura de pruebas terminada el 30-11 (#174) |
| Fecha | 2026-11-20 |
| Repositorio | `hexablock-app` (`docs/testing/ESTRATEGIA-PRUEBAS.md`) |
| Par | `hexablock-api/docs/testing/ESTRATEGIA-PRUEBAS.md` (misma estructura) |
| Enunciado | §3.6 (casos de prueba), §7.3 (pruebas del código generado por IA) |

## 1. Qué pide el enunciado y dónde se cumple

| Pide (§3.6) | Cómo se cumple | Sección |
|---|---|---|
| Probar cada entidad, caso de uso y servicio de forma aislada | Pruebas unitarias por paquete, con dobles (D-56) | §3, §4 |
| Reglas propias por variante: líneas en 3 ejes, cobertura exacta, cascada, fusión | Cada ejemplo `E-*` de `02-RN-*.md` es una prueba | §3, §6 |
| Motor con un tipo de celda de prueba | `hexa_engine` se prueba con `FakeCell`, sin ninguna variante | §3 |
| *Mocks* o *stubs* para repositorios, red y generador con semilla fija | *Fakes* y *stubs* por defecto; *mocks* solo para verificar llamadas | §4 |
| Patrón AAA y nombres `should_[resultado]_when_[condición]` | Convención obligatoria; la revisa la plantilla de PR | §5 |
| Pruebas no frágiles | Se prueba comportamiento, no detalles; sin *goldens* | §5 |
| Integración: casos de uso con repositorios reales en una base en memoria | Drift con `NativeDatabase.memory()` (D-57) | §3 |
| Flujos completos de guardar y recuperar progreso, por variante | Una prueba de integración por variante | §3 |
| Widget: componentes que se dibujan y responden; navegación entre pantallas | Pruebas de widget y de navegación | §3 |
| Contrato (Pact o equivalente) | Copia idéntica del contrato + mappers probados con sus ejemplos (D-23) | §3 |
| Pruebas en CI en cada PR | Workflow de GitHub Actions | §8 |

## 2. Pirámide

| Nivel | Cuántas | Velocidad | Qué prueba |
|---|---|---|---|
| Unitarias (capas 1 y 2) | La mayoría | Milisegundos | Motor, topologías, reglas de cada variante, casos de uso, aspectos |
| Integración (capas 3 y 4) | Decenas | Menos de un segundo | Repositorios Drift en memoria (capa 4, D-156), codecs, gateway contra los ejemplos del contrato |
| Widget y navegación (capa 4) | Decenas | Segundos | Pantallas, tablero, gestos, flujo inicio → partida → victoria o derrota |
| Arquitectura y contenido | Pocas | Segundos | Dependencias entre capas, Template Method, contrato copiado, niveles incluidos |

## 3. Qué se prueba en cada parte

| Parte | Tipo | Qué se prueba | Dobles |
|---|---|---|---|
| `hexa_engine` | Unitaria | Tablero genérico, fases (`GamePhase`), `GameEngine`, deshacer y rehacer (`UndoHistory`), eventos, tiempo activo (`ActiveTimer`) y sesión (`GameSession`). **Con `FakeCell` y una topología de prueba**, para demostrar que el motor no conoce ninguna variante (RNF-01, RNF-02) | `FakeCell`, `FakeTopology`, `FakeRules`, `FakeClock`; `FakeSeededState` y `FakeSeededRules` (un estado con `Xorshift32`, para RN-COM-61) |
| `hexa_topologies` | Unitaria | Vecinas, líneas, giros y tablero por defecto de cada figura (RN-TOP-*) | `FakeCell` y el contrato `checkTopologyContract` de `hexa_test_support` |
| `hexa_variants` | Unitaria | Cada ejemplo `E-HL-*`, `E-HF-*`, `E-HS-*`, `E-HM-*`: líneas en los 3 ejes, cobertura exacta, cascada con desempate horario, fusión por choque; puntajes; generación de pilas (E-HS-GEN); validadores de nivel | xorshift real con semilla fija |
| `hexa_application` | Unitaria | Cada caso de uso (tabla de ARQ-03-APP §3) y cada aspecto (sesión, errores y reintentos, métricas, logging) y su orden (D-41) | *Fakes* de todos los puertos (§4) |
| `lib/adapters/` | Integración | Codecs de partida guardada (ida y vuelta); gateway HTTP con un servidor falso que responde con `docs/contracts/examples/` | `FakeHttpServer` |
| `lib/frameworks/persistence/` | Integración | Repositorios Drift y `DriftUnitOfWork` en una base en memoria; migraciones (ARQ-04-APP §6) (D-156) | `NativeDatabase.memory()` |
| Flujo de progreso | Integración | **Por cada variante**: jugar hasta ganar → `SaveProgressUseCase` → Drift en memoria → `SyncProgressUseCase` contra el gateway falso → borrar y volver a leer → mismo progreso (§3.6 del enunciado) | Drift en memoria, gateway falso |
| `lib/frameworks/` | Widget | El tablero se dibuja con la figura elegida; tocar, arrastrar y rotar llaman al caso de uso correcto; la victoria muestra estrellas o puntaje | Casos de uso falsos |
| Navegación | Widget | Inicio → selección de juego → selección de nivel → partida → victoria y derrota → reintentar, siguiente, salir; niveles bloqueados con candado | Router real, casos de uso falsos |
| Arquitectura | Estática | Ningún paquete de capa 1 o 2 importa Flutter, Drift, dio ni otra capa externa (D-21, RNF-06); el motor no nombra ninguna variante (RNF-02); ninguna clase de `hexa_variants` declara `playTurn` (D-36) | — |
| Contrato | Estática + unitaria | `docs/contracts/` es idéntico al del repo de la API (D-23); cada mapper lee y escribe todos los ejemplos del contrato; cada petición que arma la app valida contra su esquema | Ejemplos del contrato |
| Niveles incluidos | Unitaria | Los 25 archivos de `app/assets/levels/` pasan el esquema, el validador del dominio (incluida la regla geométrica, D-19) y la revisión de dificultad (D-54, D-55) | — |

Comprobación de arquitectura de D-36 (`_checkPlayTurn` en `tool/check_architecture.dart`, que corre el CI): recorre el `lib/` de `hexa_variants` y falla si una variante declara `playTurn` o lo llama directo. Es una expresión regular, sin `package:analyzer`, así que no agrega dependencias a ningún paquete.

## 4. Dobles de prueba (D-56)

**Por defecto, *fakes* y *stubs* escritos a mano.** Se comportan como el objeto real, pero en memoria. Viven en un paquete del workspace solo para pruebas, `testing/hexa_test_support`, que los demás paquetes usan como `dev_dependency`.

| Puerto (ARQ-03-APP §4) | Doble | Tipo |
|---|---|---|
| `IProgressRepository`, `ISavedGameRepository`, `ILevelRepository`, `IProfileRepository`, `ISettingsRepository` | `InMemory…Repository` | *Fake* |
| `ISyncOutbox` | `InMemorySyncOutbox` (marca y revisión, como ARQ-04-APP §4) | *Fake* |
| `ILevelGateway`, `IProgressGateway`, `IAuthGateway`, `ILeaderboardGateway` | `Contract…Gateway`: responden con `docs/contracts/examples/` | *Stub* |
| `IClock`, `IMonotonicClock` | `FakeClock` (se adelanta a mano) | *Fake* |
| `IDelay` | `FakeDelay`: no espera, guarda lo que esperó y adelanta el `FakeClock` (D-162). `HeldDelay`: no termina salvo que la prueba lo deje pasar, para el plazo total de `DioApiClient` (D-203) | *Fake* |
| `IRandomSeeded`, `Xorshift32` | El **xorshift32 real** con semilla fija (RN-COM-43) | Real |
| `IPieceSource` | En las pruebas del motor, `FakePieceSource` (elige entre etiquetas con el xorshift32 real, D-97); en las de cada variante, su fuente real con semilla fija | *Fake* / Real |
| `IScoringPolicy` | En las pruebas del motor, `FakeScoring` (puntos por etiqueta de evento, D-98); en las de cada variante, su política real | *Fake* / Real |
| `IProgressModel` | En las pruebas del motor, `FakeProgressModel` con `FakeAttempt` (puntos y movimientos, D-99); en las de cada variante, su criterio real | *Fake* / Real |
| `IConnectivity` | `FakeConnectivity` (se pasa a "sin conexión" a mano) | *Fake* |
| `ISessionStore` | `InMemorySessionStore` | *Fake* |
| `ILogger` | `RecordingLogger` (guarda lo que recibió) | *Spy* |
| `IMetrics` | `RecordingMetrics` | *Spy* |

**Cuándo un *mock* (`mocktail`):** solo cuando lo único observable es que algo se llamó. Por ejemplo: que `LoggingAspect` **no** pase la contraseña al logger, o que `SessionAspect` **no** llame al caso de uso con un token vencido. Nunca para devolver datos: para eso hay *stubs*.

**Quién los escribe:** la IA, junto con las pruebas (D-59), y el equipo los revisa en el PR.

## 5. Convenciones

- **Nombre:** `should_[resultado]_when_[condición]`, en inglés. Ejemplo: `should_clear_three_lines_when_piece_completes_all_axes`.
- **AAA:** cada prueba tiene los bloques `// Arrange`, `// Act`, `// Assert`, en ese orden y una sola vez.
- **Un comportamiento por prueba.** Si el nombre necesita "and", son dos pruebas.
- **Ejemplos de las reglas:** el `group` lleva el ID del ejemplo (`group('E-HS-3', …)`), así cada `E-*` se encuentra con una búsqueda (§6).
- **Sin esperas reales ni azar:** el tiempo sale de `FakeClock`, las esperas de `FakeDelay`, y el azar de una semilla fija. Si una prueba falla una vez de cada diez, se arregla o se borra.
- **Comportamiento, no detalles:** se comprueba el estado, los eventos o lo que ve la pantalla; no qué métodos privados se llamaron ni en qué orden interno.
- **Sin *golden tests*** (comparar capturas de pantalla): cambian con la fuente y la plataforma, y son frágiles.

### 5.1 Arquitectura de pruebas (D-176)

Es la arquitectura de pruebas que el profesor presentó como la del curso (Clase 1, p. 9) y con la que se evalúan las pruebas. La migración de las pruebas que ya existían terminó el 30-11 en #174. Quedaron fuera `registries_test` y `hexablock_app_test`, porque los cambiaban los PR de NAV-01: `registries_test` no construye nada que prohíba D-176, y `hexablock_app_test` pasó a su Testing API (`HexaBlockAppDriver`) en #144. Las pruebas nuevas, incluidas las de Fit, Sort y Merge, nacen con ella.

**Los tres niveles** (Clase 2, p. 1):

| Nivel | Qué hace | Nombre | Ejemplo |
|---|---|---|---|
| 1. La prueba | Dice solo **qué** pasa, en lenguaje del juego. Es la especificación | `should_<resultado>_when_<condición>` | `should_delete_the_saved_game_when_the_turn_ends_the_game` |
| 2. Testing API | Expone `given…`, `when…` y `then…`. Esconde los dobles, la construcción de lo que se prueba y las llamadas técnicas. Si cambia un constructor, solo se toca este nivel (Martin, p. 252) | `<Área>TestApi` | `GameUseCasesTestApi` |
| 3. Object Mother | Fabrica objetos de dominio válidos, en un solo lugar (Khorikov, p. 45) | `<Objeto>Mother` | `ProgressMother.record(score: 100)` |

**Cómo se escribe cada nivel:**

- **La prueba** llama solo a la Testing API y a los Mothers. No construye un caso de uso, un `GameCubit` ni un `GameEngine`, ni toca los dobles. Los bloques AAA de §5 se mantienen y equivalen a los tres pasos: `// Arrange` con los `given…`, `// Act` con un solo `when…` y `// Assert` con los `then…`.
- **La Testing API**:
  - Los `given…` preparan el escenario y devuelven `this`, para encadenarse.
  - Los `when…` ejecutan una sola acción. Son `async` si el caso de uso lo es.
  - Los `then…` contienen los `expect`. Comprueban lo que se ve desde afuera: el resultado, el estado guardado o lo que ve la pantalla, no qué métodos se llamaron (D-56; Khorikov, p. 37).
  - En un presentador (`GameCubitTestApi`), los `then…` leen el último estado que muestra la pantalla, no la lista de estados emitidos, así que la prueba no depende de cuántos estados se emiten en el camino. Solo lee lo emitido desde la acción del `when…` un `then…` que nombra lo que el jugador vería en medio, como una vista previa alcanzada por otra o por una jugada que aparece un instante (D-178). Los `given…` dejan el presentador en el estado que hace falta, sin varias acciones en el `// Act` ni `skip:` (#174, H5).
  - Arma lo que se prueba cuando lo necesita el primer `given…` o `when…`, y cierra lo que abre con `addTearDown`.
  - Los nombres de sus métodos hablan del juego (`givenAnEarlierSavedGame`, `thenThereIsNoSavedGame`), no de las clases.
- **El Object Mother** tiene métodos estáticos que devuelven objetos válidos. Los parámetros con valor por defecto permiten pedir variantes: la prueba solo nombra el dato que le importa. Reemplaza las fábricas locales repetidas en cada archivo (`stateWith`, `sessionOf`).

**La excepción:** los objetos de valor y las funciones puras se construyen directo o con su Mother, sin Testing API, porque la función ya es su propia API. Son `Xorshift32`, `HexCoord`, `Either`, `Redactor`, `GameKeys`, `LevelPage` (sus límites y cuándo es la última página, LVL-01), `LeaderboardQuery` (sus límites de página, NAV-07), `PendingProgress` y `SyncReport` (API-03), la economía (`RewardPolicy`, `Wallet`, `ShopCatalog`, `ShopItem`, `EconomyConfig` y `SpendEntry`, con `EconomyMother`, `ShopMother` y `SpendEntryMother`, ECO-01) y los fallos (`AppFailure`), cuya igualdad se prueba directo (subtarea 9b/10). En el motor también lo son `Board`, `Shape`, `ShapeSpec`, `Axis`, `Direction`, `Rotation`, `GamePhase` y las operaciones de `GridTopology`, que se arman con `BoardMother` y `ShapeMother` (subtarea 6a/10 de #174), y `NewGameOptions` y las estrategias del motor (`IScoringPolicy`, `IPieceSource`, `IProgressModel`), que se muestran con sus *fakes* porque el motor no tiene otra implementación (subtarea 7b/10). Lo mismo vale para cada topología concreta, como `HexTopology`: sus operaciones se prueban directo, con su Mother (`HexMother`) y con el contrato de `checkTopologyContract` (subtarea 8/10). En Hexa Lines, sus políticas de puntuación y `LinesPieceSource` (subtarea 3/10). En Hexa Sort, la pila y su color (`ColorStack`, `TileColor`), `RandomStackSource` y el estado y el movimiento (`SortState`, `PlaceStack`, con `SortStateMother`) (HS-01). En la app, el *mapper* de la configuración (`LinesConfigMapper`), que se arma con `LinesConfigJsonMother`, y los de los niveles (`LevelMapper`, `SortLevelMapper`, `FitLevelMapper`), con `LevelJsonMother` sobre los ejemplos del contrato, y la geometría del tablero en la pantalla (`HexLayout`, `BoardGeometry`) (subtarea 10b/10), y los cuadros del sorbo de Abi (`AbiSipTimeline`, PRG-05). Las reglas no: `GameRules.playTurn` se prueba con sus dobles (`FakeRules`, `FakeState`) y las reglas de cada variante con su estado real, y las dos pasan por la Testing API de su área (`GameEngineTestApi`, `HexaLinesTestApi`).

**Dónde vive cada pieza:**

| Área | Testing API | Mothers | Dónde |
|---|---|---|---|
| Motor y casos de uso | `GameUseCasesTestApi`, `LevelsTestApi`, `WalletTestApi`, `LevelDownloadTestApi`, `ProgressTestApi`, `UnitOfWorkTestApi`, `GameEngineTestApi`, `UndoTestApi`, `TimerTestApi`, `SessionTestApi`, `SettingsTestApi`, `AccountTestApi`, `LeaderboardTestApi`, `LeaderboardCacheTestApi`, `SyncTestApi`, `WalletSyncTestApi`, `AspectsTestApi` | `ProgressMother`, `ProfileMother`, `AccountMother`, `SessionMother`, `SettingsMother`, `LeaderboardMother`, `LevelMother`, `EconomyMother`, `ShopMother`, `SpendEntryMother`, `BoardMother`, `ShapeMother`, `SnapshotMother` | `testing/hexa_test_support/lib/src/api/` y `mothers/`. Sigue sin depender de variantes ni de topologías |
| Cada variante (dominio) | `HexaLinesTestApi`, `HexaSortTestApi`, `HexaFitTestApi` | `LinesStateMother`, `LinesPieceMother`, `ColorStackMother`, `SortLevelMother`, `SortStateMother`, `FitLevelMother` | La Testing API, en `packages/hexa_variants/test/support/`. Los Mothers, en `testing/hexa_variants_test_support/`, porque también los usa la app (D-177) |
| Cada topología | — (sus operaciones usan la excepción) | `HexMother` | `packages/hexa_topologies/test/support/`, nunca en `hexa_test_support` (RNF-04). Si otro paquete lo necesita, pasa a `testing/` (D-177) |
| La app | `ApiClientTestApi`, `SessionStoreTestApi`, `AuthGatewayTestApi`, `LeaderboardGatewayTestApi`, `GameCubitTestApi`, `LevelSelectCubitTestApi`, `BundledLevelsTestApi`, `EconomyFilesTestApi`, `WalletStorageTestApi`, `WalletCubitTestApi`, `HexaLinesScreenDriver`, `HexaFitScreenDriver`, `GamePauseDriver`, `BoardViewDriver`, `HexaBlockAppDriver`, `BootAppDriver`, los de los componentes (`RoundButtonDriver`, `TopBarDriver`, `MenuDriver`, `VariantCardDriver`, `PictureDriver`, `PillButtonDriver`, `StatChipDriver` y `LevelBubbleDriver`, sobre `ComponentDriver`), `HomeCubitTestApi`, `HomeScreenDriver`, `HomeViewDriver`, `LevelSelectScreenDriver`, `PersistenceTestApi`, `DownloadedLevelsTestApi`, `DatabaseMigrationTestApi`, `PlatformTestApi`, `SettingsCubitTestApi`, `SettingsRepositoryTestApi`, `LevelValidatorTestApi`, `LevelDownloadWiringTestApi`, `MemoryLeaderboardCacheTestApi`, `LeaderboardWiringTestApi`, `LeaderboardCubitTestApi`, `LeaderboardScreenDriver`, `ProgressGatewayTestApi`, `SyncOutboxTestApi`, `SyncWiringTestApi`, `ConnectivityTestApi`, `SyncCubitTestApi`, `SyncAfterSaveTestApi`, `StateCodecTestApi`, `TileSymbolTestApi` | `LinesConfigJsonMother`, `LevelJsonMother`, `CellJsonMother`, `ProblemJsonMother` (sobre los ejemplos del contrato), `AuthResponseMother`, `LeaderboardJsonMother`, `ProgressJsonMother` (sobre los ejemplos de progreso del contrato), y reusa los de arriba | `app/test/support/` |

Las pruebas de los propios dobles (`testing/hexa_test_support/test/`) no usan Testing API: lo que prueban son los dobles.

**Lo que no cambia:** el nombre `should_<resultado>_when_<condición>`, los bloques AAA, un comportamiento por prueba, el ID en el `group` (§6) y los *fakes* escritos a mano (D-56). No se agregan librerías: la Testing API es código propio (Martin, p. 252). La Clase 1 (p. 1) deja los *mocks* para más adelante; nuestros *fakes* quedan envueltos por la Testing API.

**Cómo lo hace cumplir el CI** (`tool/check_architecture.dart`):

- Ningún archivo de una carpeta `test/`, sea prueba o ayudante, ni del `lib/` de un paquete de `testing/` (D-177), construye un caso de uso (`…UseCase(`), un `GameCubit(` ni un `GameEngine(`, incluidos `GameEngine.paused(` y los `.new`. Solo pueden hacerlo las Testing API: las de `test/support/` y las de `testing/hexa_test_support/lib/src/api/`, porque la regla no revisa el `lib/` de `hexa_test_support`. Algunos dobles de ese `lib/` también arman un motor, como `StubStartGame` y `FakeVariantFamily`.
- La regla solo detecta esas tres construcciones, escritas con su nombre: una construcción a través de un `typedef` (como el `_Cubit` de un driver) solo la ve la persona que revisa. El resto de §5.1 lo revisa la persona que revisa el PR: que la prueba no toque los dobles, que use los Mothers (también los de las topologías) y las Testing API de los aspectos y de las reglas de cada variante.
- `tool/test_api_pending.txt` llevó los archivos que la migración no había alcanzado, igual que `tool/examples_pending.txt` (§6). Quedó vacía al cerrar #174 y tiene que seguir así: una prueba nueva cumple la regla desde el principio, y el script falla si un archivo de la lista ya la cumple.
- El `pubspec` de `hexa_test_support` solo puede depender de `hexa_engine`, `hexa_application` y `test`. Su `lib/` no puede nombrar una variante ni una topología (RNF-02, RNF-04).
- Todo el código de prueba compartido vive en `testing/`, fuera de `packages/`, que queda solo para producción (D-177): `testing/hexa_test_support` (dobles y Testing API) y `testing/hexa_variants_test_support` (Mothers de las variantes). El CI corre también las pruebas de `testing/*/test`. `testing/hexa_variants_test_support` solo puede depender de `hexa_engine`, `hexa_topologies`, `hexa_variants` y `hexa_test_support`, y un paquete de `testing/` que el script no conoce hace fallar el CI.
- Los ayudantes de prueba no llegan a producción (Martin, p. 253):
  - ningún `lib/`, de la app o de `packages/`, importa algo de una carpeta `test/` o `testing/`, de `hexa_test_support`, de `hexa_variants_test_support` ni de una librería de pruebas (`test`, `test_api`, `matcher`, `flutter_test`, `bloc_test`, `mocktail`, `fake_async`). Hace falta porque pub no lo impide: en el *workspace*, un `lib/` que importa una `dev_dependency` compila igual;
  - `hexa_test_support` y `hexa_variants_test_support` solo aparecen como `dev_dependency` de la app y de `packages/`.

**Pruebas de referencia:** `packages/hexa_application/test/use_cases/apply_move_use_case_test.dart` (solo Testing API) y `save_progress_use_case_test.dart`, en la misma carpeta (Testing API y Mother). Así se ve una prueba con los tres niveles:

```dart
group('RN-HL-71', () {
  test('should_keep_the_record_when_the_score_is_lower', () async {
    // Arrange
    final record = ProgressMother.record(score: 100);
    final progress = ProgressTestApi().givenTheGuestHas(record);

    // Act
    await progress.whenAScoreIsSaved(40);

    // Assert
    progress
      ..thenTheKeptProgressIs(record)
      ..thenTheActiveProfileHas(record);
  });
});
```

**Fuentes:**

- **Clase 1** (*Ejercicio Sencillo Testing Patrones y Buenas Prácticas*):
  - p. 1: guía de lectura y "mocks por ahora no".
  - p. 3-5: el "test sucio" frente a la Testing API.
  - p. 6-9: Object Mother y la separación de responsabilidades en las pruebas.
- **Clase 2** (*Testing en DDD con Arquitectura de Pruebas*):
  - p. 1: los tres niveles.
  - p. 3-7: el ejercicio del almacén resuelto (`ProductMother` e `InventoryTestAPI`).
- **Khorikov, *Unit Testing: Principles, Practices, and Patterns*:**
  - cap. 2: tabla 2.1 (p. 30), unidad de comportamiento (p. 34), sobreespecificación (p. 37).
  - cap. 3: AAA, varios Act y `if` (p. 43-45); Object Mother y Test Data Builder (p. 45); funciones fábrica (p. 52-53); nombres (p. 56-58).
  - cap. 4: listados 4.2 a 4.4 (p. 72-75), la resistencia al refactor no se negocia (p. 85-86), caja negra (p. 90).
- **Martin, *Clean Architecture*, cap. 28 (*The Test Boundary*):** las pruebas son el círculo más externo (p. 250), *Fragile Tests* (p. 251), *Testing API* y *Structural Coupling* (p. 252), *Security* (p. 253).

## 6. Trazabilidad

Cada ejemplo `E-*` de `docs/requirements/02-RN-*.md` tiene una prueba con su ID en el `group`. Un script de CI (`tool/check_examples_covered.dart`) lista los IDs de los documentos y falla si alguno no aparece en `app/test/`, `packages/*/test/` ni `testing/*/test/`. Mientras una historia no está construida, sus ejemplos van en `tool/examples_pending.txt`: el PR que agrega la prueba borra el ID de la lista, el script falla si un ID de la lista ya tiene prueba, y la lista tiene que quedar vacía en la entrega. La única excepción son los ejemplos de historias fuera del alcance de esta entrega o cerradas como *not planned*: quedan en secciones propias de la lista, bajo la decisión que las difiere o las saca del alcance (`E-SQR-1`, `E-TRI-1` y `E-TRI-2` de TEC-07 bajo D-20; `E-CUB-1` de TEC-08 bajo D-294). Los ejemplos ya están verificados con el simulador de referencia (`tools/reference-sim/`), así que una prueba en rojo indica un error en el código, no en el ejemplo.

## 7. Cobertura (D-58)

| Parte | Mínimo | Qué cubre |
|---|---|---|
| Dominio: `hexa_engine`, `hexa_topologies`, `hexa_variants` | **90 %** de líneas | Capa 1 |
| Casos de uso: `hexa_application` | **80 %** | Capa 2 |
| Total del repo | **70 %** | Todo, incluidas las pantallas |

`flutter test --coverage` en cada paquete genera `lcov.info`, y `tool/coverage_gate.dart` suma por parte y **hace fallar el CI** si alguna queda debajo de su mínimo. Los archivos generados (Drift, `*.g.dart`) no cuentan.

## 8. Pruebas del código generado por IA (D-59)

1. La IA escribe el código **y sus pruebas** en el mismo PR, siguiendo §5.
2. Un integrante **lee y ajusta** las pruebas antes de aprobar: que prueben el comportamiento de la regla y no lo que el código hace por dentro; que cubran el ejemplo `E-*` correspondiente; que el nombre diga lo que comprueba.
3. La plantilla de PR tiene una casilla para esto, y `AI_USAGE.md` dice qué ajustó cada integrante.
4. Si en la práctica la revisión no alcanza (pruebas que pasan pero no detectan errores), se cambia a la opción B de D-59: el integrante escribe primero las pruebas y la IA implementa.

## 9. CI en cada PR

`.github/workflows/ci.yml`, en este orden; un paso que falla corta el resto:

1. Título del PR en Conventional Commits (con *squash*, el título es el commit que queda en `main`)
2. `flutter pub get --enforce-lockfile` y `dart format --set-exit-if-changed .` (si falla, el log muestra el cambio)
3. `dart analyze --fatal-infos` (con `analysis_options.yaml` estricto)
4. Pruebas de arquitectura: `dart run tool/check_architecture.dart` (D-21, D-36, D-176, RNF-02, RNF-04, RNF-07, RNF-10, RNF-50)
5. `flutter test --coverage` en cada paquete de `packages/` y de `testing/` que tiene `test/` (D-177), y en la app
6. `tool/coverage_gate.dart` (D-58) y `tool/check_examples_covered.dart` (§6)
7. APK de depuración, para que un proyecto Android roto falle en el PR y no en el release. Solo se arma si el PR cambia `app/android/`, `app/pubspec.yaml`, `pubspec.lock` o los workflows, y siempre en `main`; si no, el check pasa en segundos. Usa la caché de Gradle; `release.yml` no usa caché

El contrato (copia idéntica a la de la API, D-23, y `check_contracts.py`) y los niveles incluidos (`levelcheck.py`) los revisa `docs-check.yml`, que corre en el mismo PR. La prueba en Dart con el validador de niveles del dominio llega con su historia.

`.github/workflows/release.yml` corre con un tag `v*` sobre un commit de `main`: arma el APK firmado y ofuscado (SEC-MOB-05, SEC-MOB-07), comprueba la firma con `apksigner` (rechaza la clave de depuración) y lo publica en un GitHub Release.

Costo: los repos son públicos, así que los *runners* estándar no gastan minutos (D-57).

### 9.1 Leer un error del APK de *release* (D-164)

Los errores de producción no se envían a ningún servicio (D-164): se leen del teléfono. En *release*, `PlatformLogger` escribe el tipo y el *stack* de cada error, sin su texto (D-163), y el *stack* sale ofuscado (SEC-MOB-05). Para leerlo:

1. Conecta el teléfono por USB, con la depuración USB activada.
2. Corre `adb logcat -s flutter` y reproduce el error.
3. Copia el bloque del error, con su *stack*, a `stack.txt`.
4. Baja el artefacto `symbols-<versión>` del workflow de *release* de esa versión (GitHub Actions lo guarda 90 días).
5. Corre `flutter symbolize -i stack.txt -d symbols/app.android-arm64.symbols` (el archivo de la arquitectura del teléfono).
6. Abre un Issue `type:bug` con el *stack* traducido. Nunca pegues datos del jugador.

Lo usa quien prueba el APK (por ejemplo, en R-05). Si el equipo decide recibir los errores de forma remota, es una decisión nueva y otro adaptador de `ILogger` (D-163), sin tocar los aspectos.

## 10. Fuera del alcance (por ahora)

| Qué | Por qué |
|---|---|
| Pruebas en un emulador (`integration_test`) en CI | Lentas en GitHub Actions; se corren a mano antes de cada entrega. Las de widget cubren la navegación |
| Pruebas de mutación | *Could*: si sobra tiempo, para medir si las pruebas detectan errores |
| Rendimiento | La medición del Paso 3 dejó al motor muy por debajo del presupuesto de un cuadro; se repite a mano si cambia el motor |

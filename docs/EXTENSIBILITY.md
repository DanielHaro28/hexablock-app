# EXTENSIBILITY — cómo se extiende HexaBlock Suite

> Exigido por el enunciado §3.1 y §4.3. Explica, paso a paso, **qué archivos se crean**, **qué líneas de registro y de configuración cambian** y **qué no se toca** para agregar una 5ª variante, otra figura de celda o un cambio de regla pequeño. La regla de oro: **el motor (`packages/hexa_engine`) y los casos de uso (`packages/hexa_application`) no se modifican nunca**.
>
> Las rutas son las del código real, con Hexa Lines como modelo: donde esta guía dice `hexa_fill`, mira el archivo equivalente de `hexa_lines`. Una pieza ya está decidida pero llega con su historia, y la guía lo dice: el *codec* de la partida guardada (NAV-04).
>
> **Última actualización:** 2026-12-10 (§5 a §8: agregar un poder, un modificador o un artículo de la tienda, D-266 a D-270) · 2026-12-03 (revisión de TEC-02: comprobación de variantes en las partes genéricas de la app, `VALIDATED` en `levelcheck.py` y piezas ya integradas en `main`) · 2026-11-30 (D-176: la prueba del contrato de la fábrica pide la fábrica a la Testing API, como la de Hexa Lines) · 2026-11-29 (D-176: las pruebas y el Mother de una figura nueva, subtarea 8/10 de #174) · 2026-11-28 (D-176 y D-177: la Testing API y los Mothers de una variante nueva) · 2026-11-27 (D-130: rutas reales, la lista completa de lo que cambia y el registro de variantes de las herramientas)

![Diagrama de extensibilidad](diagrams/d2/extensibility.svg)

Fuente editable: `docs/diagrams/d2/extensibility.d2` (D-297). Las clases nuevas aparecen solas en los diagramas de clases al correr `docs/diagrams/d2/render.sh`.

---

## 0. Resumen: qué cambia al agregar una variante

| Grupo | Qué | ¿Toca el motor o los casos de uso? |
|---|---|---|
| **Nunca cambia** | `hexa_engine`, `hexa_application`, las carpetas de las otras 4 variantes, `GameCubit`, `BoardView` y los *painters* comunes | — |
| **Clases nuevas** | La carpeta de la variante en `hexa_variants`, su *mapper* y su *codec* en la capa 3, su pantalla, su *painter*, su `EventSounds` y su `HowToPlay` en la capa 4, y su `VariantModule` (o `LevelVariantModule` si se juega por niveles, D-232) | No |
| **Registro** | Una línea de `export` por archivo público, el módulo y la carga de su JSON en `dependencies.dart` (si se juega por niveles, el mismo módulo da la `LevelFamily` de sus niveles, su validador y su regla del mejor intento, y los registros se arman con ellos, D-232, D-282), su tarjeta del inicio y su entrada en `tools/variants.json` | No |
| **Configuración y datos** | Su JSON, sus niveles, sus textos en es y en, su color de juego y sus sonidos; en el **contrato**, su `gameId` (con `/paired-change`), y en el backend, su `gameId` permitido | No |
| **Documentos** | Sus reglas, sus requisitos e historias, la trazabilidad y RN-COM-01 («exactamente 4 variantes») | No |

El contrato enumera los `gameId` a propósito: el servidor rechaza un `gameId` que no conoce (SEC-API-06). Es configuración validada, no código del motor, y `tool/check_architecture.dart` falla si la lista del contrato no coincide con `tools/variants.json`.

**Poderes, modificadores y artículos de la tienda** (D-266, D-269, D-270): un poder es un movimiento nuevo de la variante y una línea en su `availablePowers`; un modificador, un campo de su estado y su regla; un artículo, una entrada del catálogo. Ninguno toca el motor ni los casos de uso (§5 a §8).

## 1. Lo que nunca se modifica

| Paquete o archivo | Qué contiene | Por qué no hace falta tocarlo |
|---|---|---|
| `packages/hexa_engine/` | `GameEngine`, `Board`, `GridTopology`, `GameRules`, fases, eventos, `UndoHistory`, capacidades, `VariantFamily`, `NewGameOptions`, `Xorshift32`, `IMonotonicClock` y las estrategias (`IPieceSource`, `IScoringPolicy`, `IProgressModel`) | Solo conoce abstracciones: no nombra ninguna variante ni figura, y el CI lo comprueba con los nombres de `tools/variants.json` (RNF-02, RNF-04) |
| `packages/hexa_application/` | Casos de uso genéricos (`StartGameUseCase`, `ApplyMoveUseCase`, `CheckMoveUseCase`, `GetProgressUseCase`, `SaveProgressUseCase`), puertos y aspectos (`AspectChain`) | Son genéricos en `C`, `TCell`, `TMove` y `TState` (RNF-07) |
| `packages/hexa_variants/lib/src/hexa_{lines,fit,sort,merge}/` | Las 4 variantes actuales | Cada variante es independiente |
| `packages/hexa_topologies/` | Las figuras de celda (hoy, hexágonos en `src/hex/`) | Una variante funciona con cualquier figura |
| `app/lib/adapters/presentation/game/game_cubit.dart` | `GameCubit<C, TCell, TMove, TState>` | Sirve para cualquier variante |
| `app/lib/frameworks/ui/board/` y `app/lib/frameworks/ui/game/` | `BoardView`, `CellsPainter`, `CellPainter`, `TopologyLayout`, el arrastre, la vista previa, `GamePage` y `MoveAnimation`; `TileSymbolPainter` y `TileSymbolScope` | Dibujan cualquier figura, cualquier contenido de celda y la pantalla común de partida |
| Repositorios, *gateways*, aspectos y Cubits de pantalla | Persistencia, red, navegación | No dependen de la variante |

## 2. Agregar una 5ª variante (ejemplo: Hexa Fill)

*Hexa Fill* es el ejemplo del enunciado: pintar celdas con restricciones. Las reglas concretas las definiría el equipo; aquí importa **dónde** va cada pieza. Una 5ª variante cambia RN-COM-01, así que en la defensa se hace con `/rule-change` y `/new-variant`.

### Paso 1 · Reglas de negocio

| Crear | Contenido |
|---|---|
| `docs/requirements/02-RN-HEXA-FILL.md` | Reglas con IDs nuevos (por ejemplo `RN-FL-*`) y ejemplos `E-*` verificados con `tools/reference-sim/` |

### Paso 2 · Dominio (capa 1): una carpeta nueva en `hexa_variants`

| Crear en `packages/hexa_variants/lib/src/hexa_fill/` | Qué implementa | Punto de extensión |
|---|---|---|
| `fill_state.dart` | `FillState<C> implements GameState<C, FillColor>`, con `FillColor` (`TCell`) y los eventos `sealed class FillEvent<C> extends GameEvent<C>` (como `lines_state.dart`); si hay azar, también `IRandomSeeded`; si hay niveles, `ILevelBased`, y el estado guarda el nivel que usa (D-165) | `GameState`, `GameEvent` (D-32), capacidades (D-33) |
| `fill_move.dart` (o dentro del estado) | `sealed class FillMove<C>` con sus movimientos, como `PaintCell<C>` (`TMove`) | — |
| `fill_rejections.dart` (opcional) | `sealed class FillRejection extends RejectionReason`, solo si la pantalla explica por qué se rechaza un movimiento; si no, `const InvalidMove()` | `RejectionReason` (D-95) |
| `hexa_fill_rules.dart` | `HexaFillRules<C> extends GameRules<C, FillColor, FillMove<C>, FillState<C>>`: `rejectionOf`, `apply`, `validMoves` y, si hacen falta, `resolve`, `afterResolve` y `evaluate`. Nunca `playTurn` (D-36) | `GameRules` (Strategy + Template Method) |
| `fill_scoring.dart` | `FillScoring<C> implements IScoringPolicy<FillState<C>, FillEvent<C>>`, con los valores leídos de configuración (RNF-11, D-139) | `IScoringPolicy` (D-98) |
| `fill_piece_source.dart` (si hay azar) | `FillPieceSource implements IPieceSource<FillPiece>`: recibe el generador del estado y devuelve la pieza y el generador siguiente (D-97) | `IPieceSource` |
| `fill_best_attempt.dart` (si es por niveles) | `fillBestAttempt<TAttempt>(…)`: su regla del mejor intento como una lista de criterios en orden, `CriteriaProgressModel([Criterion.more(…), Criterion.fewer(…)])`, genérica en el intento como `sortBestAttempt` (D-230). La conecta una sola vez su `LevelVariantModule` como `bestAttempt` (paso 5, D-232). Si su lista es la de otra variante, reutiliza esa función. Una regla que no sea una lista de valores numéricos implementa `IProgressModel` directamente. Una variante con récord no lo necesita (D-143) | `IProgressModel` (D-99, D-230) |
| `fill_level.dart` y `fill_level_builder.dart` (si es por niveles) | El nivel del dominio y su Builder, que lo arma y valida | Builder |
| `hexa_fill_factory.dart` | `HexaFillFactory<C> implements VariantFamily<C, FillColor, FillMove<C>, FillState<C>>`: reglas, puntuación, fuente de piezas, estado inicial (D-93) y `GameSession` nueva o continuada (`GameEngine.paused`, D-111, D-116), con **solo** las capacidades que tenga (D-33). Si es por niveles, recibe el catálogo de niveles de la figura y busca el nivel por `options.levelId` (D-125) | `VariantFamily` (Abstract Factory) |

| Modificar | Cambio |
|---|---|
| `packages/hexa_variants/lib/hexa_variants.dart` | Una línea `export 'src/hexa_fill/<archivo>.dart';` por archivo que use la app (Hexa Lines exporta 6) |

### Paso 3 · Configuración y datos

| Crear | Contenido |
|---|---|
| `app/assets/config/hexa-fill.json` | Tablero y catálogo por figura, colores y valores del puntaje (RNF-11), como `hexa-lines.json`. `assets/config/` ya está declarado en `app/pubspec.yaml` |
| `app/assets/levels/hexa-fill/*.json` (si es por niveles) | Niveles en el esquema común, con la sección específica `hexa-fill` (RN-COM-70) |
| Sonidos en `app/assets/audio/` | Solo si la variante trae sonidos propios, con su licencia (D-150, D-166) |

| Modificar | Cambio |
|---|---|
| `app/pubspec.yaml` (si es por niveles o trae sonidos) | Una línea en `assets:` por carpeta nueva (`- assets/levels/hexa-fill/`): Flutter no incluye subcarpetas solas |

### Paso 4 · Adaptadores (capa 3)

| Crear | Qué implementa |
|---|---|
| `app/lib/adapters/mappers/fill_config_mapper.dart` | Lee `hexa-fill.json` con el `CoordOf` de la figura (`coord_of.dart`), como `lines_config_mapper.dart` (D-132) |
| `app/lib/adapters/mappers/fill_level_mapper.dart` (si es por niveles) | Lee cada nivel en `FillLevel<C>` para el catálogo de la fábrica (D-125) |
| El *codec* de su estado | `IGameStateCodec<FillState<C>>`, en `app/lib/adapters/codecs/`, para la partida guardada (D-37, D-156). Escribe las celdas con `CellJson` (D-219), como `lines_state_codec.dart`, y tiene su prueba de ida y vuelta (ARQ-04 §8). El módulo la pasa a `GameWiring.cubitFor` |
| Proyección y presentación tipada (#362) | Define sus tipos de datos (`TCellData`, `TEventData`, `TPreviewData`, `TExtra`) implementando `IVariantProjectionMapper` para `GameProjector` (capa 2) y sus modelos visuales (`TCellVisual`, `TEventVisual`, `TPreviewVisual`, `TExtraVisual`) implementando `IVariantPresentationMapper` para `GamePresentationAdapter` (capa 3), sin modificar `hexa_engine`, `hexa_application` ni el adaptador común |

| Modificar (si es por niveles) | Qué cambia |
|---|---|
| `docs/contracts/schemas/common.schema.json` (con `/paired-change`, desde la API, D-23) | Su `gameId` en el `enum levelGameId` y su prefijo en el patrón de `levelId`. `level_mapper.dart` no cambia: no tiene lista de juegos y lee sus niveles con la `LevelFamily` que declara su módulo (paso 5, D-282; D-185, SEC-MOB-06) |

### Paso 5 · Pantalla y módulo (capa 4)

| Crear | Qué implementa |
|---|---|
| `app/lib/frameworks/ui/hexa_fill/` | Su pantalla y su *painter* de celda, como `lines_game_screen.dart` y `lines_cell_painter.dart`: cómo se dibuja una `FillColor` en una celda de **cualquier** figura (el *layout* lo pone la topología); toda ficha de color lleva su símbolo, y el pintor se pide con `TileSymbolScope.painterOf(context)` para respetar el ajuste que los oculta (RN-COM-117, D-295). Si sus hojas de fin de partida no son las comunes, le pasa a `GamePage` un `GameEndings` con su título y sus secciones, que leen un `SheetData` (D-234) |
| `app/lib/frameworks/ui/hexa_fill/fill_how_to_play.dart` | `fillHowToPlay`: el `HowToPlay` con las reglas, la victoria y la derrota, cortas, como textos de los ARB es y en (NAV-05, D-257) |
| `app/lib/frameworks/ui/hexa_fill/fill_event_sounds.dart` | `FillEventSounds implements EventSounds`: qué sonido toca cada `FillEvent`; los del motor los cubre `CommonEventSounds` (D-166; el contrato está en `frameworks/audio/event_sounds.dart`) |
| `app/lib/config/fill_level_validator.dart` (si es por niveles) | `FillLevelValidator implements ILevelValidator`: arma cada nivel descargado con su *mapper* y su builder sobre la topología del juego (visitando su `TopologyEntry`) y devuelve `false`, sin lanzar, si no se puede, como `sort_level_validator.dart` (RN-COM-71, 76, D-200, D-205) |
| `app/lib/config/hexa_fill_module.dart` | `HexaFillModule implements VariantModule`: su `gameId`, sus `sounds`, su `howToPlay` y `open<C>()`, que crea `HexaFillFactory<C>` y pide su `GameCubit` a `GameWiring.cubitFor` (ARQ-02 §3.1), como `hexa_lines_module.dart`. El módulo solo da lo suyo: el caso de uso de inicio, como función de la partida guardada (`(savedGames) => StartGameUseCase(family, savedGames, key)`), y si su pantalla muestra récord (`keepsRecord`). `GameWiring` arma una sola vez para todas las variantes la partida guardada, los demás casos de uso envueltos por `AspectChain` y el récord, así que la variante no los copia. Si es por niveles, su inicio es `StartGameUseCase.forLevels` con una función que arma la fábrica con el catálogo de los niveles leídos (D-188), y pasa `levelResultOf`, el `LevelCompletedResult` de su victoria con su `fillBestAttempt<LevelAttempt>`, para que el nivel ganado quede completado y desbloquee el siguiente (RN-COM-73, D-195, D-230), como `hexa_sort_module.dart`. Si es por niveles, el módulo es `HexaFillModule implements LevelVariantModule` y da también `levelFamily` (`LevelFamily('fill', anyTopology: …)`: el prefijo de sus ids y si sus niveles pueden ser de cualquier figura, obligatorio porque el contrato solo lo permite a algunos juegos, RN-COM-75, D-282), `bestAttempt` (su `fillBestAttempt<LevelAttempt>`, la misma de `levelResultOf`) y `levelValidator` (su `FillLevelValidator`); los tres son obligatorios, así que un módulo que olvide uno no compila (D-232) |

| Modificar | Cambio |
|---|---|
| `app/lib/config/dependencies.dart` | La carga de su JSON (`await _json(bundle, HexaFillModule.configAsset)`) y `HexaFillModule(...)` en la lista de módulos. Nada más, aunque sea por niveles: `dependencies.dart` arma el `LevelFamilyRegistry` (D-282, sellado después del bucle), el `LevelValidatorRegistry` (D-205) y el `ProgressModelRegistry` (D-213) con los módulos que son `LevelVariantModule`, así que `LevelMapper` lee sus niveles incluidos, guardados y descargados, la descarga de niveles valida los suyos y la descarga del progreso consolida sus niveles sin otra línea (D-232). Después, `checkGameCatalog` comprueba que su tarjeta y su módulo coinciden: una tarjeta sin módulo, un módulo sin tarjeta, un `gameId` repetido o una tarjeta por niveles cuyo módulo no da su familia, su validador y su mejor intento detienen la app al arrancar, y con ella cada prueba que registra las dependencias (#373) |
| `app/lib/config/game_catalog.dart` | Su tarjeta del inicio (`HomeGame`: `gameId`, con el `id` de su módulo, si es por niveles, su SVG, sus textos, su color, su nombre corto para las pestañas de la clasificación (`shortTitleOf`, opcional) y, si es por niveles, el texto de su chip en la selección de niveles, D-196), con `assets/games/hexa-fill.svg` (llega con NAV-01, #146) |
| `app/assets/l10n/app_es.arb` y `app_en.arb` | Sus textos en los dos idiomas (RNF-50); `check_architecture.dart` falla si un idioma tiene una clave que el otro no o si un ARB repite una clave |
| Sistema de diseño y tema | Su color de juego (`game-fill`, como `game-lines`), en `docs/design/sistema/` y en los *tokens* del tema. Es una decisión de diseño |

### Paso 6 · Contrato y backend (`/paired-change`, D-23)

El contrato tiene su fuente en `hexablock-api`: se cambia allí y se copia aquí.

| Modificar en `docs/contracts/schemas/` | Cambio |
|---|---|
| `common.schema.json` | `hexa-fill` en el `enum` de `gameId`. Si es por niveles, también en `levelGameId` y en el patrón de `levelId` (`^(fit\|sort\|fill)-…`) |
| `progress.schema.json` | La condición por `gameId` que dice qué forma de progreso usa (récord o niveles) |
| `level.schema.json` (si es por niveles) | Su sección específica `variant` |
| `leaderboard.schema.json` (si es por niveles) | Su `kind` de ranking por nivel |
| Configuración de `gameId` permitidos en `hexablock-api` | `hexa-fill`, para que la validación de plausibilidad lo acepte (SEC-API-06) |

### Paso 7 · Herramientas del equipo

| Modificar | Cambio |
|---|---|
| `tools/variants.json` | **Una entrada**: `gameId`, el prefijo de sus clases (`HexaFill`), su carpeta, el prefijo de sus reglas e historias y cuántos niveles trae. Desde ahí, `check_architecture.dart` prohíbe sus nombres en el motor y en los casos de uso y compara las carpetas y el contrato, `check_ids.py` reconoce sus IDs y `levelcheck.py` cuenta sus niveles |
| `tools/reference-sim/` y `tools/docs-check/check_examples.py` | El simulador de sus reglas y la verificación de sus ejemplos `E-*`: son reglas nuevas, así que sus verificaciones también lo son |
| `tools/reference-sim/levelcheck.py` (si es por niveles) | Su sección de validación y sumar el `gameId` a `VALIDATED`: hasta tenerla y estar en `VALIDATED`, el script falla con «no validator for its levels yet» |

### Paso 8 · Pruebas

| Crear | Qué comprueba |
|---|---|
| `packages/hexa_variants/test/hexa_fill/hexa_fill_rules_test.dart` | Cada ejemplo `E-*` de `02-RN-HEXA-FILL.md`, con su ID en el `group` y nombres `should_<resultado>_when_<condición>` (RNF-22) |
| `packages/hexa_variants/test/hexa_fill/hexa_fill_factory_test.dart` | En un `group`, `checkVariantFamilyContract(HexaFillTestApi.….variant, opciones, usesChance: …, levelBased: …)` de `hexa_test_support`, con la fábrica que arma la Testing API, como `hexa_lines_factory_test.dart` (D-176: ninguna prueba arma la fábrica a mano): una partida continuada empieza en pausa y su `snapshot()` vuelve igual (RN-COM-34, D-116). Si usa azar (`usesChance: true`), la partida se repite al empezarla con la semilla que registró el estado, aunque sea la de su nivel y no la de las opciones (RN-COM-45, D-187). Si se juega por niveles (`levelBased: true`), las opciones llevan un `levelId` del catálogo, el estado lo registra y un id que falta o que no está lanza un `ArgumentError` (D-125) |
| `testing/hexa_variants_test_support/lib/src/hexa_fill/` | Los Mothers de la variante (`FillStateMother` y los que haga falta), exportados desde `hexa_variants_test_support.dart`. Viven fuera de `packages/` porque también los usan las pruebas de la pantalla (D-177) |
| `packages/hexa_variants/test/support/hexa_fill_test_api.dart` | La Testing API del dominio (`HexaFillTestApi`), como `hexa_lines_test_api.dart`: las pruebas de las reglas solo dicen qué pasa (D-176) |
| `app/test/support/hexa_fill_screen_driver.dart` | El driver de la pantalla (`HexaFillScreenDriver`), como `hexa_lines_screen_driver.dart`: las pruebas de la pantalla encuentran lo que ve el jugador por sus `Key`, y solo el driver sabe dónde se dibuja cada celda (D-176, #174) |
| `packages/hexa_variants/test/hexa_fill/hexa_fill_any_shape_test.dart` | Las mismas reglas con otra figura, como `hexa_lines_any_shape_test.dart` (RNF-04) |
| Determinismo | Misma semilla y mismos movimientos → mismo estado (RNF-20) |
| `app/test/adapters/mappers/` | Sus *mappers* leen la configuración y los niveles. Si es por niveles, su familia se suma a `LevelMapperMother` (`app/test/support/`), el `LevelMapper` de las pruebas (D-282) |

### Paso 9 · Documentos

`03-REQUISITOS.md` (sus RF), `04-HISTORIAS.md` (sus historias), `05-TRAZABILIDAD.md`, `01-GLOSARIO.md` (compartido), RN-COM-01 en `02-RN-COMUNES.md` y, si es por niveles, `docs/levels/CATALOGO.md` (lo genera `levelcheck.py`).

### Comprobación final

`git diff --stat main` debe mostrar:

1. **Ningún cambio** en `packages/hexa_engine/`, `packages/hexa_application/`, las carpetas de las otras 4 variantes, `game_cubit.dart`, `app/lib/frameworks/ui/board/` ni `app/lib/frameworks/ui/game/`.
2. **Archivos nuevos** en `hexa_variants/lib/src/hexa_fill/`, `app/lib/adapters/mappers/`, `app/lib/frameworks/ui/hexa_fill/` y `app/lib/config/hexa_fill_module.dart`, con sus pruebas.
3. **Líneas de registro:** `hexa_variants.dart`, `dependencies.dart`, `game_catalog.dart`, `tools/variants.json` y, si hace falta, `app/pubspec.yaml`.
4. **Configuración y datos:** su JSON, sus niveles, los `.arb`, el color, el contrato (en los dos repos) y la configuración del backend.
5. **Documentos.**

`dart run tool/check_architecture.dart` demuestra el punto 1: el motor, los casos de uso y las partes genéricas de la app (`GameCubit`, `board/`, `game/`, `registries.dart`, `variant_module.dart`) no nombran la variante.

## 3. Cambios de regla pequeños (lo que puede pedir el jurado)

| Pedido | Dónde se implementa | Qué se toca |
|---|---|---|
| **Otro tamaño de tablero** | `app/assets/config/<gameId>.json` → `GridTopology.cellsOf(ShapeSpec)` (Factory Method) | Solo configuración |
| **Otra política de puntuación** | Una clase nueva `…Scoring implements IScoringPolicy<TState, TEvent>`, o un decorador sobre la política (D-98). Un multiplicador con fracciones envuelve solo la política del paso cuyos eventos multiplica, para redondear una sola vez (D-101, RN-COM-51) | La clase nueva y **una línea** en `_createScoring()` de la fábrica concreta (D-100), como en `hexa_lines_factory.dart` |
| **Otros valores del puntaje** (p. ej., 10 puntos por celda de línea o un tope ×4 de la racha en Lines) | `app/assets/config/<gameId>.json`, sección `scoring` (RNF-11, D-139) | Solo configuración |
| **Una forma de pieza nueva** | El catálogo de piezas en la configuración (Lines) o la definición del nivel (Fit) | Solo configuración |
| **Una restricción de regla** (p. ej., límite de movimientos) | Un decorador de reglas: `MoveLimitRulesDecorator<…> extends GameRules<…>`, que envuelve las reglas de la variante, delega cada paso y agrega la condición en su paso (`rejectionOf`, `evaluate`). No declara `playTurn`, así que la comprobación de D-36 lo acepta (D-96, ARQ-02 §9.6) | La clase nueva y una línea en `createRules()` |
| **Otra ficha objetivo** (Merge) o **más metas** (Sort) | Configuración de la variante o del nivel | Solo configuración |
| **Otro sonido para un evento** | El `EventSounds` de esa variante (D-166) | Una línea en su `soundOf` |

En ningún caso se modifica `GameEngine`, `Board` ni un caso de uso.

## 4. Agregar otra figura de celda

| Crear | Qué implementa |
|---|---|
| `packages/hexa_topologies/lib/src/<figura>/<figura>_coord.dart` | `final class XCoord extends Coord` (igualdad por valor), como `src/hex/hex_coord.dart` |
| `packages/hexa_topologies/lib/src/<figura>/<figura>_topology.dart` | `final class XTopology extends GridTopology<XCoord>` con constructor `const`. Declara sus ejes, direcciones y giros básicos, e implementa solo las primitivas de la figura: `cellsOf`, `neighbors` (en orden canónico), `step`, `lines`, `compareReadingOrder`, `rotateCell`, `normalizationOrigin` y `translate` (RN-COM-10 a 17). Normalizar, rotar, las orientaciones, los rayos, la colocación en un ancla (`place`, D-92) y el Visitor ya vienen escritos en `GridTopology` (D-90) |
| `packages/hexa_topologies/test/<figura>/<figura>_topology_test.dart` | Las pruebas del anexo y, en un `group`, `checkTopologyContract(XTopology(), <tablero por defecto>)` de `hexa_test_support` (igualdad por valor, vecinas, orden de lectura, líneas y direcciones, normalizar, orientaciones y colocar). Las operaciones de la figura son funciones puras: se prueban directo, sin Testing API (excepción de D-176, ESTRATEGIA-PRUEBAS §5.1) |
| `packages/hexa_topologies/test/support/<figura>_mother.dart` | `XMother`: los tableros y las formas válidas de la figura en un solo lugar, con parámetros por defecto, como `hex_mother.dart`. Si otro paquete lo necesita, pasa a `testing/` (D-177) |
| `docs/requirements/02-RN-TOPOLOGIAS.md` (anexo nuevo) | Reglas y ejemplos verificados de la figura |
| `app/lib/frameworks/ui/topologies/<figura>_layout.dart` | `XLayout implements TopologyLayout<XCoord>`: dónde se dibuja cada celda y qué celda se tocó, como `hex_layout.dart` |
| Catálogos y niveles por figura | Una entrada `"<figura>"` en `topologies` de cada `app/assets/config/<gameId>.json` (catálogos de Lines según D-20, diferido con TEC-07); niveles según D-28: 3 de muestra de Fit por figura nueva; los de Sort con `any` ya sirven |

| Modificar | Cambio |
|---|---|
| `packages/hexa_topologies/lib/hexa_topologies.dart` | Los `export` de la figura |
| `app/lib/config/dependencies.dart` | Una línea en el registro: `..add(const TopologyEntry(XTopology(), XLayout(), _xCoord, _xCell))`, con el `CoordOf` que lee una celda `[…]` de la configuración y el `CellOf` que la escribe igual (D-219). El *Visitor* (D-29) recupera el tipo `XCoord`, sin `switch` |
| `tool/check_architecture.dart` | Los nombres de la figura (`XCoord`, `XTopology`) en `_shapeIds`, para que el motor no pueda nombrarlos (RNF-04) |
| `app/lib/frameworks/ui/components/cell_shape_name.dart` y los ARB | El nombre que muestran Ajustes y la clasificación. Los de `hex`, `square`, `tri` y `cube` ya están; solo hace falta para otra figura |

Ninguna variante cambia: sus reglas usan las operaciones de `GridTopology`, así que funcionan con la figura nueva.

## 5. Agregar un poder

Ejemplo: un cuarto poder de Hexa Lines, o los 3 de una variante nueva. Las reglas comunes están en `02-RN-PODERES.md` y el plan en `docs/plan/poderes-y-miel/README.md` §3. Un poder es un **movimiento** (`TMove`) que entra por `playTurn` (D-36, D-266): no hay código de poderes en el motor ni en los casos de uso.

1. **Regla y ejemplo.** Agrega la regla en §14 del `02-RN-HEXA-*.md` de la variante (`id`, precio, qué elige, si es de rescate) con su **demostración de que nunca empeora** (RN-POD-02), y su fila en `02-RN-PODERES.md` §5. Escribe un ejemplo `E-*` verificado con `tools/reference-sim/`, como E-HS-10 o E-HL-5, y agrega su ID a `tool/examples_pending.txt` (D-271).
2. **Prueba primero.** En `packages/hexa_variants/test/hexa_<variante>/`, una prueba con el ID del ejemplo en el `group`, por la Testing API de la variante (D-176).
3. **Capa 1: el movimiento.** En `packages/hexa_variants/lib/src/hexa_<variante>/`, un movimiento nuevo de la familia *sealed* de la variante (como `LinesBombMove`), su validación en `rejectionOf` (sin efecto es inválido, RN-POD-04; el límite de usos, RN-POD-10) y su efecto en los pasos del turno (`apply`, `resolve`…). Si el poder cambia algo que deshacer no debe devolver, lo conserva el `carryOver` (D-109). Nunca `playTurn`.
4. **Capa 1: su `PowerSpec`.** Una línea en `availablePowers` de las reglas de la variante (`IPowerCapable`, ARQ-02 §7.1): `PowerSpec('lines-…', target: …, isRescue: …)`, y en la función que arma el `TMove` de cada `id`, que conecta el `VariantModule`.
5. **Precio.** Un artículo `kind: power` con su `id` y su precio en `app/assets/shop/catalog.json`, y la **misma** línea en la copia de la API (`/paired-change`, RN-TND-02). Un precio nunca cambia: otro precio es otro `id` (RN-TND-03).
6. **Capa 4: lo que se ve y se oye.** Su ícono en `app/assets/powers/`, sus textos (nombre e instrucción, «Toca una celda…») en `app_es.arb` y `app_en.arb`, su sonido en el `EventSounds` de la variante y su animación en el `framesOf` de la variante (RN-POD-42, D-166).
7. **Comprobar.** Quita el ID de `tool/examples_pending.txt` y corre `dart run tool/check_examples_covered.dart` y `dart run tool/check_architecture.dart`.

## 6. Agregar un modificador

Ejemplo: un modificador nuevo de Hexa Merge. Las reglas comunes están en `02-RN-MODIFICADORES.md` (D-270).

1. **Regla y ejemplo.** Agrega la regla en §15 del `02-RN-HEXA-*.md` de la variante y su fila en `02-RN-MODIFICADORES.md` §2. Si lo declara el nivel (Sort, Fit), también su campo y sus validaciones en `02-RN-NIVELES.md` (como RN-HS-13 y RN-HF-14). Si aparece por umbral (Lines, Merge), dice en qué paso del turno y que **no consume el generador** antes de su umbral (RN-MOD-03). Escribe un ejemplo `E-*` verificado con `tools/reference-sim/`, como E-HS-12 o E-HM-9, y agrégalo a `tool/examples_pending.txt`.
2. **Prueba primero**, con el ID del ejemplo en el `group`. Agrega también una prueba de que una partida sin el umbral sigue igual que antes (como E-HL-8).
3. **Capa 1: el estado y la regla.** Un campo en el estado de la variante (como `SortState.wasps`) y su efecto en los pasos del turno que dice la regla, con el generador de la partida (RN-COM-40). Sus cambios son eventos de la variante (RN-MOD-04). Si es de nivel, su lectura en el builder y el validador del nivel.
4. **Configuración o nivel.** Umbrales, probabilidades y máximos en `app/assets/config/<gameId>.json` (RN-COM-04), o el campo en la sección `variant` de los niveles (con `/paired-change` del esquema del nivel, D-23). Corre `python -I tools/reference-sim/levelcheck.py`: un modificador nunca deja un nivel sin solución (RN-MOD-05).
5. **Capa 3: el codec.** El *codec* del estado guarda el campo nuevo y sube su `codec_version` (ARQ-04 §8).
6. **Capa 4.** Su ícono en `app/assets/modifiers/`, cómo lo dibuja el *painter* de celda de la variante, sus textos en es y en y el sonido de sus eventos.

## 7. Agregar un artículo a la tienda

1. **Regla.** Si es un tipo nuevo de artículo, cambia `02-RN-TIENDA.md` (compartido, `/paired-change`). Un paquete, un tema o un avatar más solo agrega su fila al catálogo inicial.
2. **Catálogo.** Una entrada en `app/assets/shop/catalog.json` (`id` legible que nunca se reutiliza, `kind`, `price`, contenido, nombre en es y en, `order`) y la **misma** en la copia de la API (RN-TND-02 a 04). La validación del catálogo de la app y de la API la comprueba.
3. **Lo que se ve.** Un tema es otro juego de tokens de la `ThemeExtension` (D-152), con su paleta en `docs/design/sistema/`; un avatar, su dibujo en `app/assets/`; los textos, en los `.arb`.
4. **Prueba.** La prueba del catálogo lo lee y lo valida; si el artículo trae una regla nueva, su ejemplo `E-TND-*` verificado, como E-TND-1.

## 8. Lo que nunca se toca al agregar un poder, un modificador o un artículo

| Pieza | Por qué no hace falta tocarla |
|---|---|
| `packages/hexa_engine/`, `IPowerCapable`, `PowerSpec`, la fase en rescate y `playTurn` | El poder es un `TMove` más y el motor solo ve `PowerSpec` (D-36, D-266, D-267) |
| `UsePowerUseCase`, `Wallet`, `RewardPolicy` y los demás casos de uso | Cobran y juegan cualquier poder por su `id` y su precio del catálogo |
| `GameCubit` y su acción `usePower`, la barra de poderes y el diálogo de rescate | Se arman con `availablePowers` |
| La tienda (`ShopCubit` y su pantalla) y el contador de tarros | Muestran lo que dice el catálogo |
| Las tablas de Drift (`spend_entries`, `wallet_snapshot`) | Una entrada nombra el artículo o el poder por su `id` |

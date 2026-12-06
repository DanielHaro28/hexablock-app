# 05 — Matriz de trazabilidad · App (`hexablock-app`)

| Campo | Valor |
|---|---|
| Estado | Borrador para revisión del equipo |
| Fecha | 2026-11-11 |
| Repositorio | `hexablock-app`. La matriz del backend está en el mismo archivo de `hexablock-api` |

**Para qué sirve:** demostrar que todo lo que pide el enunciado está cubierto por un requisito, que cada requisito tiene una historia y sus reglas, y que cada ejemplo de las reglas se convierte en una prueba. Cuando existan las pruebas, se agrega su nombre en la columna **Pruebas**.

**Regla de mantenimiento:** todo PR que agregue o cambie un RF, una HU, una RN o un ejemplo actualiza esta matriz en el mismo PR.

---

## 1. Enunciado → requisitos

### 1.1 Funcionalidades mínimas (§5)

| Enunciado | Qué pide | RF |
|---|---|---|
| §5.1 (1) | Inicio, ajustes y selector de juego | RF-01 |
| §5.1 (2) | Selección de niveles con progreso y bloqueo | RF-02, RF-61 |
| §5.1 (3) | Motor genérico compartido | RF-10, RF-11, RF-12 |
| §5.1 (4) | Lines y Merge sin fin con puntaje máximo | RF-20 a 24, RF-50 a 54 |
| §5.1 (5) | Fit ≥ 15 niveles y Sort ≥ 10, desde configuración | RF-30, RF-40 |
| §5.1 (6) | Puntuación por variante definida por el equipo | RF-22, RF-34, RF-44, RF-51 |
| §5.1 (7) | Pantallas de victoria y derrota | RF-06, RF-07 |
| §5.1 (8) | Deshacer/rehacer en Fit; deshacer 1 en Merge | RF-33, RF-53 |
| §5.1 (9) | Persistencia local por variante | RF-60 |
| §5.1 (10) | Música y efectos con silencio | RF-04 |
| §5.1 (11) | Español e inglés | RF-03 |
| §5.2 (1) | Registro e inicio de sesión con JWT (pantallas y token seguro) | RF-70, RF-71, RF-75 |
| §5.2 (2) | Sincronización de progreso por `gameId` (cliente, cola, consolidación local) | RF-72, RF-73 |
| §5.2 (3) | Ranking por `gameId` y por nivel (pantalla) | RF-74, RF-75 |
| §5.2 (4) | Niveles remotos (descarga y validación completa) | RF-80, RF-82, RF-83 |
| §5.2 (5), (6) | Swagger y errores | Solo servidor → `hexablock-api` |
| Profesor (P-08) | Modo invitado y offline-first | RF-62, RF-63, RF-73 |

### 1.2 Descripción de las variantes (§1)

| Enunciado | RF | Reglas |
|---|---|---|
| §1.1 Hexa Lines | RF-20 a 24 | `02-RN-HEXA-LINES.md` |
| §1.2 Hexa Fit | RF-30 a 34 | `02-RN-HEXA-FIT.md` |
| §1.3 Hexa Sort | RF-40 a 44 | `02-RN-HEXA-SORT.md` |
| §1.4 Hexa Merge | RF-50 a 54 | `02-RN-HEXA-MERGE.md` |
| §1.5 Dimensiones de variabilidad | RF-10 | Tabla "Dimensión" al inicio de cada `02-RN-HEXA-*.md` |

### 1.3 Requisitos técnicos y de entrega (§2 a §9)

| Enunciado | Qué pide | RNF |
|---|---|---|
| §2 | Un solo motor, sin duplicación | RNF-01, RNF-02 |
| §3.1 | Programación genérica, restricciones de tipo, extensibilidad | RNF-01 a 05, RNF-11 |
| §3.2 | SOLID documentado | RNF-08 |
| §3.3 | Patrones GoF (Strategy y Abstract Factory obligatorios) | RNF-09 |
| §3.4 | Clean Architecture | RNF-06, RNF-07 |
| §3.5 | AOP con decoradores/proxies | RNF-10 |
| §3.6 | Pruebas y CI | RNF-20 a 26 |
| §4 | Diagramas de clases, capas y extensibilidad | RNF-61 |
| §6 | README en inglés y Conventional Commits | RNF-60, RNF-26 |
| §7 | Documentación del uso de IA | RNF-62 |
| §8 | Ejecutable en GitHub Release | RNF-52 |
| §9 | Participación individual | RNF-63 |
| Profesor (11-11) | Topología intercambiable: triángulos, cuadrados, hexágonos y cubos | RNF-04 |
| Equipo (D-25) | El jugador elige la figura de las celdas; fija durante la partida | RF-09 |
| SECURITY-BASELINE | Controles de seguridad de la app | RNF-40 |

---

## 2. Requisitos → historias → reglas → ejemplos

| RF | Historias | Reglas | Ejemplos (→ pruebas) | Pruebas |
|---|---|---|---|---|
| RF-01 | NAV-01 | RN-COM-01, 02 | — | Inicio con las 4 variantes, Lines y Merge abren partida, Fit y Sort sus niveles: `app/test/frameworks/ui/screens/home_screen_test`; pie de cada tarjeta (D-155): `app/test/adapters/presentation/home_cubit_test` |
| RF-02 | HF-01, HS-01 | RN-COM-73, RN-HF-72, RN-HS-72 | — | RN-COM-72 (juntar y ordenar), RN-COM-73 (el desbloqueo y el nivel que abre uno bloqueado), RN-COM-74 y el estado completado (RN-HS-72), por perfil: `hexa_application/test/use_cases/load_levels_use_case_test`; el nivel que ya no está (D-167): `start_game_use_case_test` (HS-01 3/6). La lista en pantalla con su estado y el nivel a jugar: `app/test/adapters/presentation/level_select_cubit_test`; al menos 10 niveles de Sort en hexágonos y solo los de la figura o `any` (RN-COM-75): `app/test/frameworks/persistence/asset_level_reader_test` (HS-01 4/6). La burbuja de cada estado (RN-HS-72): `app/test/frameworks/ui/components/hexa_level_components_test` (HS-01 5/6, parte a). La selección de niveles en pantalla, abierta desde el inicio: 10 niveles con su estado (RN-HS-72), el candado y el desbloqueo (RN-COM-73), elegir y abrir un nivel, el nivel que ya no está (D-197), el aviso (D-198), el fallo de lectura (RNF-35), inglés y 360 dp: `app/test/frameworks/ui/screens/level_select_screen_test` (HS-01 5/6, parte b) |
| RF-03 | NAV-03 | RN-COM-110, 112 | — | RN-COM-110 (idioma del dispositivo y el elegido, D-191): `hexa_application/test/use_cases/get_settings_use_case_test` y `update_settings_use_case_test`; el guardado en las preferencias: `app/test/frameworks/platform/prefs_settings_repository_test`; `SettingsCubit`: `app/test/adapters/presentation/settings_cubit_test`. Pantalla de Ajustes con el cambio sin reiniciar, la conservación al reabrir y los textos en es y en (RN-COM-110, 112): `app/test/frameworks/ui/screens/settings_screen_test`; el componente ChoiceChips: `app/test/frameworks/ui/components/hexa_choice_chips_test`; llegar a Ajustes desde el inicio y ver el idioma elegido al volver: `app/test/frameworks/ui/screens/home_screen_test` |
| RF-04 | NAV-02 | RN-COM-111 | — | |
| RF-05 | NAV-04 | RN-COM-24, 30 a 35, 52 | — | RN-COM-24, 30 y 31 (fases del motor): `hexa_engine/test/game/game_phase_test`, `game_engine_test`; RN-COM-52 (tiempo activo, D-106): `hexa_engine/test/time/active_timer_test`, `game_phase_test`; RN-COM-34 (continuar en pausa, D-111): `hexa_engine/test/game/game_engine_test`, `hexa_engine/test/time/active_timer_test` |
| RF-06 | PRG-01 | RN-COM-31, RN-HF-64, RN-HS-61, RN-HM-51 | — | |
| RF-07 | PRG-02 | RN-COM-31 | — | |
| RF-08 | NAV-05 | — | — | |
| RF-09 | NAV-08 | RN-COM-113, RN-TOP-30 a 34 | — | |
| RF-10 | TEC-01, TEC-06 | RN-COM-10 a 25 | E-COM-1, E-HEX-1, E-TRI-1, E-TRI-2, E-SQR-1, E-CUB-1 | RN-COM-10 a 17: `hexa_engine/test/board/` (`board_test`, `grid_topology_test`, `shape_test`, `geometry_test`, `fake_topology_contract_test`); RN-HEX-01 a 08 y contrato común (`checkTopologyContract`): `hexa_topologies/test/hex/`; D-92 (`place`): `grid_topology_test`; RN-COM-20 a 25: `hexa_engine/test/game/` (`game_rules_test`, `game_engine_test`), con D-93 a D-95; E-COM-1 y RN-COM-41 a 44 (generador): `hexa_engine/test/random/xorshift32_test`; estrategias (D-97 a D-99): `hexa_engine/test/strategy/`; `FakeClock` (D-56): `hexa_test_support/test/fake_clock_test`; deshacer (D-31, D-102, D-103): `hexa_engine/test/undo/`, `game_engine_test`; sesión y capacidades (D-33): `hexa_engine/test/session/game_session_test`. RN-COM-51 y 83 se prueban con las variantes y la consolidación |
| RF-11 | HL-02, HF-02, HS-02, HM-01 | RN-COM-21 | E-HL-3, E-HF-2, E-HS-6, E-HM-4 | |
| RF-12 | TEC-01, HS-03 | RN-COM-25, RN-HS-45 | — | RN-COM-25 (orden de los eventos, D-94): `hexa_engine/test/game/game_rules_test`, `game_engine_test`, `game_event_test`. El §11 de cada variante sigue ese orden, con el puntaje después de los eventos de las reglas (D-140); en Lines, `hexa_variants/test/hexa_lines/hexa_lines_tray_test`; en Sort, cada transferencia y cada meta de la cascada en orden (RN-HS-45): `hexa_variants/test/hexa_sort/hexa_sort_cascade_test` y `hexa_sort_goal_test`, y la pantalla la anima en ese orden (D-190): `app/test/frameworks/ui/hexa_sort_game_test` |
| RF-20 | HL-01, HL-04, TEC-11 | RN-HL-10, 11, 20 a 25 | — | RN-HL-10, 11, 20, RN-COM-41 y 45 (partida nueva) y contrato de la fábrica (`checkVariantFamilyContract`, D-116): `hexa_variants/test/hexa_lines/hexa_lines_factory_test`; RN-HL-22 a 24 (catálogo y sorteo, D-131, D-132): `lines_piece_source_test`; bandeja de 3 casillas (D-133): `lines_state_test`; la variante con otra figura, de dos tipos de celda (RNF-04, D-25): `hexa_lines_any_shape_test`. RN-HL-21 (bandeja nueva en `afterResolve`, con el generador de la partida), RN-HL-50 (el fin se evalúa con la bandeja nueva) y dónde va la bandeja nueva entre los eventos de las reglas (RN-HL §11) (HL-04): `hexa_lines_tray_test`; la bandeja nueva en otra figura (RNF-04): `hexa_lines_any_shape_test`. Pantalla de la partida (TEC-11, D-136): casos de uso de partida y RN-COM-33 a 35 en `hexa_application/test/use_cases/`, `GameCubit` en `app/test/adapters/presentation/game_cubit_test`, `hexa-lines.json` (RN-HL-10, 23) en `app/test/adapters/mappers/lines_config_mapper_test`, punto de pantalla ↔ celda en `app/test/frameworks/ui/board/`, y tablero vacío de 61 celdas con la bandeja de 3 piezas, en es y en, en `app/test/frameworks/ui/hexa_lines_game_test` |
| RF-21 | HL-01, HL-02 | RN-HL-22, 30 a 32 | E-HL-3 | E-HL-3 y RN-HL-30 a 32 (colocación en el dominio, adelantada a HL-01 por D-134): `hexa_variants/test/hexa_lines/hexa_lines_rules_test`. Validez de la vista previa (D-138): `hexa_engine/test/game/game_engine_test` (`check`), `hexa_application/test/use_cases/check_move_use_case_test` y `app/test/adapters/presentation/game_cubit_test` (`preview`). Arrastre, vista previa válida e inválida, colocación y E-HL-3 en la pantalla: `app/test/frameworks/ui/hexa_lines/lines_drag_test`; la pieza a la escala del tablero: `app/test/frameworks/ui/board/board_geometry_test` (HL-02) |
| RF-22 | HL-03 | RN-HL-40 a 44, 60 a 64 | E-HL-1, E-HL-2 | E-HL-1, E-HL-2 y RN-HL-40 a 43, 60 y 63 (eliminar líneas en `resolve` y la racha, con las reglas que conecta la fábrica): `hexa_variants/test/hexa_lines/hexa_lines_clear_test`; RN-HL-60 a 64 (`LinesScoring`, `LineBonus`, `StreakMultiplier`, un solo redondeo, D-101): `lines_scoring_test`; valores del puntaje en configuración (RNF-11, D-139): `lines_scoring_test`, `hexa_lines_factory_test` y `app/test/adapters/mappers/lines_config_mapper_test`; vaciar líneas en otra figura (RNF-04): `hexa_lines_any_shape_test`; la racha en el estado: `lines_state_test`. RN-HL-44 no se aplica como optimización: `resolve` revisa todas las líneas, con el mismo resultado |
| RF-23 | HL-05 | RN-HL-50 a 52 | E-HL-4 | E-HL-4, RN-HL-51 (con las piezas que quedan), RN-HL-50 (las líneas se eliminan antes de evaluar), RN-HL-52 (tablero vacío sin victoria) y RN-HL §11 (el fin de partida es lo último y el motor rechaza movimientos después): `hexa_variants/test/hexa_lines/hexa_lines_game_over_test`, con `StubPieceSource` (`hexa_test_support/test/stub_piece_source_test`). La fase de fin en el presentador (RN-COM-31): `app/test/adapters/presentation/game_cubit_test`. El aviso en lugar de la bandeja, en es y en (D-141): `app/test/frameworks/ui/hexa_lines/lines_game_over_test`; la pantalla de derrota es PRG-02 (RF-07) |
| RF-24 | HL-06 | RN-HL-70, 71 | — | RN-HL-71 (el récord se guarda solo si el puntaje lo supera o si no había, con la fecha del reloj) y RN-COM-80 (uno por perfil, variante y figura): `hexa_application/test/use_cases/save_progress_use_case_test`; RN-HL-70 (leer el récord): `get_progress_use_case_test`; `FakeClock` como `IClock`: `hexa_test_support/test/fake_clock_test`. En el presentador (D-142), leer el récord al empezar, mantenerlo mientras el puntaje lo supera, guardarlo cuando el turno termina la partida, mostrar el turno antes del guardado sin perder la vista previa (D-138) y seguir jugando si falla (RNF-35): `app/test/adapters/presentation/game_cubit_test`; el repositorio Drift en disco: `app/test/frameworks/persistence/drift_progress_repository_test`; `SystemClock`: `app/test/frameworks/platform/system_clock_test`. En pantalla, PUNTAJE y RÉCORD en es y en, el puntaje que suma al colocar una pieza (RN-HL-60) y el récord nuevo al terminar: `app/test/frameworks/ui/hexa_lines/lines_score_test`; el récord del repositorio único de la app: `app/test/frameworks/ui/hexa_lines_game_test`. Nueva partida y salir: PRG-02 y NAV-04 |
| RF-30 | HF-01 | RN-COM-03, RN-HF-10 a 13 | E-HF-NIVEL | |
| RF-31 | HF-02, HF-04 | RN-HF-30, 32 a 34 | E-HF-1, E-HF-2 | |
| RF-32 | HF-03 | RN-COM-14, RN-HF-31 | E-HEX-1 | |
| RF-33 | HF-05 | RN-HF-80 a 82, RN-COM-60 a 63 | E-HF-1, E-HF-3 | RN-COM-60 a 63 (historial genérico, sin límite y con rehacer): `hexa_engine/test/undo/undo_history_test`, `game_engine_test`, `game_phase_test`; conservar la cuenta de movimientos al deshacer (D-109, para RN-HF-61): `hexa_engine/test/undo/undo_carry_over_test`. E-HF-3 y RN-HF-61 se prueban con la variante |
| RF-34 | HF-06 | RN-HF-50 a 52, 60 a 64, 70, 71 | E-HF-1, E-HF-4 | |
| RF-40 | HS-01 | RN-COM-03, RN-HS-10 a 12 | — | RN-HS-01, 02 (pila y bloque de cima): `hexa_variants/test/hexa_sort/color_stack_test`; RN-HS-10 a 12 (tablero, pilas iniciales y validaciones del nivel, con `SortLevelBuilder`): `sort_level_test` (HS-01 1/6). RN-HS-72 (al abrir un nivel: metas, tablero y pila de la bandeja), D-125 (el nivel del catálogo), D-165 (continuar con el nivel guardado), RN-HS-80 y la misma partida en otra figura (RNF-04): `hexa_sort_factory_test`; el estado por valor: `sort_state_test` (HS-01 2/6). Niveles en archivos de configuración que cumplen el contrato y RN-HS-12: `app/test/adapters/mappers/level_mapper_test`, `sort_level_mapper_test` (con los ejemplos del contrato) y `app/test/frameworks/persistence/asset_level_reader_test` (todos los niveles incluidos) (HS-01 4/6). La partida en pantalla, abierta como la abre la app: metas, pilas iniciales y pila de la bandeja (RN-HS-72), el tablero por defecto de `hexa-sort.json` (RN-HS-10, RN-TOP-11), textos en es y en, el nivel que ya no está (D-167) y uno descargado después de abrir la app (D-188): `app/test/frameworks/ui/hexa_sort_game_test`; el tablero de la configuración: `app/test/adapters/mappers/board_config_mapper_test` (HS-01 6/6) |
| RF-41 | HS-02 | RN-HS-20 a 22, 30, 31 | E-HS-6 | RN-HS-21, 22 y E-HS-GEN (generación de una pila, adelantada a HS-01 1/6 porque la bandeja se ve al abrir el nivel): `hexa_variants/test/hexa_sort/random_stack_source_test`; la primera pila sale de la semilla del nivel (RN-HS-21, D-187) y el contrato de las variantes (D-116, D-187), en hexágonos y en otra figura: `hexa_sort_factory_test`. RN-HS-30, 31, E-HS-6 (colocar en una celda vacía, rechazar fuera del tablero o en una ocupada), RN-HS-20 (la pila siguiente sale del generador del nivel, D-186), RN-HS-60 (colocar no suma puntos), el orden de los eventos (RN-COM-25) y otra figura (RNF-04): `hexa_variants/test/hexa_sort/hexa_sort_place_test`. Tocar una celda vacía coloca la pila y la bandeja ofrece otra; tocar una ocupada no cambia nada (E-HS-6): `app/test/frameworks/ui/hexa_sort_game_test` (HS-02) |
| RF-42 | HS-03 | RN-HS-40 a 45, RN-COM-17 | E-HS-1, E-HS-2, E-HS-3, E-HS-8 | HS-03 1/2 (dominio): la cascada desde la celda colocada (D-189), el desempate (RN-HS-43), la cola de orígenes y del destino (RN-HS-42), sin vecinas del color de cima (RN-HS-41), la celda que queda vacía (RN-HS-40, §12), cada transferencia en orden (RN-HS-45) y otra figura (RNF-04): `hexa_variants/test/hexa_sort/hexa_sort_cascade_test`; mover el bloque de cima: `color_stack_test`; la última celda colocada en el estado: `sort_state_test`. HS-03 2/2 (pantalla): cada transferencia se anima en orden y ficha por ficha, y los toques se ignoran mientras dura (RN-HS-45, D-190): `app/test/frameworks/ui/hexa_sort_game_test` (grupo RN-HS-45) |
| RF-43 | HS-04, HS-05 | RN-HS-50 a 54 | E-HS-4, E-HS-5, E-HS-7 | HS-04 (dominio): el bloque de 10 o más sale del tablero dentro de la cascada y cuenta 1 meta, también con 12 fichas o si deja la celda vacía (RN-HS-50, §12), las pilas del grupo que no transfirieron y el destino vuelven a la cola (RN-HS-51) y el evento `GoalCompleted` va justo después de su transferencia (RN-HS-45): `hexa_variants/test/hexa_sort/hexa_sort_goal_test`. HS-04 (pantalla): el bloque sale del tablero después de su última ficha y el chip cuenta la meta (D-190): `app/test/frameworks/ui/hexa_sort_game_test` (grupo RN-HS-50). HS-05 1/2 (dominio): la victoria al alcanzar las metas, la derrota con el tablero lleno, la victoria que gana al tablero lleno, la cascada que termina aunque las metas se cumplan a la mitad (§12) y que una partida terminada no acepta otra pila (RN-HS-52 a 54, E-HS-7, RN-COM-31): `hexa_variants/test/hexa_sort/hexa_sort_end_test`. HS-05 2/2 (pantalla): el aviso de victoria común con el título «¡Nivel superado!» / «Level cleared!» en lugar de la bandeja al ganar (RN-HS-52, D-194) y «Sin movimientos» al llenarse el tablero (RN-HS-53, D-141), que el aviso espere a la cascada (D-194), y que tocar una celda vacía con el nivel ganado no cambie nada (el tablero ignora los toques y el motor también rechaza la jugada, RN-COM-31): `app/test/frameworks/ui/hexa_sort_game_test` (grupos RN-HS-52, RN-HS-53 y HS-05) |
| RF-44 | HS-05 | RN-HS-60, 61, 70, 71 | E-HS-4 | HS-05 1/2: RN-HS-60 (`SortScoring`: 1 por ficha transferida y 100 por meta, D-12) y sus valores en configuración (RNF-11, D-193): `hexa_variants/test/hexa_sort/sort_scoring_test`, los 104 puntos de E-HS-4: `hexa_sort_goal_test`, dos metas en un turno, los puntos de varios turnos y otros valores configurados: `hexa_sort_end_test`; la sección `scoring` de `hexa-sort.json`: `app/test/adapters/mappers/sort_scoring_mapper_test`, y el puntaje en pantalla: `app/test/frameworks/ui/hexa_sort_game_test` (grupo RN-HS-60). RN-HS-61 (cada pila colocada cuenta un movimiento, también en el estado): `hexa_sort_end_test`, `sort_state_test`, `hexa_sort_factory_test`. HS-05 2/2: el marcador MOVIMIENTOS / MOVES antes del puntaje (DIS-09, D-194): `app/test/frameworks/ui/hexa_sort_game_test` (grupo DIS-09); la pantalla de victoria con movimientos, metas y puntaje (RN-HS-61), con PRG-01; guardar el mejor intento (RN-HS-70, 71), con PRG-03 y PRG-04 |
| RF-50 | HM-01 | RN-HM-10, 11, 30, 31, 40, 41 | E-HM-1, E-HM-3, E-HM-4 | `hexa_variants/test/hexa_merge/hexa_merge_slide_test`, `hexa_merge_any_shape_test` y `tile_test`. La pantalla (gesto a la dirección más cercana, E-HM-1, E-HM-4, RN-HM-11 al abrirla, la configuración): `app/test/frameworks/ui/hexa_merge/` y `app/test/adapters/mappers/merge_config_mapper_test` |
| RF-51 | HM-02 | RN-HM-40 a 43, 60, 61 | E-HM-1, E-HM-2, E-HM-3 | `hexa_variants/test/hexa_merge/hexa_merge_score_test` (E-HM-2, los puntos de E-HM-1 y E-HM-3, RN-HM-60); RN-HM-42 también en `hexa_merge_slide_test` (E-HM-3) |
| RF-52 | HM-03 | RN-COM-40 a 45, RN-HM-11, 20 a 22 | E-COM-1, E-HM-6 | `hexa_variants/test/hexa_merge/hexa_merge_new_tile_test` (E-HM-6, RN-HM-11, 20 a 22 y 61, y el contrato de la fábrica, `checkVariantFamilyContract`, D-116); E-COM-1: `hexa_engine/test/random/` |
| RF-53 | HM-04 | RN-HM-80 a 83, RN-COM-60 a 63 | E-HM-7 | RN-COM-60 a 63 (límite 1, sin rehacer; restaura el generador, RN-COM-61): `hexa_engine/test/undo/undo_history_test`. E-HM-7 y RN-HM-80 a 82 con la variante: `hexa_variants/test/hexa_merge/hexa_merge_undo_test`. En la app: `UndoMoveUseCase` (`hexa_application/test/use_cases/undo_move_use_case_test`, común con HF-05), el botón en `GameCubit` (`app/test/adapters/presentation/game_cubit_test`) y E-HM-7 (con la repetición de RN-HM-82), RN-HM-80 y 81 en la pantalla (`app/test/frameworks/ui/hexa_merge/merge_game_screen_test`) |
| RF-54 | HM-05 | RN-HM-50 a 53, 70 | E-HM-5 | E-HM-5, RN-HM-43, 50 a 52, RN-HM-83 y D-115: `hexa_variants/test/hexa_merge/hexa_merge_end_test`. En la app: `ContinuePlayingUseCase` (`hexa_application/test/use_cases/continue_playing_use_case_test`), seguir jugando, nueva partida y el récord al dejar la partida por otra en `GameCubit` (`app/test/adapters/presentation/game_cubit_test`), y el aviso de victoria con sus dos acciones y el récord en la pantalla (`app/test/frameworks/ui/hexa_merge/merge_game_screen_test`). Guardar el récord al salir de la partida llega con el diálogo de salida |
| RF-60 | PRG-03, PRG-05 | RN-COM-80, 114 | — | Perfil y formas de progreso en capa 2 (`Profile`, `LevelsProgress`, `GetProgressUseCase`, `SaveProgressUseCase`): `hexa_application/test/profile_test`, `progress_test`, `use_cases/get_progress_use_case_test`, `use_cases/save_progress_use_case_test`; persistencia Drift por perfil, variante y figura (`RN-COM-80`, `RN-COM-89`, `D-49`, `D-156`, `RNF-35`, `D-39`) con `NativeDatabase.memory()` y reapertura de archivo SQLite sin conexión: `app/test/frameworks/persistence/drift_profile_repository_test`, `drift_progress_repository_test`; récord persistido en pantalla tras reiniciar sin conexión: `app/test/frameworks/ui/hexa_lines_game_test`. Consolidar dentro de una unidad de trabajo (ARQ-04 §3, D-158): `hexa_application/test/use_cases/save_progress_use_case_test` (dos resultados a la vez conservan el mejor), `hexa_test_support/test/fake_unit_of_work_test` y, sobre la base real, `app/test/frameworks/persistence/drift_unit_of_work_test` (reversión y guardados simultáneos). Esquema v1 para las migraciones (ARQ-04 §6): `app/drift_schemas/drift_schema_v1.json` |
| RF-61 | PRG-04 | RN-COM-73 | — | Solo el primer nivel por `order` disponible al empezar, el N + 1 al completar el N y un completado que nunca se vuelve a bloquear, común a Fit y Sort: `hexa_application/test/use_cases/load_levels_use_case_test` (group RN-COM-73) |
| RF-62 | API-05 | RN-COM-81, 107 | — | Modo invitado y bloqueo de sincronización sin sesión en capa 2 (`Profile`, `GuestModeTestApi` con `StartGame`, `CheckMove`, `ApplyMove`, `GetProgress`, `SaveProgress`, `LoadLevels` y `SessionAspect`): `hexa_application/test/profile_test`, `hexa_application/test/use_cases/guest_mode_test`, `hexa_application/test/aspects/session_aspect_test`; perfil `guest` activo y progreso solo local (`pending = false`) en Drift (`D-209`): `app/test/frameworks/persistence/drift_profile_repository_test`, `app/test/frameworks/persistence/drift_progress_repository_test`; arranque como invitado con las variantes disponibles y récord local en pantalla: `app/test/frameworks/ui/screens/home_screen_test`, `app/test/frameworks/ui/hexa_lines_game_test` |
| RF-63 | API-08 | RN-COM-82, 85 | — | Si el dispositivo tiene red, con la plataforma de `connectivity_plus` falsa (`ConnectivityTestApi`): `app/test/frameworks/platform/connectivity_adapter_test` (groups RN-COM-85, 86, API-08); cuándo sale la cola y qué ve el jugador (`SyncCubitTestApi`): `app/test/adapters/presentation/sync_cubit_test` (groups RN-COM-86, 85, 87, D-174, D-204); y lo guardado sin red que sale al volver la red, o que se queda si la sesión venció, como lo registra la app (`SyncWiringTestApi`): `app/test/config/sync_wiring_test` (groups API-08, RN-COM-87) |
| RF-64 | NAV-04 | RN-COM-32 a 35, 42, 115 | — | Historial y tiempo que se pueden guardar y continuar (D-106, D-107): `hexa_engine/test/undo/undo_snapshot_test`, `hexa_engine/test/time/active_timer_test`; lo que guarda la sesión y cómo continúa (D-111, D-113): `hexa_engine/test/session/game_session_test`; que cada fábrica continúe en pausa (D-116): `checkVariantFamilyContract` en las pruebas de cada variante. RN-COM-33 y 35 (no guardar una partida terminada, D-110 y D-112) se prueban con los casos de uso y el repositorio de la partida guardada |
| RF-70 | API-01 | SEC-MOB-01, D-52, RN-COM-109 | — | Caso de uso y *gateway* (#58, la pantalla va aparte): `hexa_application/test/use_cases/register_use_case_test` (`AccountTestApi`: cuenta creada y activa, sesión guardada, contraseña de 15 a 128 caracteres comprobada antes de enviar, rechazo de la API sin sesión) y `app/test/adapters/gateways/http_auth_gateway_test` (`AuthGatewayTestApi`: `POST /v1/auth/register`, `sub` del token, vencimiento a las 24 h, 409 y 400 `too-common`, respuesta fuera del contrato) |
| RF-71 | API-02, API-07 | RN-COM-87, 89, SEC-MOB-04 | — | Inicio de sesión, caso de uso y *gateway* (#59, la pantalla va aparte): `hexa_application/test/use_cases/login_use_case_test` (`AccountTestApi`: la cuenta queda activa con su sesión, un perfil que ya estaba conserva su fecha y toma el nombre de la API, credenciales equivocadas sin sesión, D-210) y `app/test/adapters/gateways/http_auth_gateway_test` (`AuthGatewayTestApi`: `POST /v1/auth/login`, el `sub` del token, el 401 `invalid-credentials` como error del formulario y el 429, D-183). El 401 de una sesión rechazada (SEC-MOB-04): `app/test/frameworks/network/dio_api_client_test`. Cierre de sesión (#11, el botón va con NAV-06): `hexa_application/test/use_cases/logout_use_case_test` (`AccountTestApi`: sin sesión, el invitado activo, el perfil de la cuenta sigue en el dispositivo, nada a la API, y si la sesión no se puede olvidar no cambia nada) |
| RF-72 | API-03, API-08 | RN-COM-83 a 87, 90 | E-COM-2 | Envío de lo pendiente por `gameId`, lo que se guarda de la respuesta y lo que sigue pendiente si cambió mientras viajaba (D-49), en capa 2 (`SyncTestApi`): `hexa_application/test/use_cases/sync_progress_use_case_test` (groups RN-COM-86, 83, 84, 87, 81, D-49), `hexa_application/test/sync_test`; lo que envía el *gateway* y lo que acepta de la respuesta, sobre los ejemplos del contrato (`ProgressGatewayTestApi`): `app/test/adapters/gateways/http_progress_gateway_test` (groups RN-COM-86, 87, 90, SEC-MOB-06) y el `PUT` de `app/test/frameworks/network/dio_api_client_test` (group API-03); la cola sobre Drift (`SyncOutboxTestApi`): `app/test/frameworks/persistence/drift_sync_outbox_test` (groups D-49, RN-COM-81, D-39); y el caso de uso como lo registra la app, con sesión y sin ella (`SyncWiringTestApi`): `app/test/config/sync_wiring_test` (groups RN-COM-86, API-08, RN-COM-87, D-174); el envío al abrir la app y al volver la red (`SyncCubitTestApi`): `app/test/adapters/presentation/sync_cubit_test`; y al guardar el progreso de una partida (`SyncAfterSaveTestApi`, D-223): `app/test/config/sync_after_save_test` |
| RF-73 | API-06 | RN-COM-83, 88 | E-COM-2 | |
| RF-74 | NAV-07 | RN-COM-100 a 107 | E-COM-3 | Caso de uso y *gateway* (#30, la pantalla va aparte): `hexa_application/test/use_cases/get_leaderboard_use_case_test` (`LeaderboardTestApi`: la página de la API, la de un nivel, la siguiente página, la posición del jugador, el fallo sin conexión) y `app/test/adapters/gateways/http_leaderboard_gateway_test` (`LeaderboardGatewayTestApi`, sobre los ejemplos E-COM-3 del contrato: lo que pide, el orden de Sort y de Fit, `me`, y las respuestas fuera del contrato, SEC-MOB-06). Sin conexión (D-212): `hexa_application/test/aspects/leaderboard_cache_proxy_test` (`LeaderboardCacheTestApi`: la última página con el aviso, sin conexión o con un tiempo agotado; el fallo sin página, con otra consulta, con un 429 o con otro error), `app/test/frameworks/persistence/memory_leaderboard_cache_test` (`MemoryLeaderboardCacheTestApi`) y `app/test/config/leaderboard_wiring_test` (`LeaderboardWiringTestApi`, como lo registra `registerDependencies`) |
| RF-75 | API-01, API-02, NAV-06, NAV-07 | RN-COM-81, 88 | — | |
| RF-80 | LVL-01 | RN-COM-70 a 72, 74, 75, 77 | — | RN-COM-77 (desde el cursor guardado, página por página, cada una con su cursor; corte de red a mitad), D-201 (tope de páginas y cursor repetido), RN-COM-72 (solo una `version` mayor) y RN-COM-75 (otro juego o figura, `any`): `hexa_application/test/use_cases/download_levels_use_case_test` y `test/ports/level_page_test` (LVL-01 1/4). Los descargados guardados en Drift con su cursor, por juego e `id` (D-202): de la figura y `any` (RN-COM-75), el cursor de la última página (RN-COM-77), la `version` nueva que reemplaza a la anterior (RN-COM-72), la página y su cursor en una transacción (D-201), el nivel que se lee igual que se guardó, lo que queda al reabrir la app, la fila rota o con columnas distintas de su JSON, que se omite (SEC-MOB-06) y la base rota (D-39): `app/test/frameworks/persistence/drift_level_repository_test`; la migración a la versión 2 sin perder el progreso ni los descargados (ARQ-04 §6, RNF-35): `app_database_migration_test`; el JSON que escribe `LevelMapper`: `app/test/adapters/mappers/level_mapper_test` (LVL-01 2/4). La página pedida al servidor (`gameId`, `topology`, `limit=100` y el cursor, o la primera si el cursor guardado no cumple su patrón), sus niveles y su `nextCursor` (RN-COM-77), y la respuesta que no sigue el contrato de `LevelPage` (D-204): `app/test/adapters/gateways/http_level_gateway_test`; el cliente HTTP (D-203): solo HTTPS hacia la URL base y sin redirecciones (SEC-MOB-03), tope de 4 MiB, tiempos agotados con la respuesta detenida o sin ella (D-184), 429 con `Retry-After` (D-183), 401 (SEC-MOB-04), 409 y 400 con el `code` del Problem Details (D-51) y la respuesta inutilizable (D-204): `app/test/frameworks/network/dio_api_client_test` (LVL-01 3/4). La selección de niveles muestra los incluidos y los descargados y después descarga, con los niveles nuevos, sin conexión y con el nivel que eligió el jugador (D-206): `app/test/adapters/presentation/level_select_cubit_test`; la descarga como la registra la app (cliente, *gateway*, validadores, reintentos y registro sobre Drift) y la compilación sin `API_BASE_URL` (D-207, D-162): `app/test/config/level_download_wiring_test`; lo que registra en modo desarrollo (`LevelDownloadDescriber`, D-200): `hexa_application/test/use_cases/download_levels_use_case_test` (LVL-01 4/4) |
| RF-82 | LVL-01 | RN-COM-71, 76, RN-HF-12, RN-HS-12 | E-HF-NIVEL (y sus variaciones) | RN-COM-71: se descarta solo el nivel inválido de su variante o que rechazó el *gateway*, y la descarga sigue (D-200): `hexa_application/test/use_cases/download_levels_use_case_test` (LVL-01 1/4). El *gateway* cuenta en `rejected` el nivel que no cumple la parte común del contrato y sigue con la página (D-200, SEC-MOB-06): `app/test/adapters/gateways/http_level_gateway_test` (LVL-01 3/4). El validador de Hexa Sort (RN-HS-12, las geométricas, como una pila fuera del tablero o una celda de otra figura, y las secciones mal formadas, que rechaza sin lanzar; D-205) y el registro de validadores: `app/test/config/sort_level_validator_test` y `registries_test`; el nivel roto que publica el servidor no se guarda: `app/test/config/level_download_wiring_test` (LVL-01 4/4) |
| RF-83 | LVL-01 | RN-COM-76 | E-HF-NIVEL (variación que falla f) | |

**Historias sin RF (solo RNF):** TEC-02 (RNF-03, 04, 61: `docs/EXTENSIBILITY.md`, `docs/diagrams/extensibilidad.mmd` con exportación de `extensibilidad.png` en R-04, `tools/variants.json` y `tool/check_architecture.dart` sobre motor, casos de uso, partes genéricas de la app y registro de variantes), TEC-03 (RNF-10: aspectos de registro, métricas y excepciones y su orden, `hexa_application/test/aspects/` (`logging_aspect_test`, `metrics_aspect_test`, `exception_aspect_test`, `aspect_chain_test`, `aspect_test`, `move_describer_test`); el aspecto de sesión de T-10, D-40, D-174 y D-175: `aspects/session_aspect_test`, `session_test` y `aspect_chain_test`; y la búsqueda de `ILogger` e `IMetrics` fuera de los aspectos en `tool/check_architecture.dart`; SEC-WEB-06: `aspects/redactor_test` y `logging_aspect_test`; registro de la plataforma, métricas y errores fuera de los casos de uso, D-163: `app/test/frameworks/platform/`, `app/test/adapters/metrics/log_metrics_test`), TEC-04 (RNF-24, 26, 52: `ci.yml`; `release.yml`, que comprueba la firma del APK; RNF-52 con `minSdk` 26 en `app/android/app/build.gradle.kts` y orientación vertical en `AndroidManifest.xml`, comprobados a mano con `aapt2 dump` sobre un APK de release local), TEC-06 a TEC-09 (RNF-04).

**RF solo de servidor** (en `hexablock-api`): RF-81, RF-90 a 93.

---

## 3. Ejemplos → pruebas

Cada ejemplo de las reglas de negocio debe tener al menos una prueba automatizada (RNF-22). Lista de control:

| Ejemplo | Documento | Qué prueba | Capa | Prueba |
|---|---|---|---|---|
| E-COM-1 | RN-COMUNES | Secuencia de xorshift32 con semilla 12345 | Dominio | `hexa_engine/test/random/xorshift32_test.dart` |
| E-COM-2 | RN-CUENTA (compartido) | Consolidación de progreso (unión, máximo, mejor intento) y que repetirla no cambia nada. **Mismos datos que en el backend** | Dominio | |
| E-COM-3 | RN-CUENTA (compartido) | Orden del ranking por nivel (lo calcula el backend; la app lo usa para su mejor intento local) | Dominio | |
| E-HEX-1 | RN-TOPOLOGIAS | Rotación de 60° y vuelta completa (hexágonos) | Dominio | `hexa_topologies/test/hex/hex_topology_test.dart` |
| E-TRI-1 | RN-TOPOLOGIAS | Tablero de triángulos de lado 2 (24 celdas, líneas 5-7-7-5) | Dominio | |
| E-TRI-2 | RN-TOPOLOGIAS | Giro de triángulos y conservación de vecindades | Dominio | |
| E-SQR-1 | RN-TOPOLOGIAS | Giro de 90° de la L de 3 | Dominio | |
| E-CUB-1 | RN-TOPOLOGIAS | 24 orientaciones del cubo | Dominio | |
| E-HL-1 | RN-HEXA-LINES | Una línea, 27 puntos | Dominio | |
| E-HL-2 | RN-HEXA-LINES | Dos líneas cruzadas, celda compartida, 101 / 151 puntos | Dominio | |
| E-HL-3 | RN-HEXA-LINES | Colocaciones inválidas | Dominio y widget | `hexa_variants/test/hexa_lines/hexa_lines_rules_test.dart`; al soltar la pieza: `app/test/frameworks/ui/hexa_lines/lines_drag_test.dart` |
| E-HL-4 | RN-HEXA-LINES | Fin de partida y continuación con un mono | Dominio | |
| E-HF-NIVEL | RN-NIVELES (compartido) | Nivel válido y sus 3 variaciones inválidas, incluida la geométrica (f) | Dominio | |
| E-HF-1 | RN-HEXA-FIT | Partida completa, conteo de movimientos, 2★ por estrellas independientes | Dominio | |
| E-HF-2 | RN-HEXA-FIT | Colocaciones inválidas | Dominio | |
| E-HF-3 | RN-HEXA-FIT | Rehacer descartado | Dominio | |
| E-HF-4 | RN-HEXA-FIT | Mejor intento | Dominio | |
| E-HS-1 | RN-HEXA-SORT | Transferencia simple | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_cascade_test.dart` |
| E-HS-2 | RN-HEXA-SORT | Empate → pila colocada | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_cascade_test.dart` |
| E-HS-3 | RN-HEXA-SORT | Cascada | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_cascade_test.dart` |
| E-HS-4 | RN-HEXA-SORT | Meta, 104 puntos | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_goal_test.dart` (los 104 puntos desde HS-05 1/2) |
| E-HS-5 | RN-HEXA-SORT | Meta antes de procesar todos los orígenes | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_goal_test.dart` |
| E-HS-6 | RN-HEXA-SORT | Celda ocupada | Dominio y widget | `hexa_variants/test/hexa_sort/hexa_sort_place_test.dart`; al tocar la celda: `app/test/frameworks/ui/hexa_sort_game_test.dart` |
| E-HS-8 | RN-HEXA-SORT | Empate entre vecinas → orden horario | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_cascade_test.dart` |
| E-HS-7 | RN-HEXA-SORT | Victoria y derrota | Dominio | `hexa_variants/test/hexa_sort/hexa_sort_end_test.dart` |
| E-HM-1 | RN-HEXA-MERGE | Fusión hacia el E, 12 puntos | Dominio | |
| E-HM-2 | RN-HEXA-MERGE | Una fusión por ficha | Dominio | |
| E-HM-3 | RN-HEXA-MERGE | Diagonal NE | Dominio | |
| E-HM-4 | RN-HEXA-MERGE | Movimiento inválido | Dominio | |
| E-HM-5 | RN-HEXA-MERGE | Derrota | Dominio | |
| E-HM-6 | RN-HEXA-MERGE | Inicio determinista con semilla | Dominio | |
| E-HM-7 | RN-HEXA-MERGE | Deshacer restaura el generador | Dominio | |

---

## 4. Chequeos de cobertura

| Chequeo | Resultado |
|---|---|
| Cada punto de §5.1 y §5.2 tiene al menos un RF | ✅ |
| Cada RF tiene al menos una historia | ✅ |
| Cada historia tiene un RF o un RNF | ✅ |
| Cada variante tiene sus reglas con ejemplos | ✅ (Lines 4, Fit 5, Sort 8, Merge 7) |
| Cada topología tiene ejemplos | ✅ (hexágonos 1, triángulos 2, cuadrados 1, cubos 1) |
| Cada ejemplo tiene una prueba | ⏳ Pendiente (se completa durante la implementación) |
| Decisiones abiertas que afectan reglas | ⚠️ D-20 (catálogos de piezas de cuadrados, triángulos y cubos) |

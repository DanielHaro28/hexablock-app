# 02 — Reglas de negocio: poderes

| Campo | Valor |
|---|---|
| Estado | Aprobado por el equipo (10-12-2026, D-265 a D-268) |
| Fecha | 2026-12-10 |
| Repositorio | `hexablock-app` (`docs/requirements/`) |
| Relacionados | `02-RN-ECONOMIA.md`, `02-RN-TIENDA.md` (compartidos); los poderes de cada variante están en su documento: `02-RN-HEXA-SORT.md` §14, `02-RN-HEXA-LINES.md` §14, `02-RN-HEXA-MERGE.md` §14 y `02-RN-HEXA-FIT.md` §14 |
| Convenciones | Ver `02-RN-COMUNES.md` §0 (estados ✅/🟡/⚠️, notación, topología) |

Este documento tiene las reglas **comunes** a todos los poderes. Lo que hace cada poder es una regla de su variante, con el prefijo de la variante (`RN-HS-91`, `RN-HL-91`…), porque cambia el tablero de esa variante.

---

## 1. Qué es un poder

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-POD-01 | Un **poder** es un movimiento especial que ayuda en la partida. Cada variante declara **3 poderes** en su documento de reglas, con su `id`, su precio en miel, si necesita elegir celdas y si sirve de **rescate** (§3) | Equipo | ✅ D-266 (10-12) |
| RN-POD-02 | **Un poder nunca empeora la partida ni la deja sin solución.** En Hexa Fit, el nivel sigue teniendo solución después de usarlo; en Lines, Sort y Merge, no acerca el fin de partida (no ocupa celdas libres ni agrega fichas o piezas que no se puedan colocar). Cada regla de poder **demuestra** esta propiedad, como RN-COM-22 demuestra que la resolución termina | Equipo | ✅ D-267 (10-12) |
| RN-POD-03 | Un poder es un **movimiento**: sigue el mismo ciclo del turno (RN-COM-20), **validar → aplicar → resolver → evaluar fin de partida → notificar**. Donde la variante permite deshacer, entra al historial como cualquier movimiento. **Excepción:** un poder que **no cambia el tablero** (el Ojo de abeja y el Reloj de arena de Hexa Fit) también pasa por el turno, pero **no entra al historial**: deshacer revierte el último movimiento que sí lo cambió. Su efecto queda en el estado de la partida (las piezas marcadas, la pausa del tiempo) | Equipo, D-36 | ✅ D-266 (10-12) |
| RN-POD-04 | Un poder **sin efecto** (que no cambiaría nada) es **inválido** (RN-COM-21): no cobra ni gasta un uso. La única excepción son los poderes que no tocan el tablero (el Ojo de abeja y el Reloj de arena de Hexa Fit), que dicen en su regla cuándo son válidos | Equipo | ✅ D-266 (10-12) |

## 2. Usar un poder

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-POD-10 | Se pueden usar como máximo **3 poderes por partida**, sumando todos los poderes de la variante. El límite está en la configuración (RN-COM-04) | Equipo | ✅ D-266 (10-12) |
| RN-POD-11 | **Cómo se paga:** si el inventario tiene ese poder (RN-TND-22), se gasta **una unidad**; si no, se pagan sus **tarros** (RN-ECO-22). Si no tiene ninguna de las dos cosas, el botón del poder está deshabilitado y ofrece ir a la tienda | Equipo | ✅ D-266 (10-12) |
| RN-POD-12 | **Deshacer no devuelve** la unidad, los tarros ni el uso: revierte el tablero, no el gasto (RN-ECO-23). El contador de usos de la partida se conserva al deshacer, como los movimientos de Hexa Fit (RN-COM-61) | Equipo | ✅ D-266 (10-12) |
| RN-POD-13 | **El cobro y el movimiento van juntos:** si el movimiento es inválido no se cobra, y si se cobra, el movimiento ocurre. Es una sola unidad de trabajo | Equipo | ✅ D-266 (10-12) |
| RN-POD-14 | Solo se puede usar un poder con la partida **en juego** o **en rescate** (§3). No mientras resuelve, en pausa ni terminada (RN-COM-24) | RN-COM-24 | ✅ |
| RN-POD-15 | Un poder **no cuenta como movimiento** de la variante (las pilas colocadas de Sort, los movimientos de Fit de RN-HF-61) y **no suma puntos**, salvo que su regla diga otra cosa | Equipo | ✅ D-266 (10-12) |
| RN-POD-16 | El estado de la partida guarda los **usos de poderes** de la partida y si se usó alguno. Viajan en la partida guardada (RN-COM-33) | Equipo | ✅ D-266 (10-12) |

## 3. Rescate

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-POD-20 | Cuando el turno termina en **derrota o fin de partida** y el jugador **puede usar un poder de rescate** de esa variante (le quedan usos y lo tiene en el inventario o le alcanza la miel), la partida no termina: pasa a **en rescate**. La pantalla ofrece **usar un poder de rescate** o **terminar** | Equipo | ✅ D-267 (10-12) |
| RN-POD-21 | En rescate solo se aceptan poderes de rescate. Después de usar uno se evalúa otra vez el fin de partida: si ya no se cumple, la partida vuelve a **en juego**; si se sigue cumpliendo, se vuelve a ofrecer el rescate mientras se pueda, y si no se puede, la partida termina | Equipo | ✅ D-267 (10-12) |
| RN-POD-22 | **Terminar** o **salir** en rescate termina la partida con su derrota o fin, con el puntaje que tenía. La partida en rescate **se guarda** (a diferencia del turno que termina la partida, RN-COM-33): al continuar vuelve a ofrecer el rescate | Equipo | ✅ D-267 (10-12) |
| RN-POD-23 | Cada variante dice qué poderes son de rescate. **Hexa Fit no tiene rescate** porque no tiene derrota (RN-HF-51) | Equipo | ✅ D-267 (10-12) |
| RN-POD-24 | **En rescate no se puede deshacer**, como después de la derrota (RN-COM-63): el rescate es la única salida, además de terminar. Un turno que empezó en rescate vacía el historial de deshacer y tampoco se puede revertir después (D-281) | RN-COM-63, D-281 | ✅ D-267 (10-12), D-281 (14-12) |

## 4. Progreso y ranking

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-POD-30 | Una partida en la que se usó **al menos un poder** cuenta para el **progreso** del jugador (nivel completado, estrellas, récord, mejor intento) y para la **miel** (RN-ECO-13), pero **no para el ranking**: el progreso guarda aparte el mejor resultado **sin poderes**, y el ranking usa solo ese (RN-COM-116) | Equipo | ✅ D-265 (10-12) |
| RN-POD-31 | La pantalla de fin de partida avisa «Usaste poderes: esta partida no cuenta para el ranking» | Equipo | ✅ D-265 (10-12) |

## 5. Los poderes de cada variante

| Variante | Poder | `id` | Precio | Elige | Rescate | Regla |
|---|---|---|---|---|---|---|
| Hexa Sort | Martillo | `sort-hammer` | 30 | 1 pila | Sí | RN-HS-91 |
| Hexa Sort | Intercambio | `sort-swap` | 25 | 2 pilas | No | RN-HS-92 |
| Hexa Sort | Otra pila | `sort-reroll` | 15 | Nada | No | RN-HS-93 |
| Hexa Lines | Bomba | `lines-bomb` | 35 | 1 celda | Sí | RN-HL-91 |
| Hexa Lines | Bandeja nueva | `lines-tray` | 20 | Nada | Sí | RN-HL-92 |
| Hexa Lines | Gota | `lines-drop` | 15 | Nada | Sí | RN-HL-93 |
| Hexa Merge | Martillo | `merge-hammer` | 30 | 1 ficha o piedra | Sí | RN-HM-91 |
| Hexa Merge | Intercambio | `merge-swap` | 25 | 2 fichas | Sí | RN-HM-92 |
| Hexa Merge | Escoba | `merge-broom` | 30 | Nada | Sí | RN-HM-93 |
| Hexa Fit | Ojo de abeja | `fit-eye` | 15 | Nada | No | RN-HF-91 |
| Hexa Fit | Reloj de arena | `fit-hourglass` | 15 | Nada | No | RN-HF-92 |
| Hexa Fit | Derretir | `fit-melt` | 20 | 1 pieza de la bandeja | No | RN-HF-93 |

Los precios están en el catálogo (RN-TND-02), como artículos de tipo `power`. El quinto juego, si se agrega, trae sus poderes en su documento (D-272).

## 6. Pantalla

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-POD-40 | Cada partida muestra una **barra de poderes** con los 3 poderes de la variante. Cada botón muestra las unidades del inventario o, si no hay, el precio, y los usos que quedan en la partida | Equipo | ✅ D-266 (10-12) |
| RN-POD-41 | Un poder que **elige celdas** se usa en dos toques: tocar el poder (queda marcado y aparece la instrucción, por ejemplo «Toca una pila para aplastarla») y tocar el objetivo. Volver a tocar el poder lo cancela sin cobrar. Un poder que **no elige** se usa con un toque | Equipo | ✅ D-266 (10-12) |
| RN-POD-42 | Cada poder tiene su ícono, su sonido y su animación, y sus textos en es y en (RNF-50) | Equipo | ✅ D-266 (10-12) |

## 7. Casos borde

| Caso | Resultado |
|---|---|
| Usar el cuarto poder de la partida | Inválido: la barra está deshabilitada y lo explica (RN-POD-10) |
| Sin conexión, sin inventario y con saldo justo | Se paga con el saldo local (RN-ECO-30); si el servidor luego dice que el saldo era menor, queda negativo (RN-ECO-32) |
| El jugador toca un poder que elige celdas y luego un objetivo inválido | El movimiento es inválido, no cobra y el poder sigue marcado para elegir otro objetivo |
| La partida termina en rescate y el jugador cierra la app | Al abrir, Continuar vuelve al rescate (RN-POD-22) |

## 8. Ejemplos (se convierten en pruebas)

**E-POD-1 — Inventario antes que miel.** Saldo 40, inventario de Bomba 1. Usar una Bomba → se gasta la unidad del inventario (0 tarros), saldo **40**. Usar otra Bomba → se pagan 35 tarros, saldo **5**. Usar una tercera → **deshabilitada** (sin inventario y 5 < 35).

**E-POD-2 — Límite de la partida.** Con inventario suficiente, usar Martillo, Intercambio y Otra pila en una partida de Hexa Sort → **3 usos**. Un cuarto poder → **inválido** aunque haya inventario.

**E-POD-3 — Rescate.** Hexa Lines con el tablero de E-HL-4 y la bandeja {dominó, línea de 3, triángulo de 3}: ninguna pieza cabe. Con una Gota en el inventario → la partida pasa a **en rescate**. Usar la Gota (RN-HL-93) → el mono cabe → la partida vuelve a **en juego**. Sin inventario y sin miel para ningún poder de rescate → **fin de partida** directamente.

**E-POD-4 — Ranking.** Una partida de Hexa Lines con récord nuevo de 9 000 en la que se usó una Bomba: el récord del jugador pasa a **9 000** (progreso y miel), pero su **récord sin poderes** sigue en el anterior, 7 500, y el ranking muestra **7 500**.

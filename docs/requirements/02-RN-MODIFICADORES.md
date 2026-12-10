# 02 — Reglas de negocio: modificadores de mapa

| Campo | Valor |
|---|---|
| Estado | Aprobado por el equipo (10-12-2026, D-270) |
| Fecha | 2026-12-10 |
| Repositorio | `hexablock-app` (`docs/requirements/`) |
| Relacionados | `02-RN-NIVELES.md` (compartido: cómo los declara un nivel); los modificadores de cada variante están en su documento: `02-RN-HEXA-SORT.md` §15, `02-RN-HEXA-LINES.md` §15, `02-RN-HEXA-MERGE.md` §15 y `02-RN-HEXA-FIT.md` §15 |
| Convenciones | Ver `02-RN-COMUNES.md` §0 |

Este documento tiene las reglas **comunes** a todos los modificadores. Lo que hace cada uno es una regla de su variante.

---

## 1. Qué es un modificador

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-MOD-01 | Un **modificador** cambia una celda o una pieza para que el juego sea más variado: la bloquea, la protege, la premia o la cambia de forma. Cada variante declara los suyos en su documento de reglas | Equipo | ✅ D-270 (10-12) |
| RN-MOD-02 | **Variantes por niveles (Sort, Fit):** el nivel declara sus modificadores en su sección `variant` (`02-RN-NIVELES.md`, RN-HS-13 y RN-HF-14), y la app y el servidor los validan al cargar el nivel (RN-COM-71) | Equipo | ✅ D-270 (10-12) |
| RN-MOD-03 | **Variantes sin fin (Lines, Merge):** los modificadores **aparecen al pasar umbrales** de puntaje o de ficha, leídos de la configuración (RN-COM-04). Salen del **generador de la partida** (RN-COM-40) en un punto fijo del turno que dice la variante. **Mientras no se alcanzó ningún umbral, no se consume ningún valor del generador**: así una partida sin modificadores sigue siendo idéntica a una de antes (y los ejemplos `E-*` existentes no cambian) | Equipo, RN-COM-41 | ✅ D-270 (10-12) |
| RN-MOD-04 | Los modificadores son **parte del estado** de la partida: se guardan con ella (RN-COM-33), vuelven al deshacer (RN-COM-61) y se notifican al aparecer, romperse, abrirse o irse (RN-COM-25) | Equipo | ✅ D-270 (10-12) |
| RN-MOD-05 | **Un modificador nunca deja un nivel sin solución.** En Hexa Fit, la solución de referencia respeta los modificadores del nivel (RN-HF-14). En Hexa Sort, `levelcheck.py` juega el nivel con sus modificadores antes de incluirlo (D-53) | Equipo | ✅ D-270 (10-12) |
| RN-MOD-06 | Los modificadores usan solo los **conceptos de topología** (vecinas, líneas, direcciones; `02-RN-TOPOLOGIAS.md`), así que funcionan en las cuatro figuras de celda | RN-COM-10 | ✅ |

## 2. Los modificadores de cada variante

| Variante | Modificador | Cómo llega | Qué hace | Regla |
|---|---|---|---|---|
| Hexa Sort | Huecos | Nivel (`board`) | Celdas que no existen | RN-HS-100 |
| Hexa Sort | Pilas iniciales | Nivel | El nivel empieza con pilas puestas | RN-HS-101 |
| Hexa Sort | Avispa | Nivel | La pila no da ni recibe fichas hasta que se cumplen metas a su lado | RN-HS-102 |
| Hexa Sort | Celda de miel | Nivel | Una meta cumplida en ella vale el doble de puntos | RN-HS-103 |
| Hexa Sort | Panal tapado | Nivel | Celda cerrada hasta que se cumplen metas a su lado | RN-HS-104 |
| Hexa Lines | Flor de miel | Puntaje | Eliminar una línea que pasa por ella da puntos extra | RN-HL-101 |
| Hexa Lines | Cera | Puntaje | Celda ocupada que estorba hasta que se elimina su línea | RN-HL-102 |
| Hexa Lines | Hielo | Puntaje | La celda necesita dos líneas para vaciarse | RN-HL-103 |
| Hexa Merge | Piedra | Ficha | Celda fija que parte las líneas | RN-HM-101 |
| Hexa Merge | Ficha dormida | Ficha | No se mueve durante 3 deslizamientos | RN-HM-102 |
| Hexa Merge | Flor ×2 | Puntaje | Una fusión encima suma el doble | RN-HM-103 |
| Hexa Fit | Pieza anclada | Nivel | Viene puesta y no se mueve | RN-HF-100 |
| Hexa Fit | Pieza de sobra | Nivel | Una pieza no va en la figura | RN-HF-101 |
| Hexa Fit | Pieza sin giro | Nivel | Hay que ponerla como viene | RN-HF-102 |

## 3. Curva de dificultad

| ID | Regla | Fuente | Estado |
|---|---|---|---|
| RN-MOD-10 | En las variantes por niveles, los modificadores entran **de a uno**: un nivel que estrena un modificador no trae otro modificador nuevo. Los primeros niveles (1 a 5) no tienen modificadores con regla nueva | Equipo, D-54 | ✅ D-270 (10-12) |
| RN-MOD-11 | Reparto de Hexa Sort, niveles 11 a 15: huecos desde el 11, avispas desde el 12, celdas de miel desde el 13 y panales tapados desde el 14. Hexa Fit agrega sus modificadores desde el nivel 16 | Equipo | ✅ D-270 (10-12) |

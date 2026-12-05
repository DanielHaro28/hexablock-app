# PENDIENTES — HexaBlock Suite

> Decisiones abiertas del proyecto y preguntas al profesor. **Vive solo en `hexablock-app/docs/PENDIENTES.md`**; el índice de documentación del backend apunta aquí.
>
> - Las decisiones **cerradas** están en `docs/DECISIONES.md` de cada repo. Al cerrar una, se pasa allí con su fecha y se borra de aquí.
> - Las **tareas** no están aquí: son Issues de los dos repos, en el tablero [HexaBlock Suite](https://github.com/users/DanielHaro28/projects/1) (D-69). El plan y la hoja de ruta están en `docs/plan/PLAN-ENTREGA.md`.
>
> **Última actualización:** 2026-12-04 (D-208 cerrada con la opción A por @DanielHaro28; pasa a `DECISIONES.md`) · 2026-12-03 (D-180 y D-181 cerradas con la opción A en HM-05; pasan a `DECISIONES.md`) · 2026-12-03 (D-208 abierta en LVL-01 4/4: el APK de *release* se compila sin `API_BASE_URL`) · 2026-12-03 (D-192 cerrada con la opción A en NAV-02: pasa a `DECISIONES.md`) · 2026-12-01 (D-193 abierta y cerrada el mismo día con la opción A, por autorización del usuario, en HS-05 1/2; pasa a `DECISIONES.md`) · 2026-12-01 (D-189 abierta y cerrada el mismo día con la opción A, por autorización del usuario, en HS-03 1/2; pasa a `DECISIONES.md`) · 2026-12-01 (D-186 y D-187 cerradas con la opción B; pasan a `DECISIONES.md`) · 2026-12-01 (D-188 cerrada con la opción A en HS-01 6/6; pasa a `DECISIONES.md`) · 2026-12-01 (D-192 abierta: el volumen y «Reducir movimiento» de Ajustes, en NAV-03) · 2026-12-01 (D-154 y D-155 abiertas en NAV-01) · 2026-11-30 (D-186 a D-188 abiertas: salieron de la revisión de arquitectura de HS-01 2/6, se deciden antes de HS-02) · 2026-11-30 (D-167 cerrada con la opción B: pasa a `DECISIONES.md`; D-182 a D-184 abiertas y cerradas el mismo día en T-09: el `Retry-After` de un 429, su tope de 5 s y `Register` y `Login` sin reintentar un tiempo agotado) · 2026-11-30 (D-180 y D-181 abiertas: el fin de partida de Merge, en HM-05) · 2026-11-30 (D-179 abierta: el paso del turno donde Merge fusiona, en la parte 1 de HM-01) · 2026-11-28 (D-176 abierta y cerrada el mismo día con la opción A: todas las pruebas pasan a la arquitectura de pruebas del curso; tarea en #174) · 2026-11-27 (D-167 abierta: salió de la revisión de arquitectura de #164; D-168, abierta y descartada; D-169 cerrada: las horas reales son opcionales y salen del CI) · 2026-11-26 (D-121, D-122, D-125, D-128, D-130, D-145, D-147, D-150 y D-164 cerradas; D-165 y D-166, nuevas y cerradas, en la revisión de los pendientes; D-20 sigue abierta con la propuesta corregida) · 2026-11-26 (D-164 abierta: errores de producción, TEC-03) · 2026-11-25 (D-144, D-146, D-148, D-149 y D-151 a D-153 cerradas: interfaz de NAV-01; D-150 abierta) · 2026-11-25 (D-144 a D-147 abiertas: sistema de diseño y prototipo, REVISION-DISENO §6) · 2026-11-24 (D-140 y D-143 cerradas en HL-06; antes, D-140 abierta y D-78 cerrada: reparto completo) · 2026-11-23 (D-117 a D-120 cerradas; D-121 y D-122 abiertas; D-124 y D-129 cerradas; D-125 y D-130 abiertas; D-128 abierta) · 2026-11-22 (D-78: Hexa Lines asignada; D-102 a D-107, D-109 y D-110 a D-116 cerradas) · 2026-11-21 (D-97 a D-101 cerradas; D-93 a D-96 cerradas; D-90 a D-92 cerradas) · 2026-11-20 (D-03 cerrada; paso 8: D-79 a D-88 cerradas; D-77 cerrada y D-78 abierta; ARQ-S-02 y ARQ-S-03 confirmadas; D-02 y D-67 a D-75 cerradas; tareas pasadas a los Issues) · **Entrega:** lunes 14-12-2026

---

## 1. Decisiones abiertas

| # | Pendiente | Responsable | Fecha límite | Origen |
|---|---|---|---|---|
| ☐ D-20 | **Catálogos de piezas de Hexa Lines** para cuadrados, triángulos y cubos. **20-11:** se deja para TEC-07 (topologías adicionales, solo si sobra tiempo); no bloquea nada antes. **26-11:** sigue abierta hasta TEC-07, pero la propuesta de cuadrados (RN-TOP-21) se corrigió a 8 familias con pesos que suman 100: la de 9 familias no cumplía D-131 (un color por familia, y hay 8 pasteles) ni RN-HL-24 (pesos sobre 100). Sale la T de 4. Triángulos y cubos se definen al implementar su topología | Equipo | Al empezar TEC-07 | RN-TOP-21 a 23 |
| ☐ D-154 | **Botones de Cuenta y Clasificación en Inicio antes de NAV-06 y NAV-07.** El prototipo los muestra (cuenta arriba a la izquierda, «Clasificación» abajo), pero sus pantallas todavía no existen. **A)** Ocultarlos hasta que llegue su historia, como pide el sistema para el «?» (un botón que no aplica no se muestra desactivado): nadie toca algo vacío y cada historia agrega su botón. **B)** Mostrarlos y llevar a una pantalla provisional: el inicio se parece más al prototipo, pero se toca una pantalla vacía y el prototipo dibuja la cuenta con un icono que el sistema no tiene. **Recomendación: A** (aplicada en NAV-01) | Equipo | Antes de NAV-06 | NAV-01; prototipo `inicio` |
| ☐ D-155 | **Qué dice el pie de cada tarjeta de Inicio** (VariantCard: `meta` o «Nuevo»). **A)** El récord si la variante tiene uno guardado (hoy solo Hexa Lines: «Récord 12 850»), «Nuevo» si no hay progreso y nada si no se pudo leer (RNF-35); «Nivel 7 de 15» llega con el progreso por niveles (HF-01, HS-01) y «Continuar» con NAV-04 (la pantalla ya lo dibuja). **B)** «Nuevo» en todas hasta PRG-03: más simple, pero esconde el récord de Lines, que ya se guarda (D-142). **Recomendación: A** (aplicada en NAV-01). Nota: «Nuevo» es por juego, no por primera vez en la app como en el prototipo (`inicio-primera-vez`) | Equipo | Antes de HF-01 | NAV-01; DIS-11; D-142 |
| ☐ D-179 | **En Hexa Merge, deslizar y fusionar van en el mismo paso del turno (`apply`), no en dos (`apply` desliza y `resolve` fusiona, como decía la tabla de ARQ-02 §4).** El motivo: `GameRules.resolve` recibe solo el estado, no el movimiento, así que para fusionar en otro paso el estado tendría que guardar la dirección del último deslizamiento, y ese dato viajaría a la partida guardada y al deshacer sin servir para nada más. El algoritmo de RN-HM-40 a 42 es uno solo (`SlideMergeResolver`). **Opciones:** A, un solo paso (lo implementado en la parte 1 de HM-01, #49), donde el turno queda igual de ordenado y el estado no cambia; B, dos pasos con la dirección en `MergeState`, que sigue la tabla original al precio de un campo que solo usa `resolve`. **Recomendación: A.** La tabla de ARQ-02 ya se actualizó en ese PR; si el equipo elige B, se revierte allí | @DavidCR20 | Antes de integrar la parte 1 de HM-01 | Revisión de arquitectura de la parte 1 de HM-01 (30-11) |

## 2. Preguntas para el profesor

El profesor indicó (11-11) que lo que el enunciado no especifica lo decide el equipo. Las respuestas (P-01 a P-14) están en `docs/DECISIONES.md` §2. No hay preguntas abiertas.

## 3. Dónde quedaron las tareas (D-69)

Las listas que había aquí pasaron a Issues el 20-11:

| IDs | Dónde están |
|---|---|
| G-03, G-05 a G-07, G-10, A-02 a A-04, R-01 a R-05 | Issues de `hexablock-app` (en el título llevan el ID) |
| G-08, W-01 a W-06 | Issues de `hexablock-api` |
| G-01 | Issue de `hexablock-app` (aceptar invitaciones y asignar los Issues pendientes) |
| A-01 | Dentro de T-01 (Paso 8) |
| F-01 a F-10 | Lista de verificación de T-07 (antes de la defensa) |
| G-02, G-04, G-09 | Hechas (ver el historial de este archivo) |

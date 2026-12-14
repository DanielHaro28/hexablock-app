# AI_USAGE — hexablock-app

> Registro del uso de herramientas de IA en el repositorio de la app, como exige el enunciado §7.2. Se actualiza **en cada PR que use IA** (RNF-62, SEC-AGT-08, plantilla de PR).
>
> Las tareas de planificación que producen documentos compartidos aparecen **con el mismo ID** en el `AI_USAGE.md` de `hexablock-api`.
>
> **Última actualización:** 2026-12-14 (IA-334)

Los campos marcados con ⚠️ los tiene que completar el equipo: la IA no conoce esos datos y no se inventaron.

---

## 1. Herramientas utilizadas

| Herramienta | Versión o modelo | Rol en el flujo de trabajo | Quién la usa |
|---|---|---|---|
| **Claude** (claude.ai, conversación con herramientas de agente: archivos, terminal, git) | **Claude Opus 5.5** (`claude-opus-5-5`) desde el 12-11-2026. Conversaciones anteriores: Claude Opus, en el chat de claude.ai (no en Claude Code) | Planificación: propone opciones con ventajas y desventajas, redacta los documentos de `docs/`, verifica los ejemplos de reglas con código, revisa la coherencia entre documentos y sube los cambios por rama y PR | DanielHaro28 |
| **Claude Code** | Extensión de VS Code con **Claude Opus 5.5** (`claude-opus-5-5`) desde el 21-11-2026 (IA-43). Versión de la extensión al 04-12: 2.1.336 | Herramienta principal de implementación (ADR-001 §2.6), con los permisos de `.claude/settings.json` | Todo el equipo |
| **Antigravity** (Google) | Gemini 4 Neon (High), usada en app #142 y #147 y en el informe de revisión de #210 a #216 (IA-161). La versión de la aplicación no se registró; el modelo fue Gemini 4 Neon | Segunda herramienta de agente, con las condiciones de `docs/ai/APPROVED-TOOLS.md` (D-159) | DanielHaro28 |
| **OpenAI Codex** | GPT-6 | Revisión de la documentación, diagramas D2 y capturas con pruebas de widgets | DanielHaro28 |

## 2. Cómo aplicamos las buenas prácticas (§7.3)

| Práctica del enunciado | Cómo la aplicamos |
|---|---|
| Prompts claros, con contexto y restricciones | Cada conversación empieza con `docs/ai/PROMPT-NUEVA-CONVERSACION.md`, que adjunta el contexto (`docs/ai/CONTEXTO-CONVERSACION.md`, `docs/PENDIENTES.md`, el enunciado) y fija las reglas de trabajo |
| Revisión crítica del resultado | Todo entra por PR con la checklist de autorrevisión (`.github/pull_request_template.md`); la revisión de un compañero es recomendada (D-24) |
| Pruebas del resultado | Los ejemplos de reglas (`E-*`) se verifican con el simulador `tools/reference-sim/` antes de escribirlos y se convierten en pruebas; los diagramas Mermaid se renderizan antes de entregarlos |
| Commits granulares | Conventional Commits en inglés, commits chicos; los commits hechos con ayuda de Claude llevan el trailer `Co-Authored-By: Claude …` |
| La IA no decide el diseño | La IA propone y recomienda; el equipo decide. Las decisiones abiertas quedan en `hexablock-app/docs/PENDIENTES.md` §1.1 y las cerradas, con ID y fecha, en `docs/DECISIONES.md` de cada repo |
| Sin información sensible en los prompts | No se pegan credenciales, tokens, claves ni datos de usuarios (SEC-AGT-02, SEC-AGT-03). Ninguna máquina de desarrollo guarda credenciales de producción |
| Citar las fuentes | Sección 5 de este archivo |

## 3. Registro de uso por tarea

### IA-01 · Stack tecnológico (ADR-001) — compartido

| Campo | Contenido |
|---|---|
| Fecha | Hasta el 11-11-2026 |
| Herramienta | Claude Opus, en el chat de claude.ai (no en Claude Code) |
| Prompt | _Paráfrasis reconstruida a partir del documento resultante; la transcripción no se registró:_ "Proponer el stack de la app y del backend que cumpla el enunciado, con ventajas, desventajas y alternativas descartadas" |
| Resultado | `docs/adr/ADR-001-tech-stack.md`, revisiones 1.0 a 1.6 |
| Modificaciones del equipo | Repos en la cuenta personal de DanielHaro28 en lugar de una organización (rev. 1.3, D-01); repos públicos confirmados con el profesor (P-01); sin aprobación obligatoria en los PR (rev. 1.6, D-24) |
| Lecciones | La IA propuso Mermaid para todos los diagramas (rev. 1.2), pero Mermaid no dibuja la "notación UML de plantilla" que exige §4.1; se volvió a PlantUML para el diagrama de clases (rev. 1.4). Hay que contrastar cada propuesta con la letra del enunciado |

### IA-02 · Línea base de seguridad (SECURITY-BASELINE) — compartido

| Campo | Contenido |
|---|---|
| Fecha | Hasta el 11-11-2026 |
| Herramienta | Claude Opus, en el chat de claude.ai (no en Claude Code) |
| Prompt | _Paráfrasis reconstruida; la transcripción no se registró:_ "Definir los controles de seguridad del proyecto alineados con OWASP, con prioridad y forma de verificarlos" |
| Resultado | `docs/security/SECURITY-BASELINE.md`: controles SEC-API, SEC-WEB, SEC-MOB y SEC-AGT, y 13 pruebas de seguridad con nombre |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La sección de agentes (SEC-AGT) obliga a tratar a la propia IA como un riesgo: permisos acotados y sin credenciales de producción en las máquinas de desarrollo |

### IA-03 · Requisitos: glosario, reglas de negocio, RF/RNF, historias y trazabilidad — compartido en parte

| Campo | Contenido |
|---|---|
| Fecha | Hasta el 11-11-2026 |
| Herramienta | Claude Opus, en el chat de claude.ai (no en Claude Code) |
| Prompt | _Paráfrasis reconstruida; la transcripción no se registró:_ "A partir del enunciado y de nuestras historias v1, escribir las reglas de negocio de las 4 variantes y las topologías, los requisitos y las historias con criterios de aceptación, y la trazabilidad" |
| Resultado | `docs/requirements/` completo. Las historias v1 del equipo (28-10-2026) pasaron a `04-HISTORIAS.md` (50 historias en la app) |
| Modificaciones del equipo | Lo que el enunciado no fijaba lo decidió el equipo: D-04, D-08 a D-18 y D-25. Las preguntas al profesor (P-01 a P-13) se resolvieron antes de cerrar las reglas |
| Lecciones | Convertir cada regla ambigua en una decisión con ID evita que la IA "rellene" huecos del enunciado por su cuenta |

### IA-04 · Simulador de referencia — solo app

| Campo | Contenido |
|---|---|
| Fecha | Hasta el 11-11-2026 |
| Herramienta | Claude Opus, en el chat de claude.ai (no en Claude Code) |
| Prompt | _Paráfrasis reconstruida; la transcripción no se registró:_ "Verificar con código cada ejemplo de reglas (tableros antes y después, fórmulas) antes de escribirlo" |
| Resultado | `tools/reference-sim/` (`hexsim.py`, `trisim.py`): simulador en Python de las reglas, usado para comprobar los ejemplos `E-*` |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Es una herramienta de verificación, no código de producción: la implementación del motor en Dart se hace aparte y se prueba con los mismos ejemplos |

### IA-05 · Arquitectura general (ARQ-00 y ARQ-01-APP) — ARQ-00 compartido

| Campo | Contenido |
|---|---|
| Fecha | Hasta el 11-11-2026 |
| Herramienta | Claude Opus, en el chat de claude.ai (no en Claude Code) |
| Prompt | _Paráfrasis reconstruida; la transcripción no se registró:_ "Proponer la arquitectura del sistema y de la app en Clean Architecture, sin decidir el diseño del motor" |
| Resultado | `docs/architecture/ARQ-00-SISTEMA.md` y `ARQ-01-APP-GENERAL.md`, con las propuestas ARQ-S-* y ARQ-A-* |
| Modificaciones del equipo | D-07 (coordenada como parámetro genérico, opción A). Las propuestas D-21 a D-23 siguen abiertas |
| Lecciones | El diseño del motor (Paso 3) se dejó explícitamente fuera para que lo decida el equipo (§7.3) |

### IA-06 · Contexto y prompt para continuar entre conversaciones — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-11 y 12-11-2026 |
| Herramienta | Claude Opus, en el chat de claude.ai (no en Claude Code) |
| Prompt | _Paráfrasis reconstruida; la transcripción no se registró:_ "Prepararme un archivo de contexto y un prompt para retomar la planificación en otra conversación sin perder lo decidido" |
| Resultado | `docs/ai/CONTEXTO-CONVERSACION.md` y `docs/ai/PROMPT-NUEVA-CONVERSACION.md` |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Funcionó: la conversación del 12-11 retomó el trabajo solo con estos dos archivos, `PENDIENTES.md` y el enunciado |

### IA-07 · Revisión de integridad de todos los documentos — compartido

| Campo | Contenido |
|---|---|
| Fecha | 12-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "Hola esta es la continuacion de la conversacion del proyecto el promt para que continues esta en el .md" (con `PROMPT-NUEVA-CONVERSACION.md` y los zips de `docs/` adjuntos). Después: "disculpa ahi te pase el documento, revisa que todos los documentos tengan integridad con los otros y estan hablando el mismo proyecto en el cual dejamos en el punto la conversacion de ayer" (con el enunciado adjunto) |
| Resultado | Chequeo automático de IDs citados, nueva verificación de los 59 ejemplos con el simulador, renderizado de los 17 diagramas Mermaid y corrección de 15 archivos entre los dos repos (detalle en `docs/ai/CONTEXTO-CONVERSACION.md` §4). Hallazgo de fondo: la propuesta D-27 contradecía la letra del enunciado §5.2 |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La revisión encontró errores que la misma IA había introducido en los borradores (ver §4.2). Revisar los documentos contra el enunciado de forma periódica vale la pena |

### IA-08 · Subir la planificación a GitHub (ramas, commits y PR) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con acceso a los repos |
| Prompt | Literal: "OK tu puedes pushear cada cambio a estos repos" (con las URL de los dos repos); "intentalo ahora"; "Ok, pero estas siguiendo la nomeclatura de como tienes que poner commit y PR del documento enunciado?" |
| Resultado | Rama `docs/planning-baseline` en cada repo con 2 commits (la línea base del 11-11 y la revisión del 12-11) y el PR #1 en cada repo |
| Modificaciones del equipo | El dueño de los repos dio acceso a la app de Claude en GitHub después del primer intento, que GitHub rechazó (403) |
| Lecciones | La primera versión de los PR no usaba la plantilla del repo y su título no llevaba ámbito; se corrigió tras la pregunta del usuario (ver §4.2). Como `main` solo admite *squash*, el título del PR es el commit que queda en `main` y tiene que cumplir Conventional Commits |

### IA-09 · Este archivo — compartido

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "si prepara el AI USAGE para los 2 Repositorios" |
| Resultado | `AI_USAGE.md` en la raíz de los dos repos (A-03) |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA no puede registrar lo que no vio: las conversaciones anteriores al 12-11 tienen que completarse con sus transcripciones |

### IA-10 · Paso 3: opciones del motor genérico y patrones del dominio — solo app

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "OK vamos con el paso 3 y dame recomendaciones y propuestas, acuerdate que hay que incluir patrones de diseño en el motor que es el dominio" |
| Resultado | `docs/architecture/ARQ-02-MOTOR.md`: opciones, ventajas, desventajas y recomendación para las 6 preguntas del Paso 3 (D-29 a D-35), 14 patrones GoF ubicados en el dominio con el problema que resuelve cada uno, y esbozos en Dart. `tools/reference-sim/engine_model.py`: modelo en Python que comprueba la lógica de deshacer y de fases contra E-HF-3, E-HM-7 y RN-COM-21, 24 y 60 a 63 |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12); D-29 a D-35 se cerraron después (IA-12) |
| Lecciones | La IA propone y el equipo decide (§7.3): ninguna opción queda cerrada en el documento. En su propia revisión, la IA encontró que el primer borrador del despacho necesitaba un cast para el layout y lo corrigió agrupando topología y layout en una entrada del registro. Sin SDK de Dart, los esbozos no se pudieron compilar: se validan en el *spike* de TEC-01 |

### IA-11 · Explicación del motor y mejora de los eventos — solo app

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "Como lo estoy viendo, las recomendaciones me parecen buenas, pero necesito que me expliques mejor cada cosa por que siento que va a delay en el motor y los eventos de dominio el delay quizas". Después: "Con convence las recomendaciones mas la mejora de los eventos, los tiempos de evidencia si quieres dejalos afuera del documento" |
| Resultado | Medición con el simulador en Python (fuera del documento, a pedido del usuario): la operación más lenta del motor, buscar si alguna pieza de Lines cabe en el peor caso, tardó 0,33 ms, contra 16,7 ms de un cuadro a 60 fps. Mejora de D-32 en `ARQ-02-MOTOR.md` §6: la pantalla recibe los eventos como valor de retorno de `submit` y el `Stream` queda para los oyentes secundarios |
| Modificaciones del equipo | DanielHaro28 aceptó las recomendaciones del Paso 3 con la mejora; falta confirmarlas con el equipo |
| Lecciones | La duda sobre el retraso se resolvió midiendo, no razonando. La espera visible no viene del motor sino de las animaciones, que controla la vista |

### IA-12 · Cierre del Paso 3 y archivo de decisiones por repo — compartido

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "Cierra D-29 a D35, y vamos a reorganizar algo todas las desiciones tomadas hasta ahora a un documento nuevo para cada repositorio, es decir cada repo debe tener su archivo de desiciones, despues haz el merge y vamos con el paso 4" |
| Resultado | D-29 a D-35 cerradas (ARQ-02 pasa a "decidido"). `docs/DECISIONES.md` nuevo en cada repo: 38 decisiones en la app y 15 en la API. Se generaron con un script desde una sola lista, así que las compartidas tienen el mismo texto en los dos. `PENDIENTES.md` queda solo con las abiertas y se actualizaron las referencias de los demás documentos |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | D-35 dejaba sin resolver cómo proteger el Template Method; en lugar de decidirlo, la IA lo separó en una decisión abierta nueva (D-36) con recomendación |

### IA-13 · Cierre de D-21 y D-22 contra el enunciado; D-36 y D-37 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "D21 acepto tu recomendacion mientras cumpla lo que dice en el enunciado de carpetas y arquitectura / D22 acepto tu recomendacion mientras cumpla lo que dice en el enunciado de carpetas y arquitectura / D23 explicame mas / d37 y que pasa si cierro el proceso en segundo plano?" |
| Resultado | Comparación de D-21 y D-22 con el enunciado §3.4, §3.5 y §4. D-21 y D-22 cerradas; en D-22, `infrastructure/` queda solo con adaptadores (capa 3) y la capa 4 se nombra aparte. D-36 cambia de recomendación (sin `package:meta`, porque §3.4 prohíbe dependencias externas en la capa 1). D-37 registrada como abierta, con recomendación |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Revisar una recomendación contra la letra del enunciado puede cambiarla: la de D-36 (del día anterior) contradecía §3.4 |

### IA-14 · Cierre de D-23 y D-37 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 17-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "Me gusta las 2 recomendaciones cierralas modifica los documentos que tengas que modificar y vamos al paso 4" |
| Resultado | D-23 cerrada (contrato en `hexablock-api/docs/contracts/` con copia verificada por CI en la app; ARQ-S-05 y ARQ-B-05). D-37 cerrada: reglas RN-COM-33 a 35 nuevas, RN-COM-32 confirmada, RF-64 pasa a Must, criterio nuevo en NAV-04, puerto `ISavedGameRepository`, tabla `saved_games` en el ADR (rev. 1.9) y término "Partida guardada" en el glosario |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Una pregunta del usuario ("¿qué pasa si cierro la app?") destapó un requisito que faltaba: guardar la partida en curso |

### IA-15 · Paso 4: arquitectura detallada, diagramas y EXTENSIBILITY — compartido

| Campo | Contenido |
|---|---|
| Fecha | 17-11 al 19-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal, en orden: "Explicame todas por que no entiendo algunas"; "D38 es la mejor manera que se puede hacer eso? / D39 que otras maneras tenemos de manejar ese errores / D40 me gusta la recomendacion, pero cofuncionaria lo de la sesion y el registro con todo lo que tenemos / D41 me gusta como esta / D42 sigamos esa propuesta / D43 hazlo en mermaid"; "Ok me gustan las propuestas para D-43 yo puedo instalar la extension y generar los UML" |
| Resultado | D-38 a D-43 cerradas. `ARQ-03-APP-DETALLE.md` y `ARQ-03-API-DETALLE.md`; `docs/diagrams/` en los dos repos (`capas.mmd` en los dos y `extensibilidad.mmd` en la app, con imágenes generadas y revisadas; `clases.puml` en los dos); `docs/EXTENSIBILITY.md` |
| Modificaciones del equipo | El usuario pidió Mermaid para todos los diagramas; la IA advirtió que reabría P-11 (notación UML de plantilla) y el usuario eligió PlantUML para el de clases, generado por él (R-04) |
| Lecciones | La IA no pudo dibujar PlantUML (sin la herramienta ni red para instalarla): los `.puml` quedan sin verificar hasta R-04. El diagrama de extensibilidad necesitó cuatro intentos hasta que Mermaid dejó el motor en el centro. Al aplicar D-39 al backend, la IA precisó su texto: allí la salida uniforme la da el filtro global de NestJS, no un `Result` |

### IA-16 · Paso 5: decisiones de los contratos — compartido

| Campo | Contenido |
|---|---|
| Fecha | 19-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal, en orden: "Ok sube los sube y aprueba los PR que necesites y acuerdate que las deciones van en documentos separados en los repos, y comenzemos el paso 5"; "D19 no entiendo por que nosotros subimos niveles con el endpoint entonces no enitneod eso de verificar / D27La recomendacion / D44 A / D45B / D46 A si sigue convenciones internacionales / D47 recomiendame con el conetxto de todo que tenemos / D48 Que pasaria si son batantes niveles pensando a futuro / D49 Ok me gusta pero lo mismo con lo de arriba que pasa cuando tiene mucho niveles / D50 A" |
| Resultado | PR del Paso 4 fusionados (app #6, api #4). D-27, D-44, D-45, D-46 y D-50 cerradas en el `DECISIONES.md` de cada repo; regla nueva RN-COM-109 (nombre visible único); rutas con `/v1` en los documentos. D-19 explicada otra vez; D-47 recomendada con el contexto; D-48 y D-49 revisadas pensando en miles de niveles; D-51 nueva (errores según RFC 9457) |
| Modificaciones del equipo | El usuario condicionó D-46 a que siga convenciones internacionales y pidió revisar D-48 y D-49 pensando en el crecimiento. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Al buscar las convenciones de D-46, la IA encontró que el formato de errores de D-39 era propio y no el estándar del IETF (RFC 9457), y lo propuso como D-51 en vez de cambiarlo por su cuenta. La pregunta por muchos niveles cambió dos recomendaciones: la lista completa y el envío del progreso completo funcionan con 25 niveles pero no escalan |

### IA-17 · Paso 5: D-48 y D-49 cerradas; revisión de errores contra estándares — compartido

| Campo | Contenido |
|---|---|
| Fecha | 19-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con búsqueda web |
| Prompt | Literal: "D46 vamos a hacer una cosa, necesito que D39 siga formatos internacionales de ISO o otros agentes verificados, tambien pensando en seguridad sobre como mostrar los errores quiero que verifiques eso en todo lo que se a hecho, despues de eso dime una recomendacion tomando esto en cuenta. / D47 ok entiendo, pero no entiendo eso de celda q r si las celdas van a tener otras cosas por juego no? / D48 acepto la recomendacion B / D49 Acepto la recomendacion B" |
| Resultado | D-48 y D-49 cerradas: regla nueva RN-COM-77 (descarga por cambios), RN-COM-86 reescrita (solo lo que cambió), ARQ-S-04, tablas Drift en el ADR y en ARQ-01-APP, `LEVEL.updatedAt` en el modelo del servidor, RF-63, 72, 80 e historias API-03 y LVL-01. Revisión de los 8 lugares que describen errores, contrastada con RFC 9457, 9110, 6750 y 6585, OWASP (ASVS, WSTG, Top 10 2025) y MITRE CWE: 6 cosas ya cumplen y 8 faltan; quedan en D-51 con recomendación |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA verificó cada estándar en su fuente (rfc-editor.org, owasp.org, cwe.mitre.org) antes de citarlo. Aclaró que no existe una norma ISO para el formato de errores HTTP en lugar de inventar una. La revisión encontró una inconsistencia propia: dos estilos de código de error introducidos en pasos distintos |

### IA-18 · Paso 5: contratos y modelos de datos — compartido

| Campo | Contenido |
|---|---|
| Fecha | 19-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con búsqueda web |
| Prompt | Literal: "D39 y D51 vamos con la B, aunque no es un riesgo de seguridad mandar el https? / D47 mientras se cumpla que se guarden cosas distintas para distintos tipos de juegos y vamos con el paso 5" |
| Resultado | D-39 (backend), D-47 y D-51 cerradas y aplicadas en todos los documentos. `docs/contracts/` en la API (copia idéntica en la app): `openapi.yaml` 3.1 con 9 operaciones, 5 JSON Schema, 13 ejemplos compartidos (E-HF-NIVEL, E-COM-2, E-COM-3 y otros) y `check_contracts.py`. `ARQ-04-API-DATOS.md` y `ARQ-04-APP-DATOS.md` con sus diagramas `datos.mmd`. D-52 nueva (política de contraseñas, NIST SP 800-63B rev. 4) |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA verificó en el RFC 9457 la respuesta sobre la URI `https` de `type` antes de contestar. El verificador del contrato pasó a la primera, así que se le hicieron 6 pruebas de mutación (consolidado erróneo, `$ref` roto, 429 sin `Retry-After`, ranking desordenado, pila fuera del tablero, `code` distinto de `type`) y las detectó todas. Al escribir el contrato aparecieron dos huecos que no estaban decididos: la política de contraseñas (se registró como D-52 en vez de inventarla) y dos códigos de conflicto de niveles (`level-exists`, `stale-version`). Se cambió la fecha por una secuencia (`change_seq`) para el cursor, porque dos fechas pueden coincidir |

### IA-19 · Cierre de D-19 y D-52 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 19-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "D19 vamos con la A / D52 acepto tu recomendacion" |
| Resultado | D-19 y D-52 en el `DECISIONES.md` de cada repo. RN-COM-76 pasa a acordada; la política de contraseñas queda en SEC-API-02, en la historia API-01 de los dos repos y en `openapi.yaml` (sin la marca de pendiente). Se corrigió `05-TRAZABILIDAD.md` de los dos repos, que todavía listaba como abiertas decisiones ya cerradas |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Al buscar cada cita de las dos decisiones, la IA encontró una lista de decisiones abiertas desactualizada. Ninguna revisión anterior la había detectado, porque el verificador de IDs solo confirma que un ID existe, no si su estado es el correcto |

### IA-20 · Paso 6: herramientas de niveles y propuestas

| Campo | Contenido |
|---|---|
| Fecha | 19-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "vamos al paso 6" |
| Resultado | `tools/reference-sim/levelkit.py`: resolvedor de Hexa Fit (cuenta soluciones; confirma las 2 de E-HF-NIVEL) y jugador automático de Hexa Sort (voraz y búsqueda en haz) con el xorshift32 comprobado contra E-COM-1. Medición de la dificultad de Sort en 9 combinaciones con 20 semillas cada una. Propuestas D-53 a D-60 en `PENDIENTES.md`, y D-28 precisada |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | Al programar la generación de pilas, la IA encontró que RN-HS-21 (cerrada en D-11) no dice cómo se evita repetir el color del bloque anterior. Las dos formas posibles dan pilas distintas con la misma semilla, lo que rompería el determinismo entre la app y las pruebas. Se propuso como D-60 en vez de elegir en silencio. También se señaló que el enunciado pide niveles "diseñados manualmente", lo que descarta generarlos al azar (D-53) |

### IA-21 · Paso 6: cierre de D-54, D-55, D-57 a D-59 y explicaciones — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con búsqueda web |
| Prompt | Literal: "D53 quisiera un generador de niveles, aunque podemos discutir mas esta opcion dame recomendaciones / D54 Me gusta tu propuesta / D55 me gusta tu propuesta / D56 que es los dobles de pruebas, mocks y todo eso y que me recomiendas / D57 vamos con la A, aunque no consumiera mas de CI o es negible? / D58 vamos con la A / D59 creo que con la C y el equipo puede ajustar, aunque puede quedar a cambio / D60 explicame mas esto / D36 expicame mas esto" |
| Resultado | D-54, D-55, D-57, D-58 y D-59 en el `DECISIONES.md` de cada repo (D-54 y D-55 solo en la app). D-53 reescrita con cuatro opciones para un generador y la recomendación de preguntar al profesor. Explicaciones de dobles de prueba (D-56), de RN-HS-21 con un ejemplo calculado (D-60) y de la protección del Template Method (D-36) |
| Modificaciones del equipo | El usuario eligió C en D-59 en lugar de la recomendación B, aceptando el riesgo y dejando abierto el cambio. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA verificó en GitHub que los repos son públicos y en la documentación de GitHub que los *runners* estándar no gastan minutos en repos públicos, antes de responder sobre el costo del CI. Revisó el enunciado antes de ofrecer composición como alternativa en D-36: el §3.3 pide Template Method "en una clase abstracta", así que esa alternativa no sirve |

### IA-22 · Paso 6: generador, 25 niveles candidatos y estrategia de pruebas — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con búsqueda web |
| Prompt | Literal: "D57 vamos con la recomendacion / D53 D / D56 C, pero esos dobles los escribes tu? / D60 A / D36 B"; y la respuesta "Recomendación" a la pregunta sobre D-28 |
| Resultado | D-28, D-36, D-53, D-56 y D-60 cerradas. `levelgen.py` (generador como herramienta de autor) y `levelcheck.py` (verificador). 25 niveles candidatos en `assets/levels/` con catálogo en `docs/levels/`. Estrategia de pruebas en los dos repos. E-COM-2, E-COM-3, E-HF-1, E-HF-4 y E-HF-NIVEL corregidos. D-61 y P-14 nuevas; R-05 para que el equipo revise los niveles |
| Modificaciones del equipo | Los niveles son **candidatos**: el equipo debe jugarlos, ajustarlos y aprobarlos (R-05), y el profesor debe confirmar que cuentan como "diseñados manualmente" (P-14). @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) Comparar los ejemplos con niveles reales mostró que dos ejemplos ya "verificados" eran imposibles: el script solo comprobaba el orden de los intentos, no que las estrellas fueran coherentes con los umbrales. Se agregó esa comprobación. (2) El verificador de niveles pasó a la primera, así que se probó con 5 roturas a propósito, y las detectó todas. (3) El catálogo y el informe del generador se sacaron de `assets/` porque todo lo que está ahí entra al APK. (4) Al revisar la sincronización apareció un hueco del Paso 5: la API debe conocer los niveles incluidos para revisar la plausibilidad (D-61) |

### IA-23 · Paso 7: revisión del diseño inicial y propuestas del plan — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "P14 Si / R05 lo hacemos cuando tengamos el juego implementado en la apk / D61 Hagamos eso / Sigamos al siguiente paso sabiendo que somos 3 personas en el desarrollo, tambien uno de lo integrante ya hizo un diseño inicial." (con el PDF del diseño adjunto) |
| Resultado | P-14 respondida, R-05 aplazada y D-61 cerrada (copia de los niveles en el *seed* de la API). Revisión de las 59 pantallas del diseño contra las reglas (`docs/design/REVISION-DISENO.md`): qué cumple y 16 diferencias con propuesta. Propuestas D-62 a D-66 para el plan |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA leyó el texto de todas las páginas y miró las más representativas antes de opinar. Separó lo que el diseño hace bien de lo que contradice reglas ya decididas, y dejó cada cambio como propuesta para quien diseñó, sin cambiar el diseño ni las reglas por su cuenta. Encontró también un hueco en las reglas (RN-HL-71 no dice si salir guarda el récord, mientras que Merge sí lo dice) |

### IA-24 · Paso 7: estimación, Definition of Done y tablero — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con búsqueda web |
| Prompt | Literal: "Es una propuesta de diseño para que vallamos visualizando el juego, pero se puede cambiar para acoplar lo definido. / D62 me parece bien, pero cuanto trabajo seria en realidad en horas, mas o menos / D-63 que la base jugable tenga 1 variante / D64 - si cumple con el enunciado y lo que deberia ser un definitions of done / D65 Como es ese tablero? / D66 Ok / D26 Me parece bien / Ya estan los colaboradores en el repositorio / https://github.com/dicpc ella hizo el diseño" |
| Resultado | D-26, D-64 y D-66 cerradas; el PDF del diseño en `docs/design/`; RN-HL-71 precisada; NAV-05 y RF-08 a *Should*; G-01 marcada como hecha. Estimación de horas por área en D-62; D-63 con una sola variante en M1; maqueta del tablero de GitHub Projects mostrada en el chat |
| Modificaciones del equipo | El usuario pidió una sola variante en la base jugable (D-63). @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA verificó que el enunciado no define una Definition of Done y la alineó con la definición del Scrum Guide 2020. Intentó comprobar los colaboradores y la cuenta @dicpc, pero el proxy de la sesión solo permite rutas del repo; lo dijo en vez de darlo por comprobado. La estimación de horas es una aproximación y se recalibra al cerrar M1 |

### IA-25 · Paso 7: Issues, milestones y plan de entrega — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` sobre los dos repos |
| Prompt | Literal: "D-62 me parece bien / D63 Ok / D65 me parece bien"; y las respuestas "Yo puedo tomar el backend y devops, pero toma en cuenta que calquiera de nosotros puede ayudar con lo de otra seccion" y "https://github.com/DavidCR20" |
| Resultado | D-62, D-63 y D-65 cerradas. 16 etiquetas y 4 milestones en cada repo; 86 Issues creados desde `04-HISTORIAS.md` y `PENDIENTES.md`, con responsables, estimación y Definition of Done; historias compartidas enlazadas. Plantillas de Issue y `CODEOWNERS` en los dos repos. `docs/plan/PLAN-ENTREGA.md`. Niveles movidos a `app/assets/levels/` |
| Modificaciones del equipo | El usuario aclaró que cualquiera puede ayudar en otra área; quedó en D-62, en el plan y en cada Issue. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) La IA probó primero en modo de prueba (cuántos Issues, horas por persona y por milestone) y, al ver que M1 tenía 132 h, lo aligeró antes de crear nada. (2) La primera corrida creó solo los Issues de Daniel: GitHub rechaza asignar a quien no aceptó la invitación, y el script buscaba el error en la salida equivocada. Se corrigió consultando antes quién es asignable; la segunda corrida saltó los ya creados, sin duplicados. (3) Al escribir `CODEOWNERS` se vio que los niveles estaban en la raíz y no en `app/assets/`, donde los busca la app |

### IA-26 · Tablero de GitHub Projects (T-02) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con el navegador integrado de la app de escritorio (sesión de GitHub iniciada por el dueño) |
| Prompt | Literal: "ya estoy en la aplicacion de claude ahora que hago para que tu puedas hacerlo y si despues uso mi laptop no habria probremas?" y "intentalo de nuevo, no estaba en la pc"; luego eligió "Agregar Backlog" y los cuatro cambios propuestos (vincular `hexablock-api`, campo Estimación (h), vista Tabla, acceso del equipo) |
| Resultado | Tablero [HexaBlock Suite](https://github.com/users/DanielHaro28/projects/1) completado: columna Backlog por defecto, 46 Issues de M2, M3 y sin milestone en Backlog, campo Estimación (h) con las horas de los 86 Issues (403 h), vistas Tablero y Tabla, proyecto vinculado a los dos repos, @dicpc y @DavidCR20 con escritura. Las plantillas de Issue agregan los Issues nuevos al proyecto (`projects:`) |
| Modificaciones del equipo | El dueño ya había creado el proyecto, las columnas, los workflows y agregado los 86 Issues; la IA revisó eso antes de tocar nada y preguntó por la diferencia con D-65 (faltaba Backlog). @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) El dueño inició sesión en GitHub él mismo; la IA no escribió credenciales. (2) Las horas no se cargaron a mano celda por celda: se usó el mismo pedido que hace la página al editar una celda y se comprobó al final que los 86 valores y los 46 estados coincidían con `issues_created.json`. (3) La IA afirmó primero que el plan solo permitía un filtro de auto-add y lo suplió con `projects:` en las plantillas; al revisar la documentación de GitHub vio que la cuenta Pro permite 5, y agregó el workflow de `hexablock-api` |

### IA-27 · Revisión de organización y seguridad de los documentos — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` y búsquedas en los dos repos |
| Prompt | Literal: "Ok vamos a revisar todos los documentos de los Repos y vamos a ordenar sus contenidos, ponemos donde va cada cosa, que documento esta de adicional cuando podria ir en otro, tambien revisemos en cuanto a seguridad que documentos deberian estar en el repo y cuales no y sus contenidos en cuanto a seguridad." |
| Resultado | Inventario de los dos repos contra lo que el enunciado fija (§3.1, §4, §6.1, §7.2, §8). Búsqueda de secretos, correos, IP, identificadores de AWS y datos personales: no se encontró nada; los metadatos del PDF del diseño están limpios. Nueve decisiones abiertas (D-67 a D-75) con recomendación. Arreglos que no necesitan decisión: `.gitignore` con patrones de secretos en los dos repos, saldo de créditos de AWS quitado de `CONTEXTO-CONVERSACION.md`, fechas y revisiones viejas en `PENDIENTES.md` |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA buscó en los repos con patrones (correos, IP, claves, `arn:aws`, nombres) en vez de leer todo a ojo, y comprobó con el enunciado qué ubicaciones son obligatorias antes de proponer mover algo. Encontró que sus propios scripts de verificación no están en ningún repo (D-72) |

### IA-28 · Reorganización de los documentos (D-02, D-67 a D-75) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` y el navegador integrado de la app de escritorio |
| Prompt | Literal: "Lo del problema, si ya esta registrado en el issue que lo tiene que reemplazar perfecto. de las decisiones acepto todas tus recomendaciones" |
| Resultado | D-02 y D-67 a D-75 cerradas. Las tablas de decisiones de los ARQ pasaron a apuntar a `DECISIONES.md`, que suma las `ARQ-A-*` y `ARQ-B-06`. `ARQ-02-MOTOR.md` empieza con el diseño final en una página y las opciones van en el Anexo A. Se borró ARQ-01-APP §10. `PENDIENTES.md` quedó con D-03, D-20, ARQ-S-02 y ARQ-S-03; las tareas pasaron a Issues (G-01 nuevo, app #83; F-01 a F-10 en T-07) y la hoja de ruta, a `PLAN-ENTREGA.md` §6. Scripts de revisión en `tools/docs-check/` con un workflow `docs-check` en los dos repos. `tools/planning/` para asignar los Issues pendientes. SEC-MOB-07 y el environment `release` en SECURITY-BASELINE; `SECURITY.md` en los dos repos. R-03 ahora incluye cambiar la plantilla del `.gitignore` |
| Modificaciones del equipo | El usuario aceptó todas las recomendaciones. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) Al quitar las tablas de los ARQ, sus IDs (`ARQ-S-*`, `ARQ-A-*`, `ARQ-B-*`) quedaban sin definir; se dejó una tabla corta de "ID → dónde está ahora" y el verificador lo comprueba. (2) ARQ-S-02 y ARQ-S-03 seguían como propuestas: en vez de darlas por cerradas, se pasaron a `PENDIENTES.md` para que el equipo las confirme. (3) El verificador de IDs viejo tomaba el final de `IA-05` como si fuera una tarea `A-*`; se corrigió antes de ponerlo en CI y se probó con roturas a propósito. (4) No se pudo activar *Private vulnerability reporting* desde la sesión (la API respondió 403); lo activa el dueño (G-05) |

### IA-29 · Confirmación de ARQ-S-02 y ARQ-S-03 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "2. confirmalas" |
| Resultado | ARQ-S-02 (el servidor no ejecuta reglas de juego) y ARQ-S-03 (consolidación en Dart y TypeScript con ejemplos compartidos) pasan de `PENDIENTES.md` a `DECISIONES.md` en los dos repos; ARQ-00 §6 apunta allí |
| Modificaciones del equipo | Las confirmó el usuario |
| Lecciones | Ninguna nueva: el contrato ya las daba por hechas, solo faltaba registrarlas |

### IA-30 · Diagramas de clases en varias imágenes (D-76) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai |
| Prompt | Literal: "el puml se ve mal, se exporta mal por que es muy grande, aparte tiene que ser un diseño asi, no le prestes atencion a los colores" (con la imagen de un diagrama de ejemplo: cajas de tres partes, «interface», flecha punteada para implementar y sólida para usar), "Entiendo la 1 seria la mejor opcion, pero como haria la comunicacion entre capas? si van a estar en 4 diagramas?" y "hazlo" |
| Resultado | La app pasa de un diagrama de 122 clases a 4 (general de 28, motor de 41, variantes de 37, aplicación y adaptadores de 38); la API, de uno de 68 a 2 (general de 32, dominio y casos de uso de 43). El general muestra las 4 capas y sus interfaces; en los de detalle, las interfaces del borde aparecen solo con su nombre («motor», «puerto»). D-76 en `DECISIONES.md`; R-04 actualizada |
| Modificaciones del equipo | El usuario eligió la opción de un general más diagramas de detalle y el estilo del ejemplo. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) PlantUML recorta las imágenes de más de 4096 px, por eso el diagrama grande se exportaba cortado. (2) En la sesión no hay PlantUML: la IA no pudo dibujar los `.puml`. Revisó con un script que cada clase de una relación esté declarada y que las llaves cierren, y usó solo construcciones que ya funcionaban en el diagrama anterior; el dibujo lo valida el equipo al exportar (R-04) |

### IA-31 · Nuevo reparto de responsabilidades (D-77) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "Ok vamos a cambiar responsabilidades, yo me voy a encargar de todo el motor y despliegue, la API y frontend para los demas, pero no asignes nada a ellos, lo voy a discutir quien quiere hacer que, pero yo voy a hablar con ellos, solo asigname todo lo del despliegue y motor a mi"; después eligió "Motor y topologías" y quitarse los Issues de API y frontend |
| Resultado | D-77 cerrada y D-78 abierta. @DanielHaro28 asignado a TEC-01, TEC-02, TEC-06, TEC-07, TEC-08 y T-03 (además del despliegue, que ya tenía); quitado de los 17 Issues de API, frontend y Hexa Merge. Los Issues de los demás dicen "por definir" y no se asignaron a nadie; `tools/planning/issues_created.json` ya no los asigna. `PLAN-ENTREGA.md` §1 y §5 y `CODEOWNERS` actualizados |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | La IA preguntó qué entraba en "todo el motor" antes de reasignar, porque la etiqueta `area:engine` también incluía casos de uso y progreso de la app. Vio que el script de G-01 habría vuelto a asignar el reparto viejo, y lo corrigió |

### IA-32 · Solo Claude Code (D-87) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "vi que mencionan cline, no lo voy a utilizar solo claude code" |
| Resultado | D-87: Cline sale de ADR-001 §2.6 (rev. 2.0), de SECURITY §6 (SEC-AGT-05, §6.1 y §6.2), de las plantillas de PR y de la tabla de herramientas de `AI_USAGE.md` |
| Modificaciones del equipo | Lo decidió el usuario |
| Lecciones | La IA buscó en los dos repos todas las menciones antes de cambiar nada, para que los documentos compartidos quedaran iguales |

### IA-33 · Paso 8: configuración de Claude Code (D-79 a D-86) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` y la documentación oficial de Claude Code (memory, permissions, hooks, sub-agents, skills, sandboxing) |
| Prompt | Literal: "Empieza el paso 8, aqui yo no tengo muchos conocimientos del claude.md asi que me vas a tener que explica rtodo"; luego "D-79 A / D80 A / D81 A / D82 A / D83 A / D84 recomiendame skill para este proyecto / D85 A si no gasta tantos tokens / D86 A, que es un MCP y cual funcionaria en este proyecto" y "D85 OK / D84 me gustan esos skills y skills creados por la comunidad? / D86 B" |
| Resultado | En los dos repos: `CLAUDE.md`, `.claude/rules/`, `.claude/settings.json`, hooks en Node (`protect-files`, `guard-git`, `format-file`), subagentes `architecture-reviewer` y `security-reviewer`, y skills (`/implement-story`, `/ai-usage`, `/paired-change`; en la app también `/rule-change` y `/new-variant`). En la app, `.mcp.json` con el servidor MCP de Dart y Flutter. `docs/ai/APPROVED-TOOLS.md` (compartido, A-04). SECURITY §6.1 y §6.2 y ADR-001 §2.6 apuntan a la configuración real. Se borraron `CONTEXTO-CONVERSACION.md` y `PROMPT-NUEVA-CONVERSACION.md` (D-70). D-88 (skills de terceros) queda abierta |
| Modificaciones del equipo | El usuario aceptó las recomendaciones y pidió la explicación de cada pieza; eligió el MCP de Dart y Flutter después de ver los candidatos. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) La IA revisó la documentación actual antes de escribir: descubrió que el *sandbox* no funciona en Windows nativo y que las reglas sobre comandos se pueden eludir, y lo dejó escrito en SECURITY §6.1. (2) Recomendó primero "ningún MCP" sin haber mirado los candidatos; al revisarlos cambió la recomendación y lo dijo. (3) Los hooks se probaron con entradas simuladas (rutas de Windows, `.env.example`, `push` a `main`) antes de subirlos; dentro de Claude Code los prueba el equipo al instalarlo. (4) Al revisar la instalación en Windows vio que Claude Code puede usar PowerShell en lugar de Bash, y agregó las reglas gemelas `PowerShell(...)` y el mismo hook de git |

### IA-34 · Cierre de D-88 (skills de terceros) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "D88 A" |
| Resultado | D-88 cerrada: solo skills oficiales de Flutter y Dart, revisadas una por una y copiadas en una versión fija. `docs/ai/APPROVED-TOOLS.md` (compartido) explica el procedimiento; T-03 tiene la tarea de revisarlas |
| Modificaciones del equipo | Lo decidió el usuario |
| Lecciones | Ninguna nueva |

### IA-35 · Cierre de D-03; D-20 para TEC-07 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "D03 A / D20 Recomendacion / M0 vamos a eso" |
| Resultado | D-03 cerrada (409 `email-taken`, riesgo aceptado y mitigado); SECURITY §3, API-01, REVISION-DISENO y la trazabilidad de la API actualizadas. D-20 sigue abierta con fecha "al empezar TEC-07" |
| Modificaciones del equipo | Lo decidió el usuario |
| Lecciones | Ninguna nueva |

### IA-36 · R-03: .gitignore de la app

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "D03 A / D20 Recomendacion / M0 vamos a eso" (R-03 es requisito de T-03) |
| Resultado | El `.gitignore` era la plantilla del repo de Flutter (ignoraba `*.lock`); se reemplazó por la plantilla de app de `flutter create`, adaptada a `app/` y `packages/`, conservando las reglas de secretos |
| Modificaciones del equipo | Ninguna todavía |
| Lecciones | Ninguna nueva |

### IA-37 · T-03: esqueleto del workspace y skills oficiales — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "D03 A / D20 Recomendacion / M0 vamos a eso" |
| Resultado | Workspace de pub con `hexa_engine`, `hexa_topologies`, `hexa_variants`, `hexa_application`, `hexa_test_support` y `app/`; `analysis_options.yaml` estricto sin paquetes de terceros; proyecto Android generado con `flutter create` en el CI (Flutter 3.50.0) y `pubspec.lock`. Revisión de las 25 skills oficiales: 8 copiadas con su commit y licencia, 17 descartadas con el motivo en APPROVED-TOOLS (D-88). Una prueba de *widget* mínima escrita por Claude |
| Modificaciones del equipo | @DanielHaro28 revisó la prueba de *widget* escrita por Claude (D-59). Pendiente: confirmar el `applicationId` `io.github.danielharo28.hexablock_app` antes del primer release |
| Lecciones | Desde Flutter 3.47 `package:flutter/material.dart` está obsoleto (Material pasó al paquete `material_ui`); el análisis estricto lo detectó en el CI. El esqueleto usa solo `widgets.dart` |

### IA-38 · TEC-04 (app): CI y release firmado

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "D03 A / D20 Recomendacion / M0 vamos a eso" |
| Resultado | `ci.yml` (título del PR en Conventional Commits, `pub get --enforce-lockfile`, formato con el diff en el log, análisis, arquitectura, pruebas con cobertura, puerta de cobertura, ejemplos `E-*` y APK de depuración) y `release.yml` (tag `v*` sobre `main`, keystore del environment `release`, APK ofuscado y firmado, verificación de que no es la clave de depuración, GitHub Release con SHA-256). Scripts en `tool/`: `check_architecture.dart`, `coverage_gate.dart`, `check_examples_covered.dart` y la lista `examples_pending.txt`. Verificados en el CI con violaciones a propósito (motor con `hexa-lines` y `DateTime.now`, `playTurn` en una variante, `ILogger` en un caso de uso, cobertura de 25 %, ejemplo probado aún en la lista) y luego revertidas |
| Modificaciones del equipo | Pendiente: crear el keystore y los 4 secretos del environment `release`, y exigir el check `ci` en el ruleset (G-10) |
| Lecciones | Flutter 3.50 agrega por su cuenta `analyzer: exclude: android/**` al `analysis_options.yaml` de la app; si no está en el repo, el paso de formato ve un cambio. Probar los scripts de CI con violaciones a propósito encontró que el control de cobertura funciona también en paquetes Dart puros con `flutter test --coverage` |

### IA-39 · R-01 y D-89: versiones exactas y Prisma ORM 7 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "Prisma 7.10" (respuesta a la decisión sobre Prisma 7 u 8 que propuso Claude) |
| Resultado | D-89 cerrada (Prisma ORM 7, 7.10.1) en los dos registros y en ADR-001 §2.2 (rev. 2.1). Tablas de versiones exactas en los dos README: Flutter 3.50.0 y Dart 3.14.0 (vistas en el CI), Node 26 LTS, NestJS 12.5.0, Prisma 7.10.1 y PostgreSQL 18.7 (buscadas en la web el 20-11) |
| Modificaciones del equipo | Lo decidió el usuario |
| Lecciones | Ninguna nueva |

### IA-40 · CI: APK de depuración más rápido

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "esa prueba en el Ci de apk tarda mucho no hay forma de ponerla mas rapido" y luego "la 1 y 2 me parece bien me da miedo que ese en cache" |
| Resultado | El job `apk` del CI solo arma el APK si el PR cambia `app/android/`, `app/pubspec.yaml`, `pubspec.lock` o los workflows (siempre en `main`); si no, pasa en segundos para que el check obligatorio no quede esperando. Caché de Gradle solo en ese job; `release.yml` no usa caché |
| Modificaciones del equipo | Lo eligió el usuario (opciones 1 y 2 de las que propuso Claude) |
| Lecciones | Los runners estándar son gratis en repos públicos (D-57), así que el costo real del job era el tiempo de espera, no minutos |

### IA-41 · La API se asigna a @DavidCR20 (D-78, parcial)

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "asignale API a david" |
| Resultado | Los 8 Issues sin responsable de `hexablock-api` (T-04, API-01 a API-04, LVL-01, LVL-02 y TEC-05, 49 h) asignados a @DavidCR20 y con su línea de responsable actualizada; PLAN-ENTREGA §1 y sus filas, PENDIENTES (D-78 sigue abierta para el frontend) y `tools/planning/issues_created.json` |
| Modificaciones del equipo | Lo decidió el usuario |
| Lecciones | Ninguna nueva |

### IA-42 · La interfaz se asigna a @dicpc (D-78, parcial)

| Campo | Contenido |
|---|---|
| Fecha | 20-11-2026 |
| Herramienta | Claude Opus 5.5 (`claude-opus-5-5`) en claude.ai, con `gh` |
| Prompt | Literal: "asigna UI a diana" |
| Resultado | Los 14 Issues de la app con `area:ui` y sin responsable (NAV-01 a NAV-08, PRG-01, PRG-02, API-01 y API-02 de la app, T-05 y TEC-09; 76 h) asignados a @dicpc, con su línea de responsable actualizada; PLAN-ENTREGA §1 y sus filas, PENDIENTES (D-78 sigue abierta para las variantes, los casos de uso y el progreso) y `tools/planning/issues_created.json` |
| Modificaciones del equipo | Lo decidió el usuario |
| Lecciones | Ninguna nueva |

### IA-43 · Motor genérico: tablero, topología y formas (TEC-01, PR 1 de 5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 21-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `architecture-reviewer` |
| Prompt | Literal: "Implementa el PR 1 del plan del motor (TEC-01 #64)" y "tambien me vas a explicar que hace cada archivo, clase y otras cosas que pongas, que recibe de donde y todo lo necesario para saber que estas implementando"; después, "ok, B y dejar la colocación fuera, empieza" |
| Resultado | Issue #64, rama `feat/tec-01-board-topology`. En `packages/hexa_engine/lib/src/board/`: `Coord`, `Axis`, `Direction`, `Rotation`, `ShapeSpec`, `Shape` (Composite), `GridTopology` (normalizar, rotar, orientaciones, rayos y Visitor escritos una vez), `TopologyVisitor` y `Board` inmutable (Bridge). Dobles `FakeCoord`, `FakeTopology` y `FakeCell` en `hexa_test_support`. 56 pruebas, cobertura del dominio de 94,5 %. Documentos: D-90, D-91 y D-92 en `DECISIONES.md` (D-92 propuesta por la revisión de arquitectura y cerrada por el usuario con la opción A), avance del *spike* en ARQ-02, EXTENSIBILITY §4 y trazabilidad de RF-10 |
| Modificaciones del equipo | El usuario eligió que una coordenada fuera del tablero lance un error (opción B, D-91) y dejar la colocación en un ancla fuera del PR. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) Claude dijo que Python no estaba instalado: solo probó `python` y `python3`, que en Windows son accesos de Microsoft Store; el usuario lo corrigió y funciona con `py`. (2) El esbozo de ARQ-02 §4.3 daba por hecho que `Coord` obligaría a implementar `==`; al compilarlo se vio que Dart no lo exige, y quedó documentado. (3) La revisión de arquitectura encontró una igualdad de tableros que fallaba con dos instancias de la misma topología y la pregunta de las anclas en triángulos (D-92) |

### IA-44 · Topología hexagonal intercambiable y colocación en un ancla (TEC-06, PR 2 de 5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 21-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `architecture-reviewer` |
| Prompt | Paráfrasis fiel del pedido: implementar el PR 2 del plan del motor (TEC-06 #67, rama `feat/tec-06-hex-topology`, `Closes #67`) después de comprobar que el PR #100 estaba fusionado: `HexCoord` y `HexTopology` (RN-HEX-01 a 08) con solo las primitivas de D-90, el `typedef` `HexBoard<TCell>`, la prueba de E-HEX-1, la prueba de contrato común `checkTopologyContract` en `hexa_test_support`, `GridTopology.place` según D-92 y la sección de restricciones de tipo del README; plan primero, pruebas primero, revisión de arquitectura, `AI_USAGE.md` y PR con la plantilla. Después, literal: "Cual es ese mal codificacion, y cada commit no deberia ser un PR_?" y "ok, sigue con tus recomendaciones y place en este PR" |
| Resultado | Issue #67, rama `feat/tec-06-hex-topology`. En `packages/hexa_topologies/lib/src/hex/`: `HexCoord` (con `distanceTo`, RN-HEX-07), `HexTopology` y `HexBoard`. En `hexa_engine`: `GridTopology.place` (D-92). En `hexa_test_support`: `checkTopologyContract` (ahora depende de `package:test`) y `FakeCheckeredTopology` (dos tipos de celda y dos giros básicos). 102 pruebas en `hexa_engine` y 77 en `hexa_topologies`; cobertura de 97 % en `hexa_engine` y 100 % en `hexa_topologies`. Documentos: sección *Generic engine* del README (RNF-05), EXTENSIBILITY §4, ARQ-02 §3.1 y §4.3, `clases-motor.puml` y trazabilidad de RF-10 y E-HEX-1 |
| Modificaciones del equipo | El usuario aceptó las dos recomendaciones del plan (la distancia como `HexCoord.distanceTo` y el doble a cuadros para probar el `null` de `place`) y pidió dejar `place` en este PR. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) Al leer el código se encontró un `§` mal codificado (`Â§`) que había entrado con IA-43. (2) Para comprobar que la prueba de contrato sirve, se rompió `HexTopology` a propósito de dos maneras (sentidos invertidos en un eje y orden de vecinas distinto según la celda) y el contrato falló en las dos. (3) La revisión de arquitectura encontró que el contrato no relacionaba las vecinas con `step`, que el doble a cuadros no tenía un giro que cambiara el tipo de celda (como en triángulos) y que `FakeTopology.step` aceptaba direcciones de otra topología con el mismo `id`; se corrigió con pruebas. (4) Límites del entorno: OneDrive bloqueó `build/` de `hexa_engine` y `flutter test --coverage` falló ahí, así que la cobertura del motor se midió con `dart test --coverage`; `check_ids.py` no se pudo correr completo porque `hexablock-api` no está clonado en esta máquina, y lo verifica el CI |

### IA-45 · Motor genérico: ciclo de turno, fases, eventos y motor (TEC-01, PR 3 de 5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 21-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `architecture-reviewer` |
| Prompt | Paráfrasis fiel del pedido: implementar el PR 3 del plan del motor (rama `feat/tec-01-turn-cycle`, `Refs #64`) después de comprobar el estado de los PR y de `dart`: `GameState`, `GameRules` como Template Method (`playTurn` fijo, D-36), `TurnResult`, `Step`, `GameOutcome`, `GamePhase` (5 fases), `GameEvent`, `MoveResult`, `GameEngine` con *streams* síncrono y asíncrono y `FakeRules`; leer ARQ-02, RN-COM-20 a 25 y 31, y D-36 y D-90 a D-92; proponer opciones con recomendación para lo no decidido y esperar la respuesta; pruebas primero, revisión de arquitectura, `AI_USAGE.md` y PR con la plantilla. Respuestas del usuario, literales: "Explicame bien cada opcion y dime por que una es mejor que otra y si sige las reglas del enunciado y reglas escritas.", "1. A 2. A, que pasaria con esos 2 eventos por fase que ignora generan carga en el sistema? 3. Dame una mejor Opcion por que veo que si mas adelante intento agregar una variantes con otro motivo propopio no serviria.", "Ok me gusta la opcion C, como hacemos para mitigar las desventajas?" y "Me gusta, arranca" |
| Resultado | Issue #64, rama `feat/tec-01-turn-cycle`. En `packages/hexa_engine/lib/src/game/`: `GameState`, `GameOutcome`, `GamePhase` y sus 5 fases, `RejectionReason` con `InvalidMove` y `NotAcceptingMoves`, `GameEvent` con `PhaseChanged`, `ScoreChanged` y `MoveRejected`, `Step` y `TurnResult`, `IGameRules` y `GameRules` (Template Method con `rejectionOf`), `MoveResult` y `GameEngine` (dos *streams*, protección contra la reentrada y vuelta atrás si las reglas fallan). En `hexa_test_support`: `FakeRules`, `FakeState`, `FakeMove`, `FakeEvent` y `CellOccupied`. 161 pruebas en `hexa_engine` (60 nuevas); cobertura del dominio de 98,4 %. Decisiones D-93 a D-95 cerradas y D-96 abierta. Documentos: ARQ-02 (primera página, §2, §4.3, §6, §8, §9.6 y §12), `EXTENSIBILITY.md` §2, README (restricciones de tipo), `clases-motor.puml`, `clases.puml` y trazabilidad de RF-05, RF-10 y RF-12 |
| Modificaciones del equipo | El usuario eligió las opciones A de D-93 y D-94. En D-95 rechazó la recomendación inicial (un `enum`), porque no servía para una variante nueva con motivos propios, y pidió una opción mejor (la jerarquía abierta) y cómo mitigar sus desventajas (nombre `rejectionOf`, ayudante `isValid`, constructor privado de `NotAcceptingMoves`). @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) La primera recomendación de D-95 (un `enum`) no consideraba la extensibilidad; la detectó el usuario. (2) La revisión de arquitectura encontró que `close()` llamado desde un oyente síncrono cortaba un turno a la mitad, que faltaba explicar por qué `TState` no tiene restricción en los tipos de resultado, que ARQ-02 §9.6 citaba una prueba de D-36 que no existe y que había cuatro nombres de prueba sin `_when_`; todo se corrigió, con una prueba para `close()`. (3) También encontró una contradicción del diseño: el decorador de reglas de ARQ-02 §9.2 tendría que declarar `playTurn`, que D-36 prohíbe; quedó abierta como D-96 para el equipo. (4) Límites del entorno: VS Code heredó un PATH antiguo, así que `dart` y el servidor MCP de Dart no estaban disponibles; se usó la ruta del SDK en cada comando |

### IA-46 · Cierre de D-96: decoradores de reglas sobre `GameRules` — solo app

| Campo | Contenido |
|---|---|
| Fecha | 21-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: cerrar D-96 (abierta en IA-45) con la opción A que eligió el usuario y alinear los documentos. Lo redactó una sesión anterior, que dejó los cambios sin commit en la rama de #102; esta sesión los pasó a una rama propia. Pedido literal de esta sesión: "ya esta el PR y la desicion de D96" |
| Resultado | Issue #64, rama `docs/d-96-rule-decorators`. D-96 pasa de `PENDIENTES.md` a `DECISIONES.md`. ARQ-02 §9.2, §9.6 (esbozo de `MoveLimitRulesDecorator`), §10 y §12, `EXTENSIBILITY.md` §3 y el comentario de `GameRules` describen que un decorador extiende `GameRules`, delega cada paso y nunca declara `playTurn` |
| Modificaciones del equipo | El usuario eligió la opción A recomendada en IA-45 |
| Lecciones | (1) Los cambios del cierre quedaron sin commit en la rama de #102, que se integró sin ellos; se detectó al revisar `git status` antes de seguir. (2) Al compilar y correr el esbozo de §9.6 contra `FakeRules` se vio que devolvía derrota cuando el último movimiento permitido también ganaba, contra RN-COM-23; se corrigió para que respete la victoria de las reglas envueltas, y la corrección también se comprobó corriéndola |

### IA-47 · Motor genérico: generador, reloj y estrategias (TEC-01, PR 4 de 5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 21-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `architecture-reviewer` |
| Prompt | Paráfrasis fiel del pedido: implementar el PR 4 del plan del motor (rama `feat/tec-01-strategies`, `Refs #64`) después de comprobar el estado de los PR, de `dart`, del MCP de Dart y de la identidad de git: `IPieceSource<TPiece>`, `IScoringPolicy<TState>` e `IProgressModel` (Strategy, D-35); `Xorshift32` según RN-COM-40 a 45, con el estado del generador como valor inmutable dentro del estado de la partida (RN-COM-42) y la prueba de E-COM-1 (sin E-COM-2 ni E-COM-3); `IMonotonicClock` y `FakeClock`; nada de `Random()` ni `DateTime.now()` en el dominio; dejar fuera lo del PR 5. Leer ARQ-02, RN-COM-40 a 45 y 50 a 52 y D-14, D-31, D-33, D-35 y D-93 a D-96; si una firma no está decidida, proponer opciones explicadas y esperar; pruebas primero, revisión de arquitectura, `AI_USAGE.md` y PR con la plantilla. Respuestas del usuario, literales: "acepto las recomendaciones y sigue", "Traeme las nuevas deciciones" y "Acepto las recomendaciones" |
| Resultado | Issue #64, rama `feat/tec-01-strategies`. En `packages/hexa_engine/lib/src/`: `random/xorshift32.dart` (`next`, `nextInt`, `chance`, semilla 0 → `0x9E3779B9` como `tools/reference-sim`, semilla fuera de 32 bits → error), `time/monotonic_clock.dart` y `strategy/` (`IPieceSource`, `IScoringPolicy<TState, TEvent>` e `IProgressModel<TAttempt>`). En `hexa_test_support`: `FakeClock`, `FakePieceSource`, `FakeScoring`, `FakeAttempt` y `FakeProgressModel`, y su primera carpeta `test/`. 188 pruebas en `hexa_engine` (27 nuevas) y 4 en `hexa_test_support`; cobertura del dominio de 98 %. E-COM-1 sale de `tool/examples_pending.txt`. Decisiones D-97 a D-101 cerradas (D-100 y D-101 salieron de la revisión de arquitectura). Documentos: ARQ-02 (primera página, §2, §4.2, §4.3, §9.2, §9.3, §9.7 nueva y §12), `EXTENSIBILITY.md`, README (restricciones de tipo), TEC-01, trazabilidad, `ESTRATEGIA-PRUEBAS.md` §4 y las fuentes de `clases-motor.puml`, `clases-variantes.puml`, `extensibilidad.mmd` y `capas.mmd` |
| Modificaciones del equipo | El usuario aceptó las recomendaciones: B en la fuente de piezas, B en la puntuación y A en el progreso, y después A en D-100 (`VariantFamily` solo con `createRules` y `createSession`, sin `TPiece`) y A en D-101 (un multiplicador con fracciones envuelve solo la política de un paso). @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) El esbozo de `IPieceSource` del diagrama de clases (la fuente guarda su generador) no servía para Hexa Merge, que saca la celda y el valor del mismo generador (RN-HM-21); se vio al recorrer cómo usaría la firma cada variante antes de proponer las opciones. (2) Claude escribió en el comentario de `Xorshift32` que ninguna otra semilla llegaba al estado de la semilla 0, lo que es falso (la semilla `0x9E3779B9` llega); lo corrigió antes del commit. (3) La revisión de arquitectura encontró el nombre de una variante en un comentario del motor (el CI no lo detecta porque ignora los comentarios), un esbozo de §9.7 que aplicaba la racha de Lines dentro de la política y contradecía el decorador de §9.2, `group` con reglas que las pruebas no comprobaban, dos pruebas que comprobaban dos cosas y el redondeo por paso de un multiplicador que abarque varios pasos (D-101). (4) Límites del entorno: no hay ninguna herramienta aprobada para exportar los diagramas, así que `extensibilidad.png` queda desactualizada hasta que alguien la exporte |

### IA-48 · Motor genérico: deshacer, cronómetro y sesión (TEC-01, PR 5 de 5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 22-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `architecture-reviewer` |
| Prompt | Paráfrasis fiel del pedido: implementar el PR 5 del plan del motor (rama `feat/tec-01-session`) después de comprobar que #104 estaba integrado, el estado de `git`, `dart`, el MCP de Dart y la identidad de git: `Restorable`, `UndoableEngine`, `MoveCommand` y `UndoHistory` con `limit` y `allowsRedo` (D-31); en el motor, `restore`, `StateRestored` y `committedTurns`, y `allowsUndo` en las fases; las capacidades `IUndoable`, `ITimed`, `IRandomSeeded` e `ILevelBased` (D-33); `ActiveTimer` con `IMonotonicClock` y `FakeClock`, sin esperas reales (RN-COM-52); `GameSession` con solo las capacidades que tenga; pruebas de RN-COM-52 y 60 a 63, y de que deshacer restaura el generador con un estado de prueba que lleve un `Xorshift32`, usando `engine_model.py` como referencia, sin quitar E-HF-3 ni E-HM-7 de los pendientes. Fuera: `VariantFamily`, casos de uso, codec, E-COM-2 y E-COM-3. Proponer opciones explicadas para lo no decidido y esperar; pruebas primero, revisión de arquitectura, `AI_USAGE.md`, PR con la plantilla y comparar los criterios de TEC-01 antes de decidir entre `Closes #64` y `Refs #64`. Respuestas del usuario, literales: "D102 B / D103 B / D104 A / D105 A / D106 A + A", "Ok explicame D107", "Eligo la B ve que se consideren las desventajas bien", "si no sabe que movimiento fue como llevamos la cuenta que en movimiento esta para el ranking?" y "vamos con la A" |
| Resultado | Issue #64, rama `feat/tec-01-session`. En `packages/hexa_engine/lib/src/`: `allowsUndo` y `countsActiveTime` en `GamePhase`; `StateRestored`; `GameEngine.restore` y `committedTurns`; `undo/` (`Restorable`, `UndoableEngine`, `MoveCommand`, `UndoHistory` con `carryOver`, y `UndoSnapshot`, para guardar y continuar el historial); `session/` (las cuatro capacidades y `GameSession`); `time/` (`TimedEngine` y `ActiveTimer`). En `hexa_test_support`: `FakeSeededState` y `FakeSeededRules`. 260 pruebas en `hexa_engine` (72 nuevas). Decisiones D-102 a D-107 y D-109 cerradas (D-107, guardar el historial de deshacer, salió de la revisión de arquitectura; D-109, conservar la cuenta de movimientos de Fit al deshacer, de una pregunta del usuario; D-108, la región de AWS, es de IA-49). Documentos: ARQ-02 (primera página, §5 a §8 y §12), ARQ-04 §8, `clases-motor.puml`, RN-COM-52, trazabilidad de RF-05, RF-10, RF-33, RF-53 y RF-64 y `ESTRATEGIA-PRUEBAS.md` |
| Modificaciones del equipo | El usuario aceptó las recomendaciones: B en D-102 (`restore` mantiene la fase y exige `allowsUndo`), B en D-103 (`StateRestored` y después `ScoreChanged`), A en D-104 (`levelId`), A en D-105 (`Duration`) y A + A en D-106 (tiempo calculado al leerlo; la fase dice si corre). En D-107 pidió que se explicara a fondo, eligió B (guardar solo la línea de estados) y pidió que se trataran bien sus desventajas: cada una quedó con su mitigación en D-107 y, donde se puede, con una prueba. Después preguntó cómo se cuentan los movimientos para el ranking si un turno restaurado no sabe qué movimiento fue; eso destapó que restaurar el estado entero bajaba la cuenta de Fit, contra RN-HF-61, y eligió A en D-109 (`carryOver`). @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) La revisión de arquitectura encontró que `UndoHistory` sacaba el turno del historial antes de restaurar, así que lo perdía si `restore` lanzaba un error (por ejemplo, llamado desde un oyente síncrono); se agregaron dos pruebas que fallaban y se corrigió. (2) También encontró un `levelId` de ejemplo con el nombre de una variante en un comentario del motor (el CI no revisa comentarios), `StateRestored` ausente del esbozo de ARQ-02 §6 y dos pruebas en un `group` que no comprobaban (RN-COM-60, D-102); todo se corrigió. (3) La revisión señaló que el historial de deshacer no se puede guardar (RN-COM-33, D-37); quedó como D-107. Claude recomendó primero guardar los comandos completos (A) y, al analizarlo para el usuario, vio que eso obligaba a cada variante con deshacer a escribir un codec de movimientos; cambió la recomendación a B y lo dijo. (4) La pregunta del usuario sobre la cuenta de movimientos encontró un conflicto entre RN-COM-61 (deshacer restaura todo, contadores incluidos) y RN-HF-61 (en Fit deshacer no resta movimientos) que el diseño de D-31 y el modelo de `engine_model.py` no habían visto; se resolvió con D-109. Una segunda revisión de arquitectura encontró que la prueba de rehacer con `carryOver` pasaba igual sin él (el estado de destino ya tenía la misma cuenta) y que la del *snapshot* tampoco distinguía nada; se reescribieron y se comprobó con una mutación del código que la de rehacer ahora falla si rehacer no aplica `carryOver`. También pidió dos pruebas más de la carga, poner al día el esbozo de ARQ-02 §5 y aclarar que `engine_model.py` no cubre D-107 ni D-109. (5) Límites del entorno: dos comandos de Bash con un *heredoc* largo fallaron sin aplicar nada, así que las ediciones grandes se hicieron con scripts en el directorio temporal; a mitad de la sesión el repositorio quedó en otra rama (`docs/aws-region`) con cambios ajenos sin commit, así que se siguió en un *worktree* aparte para no tocarlos |

### IA-49 · Plan del setup de AWS y región `us-east-2` (D-108) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 22-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); un subagente para leer la documentación de AWS |
| Prompt | Literal: "Voy a hacer el setup de AWS hazme el plan y que tengo que hacer paso a paso". Después, capturas de la consola ("estoy usando el new experience de AWS"), la región asignada y "acepto la recomendacion" |
| Resultado | Plan paso a paso de W-01 a W-06, TEC-10 y A-02, a partir de ADR-001 §2.3, SECURITY-BASELINE y los Issues. Rama `docs/aws-region` en los dos repos: D-108 en los dos `DECISIONES.md`, ADR-001 §2.3 (rev. 2.2) y el título de W-03 en `PLAN-ENTREGA.md` |
| Modificaciones del equipo | El usuario aceptó la opción recomendada: usar la región asignada, sin activar las *advanced features* |
| Lecciones | (1) El primer plan suponía la consola clásica (elegir `us-east-1`, usuario root y usuarios IAM). La experiencia nueva de AWS asigna la región y usa AWS Builder ID. Se detectó por la captura del usuario y se verificó en la documentación de AWS. (2) El agente no ejecuta `aws` ni `ssh` y no recibe claves (SEC-AGT-03), así que los pasos en la consola los hace una persona. (3) DuckDNS apunta el subdominio nuevo a la IP de quien lo crea, y hay que cambiarla mientras no exista la instancia |

### IA-50 · Revisión de los PR del motor y cómo se guarda y continúa una partida (TEC-01) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 22-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `architecture-reviewer` |
| Prompt | Literal: "quiero que veas todos los cambios que sean hecho hoy y revises uno por uno, sabiendo el contexto general del juego, revises si no se escapo nada haciendo cada PR si falto algo o si algo va a fallar por algun mala definicion [...] dime lo que encuentres y no hagas cambios". Después: "Dime soluciones para esto", "Acepto tus recomendaciones, hazlo, mientras no rompa las reglas de arquitectura", una pregunta sobre si repetir líneas en la fábrica viola ISP y "vamos con al B" |
| Resultado | Revisión de #100 a #106 contra las reglas comunes, el Anexo A y las reglas de fin de partida, deshacer y contadores de las 4 variantes: sin errores en lo integrado, pero con huecos en cómo se guarda y continúa una partida. Issue #64, rama `feat/engine-save-continue`. En `packages/hexa_engine/lib/src/`: `GameEngine.paused` (D-111); `session/saved_game.dart` (`SavedGame<TState>`) y `GameSession.snapshot()`, que guarda `UndoHistory` y `ActiveTimer` con su tipo y los muestra como `IUndoable?` e `ITimed?` (D-113). 270 pruebas en `hexa_engine` (10 nuevas). Decisiones D-110 a D-116 cerradas. Documentos: RN-COM-33 a 35, RN-HF-31, RN-HM-51 y 83, HF-03, ARQ-01 a ARQ-04, `EXTENSIBILITY.md`, los cuatro `.puml`, la trazabilidad de RF-05 y RF-64, y la restricción de `TCell` en el README |
| Modificaciones del equipo | El usuario aceptó todas las recomendaciones (A en D-110, D-111, D-112, D-113 y D-115; B en D-114). En D-116 preguntó si repetir líneas en cada fábrica era violar ISP; Claude explicó que es un tema de DRY y no de ISP, y el usuario eligió B (`continueSession`). @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) La revisión encontró lo que ningún PR veía por separado: el motor siempre arrancaba en juego y no evaluaba el estado, y el caso de uso guardaba también el turno que termina la partida, así que un guardado encolado después del borrado reabría una partida terminada (D-110). (2) La revisión de arquitectura encontró que ARQ-03 no guardaba al pasar a segundo plano, contra RN-COM-33 y D-37, y que en Fit eso permitía ganar la estrella de tiempo cerrando la app; se corrigió sin decisión nueva porque la regla ya lo pedía. También encontró que no estaba definido cómo llega la partida guardada a la fábrica, que quedó como D-116. (3) Claude había llamado `SessionSnapshot` al tipo nuevo; el glosario compartido y el puerto del repositorio ya usaban `SavedGame`, así que se renombró antes de integrar, sin tocar documentos compartidos. (4) Durante la sesión, otra sesión integró el PR 5 (#106) y quitó su *worktree*: se comprobó que los cambios sin commit que había visto ya estaban en `main` antes de seguir. (5) `check_contracts.py` no corre en local por falta de `yaml`; este PR no toca `docs/contracts/` |

### IA-51 · Próximos pasos, Hexa Lines asignada y reporte privado de vulnerabilidades (D-78, G-05) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 22-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Ok que es lo siguiente que deberia hacer?". Después: "Sí, empieza con G-05 y G-07, hexa lines damelos a mi" |
| Resultado | Prioridades a partir de los milestones y los Issues abiertos: D-78 sin cerrar con Hexa Lines sin responsable a 8 días del fin de M1, y 7 Issues de M0 que vencen el 23-11. HL-01 a HL-06 (#32 a #37) asignados a @DanielHaro28, con el responsable en su descripción; rama `docs/assign-hexa-lines`: `PLAN-ENTREGA.md` §1, horas y tabla de M1, y la nota de D-78 en `PENDIENTES.md` (sigue abierta para Fit, Sort y Merge). G-05: los dos `SECURITY.md` ya existían (#84), pero remitían al *Private vulnerability reporting*, que estaba desactivado; se activó en los dos repos |
| Modificaciones del equipo | El usuario eligió tomar Hexa Lines |
| Lecciones | (1) G-05 parecía hecho porque el archivo existía; solo al consultar la API de GitHub se vio que el botón que el archivo indica no estaba activo. (2) G-07 pide `commitlint`, que es de Node, en un repo de Dart, y en `hexablock-api` todavía no hay `package.json` (T-04 está abierto); como obliga a decidir algo, se propusieron opciones antes de escribir código |

### IA-52 · Instancia EC2 lanzada y endurecida, y sus decisiones (W-01 a W-06, D-117 a D-122) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "que me quedan de mi issue de AWS?". Después: "W-01 esta listo, W-03 que tengo que hacer por que ya tengo el dominio de duckdns pero no el IP todavia", "no pienso pagar mas dinero por el proyecto", "vamos a usar la IP elastica no quiero estar cambiando lo del dns", "nunca e lanzado una EC2 [...] tienes que explicarme paso a paso", "vamos a hacer W04", "subir esa clave ahi no es malo?" y "agrega esas 2 cosas y sigamos con W06 paso a paso". El usuario envió capturas de la consola de AWS, de GitHub y de las terminales en cada paso |
| Resultado | Guía paso a paso, revisando cada captura, para lanzar la `t3.small` (`i-0b8ac57d2e03c2f4a`, Ubuntu 24.04, 20 GiB gp3, IMDSv2, sin rol IAM, créditos `standard`) con la IP elástica `16.59.192.154` y `hexablock.duckdns.org`; endurecer SSH (`PermitRootLogin no`, solo clave) y verificar `unattended-upgrades` por EC2 Instance Connect; y crear el Environment `production` con `EC2_HOST` y `EC2_SSH_KEY`. Issues cerrados con su resumen: W-01 a W-04 y W-06 (api #19 a #22 y #24). Casilla de @DanielHaro28 en A-02 (app #74). Notas en TEC-10 (api #16) y W-05 (api #23). Rama `docs/ec2-launch-decisions` en los dos repos: D-117 a D-120 en los dos `DECISIONES.md`, y D-121 y D-122 abiertas en `PENDIENTES.md` |
| Modificaciones del equipo | Claude recomendó primero una IP elástica y después la automática, cuando el usuario dijo que no quería gastar más. El usuario eligió la elástica para no tener que actualizar DuckDNS (D-117). El usuario preguntó si subir la clave a GitHub era un riesgo; aceptó la explicación y pidió registrar las dos mitigaciones propuestas (D-121 y D-122). Aceptó las recomendaciones de D-118 y D-119. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) Varios valores por defecto de la consola contradecían el ADR o SEC-WEB-01: Ubuntu 26.04, disco de 8 GiB, créditos `Unlimited` ("Additional charges apply") y un Security Group sin HTTP ni HTTPS. Se detectaron porque el usuario mandó una captura antes de cada clic importante. (2) Claude anticipó que `sshd -T` mostraría el `AuthorizedKeysCommand` de EC2 Instance Connect, pero mostró `none`, porque Instance Connect pasa esa opción al arrancar el servicio. Abrir una segunda sesión de Instance Connect antes de cerrar la primera confirmó que no se había perdido el acceso. (3) El agente nunca vio la clave: las reglas le impiden leer `*.pem` y ejecutar `ssh` y `aws`. El usuario la copió del archivo a GitHub, la borró y comprobó que no quedaran copias ni `~/.aws`. Claude verificó con la API de GitHub solo los nombres de los secretos. (4) La API de GitHub mostró que el Environment quedó como `Production`; los nombres de Environment no distinguen mayúsculas, así que funciona igual. (5) `/ai-usage` solo lo puede invocar el usuario |

### IA-53 · Orden de los Issues pendientes, Dependabot, workflows de forks y CI obligatorio (G-03, G-06, G-10) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Ok ya estoy listo para los Issue que me quedan, hazme un lista de cuales son". Después: "Ok perfecto, ahora dime en que orden deberiamos hacerlo" y "Cerremos primero la rama actual, G1 ya esta listo, y vamos con la Fase 1." |
| Resultado | Lista de los 26 Issues abiertos del usuario en los dos repos y un orden en cuatro fases según los milestones y sus dependencias (G-10 después de TEC-04, TEC-02 después de las 4 variantes, R-05 después del APK firmado). Rama `docs/ec2-launch-decisions`: PR app #109 y api #43 con el CI en verde, a la espera de la revisión de otra área (D-62); el cambio de `clases-motor.puml` se guardó en un *stash* para R-04 (#23). G-06 (#18): la aprobación de workflows de forks pasó de "primeros contribuidores" a "todos los colaboradores externos" en los dos repos, como pide SECURITY-BASELINE §7. G-03 (#16): secret scanning y push protection ya estaban activos; se activaron las alertas y las actualizaciones de seguridad de Dependabot en los dos repos, y la rama `ci/dependabot-version-updates` agrega `.github/dependabot.yml` (app: `pub` en la raíz del workspace, `npm` para las herramientas de commits (G-07) y `github-actions`; api: `npm`, `docker` y `github-actions`), con prefijos de commit que pasan el chequeo de título Conventional Commits. G-10 (#20): el ruleset `protect-main` exige ahora, con la rama actualizada, `pr-title`, `flutter`, `apk` y `docs` en la app, y `docs` en la api (lint, pruebas y contrato se agregan con TEC-04, api #14). Además se dejó solo *squash*, como pide SECURITY-BASELINE §7: el ruleset también permitía *merge* y *rebase*. TEC-04 de la app (#12): solo le faltan la validación de commits (G-07) y el environment `release` con el keystore, que crea una persona (SEC-MOB-07, T-06) |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) SECURITY-BASELINE §7 pide aprobación para todos los colaboradores externos, pero los repos tenían el valor por defecto de GitHub (solo primeros contribuidores); se vio al consultar la API, no en la interfaz. (2) Los títulos por defecto de Dependabot ("Bump x from a to b") no pasan el job `pr-title`; por eso `commit-message.prefix`. (3) En `hexablock-api` aún no hay `package.json` ni `Dockerfile` (T-04, api #41), así que Dependabot marcará error en `npm` y `docker` hasta que se integre. (4) El modo automático bloqueó cerrar G-01 (#83) desde la terminal; lo cierra el usuario. (5) El ruleset decía permitir los tres métodos de integración aunque el equipo había acordado solo *squash*; se vio al leer el ruleset por la API antes de agregarle los checks |

### IA-54 · `commitlint` y `lefthook` en la app (G-07, D-123) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Continuación de la sesión de G-03, G-06 y G-10 ("vamos con la Fase 1"). Claude propuso tres opciones para instalar `commitlint` en un repo de Dart y dos para la mitad de la API; el usuario eligió "package.json solo de dev" y "PR aparte tras #41" |
| Resultado | D-123 en `DECISIONES.md`. `package.json` privado con `@commitlint/cli` 21.2.4, `@commitlint/config-conventional` 21.2.4 y `lefthook` 2.2.2 (verificados en npm: licencia MIT, repositorios oficiales y más de 10 millones de descargas por semana; SEC-AGT-04), y `package-lock.json`. `commitlint.config.mjs` (Conventional Commits y *scope* en `kebab-case`, como la regex anterior), `lefthook.yml` con el hook `commit-msg`, el job `pr-title` de `ci.yml` con el mismo `commitlint` en vez de la regex, y el README (versión de Node y `npm ci`). La mitad de `hexablock-api` queda para cuando se integre T-04 (api #41) |
| Modificaciones del equipo | @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) `config-conventional` no exige el *scope* en minúsculas que exigía la regex del CI (`fix(Engine)` pasaba); se agregó `scope-case`. (2) En cambio, sí rechaza un asunto que empieza con mayúscula (`feat: Add thing`), que la regex aceptaba; de los 38 títulos de `main` solo falla `Initial commit`, anterior a la regla. (3) Se leyó el `postinstall` de `lefthook` antes de ejecutarlo: solo corre `lefthook install` y no lo hace en CI; el CI instala con `--ignore-scripts` |

### IA-55 · Interfaz `VariantFamily` y `NewGameOptions` en el motor, antes de HL-01 (TEC-01, D-124) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel del pedido: implementar Hexa Lines (HL-01 a HL-06, #32 a #37), una historia por PR y en orden, con `/implement-story`. HL-01 es la primera fábrica de variante: sigue D-116 y escribe `checkVariantFamilyContract`. La variante solo implementa los pasos del turno (D-36) y no cambia el motor: si al motor le falta algo, detenerse y proponer opciones, porque ese cambio va en su propio PR. No tocar TEC-01 (#64). Cada `E-HL-*` es una prueba y no se inventan reglas. Si falta una pantalla, proponer opciones y esperar. Si el PR anterior no está integrado, crear la rama desde la suya. Al terminar, `architecture-reviewer`, PR con la plantilla y la entrada de `AI_USAGE.md` con el siguiente ID libre. Respuesta del usuario a las 5 propuestas, literal: "Me gusta las recomendaciones, las pruebas tienes que estar bien hechas, Un PR por Issue, aunque estamos haciendo una variante debe haber la posibilidad hacer las otras variantes, una pregunta aqui se van a hacer los casos de uso y si es asi van a ser genericos para manejar los tipos de juegos?" |
| Resultado | Antes de escribir HL-01, Claude encontró que `VariantFamily` no existía en el código y que `createSession(options)` no tenía tipo: el `StartOptions` de ARQ-03 es de la capa 2 y la interfaz es de la capa 1. Propuso 5 decisiones con opciones (dónde vive `VariantFamily` y qué recibe una partida nueva, el color de la pieza, el formato del catálogo, la bandeja y qué hacer sin la pantalla de NAV-01). PR #112 (rama `feat/tec-01-variant-family`, `Refs #64`): `VariantFamily<C, TCell, TMove, TState>` y `NewGameOptions` en `hexa_engine/lib/src/session/`, `Xorshift32.maxSeed` público y 6 pruebas en `group('D-124')`. D-124 cerrada y D-125 abierta en PENDIENTES (cómo llega el nivel a la fábrica de Fit y Sort). ARQ-02 (§2, §3.1, §9.1, §11, §12), ARQ-03 §3 y los tres `.puml` de clases actualizados. Claude respondió que los casos de uso (capa 2, `hexa_application`) son genéricos, uno por tipo para las 4 variantes (RNF-07), y que no son parte de las historias HL |
| Modificaciones del equipo | El usuario aceptó las 5 recomendaciones (A en todas) y pidió pruebas bien hechas, un PR por Issue y que el diseño deje hacer las otras variantes. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) Un diseño documentado (D-100, D-116) no garantiza que el código exista: hay que buscarlo antes de planificar la historia que lo usa. (2) El `architecture-reviewer` encontró que la primera versión de D-124 prometía poner el nivel en `NewGameOptions`, que no puede llevar el nivel propio de cada variante sin un *cast* o un genérico más. Se dejó abierto como D-125 en vez de decidirlo sin el equipo. (3) Cambiar una firma obliga a revisar también los `.puml` y los esbozos de los documentos, no solo el código |

### IA-56 · Skills de revisión de código y aprobación de `skill-creator` (D-126) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: el usuario preguntó si se podía hacer una skill de revisión de código después de implementar y otra que revise los PR, que hicieran su trabajo lo mejor posible, y pidió opciones. Después pidió revisar que el código no tuviera castings, valores fijos ni dependencia de una geometría particular, y también todo el código implementado hasta ese momento. Preguntó si había un plugin para hacer skills, y pidió: "registra la P-xx con la opción A". Por último: "por que en pendiente? si es una desicion y haz el commit mas PR" |
| Resultado | Cuatro opciones para las skills de revisión (ligera, coordinada con verificación, sobre `/code-review`, en el CI), con la coordinada como recomendada. Qué cubren hoy `analysis_options.yaml` y `tool/check_architecture.dart` y qué falta para castings, valores fijos y geometría. Dos opciones para `skill-creator`. D-126 cerrada en `DECISIONES.md` de los dos repos y la sección "Ayudas para crear skills" en `docs/ai/APPROVED-TOOLS.md` (compartido), en dos PR enlazados. Revisión de las skills existentes con los criterios de `skill-creator` y lista ordenada de 15 skills y agentes, con D-127 cerrada y D-128 (horas en el tablero) abierta. Las skills todavía no se escriben |
| Modificaciones del equipo | El usuario eligió la opción A y cerró la decisión directamente, sin dejarla abierta en `PENDIENTES.md`. Confirmó las recomendaciones de D-127 y corrigió el lugar de los casos de prueba (en el repo y no fuera, como decía la primera versión de D-126) |
| Lecciones | (1) Claude llamó `P-xx` a la decisión, pero en este proyecto `P-*` son las preguntas al profesor; se registró como `D-126`. (2) Claude la dejó abierta en `PENDIENTES.md` aunque el usuario ya la había decidido; el usuario lo corrigió y se pasó a `DECISIONES.md`. (3) La rama de TEC-01, que todavía no se integra, ya usa la decisión y la entrada de este archivo que siguen a las de `main`: para no reutilizar IDs se revisaron todas las ramas de los dos repos, no solo `main`. (4) Una búsqueda rápida de `is` en el motor encontró 9 casos, todos dentro de `operator ==`: una regla que solo busque el patrón daría falsos positivos, y por eso la propuesta combina la herramienta con un revisor que tenga criterio |

### IA-57 · `/ai-usage` sin IDs repetidos: `next_id.py` y evaluaciones con `skill-creator` — compartido

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: el usuario pidió revisar las skills existentes y las que quería crear "usando la nueva skill" (`skill-creator`), y que las reglas de los documentos guiaran qué agregar. Confirmó la lista ordenada de skills con "ok, confirmo los supuestos, empieza con el 1"; después de ver los resultados pidió "aplica las correcciones" y "sigamos" |
| Resultado | `tools/docs-check/next_id.py`, que da el siguiente ID libre revisando todas las ramas locales y remotas de los dos repos y los archivos sin commit (solo Markdown fuera de `.claude/`), con 13 pruebas. `/ai-usage` reescrita en los dos repos: usa el script, corre `check_ids.py` antes del commit, no cita IDs de ramas sin integrar, agrega las fuentes de §5, lista los `⚠️` pendientes, solo cambia `AI_USAGE.md` y pone el Issue en vez del PR. Tres casos de prueba en `.claude/skills/ai-usage/evals/` con un generador de repos de juguete. Dos iteraciones de evaluación: la skill nueva pasó 18 de 18 y 20 de 20; la anterior, en un repo sin el script, 14 de 18 y 19 de 20. Sin Issue: es la primera tarea de la lista de skills acordada el 23-11 |
| Modificaciones del equipo | El usuario confirmó las recomendaciones del plan, eligió escribir los casos de prueba uno por uno con confirmación cuando el sistema de permisos rechazó crearlos con un script, y aprobó las tres correcciones de la primera iteración. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) Las primeras corridas de la skill anterior usaron `next_id.py` porque el repo de juguete ya lo tenía: la línea base no era justa y se repitió sin el script. (2) Sin el script, la skill anterior eligió un ID repetido en una corrida y acertó en la otra: con una corrida por caso, la diferencia apenas se ve en el promedio. (3) En la primera iteración la skill nueva editó código (`shuffle.dart`) porque leyó una frase como una orden, y dejó pendiente el número de PR en las tres corridas; se corrigió y la segunda iteración lo confirmó. (4) El propio script contaba como usados los IDs de ejemplo: primero uno en su comentario y después otro en la nueva `SKILL.md`; ahora solo cuenta Markdown fuera de `.claude/`. (5) El calificador castigaba dos veces el mismo ID equivocado; se corrigió antes de comparar |

### IA-58 · `/new-variant`: los pasos que faltaban y las listas fijas de variantes — solo app

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "sigue con el número 2" (corregir `/new-variant` según la lista de skills acordada el 23-11) |
| Resultado | `/new-variant` reescrita: el paso del backend, el contrato (el `enum` de `gameId` en `common.schema.json`, que la guía no menciona), las herramientas con la lista de variantes fija (`check_architecture.dart`, `check_ids.py`, `levelcheck.py`, `check_examples.py`), los textos es/en, el diseño, los niveles y su copia en la API, el diagrama de clases, la trazabilidad y una comprobación final con `git diff` que también cubre las otras 4 variantes. Dos casos de prueba de `skill-creator` que evalúan el plan del paso 0 sobre clones de los dos repos: la skill nueva sacó 13 de 14 y la anterior 10 de 14 (le faltaron el diagrama, los prefijos de `check_ids.py` y la copia de los niveles). Sin Issue |
| Modificaciones del equipo | Ninguna sobre la skill. El usuario decidió no seguir evaluando cada skill por el costo y reducir la lista |
| Lecciones | (1) La guía `EXTENSIBILITY.md` promete menos cambios de los reales: una 5ª variante también cambia el contrato, cuatro herramientas, una regla común cerrada y varios documentos; queda como decisión del equipo. (2) La skill anterior encontró sola la mayor parte porque el modelo lee el código; la diferencia estuvo en lo que omitió. (3) Una afirmación de la evaluación pedía reutilizar un modelo de récord que todavía no existe en `main`; se reescribió. (4) Cada skill evaluada con línea base y dos iteraciones costó entre 6 y 9 corridas completas: demasiado para el tiempo que queda |

### IA-59 · Lista de skills reducida, revisor de arquitectura ampliado y ensayo de la defensa (D-129, T-08) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vale la pena seguir haciendo estos skills ya se me fue el limite de laconversacion haciendo 2". Después: "Ok hagamos lo que ya esta esos que valen la pena y los demas en una lista si queda tiempo" |
| Resultado | D-129 (precisa el orden de D-127): solo se hacen las skills que valen la pena para la entrega. `architecture-reviewer` revisa también castings, suposiciones de una geometría particular y valores fijos (lo que se quería de un `genericity-reviewer`). Skill nueva `/defense-rehearsal`: un cambio de regla con tiempo medido en un *worktree* desechable y preguntas de diseño comparadas con los documentos. El resto de la lista quedó en T-08 (#116). D-130 abierta: `EXTENSIBILITY.md` promete menos cambios de los reales para una 5ª variante. `CLAUDE.md` lista la skill nueva |
| Modificaciones del equipo | El usuario decidió reducir la lista y dejar el resto para si sobra tiempo. @DanielHaro28 revisó el resultado y lo aprobó sin más cambios que las decisiones registradas (registrado el 04-12) |
| Lecciones | (1) Evaluar cada skill con línea base y dos iteraciones consumió la mayor parte de la conversación: las evaluaciones convienen cuando corrigen un error que ya pasó, como el ID repetido de `/ai-usage`. (2) Varias de las skills planeadas ya las cubren herramientas existentes (`/code-review` de Claude Code y los dos revisores del proyecto) |

### IA-60 · Hexa Lines: empezar una partida sin fin (HL-01, #32, D-131 a D-134) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 23-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "/implement-story HL-01"; después de ver el plan: "Ok, pero commit 112 esta listo" (el PR #112 ya estaba integrado, así que la rama sale de `main` y no apilada). Antes, en la misma conversación: "usar nuvos skills para la HL-01 que esta en PR", "revisa el codigo del PR y ve si esta bien estructurado y si esta bien el el conetxto general" y "Resuelve con main y sube la rama" (revisión de #112 con el `architecture-reviewer` ampliado y conflicto con `main` resuelto) |
| Resultado | Rama `feat/hl-01-endless-game` (Issue #32). En `hexa_variants/lib/src/hexa_lines/`: `PieceColor`, `LinesPiece`, `LinesFamily` y `LinesConfig` (catálogo con la forma base de cada familia; las orientaciones las da la topología), `LinesPieceSource` (RN-HL-24) y `drawTray`, `LinesState` con 3 casillas fijas, `PlacePiece`, `PiecePlaced`, `HexaLinesRules` (colocación: `rejectionOf`, `apply`, `validMoves`) y `HexaLinesFactory`. En `hexa_test_support`: `checkVariantFamilyContract` (D-116), que comprueba partida nueva, semilla, continuar en pausa, volver a jugar y la ida y vuelta de `snapshot()` con historial de deshacer y rehacer y tiempo activo. 50 pruebas en `hexa_variants/test/hexa_lines/`, entre ellas E-HL-3 y la variante sobre una topología falsa de dos tipos de celda (RNF-04); cobertura del dominio 95,7 %. D-131 a D-134 en `DECISIONES.md`; ARQ-02 §4.2 y §12 y `05-TRAZABILIDAD.md` (RF-20, RF-21, E-HL-3) actualizados; E-HL-3 sale de `tool/examples_pending.txt` |
| Modificaciones del equipo | El usuario eligió la opción recomendada en las 4 decisiones que Claude volvió a proponer: color fijo por familia (D-131), HL-01 solo dominio con el JSON, el *mapper* y la pantalla para el Issue de la interfaz (D-132), bandeja de 3 casillas fijas (D-133) y la colocación incluida en HL-01 (D-134). El equipo revisó las pruebas (D-59) |
| Lecciones | (1) IA-55 decía que el usuario había aceptado 5 decisiones para HL-01, pero solo D-124 llegó a `DECISIONES.md`: las otras 4 no estaban en ningún documento ni en la memoria y hubo que proponerlas de nuevo. Una decisión aceptada en la conversación se registra en el mismo PR (D-85). (2) Antes de confiar en que `topology.orientations()` diera el orden de la tabla de RN-HL-23 (del que depende RN-HL-24), Claude lo comprobó con un script aparte y después con una prueba. (3) Los valores esperados de RN-HL-24 se calcularon con un xorshift32 independiente en Python, para no repetir en la prueba el código que se prueba; dos mutaciones del código confirmaron que las pruebas fallan. (4) La revisión del `architecture-reviewer` mejoró sobre todo las pruebas y el contrato, pero una de sus sugerencias (hacer `const` las reglas) era un error que solo detectó el contrato al ejecutarse |

### IA-61 · Integración de los PR abiertos y títulos de Dependabot en commitlint (D-135) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Resuelve mis PR y mergea"; a mitad del trabajo: "acuerdate de no borrar ramas". Después: "todavia queda un PR ahi que es eso?" y "dale con la B" |
| Resultado | Se integraron con *squash* #118 (HL-01), #109 con api#43 (decisiones del EC2), #110 con api#44 (Dependabot) y #111 (`commitlint` y `lefthook`). Los conflictos estaban en `AI_USAGE.md` (las entradas IA-52 a IA-54 iban en el mismo lugar; se ordenaron por número con un script que parte de la versión de `main` y agrega solo lo de cada rama) y en `PENDIENTES.md` (se conservaron las dos fechas y todas las decisiones abiertas). El job `docs` de #109 fallaba porque clona la rama de la API con el mismo nombre, que estaba atrás de `main`: se actualizaron también las ramas gemelas de la API. El PR que quedaba era el #120, el primero de Dependabot, rechazado por `subject-case`; D-135 hace que `commitlint.config.mjs` ignore solo los títulos con la forma de Dependabot, probado con títulos del equipo y de Dependabot. Sin Issue (mantenimiento del CI y una decisión) |
| Modificaciones del equipo | El usuario pidió no borrar las ramas y eligió la opción B de las tres que propuso Claude para los títulos de Dependabot (A: renombrar cada PR a mano; C: desactivar `subject-case`). Ninguno de los PR integrados tenía la revisión de otra área (D-62). @DanielHaro28 revisó el resultado y lo aprobó (registrado el 04-12) |
| Lecciones | (1) Claude integró con `--delete-branch` y borró 5 ramas antes de que el usuario pidiera conservarlas; se restauraron desde el último commit de cada PR. (2) El CI de `docs` de un PR compartido depende de que la rama del otro repo esté al día, y un PR gemelo puede fallar solo por el orden en que se suben las dos ramas: se sube una, se espera y se vuelve a correr el otro. (3) `config-conventional` rechaza los títulos que genera Dependabot, algo que la regex anterior del CI aceptaba; se vio con el primer PR de Dependabot, no al revisar #111 |

### IA-62 · Estructura común de la partida (TEC-11, D-136) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story HL-02`. Después, ante la propuesta de un Issue habilitador: "Ese issue no tiene dueño? o es nuevo issue?" y "sí, TEC-11 asignado a mí, dale"; ante la pregunta de cómo entrar a la partida sin NAV-01: "Explicame bien". Tras un cierre de VS Code a mitad del trabajo: "sigue que por error cerre vs code". Al final preguntó si el PR traía los aspectos, porque ahí va el logger |
| Resultado | HL-02 no se podía implementar: en `main` no había pantalla, casos de uso de partida, `GameCubit` ni `BoardView`, y ningún Issue los tenía. Se creó TEC-11 (Issue #122) y se registró D-136. La rama `feat/tec-11-game-structure` agrega: en la capa 2, `UseCase`, `StartGameUseCase`, `ApplyMoveUseCase`, el puerto `ISavedGameRepository`, las claves de partida, los errores y `Result` de D-39 y `ErrorHandlingAspect`; en `hexa_test_support`, `FakeSavedGameRepository` y `FakeVariantFamily`; en la capa 3, `GameCubit` genérico, el mapper de `assets/config/hexa-lines.json` y un repositorio de partidas en memoria; en la capa 4, `TopologyLayout` y `HexLayout`, `BoardGeometry`, `BoardView`, `ShapeView`, `GamePage` con las cinco ranuras del diseño, el pintor y la bandeja de Lines, los tokens del tema, los registros tipados de topologías y variantes, `HexaLinesModule` y la configuración de l10n (ARB en es y en). `main` abre Hexa Lines directamente. Dependencias nuevas de ADR-001, revisadas en pub.dev: `flutter_bloc`, `get_it`, `intl`, `flutter_localizations` y `bloc_test`. 22 pruebas en la capa 2 y 35 en la app; cobertura de la capa 2 al 100 %. Se corrigió además la comprobación de paridad de ARB de `tool/check_architecture.dart` |
| Modificaciones del equipo | El usuario eligió una opción "Other" sin texto en la primera pregunta (se le volvió a preguntar), aceptó crear TEC-11 asignado a sí mismo con @dicpc de revisor, y eligió: que `main` abra Lines hasta NAV-01 (después de pedir una explicación más clara de las dos opciones), el puerto de partidas guardadas con un adaptador en memoria, `Result` con `ErrorHandlingAspect` desde ya, y dejar anotado que no se puede continuar una partida hasta PRG-03 en lugar de adelantar el codec. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59), que las aprobó sin cambios |
| Lecciones | (1) La historia citaba una decisión (D-134) que daba por hecho una pantalla inexistente; leer el código antes de planear evitó empezar HL-02 sobre nada. (2) Dentro de un mapa `Map<String, TopologyEntry<Coord>>`, Dart infiere `TopologyEntry<Coord>` y la partida se abría con `C = Coord`, sin error de compilación; lo detectó la prueba de widget y se cambió por un registro con `add<C>()`, con una prueba propia. (3) El `GameCubit` y su estado se escribieron antes que sus pruebas, contra la regla de pruebas primero; el resto de la rama sí fue pruebas primero. (4) La revisión de arquitectura encontró que `StartGameUseCase` borraba la partida guardada antes de crear la nueva, tamaños fijos en las pantallas y un tipo común que dependía del mapper de Lines; se corrigieron en la misma rama. (5) `flutter pub add` quedó colgado en el sandbox sin acceso a pub.dev y hubo que lanzarlo con red |

### IA-63 · División de historias grandes en PR apilados (D-137) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Pregunta relaciona Es normal meter tantos commits en un solo PR o seria mejor hacer varios PR con menos commits ya que estoy viendo que son muchos cambios no?". Después: "agregaa la propuesta a desiciones con la desicion que se divide PR apilados con subtareas del issue" |
| Resultado | D-137 en `docs/DECISIONES.md` de los dos repos, con el mismo texto: una historia o tarea de más de unas 8 h, o de más de unas 600 líneas previstas, lleva subtareas en su Issue y cada una va en su propio PR, apilado sobre el anterior; cómo se rebasa e integra cada uno, y que solo el último cierra el Issue. Sin Issue (una decisión del flujo de trabajo) |
| Modificaciones del equipo | Claude explicó que la cantidad de commits no era el problema (se integra con *squash*), sino el tamaño del PR de TEC-11 (unas 3.000 líneas), y propuso dividir las historias grandes en PR apilados. El usuario la tomó como decisión cerrada y eligió que las partes sean subtareas del mismo Issue en lugar de Issues nuevos. Los umbrales de 8 h y 600 líneas son la propuesta de Claude, aceptada sin cambios |
| Lecciones | (1) La regla "un Issue por PR" ataba el tamaño de un PR al de su Issue; el problema apareció recién con el primer PR grande (#123). (2) La línea de CLAUDE.md que dice "Un Issue por PR" queda desactualizada hasta que se cambie; es configuración del agente (SEC-AGT-05) y no se tocó sin el visto bueno del usuario |

### IA-64 · Regla de PR apilados en CLAUDE.md y arreglo de docs-check (D-137) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "sí, arregla el script y abre los PR"; después: "Hazlo en uno aparte, y haz mergue si puedes de los 2 que creaste" y "Acuerdate de no borrar ramas." |
| Resultado | (1) `tools/docs-check/check_ids.py` y `check_tables.py` se saltan `node_modules/`; iba en los PR de D-137 (app #124 y api #50), que se integraron con *squash* cuando el CI pasó, sin borrar las ramas. (2) En una rama aparte, `CLAUDE.md` de los dos repos: la regla "Un Issue por PR" ahora dice que un PR nunca mezcla dos Issues, y una línea nueva remite a D-137 (umbral de 8 h o 600 líneas, subtareas en el Issue, PR apilados, `Refs #n` y solo el último cierra el Issue). Sin Issue (aplica una decisión) |
| Modificaciones del equipo | El usuario pidió el cambio de `CLAUDE.md` en un PR aparte del de D-137, como propuso Claude por ser configuración del agente (SEC-AGT-05), pidió integrar los dos PR de D-137 y recordó no borrar ramas. El usuario avisó al equipo del cambio de `CLAUDE.md` antes de integrarlo (SEC-AGT-05) |
| Lecciones | (1) `check_ids.py` recorría cualquier `.md` salvo `.git`, así que una instalación local de npm en `hexablock-api` metía los README de los paquetes y marcaba como no definidos textos de esos README con forma de ID; en el CI no pasaba porque ahí no hay `node_modules`. `check_tables.py` tenía el mismo hueco y pasaba de casualidad. (2) Un PR que cita una decisión tiene que salir de `main` después de que esa decisión se integre: si no, `check_ids.py` la marca como no definida. Por eso el cambio de `CLAUDE.md` esperó a #124 y #50. (3) En la API, el CI de un PR solo de documentos corre únicamente el job `docs` |

### IA-65 · Cierre del reparto del equipo (D-78) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Merge David y fit dicpc y dejame sort, progreso y caoss de uso dejamelos a mi por ahora. Lo del lado de APP de la cuenta en es la APP? R02 dejamelo a mi T08 a mi"; después: "Damelos a mi los de API, y estaria todo asignado" |
| Resultado | D-78 cerrada en `docs/DECISIONES.md` de los dos repos y quitada de `docs/PENDIENTES.md`. Hexa Merge (HM-01 a HM-05) para @DavidCR20; Hexa Fit (HF-01 a HF-06) para @dicpc; Hexa Sort (HS-01 a HS-05), el progreso (PRG-03, PRG-04), los casos de uso (TEC-03, API-05, API-06, API-08, LVL-01), la parte de la app de la cuenta (API-03, API-07), R-02 y T-08 para @DanielHaro28. En GitHub se asignaron los 27 Issues y se cambió su línea "Responsable"; no queda ningún Issue abierto sin responsable en los dos repos. `PLAN-ENTREGA.md` (tabla del equipo y responsable de cada Issue), `.github/CODEOWNERS` (una línea por carpeta de variante; casos de uso y persistencia para @DanielHaro28) y `tools/planning/issues_created.json` siguen el mismo reparto. Sin Issue (una decisión del equipo) |
| Modificaciones del equipo | El usuario decidió el reparto. Preguntó si la cuenta era de la app; Claude explicó que API-03 tiene su mitad del servidor (de @DavidCR20) y API-07 es solo de la app, y propuso API-03 para el usuario y API-07 para @dicpc; el usuario se quedó con los dos. Claude agregó a `CODEOWNERS` las carpetas de cada variante y pasó a @DanielHaro28 la persistencia del progreso, que tenía @DavidCR20 desde D-62 |
| Lecciones | (1) `issues_created.json` estaba desactualizado: Hexa Lines figuraba sin responsable aunque en GitHub estaba asignado desde el 22-11, y T-08 no estaba en el archivo y tampoco tenía responsable en GitHub, aunque el plan lo nombraba. (2) `assign_pending.py` recorre los 87 Issues y no terminó en 5 minutos con la API lenta; se asignaron directamente solo los que cambiaban. (3) Un corte de conexión hizo que el script que editaba los cuerpos leyera un cuerpo vacío y lo escribiera así en #52 (HM-04); se detectó al verificar los 26 Issues después de editarlos y se restauró desde el historial de ediciones de GitHub. Un script que reescribe datos remotos tiene que negarse a escribir si lo que leyó no tiene la forma esperada |

### IA-66 · Consulta de validez para la vista previa (HL-02, parte 1 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story HL-02`; después del plan: "Ok empieza" |
| Resultado | Issue #33, primera subtarea (rama `feat/hl-02-check-move`). Claude vio que el dominio de la colocación ya estaba en `main` (D-134) y que la vista previa necesitaba preguntar si un movimiento es válido sin jugarlo, algo que el motor no ofrecía; propuso opciones y se registró D-138. En la capa 1, `IGameRules.rejectionOf` pasa a la interfaz y `GameEngine.check(move)` da el motivo que daría `submit` (la fase o las reglas) sin cambiar ni publicar nada. En la capa 2, `CheckMoveUseCase` genérico. En la capa 3, `GameScreenState` gana el parámetro `TMove`, `GameReady` lleva un `MovePreview` y `GameCubit` agrega `preview` y `clearPreview`, que descartan la respuesta de una consulta adelantada por otra llamada; `HexaLinesModule` lo conecta. Pruebas: 6 del motor, 3 del caso de uso y 11 del Cubit, todas del grupo D-138. Documentos: D-138, ARQ-02 (tabla, diagrama, §9.6, §12), ARQ-03 (§3, §4 y la matriz de aspectos) y la trazabilidad de RF-21. Se agregaron al Issue las dos subtareas de D-137 |
| Modificaciones del equipo | El usuario eligió las cuatro recomendaciones de Claude entre las opciones propuestas: la consulta genérica en el motor con caso de uso (se descartaron que el *widget* llamara a las reglas y precalcular los movimientos válidos), un color de error para la posición inválida hasta que @dicpc lo confirme, dividir HL-02 en 2 PR apilados y, para `CheckMove`, errores y métricas sin registro (lo planteó el `architecture-reviewer`). Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) La historia decía "vista previa válida o inválida", pero ningún documento decía de dónde sale la validez sin jugar el movimiento; apareció al leer `GameEngine` antes de planear. (2) El `architecture-reviewer` encontró que D-138 citaba una sección de ARQ-02 que no existe, que `check` respondía con el motor cerrado y que faltaban casos de concurrencia de la vista previa; se corrigieron en la rama con 5 pruebas más. (3) Una prueba nueva del Cubit falló porque el doble lanzaba en `applyMoveFor`, que el Cubit llama al empezar: era un error de la prueba, no del código |

### IA-67 · Arrastrar una pieza al tablero con vista previa (HL-02, parte 2 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "sigue con el PR 2" |
| Resultado | Issue #33, segunda subtarea (rama `feat/hl-02-drag-piece`, sobre la de la primera). En la capa 4: `BoardPreview` y su pintor, un *decorator* para envolver el tablero dibujado, `BoardGeometry.atScale` y `PieceDrag` (dónde va la pieza respecto del dedo y cuál es su celda ancla), genéricos en `frameworks/ui/board/` para que Hexa Fit los reuse; `GamePage` recibe `previewOf` y `boardDecoratorOf`. En Lines: la bandeja con `Draggable` (la pieza a la escala del tablero y por encima del dedo, la casilla punteada mientras tanto, como en la página 24 del diseño), `LinesBoardTarget` (convierte la primera celda de la pieza en el ancla, pide la vista previa al Cubit y juega el movimiento al soltar), `linesPreviewOf` y `LinesGameScreen`, que el módulo ahora solo conecta. Tokens nuevos en el tema, con el color de la posición inválida provisional hasta que lo confirme @dicpc. `HexaBlockApp` muestra la primera pantalla como ruta, porque sin `Navigator` no había `Overlay` para la pieza arrastrada. `StubStartGame` en `hexa_test_support` (D-56). Pruebas: 7 de widget del arrastre (HL-02 y E-HL-3), 5 de `linesPreviewOf` y 2 de geometría. Trazabilidad de RF-21 y de E-HL-3 |
| Modificaciones del equipo | El usuario pidió seguir con el segundo PR apilado, como se acordó en la primera parte. Claude dejó para HF-02 generalizar el destino del arrastre y para TEC-07 la vista previa en figuras con dos tipos de celda, y se lo planteó al usuario. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) La pantalla de TEC-11 mostraba su contenido con `WidgetsApp.builder`, sin `Navigator` ni `Overlay`, y cualquier `Draggable` fallaba también en la app; las pruebas de TEC-11 no lo vieron porque no arrastraban nada, y lo detectó la primera prueba de arrastre. (2) Una prueba de geometría comparaba con `Path.getBounds()` a 1e-6, pero `Path` guarda sus puntos en precisión simple; se subió la tolerancia a 1e-3 con un comentario. (3) El `architecture-reviewer` señaló que `PieceDrag` no tenía nada de Lines y que Fit tendría que copiarlo; se movió a los *widgets* comunes del tablero en la misma rama |

### IA-68 · Merge de `main` en vez de rebase en los PR apilados (precisión de D-137) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Mergea el #127 y haz el rebase del #128"; ante el bloqueo del *force push*, eligió "Merge de main" entre las opciones; después: "sí, haz el paired-change de D-137" |
| Resultado | Se integró app #127 (la primera parte de HL-02) con *squash* y sin borrar la rama. El rebase de app #128 no se pudo subir: el *hook* de git bloquea el *force push* (SEC-AGT-02). Claude integró `main` en la rama de #128 con un merge (sus dos conflictos venían del *squash* de #127; se tomó la versión de la rama y se comprobó que el árbol no cambiaba), la subió sin *force* y cambió su base a `main`. Después, D-137 en `docs/DECISIONES.md` de los dos repos, con el mismo texto: la rama del siguiente PR apilado integra `main` con un merge en lugar de rebasarse, con el motivo y qué hacer ante un conflicto con el *squash* anterior. Sin Issue (precisa una decisión cerrada) |
| Modificaciones del equipo | El usuario eligió el merge de `main` entre las tres opciones de Claude (merge, rama y PR nuevos, o que el usuario hiciera el *force push* a mano) y pidió precisar D-137 en los dos repos. Claude lo escribió como precisión de D-137 y no como una decisión nueva, para no reabrirla |
| Lecciones | (1) D-137 se escribió (IA-63) con un paso que su propia configuración de seguridad prohíbe: ninguna revisión cruzó la decisión con los *hooks*, y apareció la primera vez que se integró un PR apilado. (2) El sistema de permisos rechazó un `git reset --hard` para descartar el rebase local; se hizo el merge en una rama local nueva desde la versión remota y se subió como avance normal, sin borrar nada. La rama local rebasada quedó desalineada y se dejó para que el usuario decida |

### IA-69 · Eliminar líneas completas y puntuarlas con la racha (HL-03, parte 1 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story HL-03`; después del plan: "ok, adelante" |
| Resultado | Issue #34, primera subtarea (rama `feat/hl-03-clear-lines`). En la capa 1 (`hexa_variants`, el motor no cambia): `LinesState.streak` (la racha `k`), el evento `LinesCleared` (líneas, celdas vaciadas y racha, como pide RN-HL §11), el paso `resolve` de `HexaLinesRules`, que vacía a la vez todas las líneas completas de todos los ejes y cada celda compartida una sola vez (RN-HL-40 a 43), y las políticas `LinesScoring`, `LineBonus` y `StreakMultiplier`, que la fábrica conecta y las reglas reciben en el constructor (D-98, D-100, D-101). Pruebas: E-HL-1 y E-HL-2 (27, 101 y 151 puntos), RN-HL-40 a 43, 60 a 64 y la racha con su tope, el estado y la eliminación en una figura con dos tipos de celda (RNF-04). Documentos: el esbozo de `LinesCleared` en ARQ-02, la trazabilidad de RF-22 y `tool/examples_pending.txt` |
| Modificaciones del equipo | El usuario aceptó el plan de Claude, que agregó la racha al evento (RN-HL §11) y no aplicó RN-HL-44 como optimización. El `architecture-reviewer` no encontró bloqueantes. Claude aplicó dos de sus sugerencias: probar la eliminación en otra figura y quitar un *cast* de una prueba. Como el cambio pasaba de las ~600 líneas de D-137, Claude lo dividió en 2 PR apilados. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) `resolve` solo ve el estado, no el movimiento, así que no sabe qué celdas se colocaron. Revisar todas las líneas da el mismo resultado que RN-HL-44 y no obliga a guardar en el estado un dato de un solo turno (D-98). (2) Dos ediciones en lote con un script fallaron porque el *hook* de formato había cambiado el texto que buscaban. El script se detenía con un `assert` en lugar de escribir a medias, y se rehicieron sobre el archivo actual |

### IA-70 · Valores del puntaje de Hexa Lines en configuración (HL-03, parte 2 de 2, D-139) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Pregunta de Claude sobre RNF-11 con tres opciones; el usuario eligió "Parámetros en JSON (Recommended)" |
| Resultado | Issue #34, segunda subtarea (rama `feat/hl-03-scoring-config`, sobre la de la primera). `LinesScoringConfig` (puntos por celda de línea y tope de la racha, validados) dentro de `LinesConfig`. `LineBonus` y `StreakMultiplier` reciben los valores, y `HexaLinesFactory._createScoring` arma la política con ellos. En `hexa-lines.json`, una sección `scoring` con 5 y 3 (D-09), que `LinesConfigMapper` lee. Pruebas: 4 de las políticas y de la validación, 1 de la fábrica (E-HL-1 con 10 puntos por celda da 52) y 3 del *mapper*. Documentos: D-139, ARQ-02 §9.7 y §10, `EXTENSIBILITY.md` §3 y la trazabilidad de RF-22 |
| Modificaciones del equipo | El `architecture-reviewer` vio que RNF-11 (Must) pide leer las fórmulas de puntaje de la configuración y que la primera parte dejaba los valores como constantes. Claude no lo resolvió por su cuenta: planteó tres opciones (valores en el JSON, precisar RNF-11 o aplazarlo) y el usuario eligió la recomendada. Claude propuso que un valor fuera de rango lance el `ArgumentError` del dominio, como pasa con los pesos del catálogo, y no un `FormatException`. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) El plan de HL-03 no revisó los requisitos no funcionales, solo las reglas de la historia, y RNF-11 apareció en la revisión de arquitectura. (2) ARQ-02 §10 y RNF-11 parecían contradecirse. D-139 los concilia: la forma de la fórmula es una clase y sus valores son configuración |

### IA-71 · Bandeja nueva al colocar la tercera pieza (HL-04) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story HL-04`; después del plan: "ok". Ante el desajuste del orden de eventos, el usuario eligió "Anotar en PENDIENTES (Recomendado)" |
| Resultado | Issue #35 (rama `feat/hl-04-new-tray`). En la capa 1 (`hexa_variants`, el motor no cambia): el paso `afterResolve` de `HexaLinesRules`, que saca una bandeja nueva de 3 con el generador de la partida cuando las tres casillas están vacías (RN-HL-21, RN-COM-42); la fábrica le pasa la fuente de piezas (D-100), y el evento `TrayRefilled`, que el puntaje ignora. El fin de partida se evalúa con la bandeja nueva (RN-HL-50). Pruebas en `hexa_lines_tray_test` (RN-HL-21, RN-HL-50, la bandeja nueva tras las líneas eliminadas y la misma semilla con las mismas bandejas) y en `hexa_lines_any_shape_test` (otra figura, RNF-04); se ajustaron una prueba de RN-HL-40 que vaciaba la bandeja sin querer y la prueba de arrastre de la app, que arma las reglas a mano. Documentos: la trazabilidad de RF-20 y la decisión abierta D-140 en `PENDIENTES.md` |
| Modificaciones del equipo | El usuario aceptó el plan sin cambios. El `architecture-reviewer` no encontró bloqueantes; Claude aplicó sus sugerencias (usar `LinesState.traySize` y `LinesPieceSource.totalWeight` en las pruebas, probar otra figura y decir el alcance de la prueba del orden de eventos). El desajuste entre RN-HL §11 y D-94 no lo resolvió Claude: planteó cuatro opciones y el usuario eligió registrarlo como D-140, con la recomendación de ajustar el texto de §11. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) El orden de notificaciones de §11 y el de D-94 ya no coincidían, pero no se notaba hasta que hubo un evento de "después de resolver"; una prueba sobre los eventos de las reglas no ve los que agrega el motor. (2) Correr las pruebas antes de implementar mostró una que pasaba por casualidad |

### IA-73 · Terminar la partida cuando nada cabe (HL-05) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story HL-05`. Ante el alcance de "voy a la pantalla de fin" (que es PRG-02), el usuario eligió "Aviso mínimo (Recomendado)"; después del plan: "ok, adelante" |
| Resultado | Issue #36 (rama `feat/hl-05-game-over`). El dominio no cambió: `HexaLinesRules` ya terminaba la partida con el `evaluate` por defecto, evaluado con la bandeja nueva. Pruebas en `hexa_variants/test/hexa_lines/hexa_lines_game_over_test` (E-HL-4 con sus dos bandejas, RN-HL-51 con las piezas que quedan, RN-HL-50 con las líneas eliminadas antes de evaluar, RN-HL-52 con el tablero vacío sin victoria, y RN-HL §11 con el motor: el fin de partida es el último evento y después se rechazan los movimientos). Un doble nuevo en `hexa_test_support`, `StubPieceSource`, que entrega piezas fijas (una por estado del generador) con sus pruebas. En la app, `GamePage` reemplaza la bandeja por el aviso "Sin movimientos" / "No moves left" (título de las páginas 49 y 50 del diseño, `liveRegion`) cuando la fase es `GameOverPhase`, con pruebas de *widget* en es y en, y una prueba del `GameCubit`. Documentos: la decisión del aviso mínimo en `DECISIONES.md`, la trazabilidad de RF-23 y E-HL-4 fuera de `tool/examples_pending.txt` |
| Modificaciones del equipo | El usuario eligió el alcance entre tres opciones (solo dominio, aviso mínimo o pantalla de derrota completa) y aceptó el plan sin cambios. El `architecture-reviewer` no encontró bloqueantes; Claude aplicó tres sugerencias (renombrar el parámetro de tipo del *stub*, documentar que las reglas deben sacar números solo a través de la fuente y usar `isA().having` en la prueba del *cubit*) y dejó opcional escribir la fase con un `switch`. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) Como la regla ya existía, las pruebas pasaron desde el principio; para comprobar que detectan el error se rompió `evaluate` a propósito y fallaron las 4 de derrota. (2) La primera versión de la prueba "la partida continúa" de la pantalla jugaba un dominó que no cabía, así que el movimiento se rechazaba y no probaba nada; se cambió por una bandeja a la que le queda un mono. (3) Las celdas vacías de E-HL-4 se leyeron del dibujo y se comprobaron con un script (9 celdas, ninguna vecina de otra, ninguna línea completa) antes de usarlas |

### IA-74 · Ver el puntaje y el récord (HL-06, en dos PR apilados, D-142) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story HL-06`. Claude mostró que el puntaje ya estaba en pantalla, que el guardado del récord de ARQ-03 es de PRG-03 y que D-140 tenía como fecha límite "antes de HL-06", y preguntó tres cosas. El usuario eligió "Puerto + memoria (Recommended)", "A: cambiar el §11 (Recommended)" y "Récord guardado (Recommended)"; después del plan respondió "ok". Ante el tamaño de la rama (D-137) eligió "Dos PR apilados (Recommended)" |
| Resultado | Issue #37, en dos PR. **1/2** (`feat/hl-06-record-use-cases`): en `hexa_application`, `VariantProgress` con la forma `HighScoreProgress` y `GameResult`, los puertos `IProgressRepository` e `IClock`, `GetProgressUseCase` y `SaveProgressUseCase` (guarda el puntaje solo si supera el récord o si no había, con la fecha del reloj); `FakeProgressRepository` y `FakeClock` como `IClock` en `hexa_test_support`, con sus pruebas (RN-HL-70, RN-HL-71, RN-COM-80); D-142, D-143 (abierta) y ARQ-03 §3 y §4. **2/2** (`feat/hl-06-score-and-record`): `GameCubit` con `RecordUseCases` opcionales (lee el récord al empezar, muestra el turno que termina la partida y después guarda y muestra el récord nuevo, sin perder la vista previa), `GameReady.record`, `MemoryProgressRepository` (uno para toda la app), `SystemClock`, los marcadores PUNTAJE \| RÉCORD de `GamePage` (`recordLabel` en es y en) y la conexión en `HexaLinesModule` y `registerDependencies`. Pruebas del presentador, del repositorio, del reloj, de la pantalla (`lines_score_test`: textos en es y en, el puntaje que suma al colocar una pieza y el récord nuevo al terminar) y de integración. Documentos: D-140 cerrada (el §11 de Lines, Sort y Merge pone el puntaje después de los eventos de las reglas), RN-HL-70 precisada y la trazabilidad de RF-12 y RF-24 |
| Modificaciones del equipo | El usuario eligió las tres decisiones entre las opciones propuestas (D-142: puerto y adaptador en memoria en vez de solo mostrar el récord o de adelantar PRG-03; D-140: cambiar el texto del §11 en vez de reabrir D-94; marcador con el récord guardado en vez del máximo en vivo) y dividir la rama en dos PR apilados. El `architecture-reviewer` no encontró bloqueantes; Claude corrigió los dos puntos importantes (la vista previa que se perdía al mostrar el récord y la comprobación no exhaustiva de `SaveProgressUseCase`) y dejó como D-143 la duda sobre `IProgressModel` (D-99), que el usuario cerró con la opción A (el récord se consolida por su forma). Los puntos menores (`showsRecord` y `RecordUseCases` dicen lo mismo en dos lugares; el patrón de "partida terminada" repetido en el caso de uso y en el *cubit*) quedaron anotados en el PR. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | (1) La primera versión de `GameCubit` guardaba el récord y después emitía el estado nuevo sin la vista previa; el revisor lo detectó y una prueba con un guardado que no termina (`Completer`) lo reproduce: se comprobó que falla sin la corrección. (2) Una historia de 3 h dependía de piezas de otra de 8 h (PRG-03); separar el puerto del adaptador, como en D-136, permitió cumplir los tres criterios sin mezclar los dos Issues. (3) El total de la rama (unas 1300 líneas, dos tercios de pruebas) pasó el umbral de D-137 aunque el código de producción no llegaba a 400; se dividió por capas después de terminar, reconstruyendo las ramas desde el árbol final y comprobando que la segunda quedara igual |

### IA-72 · Prueba del orden completo de las notificaciones de Hexa Lines con el motor (D-140) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Preguntas previas: "que es d140?", "esto es para esos modos de juego no modificariamos los otros modos si modificamos el caso de uso o es puro texto?" y "tiene sentido esto que hicimos en esa implementacion". Después: "Ok, haz el /rule-change para D-140 con la opción A" y "sí, súbela y abre el PR". Ante el conflicto con `main`, el usuario eligió "Reducirlo a la prueba (Recommended)" |
| Resultado | Sin Issue (rama `docs/d-140-notification-order`). Una prueba nueva en `hexa_variants/test/hexa_lines/hexa_lines_tray_test.dart`, grupo `RN-HL §11`, que juega un turno con el `GameEngine` real y comprueba el orden completo: `PhaseChanged → PiecePlaced → LinesCleared → TrayRefilled → ScoreChanged → PhaseChanged`. La prueba que ya había solo veía los eventos de las reglas. El comentario del archivo dice ahora qué cubre. El cambio de los §11 y el cierre de D-140 ya estaban en `main` por HL-06 (IA-74), así que esta rama dejó esos documentos como están en `main` |
| Modificaciones del equipo | El usuario eligió la opción A de D-140. Claude cambió los §11, cerró D-140 y abrió el PR, pero HL-06 se había integrado antes con el mismo cierre; Claude propuso reducir el PR a la prueba o cerrarlo, y el usuario eligió reducirlo. El `architecture-reviewer` no encontró bloqueantes en la prueba. Las pruebas las escribió Claude. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) La prueba pasó a la primera, como se esperaba: comprueba lo que el motor ya hacía. (2) Dos sesiones trabajaban en paralelo en el mismo clon y las dos cerraron D-140; ninguna miró `main` antes de empezar. Antes de un cambio de documentos hay que revisar si `main` ya lo tiene |

### IA-76 · Comillas en la ruta del mensaje para commitlint (lefthook) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 24-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "haz el PR para arreglar lefthook.yml" |
| Resultado | Sin Issue (rama `fix/lefthook-commit-msg-path`). En `lefthook.yml`, el hook `commit-msg` pasa la ruta del mensaje entre comillas (`commitlint --edit "{1}"`), con un comentario que dice por qué. En un *worktree* de git esa ruta es absoluta, dentro del `.git` del clon principal, y tenía espacios ("Hexa Family Games"); sin comillas, `commitlint` recibía la ruta partida, mostraba su ayuda y todo commit fallaba. Se comprobó en un *worktree*: un mensaje inválido lo rechaza `commitlint` y el commit del arreglo pasa con el hook activo. El CI no usa este hook (revisa el título del PR) |
| Modificaciones del equipo | Mientras terminaba el PR de la prueba de D-140 (#138), Claude encontró el fallo y propuso dos caminos: hacer ese commit sin el hook o arreglar el hook en un PR aparte. El usuario eligió hacer aquel commit sin `commitlint`, después de que Claude comprobó a mano que el mensaje pasaba, y pidió después este PR |
| Lecciones | (1) El fallo solo aparece con un *worktree* y una ruta con espacios: en el clon principal git pasa una ruta relativa. (2) Para ver la versión de lefthook, Claude corrió `npx --yes` en el *worktree* sin `node_modules`, lo que puede descargar el paquete de npm; dio la misma versión fija del proyecto y no cambió el repositorio, pero debió usar la copia instalada |

### IA-86 · Sistema de diseño y prototipo en el repo (T-05) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: "Trabajo el Issue T-05 (#72). Quiero llevar al repo el sistema de diseño y el prototipo de pantallas, que hoy están fuera de él", con ocho pasos: leer el Issue, REVISION-DISENO, el sistema (README, decisiones, *handoff*, *tokens*, guías de componentes) y el prototipo con sus capturas; antes de escribir, comparar el sistema y el prototipo con DIS-01 a DIS-16 y con las reglas en una tabla y relacionar cada pantalla con su historia, y esperar el ok; copiar los documentos, las guías y las capturas (menos de 1 MB cada una, sin `.dc.html`, SVG ni fuentes); actualizar REVISION-DISENO y el índice; abrir como pendientes las decisiones nuevas con el siguiente `D-*` libre; correr `tools/docs-check/`, hacer commits pequeños y preparar el PR. Después de las tablas: "Sí, sigue así" |
| Resultado | Issue #72 (rama `docs/t-05-design-system`). `docs/design/sistema/` con README (más un título y una nota de copia fiel), `decisiones.md`, `contraste.md`, `handoff-flutter.md`, `pantalla-carga.md`, `tokens.json` y `componentes/` con la guía de los 21 componentes. `docs/design/pantallas/` con 71 capturas renombradas en minúsculas y guiones (la mayor, 637 KB). REVISION-DISENO: el sistema es la fuente visual y el prototipo la referencia de cada pantalla, con sus enlaces; la tabla de páginas del PDF pasó a captura → historia (§1); §5 concilia DIS-01 a DIS-16 (los 16 cumplen) y §6 agrega DIS-17 a DIS-24. PENDIENTES: D-144 (fuente visual), D-145 («Jugar sin guardar»), D-146 (fuentes empaquetadas) y D-147 (ocultar los símbolos), abiertas con opciones y recomendación. Índice de `docs/README.md` al día |
| Modificaciones del equipo | @dicpc aceptó las recomendaciones de Claude: guardar en un *stash* el trabajo sin commit de la rama anterior y partir de `main`; copiar las guías de componentes en inglés, como en el origen, con una nota; que en la bandeja de Sort con «Siguiente» y en el deshacer de la derrota de Merge mande la regla (DIS-17 y DIS-18) sin abrir una decisión; agregar D-147 a las tres decisiones pedidas; no copiar la captura de carga repetida ni la miniatura del prototipo; dejar la «Racha ×2» como pregunta para quien diseñó |
| Lecciones | (1) La rama de trabajo anterior proponía D-117 a D-120 sin commit, pero en `main` esos IDs ya eran las decisiones de AWS: `main` local iba 28 commits atrás. Se detectó al comparar con `origin/main` antes de escribir, y `next_id.py` confirmó D-144. (2) Dos capturas del prototipo eran idénticas byte a byte (carga normal y con «Reducir movimiento»): se vio por el tamaño y se comprobó con `cmp`. (3) Varias contradicciones solo aparecen en las capturas, no en las guías (el deshacer en la derrota de Merge, la racha ×2), así que revisar las dos fuentes valió la pena. (4) `check_shared.py` marca `APPROVED-TOOLS.md` como distinto porque el clon local de `hexablock-api` está atrasado; en `origin/main` los dos son iguales |

### IA-87 · Decisiones de la interfaz antes de NAV-01 (D-148 a D-153) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: "Voy a empezar las historias de interfaz (NAV-01 a NAV-08, PRG-01, PRG-02). Lee CLAUDE.md, las reglas de la app, ADR-001, ARQ-01, ARQ-03 (§4 y §6), REVISION-DISENO, el sistema de diseño y el prototipo. Para cada punto (widgets base, navegación, audio, SVG, fuentes, *tokens*, estructura de `frameworks/ui/` y ARB), dame 2 o 3 opciones con ventajas, desventajas y una recomendación, verificando en pub.dev los paquetes. No escribas código. Cuando elija, agrégalas como abiertas en PENDIENTES y prepara la rama, el commit y el PR". Después de las opciones: "Sí, con las recomendaciones" |
| Resultado | Rama `docs/ui-decisions`, apilada sobre `docs/t-05-design-system` (#140), porque cita el sistema de diseño y D-146 que todavía no están en `main`. PENDIENTES: D-148 (Material con `material_ui` envuelto en componentes propios), D-149 (`Navigator` con `AppRoute` sellada, sin `go_router`), D-150 (`audioplayers`), D-151 (`flutter_svg`), D-152 (*tokens* a mano con una prueba contra `tokens.json`) y D-153 (estructura de `frameworks/ui/` y ARB), abiertas con opciones, recomendación y los datos de pub.dev. Las fuentes no tienen ID nuevo: ya eran D-146 |
| Modificaciones del equipo | @dicpc aceptó las seis recomendaciones sin cambios; el equipo las cierra en el PR |
| Lecciones | (1) Desde Flutter 3.47 Material es un paquete aparte (`material_ui`): el *handoff* lo da por incluido, y por eso el comentario de `hexablock_app.dart` lo dejaba como decisión. (2) El punto de las fuentes ya estaba abierto como D-146: se buscó en PENDIENTES antes de numerar para no duplicarlo. (3) El componente `TextField` del sistema choca con el de Material: de ahí el prefijo `Hexa` en D-153 |

### IA-88 · Cierre de las decisiones de la interfaz (D-144, D-146, D-148, D-149, D-151 a D-153) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "/implement-story NAV-01" con la condición de detenerse si las decisiones de UI no estaban cerradas en `docs/DECISIONES.md` o si T-05 no estaba en `main`; después de avisar: "Listo" y, ante la propuesta de abrir un PR que las cerrara con las opciones recomendadas, "Sí, ábrelo" |
| Resultado | Sin código. Rama `docs/close-ui-decisions` desde `main`. DECISIONES: sección «Interfaz (25-11)» con D-144, D-146, D-148, D-149 y D-151 a D-153 cerradas con la opción recomendada. PENDIENTES: se borran las cerradas y vuelve D-150 (audio), que se había perdido. REVISION-DISENO: la cabecera y DIS-22 citan las decisiones cerradas. Se recupera IA-87 |
| Modificaciones del equipo | El equipo cerró todas con la opción recomendada; D-145, D-147 y D-150 siguen abiertas porque no bloquean NAV-01 |
| Lecciones | El PR apilado #141 se integró 46 s después de #140, cuando su base (`docs/t-05-design-system`) ya estaba integrada con *squash*: su contenido quedó en esa rama y nunca llegó a `main`. Antes de integrar un PR apilado hay que cambiar su base a `main`. Se detectó al revisar `main` antes de empezar NAV-01 |

### IA-89 · Tema de la app desde el sistema de diseño (NAV-01, 1/3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "/implement-story NAV-01" con contexto de la interfaz: crear la base que usarán las demás pantallas según D-144 a D-153 (tema con los *tokens* en una `ThemeExtension` y las fuentes TTF empaquetadas, i18n, navegación y get_it), los componentes VariantCard, TopBar, RoundIconButton, Icon, Menu y Abi, `HomeCubit` y la pantalla, pantallas provisionales donde falten, pruebas a 360 y 390 de ancho, verificar cada dependencia en pub.dev y pedir el `architecture-reviewer`. Después del plan: "Sí, sigue" |
| Resultado | Issue #24, primer PR de tres (D-137; subtareas agregadas al Issue). `material_ui` y `flutter_svg` (flutter.dev, verificados en pub.dev). Fredoka y Nunito variables descargadas de `google/fonts` con su `OFL.txt` (D-146). Los SVG de iconos, juegos y Abi copiados del sistema. Cada SVG trae un manifiesto C2PA firmado por Anthropic: Claude participó en su creación junto con el sistema de diseño, en claude.ai el 13-11-2026 con Claude Opus 5.5 (`claude-opus-5-5`). Prompt (reconstruido el 30-11 a partir del resultado, no es el literal): "Crea el sistema de diseño de HexaBlock Suite, una app móvil con cuatro juegos de tablero (Hexa Lines, Fit, Sort y Merge): un tema claro en tonos pastel con sus *tokens* de color, tipografía, espaciado, radios y sombras, las guías de los componentes, los iconos y las ilustraciones en SVG, y las medidas para implementarlo en Flutter, cuidando el contraste y que el color nunca sea la única señal". Los manifiestos se conservan como evidencia de procedencia (§7.2). `HexaColors`, `HexaRadii` y `HexaShadows` (`ThemeExtension`), `HexaSpacing`, `HexaBorders`, `HexaSizes`, `HexaTypography` y `HexaTheme`; una prueba compara cada valor con `tokens.json` en las dos direcciones (D-152). `HexaBlockApp` pasa a `MaterialApp` con las traducciones de Material de `material_ui`. La partida de Hexa Lines usa los *tokens*; `AppColors` y `AppSizes` quedan solo con lo que el sistema no define |
| Modificaciones del equipo | @dicpc aceptó el plan, la división en tres PR, las dos decisiones nuevas de Inicio (se abren en el PR 3) y la descarga de las fuentes |
| Lecciones | (1) Con `material_ui`, los *delegates* que genera `gen-l10n` (`GlobalMaterialLocalizations` de `flutter_localizations`) ya no sirven: en español Material no encontraba sus textos y fallaron 3 pruebas; se usan los de `material_ui`. (2) Las fuentes de `google/fonts` son variables: el peso solo no elige el eje, así que cada estilo fija también `FontVariation.weight`. (3) El `architecture-reviewer` no encontró bloqueantes; se aplicaron tres mejoras (el borde discontinuo de la bandeja lee el tema, el tamaño de icono del tema usa su *token* y la prueba dice qué estilo falla). (4) Al abrir la app en un dispositivo, los textos salían en rojo con doble subrayado amarillo: las pantallas pintan el fondo sin un `Material` por encima y las pruebas no miraban el estilo. Lo vio la persona del equipo; se corrigió con un `Material` en el `builder` de `MaterialApp` y una prueba (con Claude Sonnet 5.5, `claude-sonnet-5-5`) |

### IA-93 · Perfiles y progreso por nivel en la capa de aplicación (PRG-03, PR 1 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Antigravity con Gemini 4 Neon (High); subagente `architecture-reviewer` |
| Prompt | `implementa la historia PRG-03 siguiendo implement-story`. Se propusieron 3 decisiones de alcance (dejar `saved_games` para NAV-04, incluir `LevelsProgress` y `LevelAttempt` agnósticos a la variante, y crear las 6 tablas en v1 manteniendo el respaldo de Android para Drift) junto con el plan en 2 PR apilados (D-137). El usuario respondió: "Acepto las recomendaciones y empieza, me gusta el plan". |
| Resultado | Issue #56 (PR 1/2, rama `feat/prg-03-progress-application`). En `packages/hexa_application`: `Profile`, `ProfileKind` y `IProfileRepository` (`active`, `activate`, `guest`); `LevelAttempt`, `LevelsProgress`, `GameResult` sellado en `HighScoreResult` y `LevelCompletedResult`; actualización de `GetProgressUseCase` y `SaveProgressUseCase` para usar el perfil activo vía `IProfileRepository` y consolidar intentos de nivel con `IProgressModel<LevelAttempt>` (desempate por `achievedAt` más antiguo, ARQ-04 §3). En `packages/hexa_test_support`: `FakeProfileRepository` y sus pruebas. En `app/`: `MemoryProfileRepository` temporal y cableado de `GameCubit`, `dependencies.dart` y `HexaLinesModule`. Pruebas unitarias en `profile_test.dart`, `progress_test.dart`, `get_progress_use_case_test.dart` y `save_progress_use_case_test.dart`. |
| Modificaciones del equipo | El usuario aceptó las 3 recomendaciones de alcance y el plan en 2 PR apilados. Las pruebas fueron revisadas y aprobadas por @DanielHaro28 (D-59). |
| Lecciones | (1) El `switch ((input, saved))` sobre una tupla en Dart 3 requiere enlazar la variable del patrón (`final HighScoreProgress current`) para promover el tipo no anulable del campo en el `return`. (2) El `architecture-reviewer` señaló como mejora futura alinear `SavedGameKey` con el perfil activo al conectar `saved_games` en Drift y considerar atomicidad en `SyncProgressUseCase` cuando consolide en paralelo. (3) Al verificar `next_id.py` tras `git fetch`, se detectaron IDs ya usados en ramas remotas no integradas, evitando colisiones. |

### IA-90 · Componentes del sistema de diseño (NAV-01, 2/3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | El mismo de IA-89 ("/implement-story NAV-01" con el contexto de la interfaz y "Sí, sigue"); después del PR 1: "Continua" |
| Resultado | Issue #24, segundo PR de tres. En `app/lib/frameworks/ui/components/` (D-153): `HexaIcon` (los 23 iconos), `HexaAbi` (3 poses), `HexaTappable` (reposo, presionado con la sombra interior, desactivado con borde discontinuo y anillo de foco, sobre `InkWell` de Material sin onda, D-148), `HexaRoundIconButton` (56 o 48, insignia con su lectura), `HexaTopBar`, `HexaMenu` (sobre `MenuAnchor`, se abre hacia el lado con espacio) y `HexaVariantCard` (pie sellado: texto con icono o «Nuevo»; menú opcional). Ningún componente conoce un juego: la tarjeta recibe textos, ilustración y acciones. 34 pruebas de widget |
| Modificaciones del equipo | Pendiente de la revisión de las pruebas por una persona (D-59) |
| Lecciones | (1) `MenuAnchor` siempre abre el menú hacia el final de la línea desde su punto de anclaje; con `bottomEnd` quedaba en pantalla solo porque Flutter lo reacomodaba. Lo vio el `architecture-reviewer`, una prueba lo confirmó y se corrigió anclando en la dirección inversa. (2) `addTearDown(handle.dispose)` no sirve en `testWidgets`: la verificación de los *handles* de semántica corre antes. (3) Los SVG del sistema traen metadatos C2PA que `flutter_svg` ignora con un aviso; se copiaron sin tocar |

### IA-91 · Pantalla de inicio y navegación (NAV-01, 3/3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | El mismo de IA-89 ("/implement-story NAV-01" con el contexto de la interfaz y "Sí, sigue"); después del PR 1: "Continua" |
| Resultado | Issue #24, último PR de tres. Navegación con `AppRoute` sellada y `AppNavigator` sobre `Navigator`; `pageFor` en `config/` construye cada pantalla con un `switch` exhaustivo (D-149). `HomeCubit` (capa 3) lee el progreso de cada juego con `GetProgressUseCase` y dice qué muestra cada pie (D-155); no conoce ningún juego. `HomeScreen` y `HomeView` (capa 4) recorren el catálogo de `config/game_catalog.dart` (RN-COM-01, 02): Lines y Merge abren partida, Fit y Sort sus niveles. Pantalla provisional para los niveles, Merge y Ajustes. 20 claves nuevas en es y en. `main` abre el inicio. D-154 y D-155 abiertas en PENDIENTES con la opción aplicada; trazabilidad de RF-01 al día. `HexaVariantCard` deja `LayoutBuilder` para que las tarjetas de una fila midan lo mismo |
| Modificaciones del equipo | Pendiente de la revisión de las pruebas por una persona (D-59) |
| Lecciones | (1) `LayoutBuilder` no da medidas intrínsecas, así que la tarjeta no podía ir en una fila con `IntrinsicHeight`; las pruebas de la tarjeta sola no lo mostraban. (2) En una prueba, `IntrinsicHeight` por fuera de un `SizedBox(width)` mide el texto con todo el ancho de la pantalla: el ancho va por fuera. (3) Con Abi de 240 dp, como pide el sistema, Inicio no cabe en 844 dp y las tarjetas de abajo quedan bajo el pliegue; el prototipo la ponía de 120 al lado del título. Queda para @dicpc. (4) El `architecture-reviewer` no encontró bloqueantes; se aplicaron sus mejoras: el ciclo de imports entre `dependencies.dart` y `app_pages.dart` (ahora `game_launcher.dart`), las 2 columnas en una constante, un `group` que citaba una regla ajena (RN-HL-70) y la prueba de que Inicio relee el récord al volver |

### IA-92 · Persistencia local con Drift para perfiles y progreso (PRG-03, PR 2 de 2, D-156) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Antigravity con Gemini 4 Neon (High); subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Continuación de PRG-03 en rama apilada (PR 2/2). Ante el hallazgo bloqueante de `architecture-reviewer` sobre la dependencia Capa 3 → Capa 4 de los repositorios Drift, el usuario pidió explicación, preguntó por el puerto entre Capa 4 y Capa 2 y decidió: "Aplica A, y despues quiero que hagas la verificacion del PR dos de nuevo que este todo bien". |
| Resultado | Issue #56 (PR 2/2, rama `feat/prg-03-drift-persistence`). Dependencias verificadas en `pub.dev`: `drift`, `drift_flutter`, `drift_dev` y `build_runner`. En `app/lib/frameworks/persistence/` (capa 4, D-156): `AppDatabase` (`schemaVersion = 1` con las 6 tablas de ARQ-04 §2, perfil `guest` sembrado en `onCreate` y `PRAGMA foreign_keys = ON`), `drift_error.dart` (`runDrift` → `PersistenceException`), `DriftProfileRepository` (`insertOnConflictUpdate` en transacción para no disparar `ON DELETE CASCADE`) y `DriftProgressRepository` (carga y guardado transaccional de `HighScoreProgress` y `LevelsProgress`, `pending`/`revision` de D-49). Retiro de los repositorios en memoria de perfil/progreso y actualización de `dependencies.dart` y `hexa_lines_module.dart`. Pruebas de integración con `NativeDatabase.memory()` y archivo SQLite temporal en `drift_profile_repository_test.dart`, `drift_progress_repository_test.dart` y `hexa_lines_game_test.dart` (reapertura sin conexión). Documentos: `D-156` en `DECISIONES.md`, `ARQ-03-APP-DETALLE.md` §4 y trazabilidad de `RF-24` y `RF-60` en `05-TRAZABILIDAD.md`. Verificación completa en verde, incluido `flutter build apk --debug`. |
| Modificaciones del equipo | El usuario eligió la opción A propuesta por la revisión de arquitectura: mover `DriftProfileRepository`, `DriftProgressRepository` y `drift_error.dart` a `app/lib/frameworks/persistence/` (capa 4) implementando directamente los puertos de capa 2, en lugar de mantener consultas Drift en `adapters/repositories/`. Las pruebas fueron revisadas y aprobadas por @DanielHaro28 (D-59). |
| Lecciones | (1) `architecture-reviewer` detectó una contradicción entre documentos (`ARQ-01-APP` §2 y `capas.mmd` vs. `ARQ-03` §4 y `clases-aplicacion.puml`): ubicar los repositorios Drift en `adapters/repositories/` generaba imports de capa 3 → capa 4; moverlos a `frameworks/persistence/` dejó 0 bloqueantes en la segunda revisión. (2) En `testWidgets`, abrir y cerrar `NativeDatabase(file)` directamente dentro del cuerpo de prueba se bloquea en la zona `FakeAsync`; envolver la configuración y cierre en `tester.runAsync` resolvió el *timeout* manteniendo determinismo. (3) Usar `insertOnConflictUpdate` en lugar de `insertOrReplace` en `profiles` evita que SQLite dispare `ON DELETE CASCADE` sobre `records` y `level_results`. (4) Volver a correr `next_id.py` antes de cerrar el PR detectó IDs recién usados en otra rama remota, evitando colisiones al reasignar a `D-156` e `IA-92`. |

### IA-94 · Revisión de los PR de PRG-03, correcciones y decisiones D-156 y D-158 (#142, #147) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "Revisa exhaustivamente los PR de PRG-03" y, después de la revisión, "Corrige primero lo que no necesita decisión, y hazme una lista con las que requieren decisión"; ante las opciones: "1A, 2A, 3A, 4C, 5 lo que creas recomendado y sube las ramas y actualiza los repos" |
| Resultado | Issue #56. Revisión de #142 y #147: formato, `dart analyze --fatal-infos`, `check_architecture`, pruebas de `hexa_application`, `app` y `hexa_test_support`, y regeneración de `app_database.g.dart` con `build_runner` (igual salvo fin de línea). **#142** (`feat/prg-03-progress-application`): integra `main` con un merge (D-137); su entrada de IA pasa de IA-88, que ya usaba `main` (#143), a **IA-93**; el desempate del mejor intento cita ARQ-04 §3 y no RN-COM-105 (que es el empate del ranking); la prueba del empate se renombra (`..._achieved_later`) y se agrega el caso a la misma hora. **#147** (`feat/prg-03-drift-persistence`): integra #142; `DriftProfileRepository.activate` actualiza solo el nombre y la marca de activo de un perfil existente, así no pisa su `kind` ni su `createdAt`; `active()` devuelve el invitado si no hay perfil activo (lo que promete el puerto) y lanza `PersistenceException` si hay más de uno; un `kind` desconocido da `PersistenceException` y no un `ArgumentError` (D-39); volcado del esquema v1 en `app/drift_schemas/drift_schema_v1.json` y su mención en ARQ-04 §6; D-156 cita ARQ-04 §3 para el desempate. Cuatro pruebas nuevas en `drift_profile_repository_test.dart` y una en `save_progress_use_case_test.dart`. **Decisiones del usuario:** D-158 (4C): puerto `IUnitOfWork` en la capa 2, `SaveProgressUseCase` lee, consolida y escribe dentro de `run`, `FakeUnitOfWork` en `hexa_test_support`, `MemoryUnitOfWork` en el #142 y `DriftUnitOfWork` (transacción de Drift) en el #147; las pruebas de guardados simultáneos fallan sin la unidad (se comprobó quitándola). D-156 (2A y 3A): puntos 1 a 3 ratificados y el punto 4 ampliado a todo repositorio sobre un framework; ARQ-01-APP-GENERAL (§2, §3, §4.2 a §4.4, §8), ARQ-02 §9.4, ARQ-03 (§4, §7, §8), ESTRATEGIA-PRUEBAS, `capas.mmd`, los dos `.puml` y `.claude/rules/app-layers.md` y `application.md` al día; `tool/check_architecture.dart` falla si `app/lib/adapters/` importa `frameworks/` o `package:drift` (probado con un archivo de prueba). Trazabilidad de RF-60. La aprobación de la herramienta (1A) va en un PR pareado aparte, con los dos repos |
| Modificaciones del equipo | @DanielHaro28 revisó las 12 pruebas nuevas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12): 4 de `drift_profile_repository_test`, 3 de `save_progress_use_case_test`, 2 de `fake_unit_of_work_test` y 3 de `drift_unit_of_work_test`. El usuario eligió las opciones recomendadas de las cuatro decisiones (1A, 2A, 3A, 4C) y dejó a criterio de Claude la quinta: el control de `*.g.dart` en el CI va a un Issue aparte, porque cambia un *workflow* y no es de PRG-03. `capas.png` falta exportarlo a mano desde `capas.mmd` (D-43) |
| Lecciones | (1) `next_id.py` en la rama no basta si `main` avanza después: el IA-88 estaba libre cuando se escribió y lo tomó #143 antes de integrar. (2) Un cambio de capa como el de D-156 toca más que la tabla de ARQ-03: ARQ-01-APP-GENERAL, `capas.mmd`/`capas.png`, los dos `.puml` y dos reglas de `.claude/rules/` dicen lo contrario. (3) Las transacciones de Drift se atan a la zona, así que una unidad de trabajo en la capa 2 no obliga a cambiar los repositorios: su propia transacción pasa a ser un *savepoint* |

### IA-95 · Aprobación de Antigravity como segunda herramienta de agente (D-159) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 25-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | En la revisión de los PR de PRG-03 (app #142 y #147), Claude señaló que se habían hecho con Antigravity, que no estaba aprobada (D-86, D-87), y propuso tres opciones: aprobarla, registrar una excepción o rehacer los PR. El usuario respondió "1A, 2A, 3A, 4C, 5 lo que creas recomendado y sube las ramas y actualiza los repos" |
| Resultado | Rama `docs/approve-antigravity` en los dos repos (`/paired-change`). D-159 en `DECISIONES.md` de cada repo. Documentos compartidos, copiados byte a byte: `docs/ai/APPROVED-TOOLS.md` (fila de Antigravity con sus cuatro condiciones; Claude Code sigue como principal y única con configuración), ADR-001 §2.6 (revisión 2.3) y SECURITY-BASELINE §6. Fila de Antigravity en la §1 de este archivo |
| Modificaciones del equipo | El usuario eligió la opción A, la recomendada era B (excepción puntual). Las cuatro condiciones las redactó Claude a partir de los controles que Antigravity no recibe de `.claude/` (SEC-AGT-02, 03, 05); el equipo las confirmó (registrado el 04-12) |
| Lecciones | Una herramienta que no lee `.claude/` deja sin efecto los permisos y los *hooks* de agente; lo único que aplica igual son los *hooks* de git y el CI. Por eso la aprobación lleva condiciones de uso y no solo la fila de la lista |

### IA-96 · El CI comprueba que el código generado por Drift está al día (#149) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "Implementa el #149" (el Issue lo abrió Claude en la revisión de PRG-03, IA-94) |
| Resultado | Issue #149 (rama `ci/drift-generated-code`). Paso nuevo en el job `flutter` de `.github/workflows/ci.yml`, después de las dependencias: corre `dart run build_runner build --delete-conflicting-outputs` en `app/` y falla si `git status --porcelain -- '*.g.dart'` no está vacío, así detecta un archivo cambiado y también uno generado que nunca se subió. Sin acciones nuevas ni permisos nuevos. Documentos: ARQ-01-APP §8 (fila del control) y ARQ-04 §6. Se simuló el paso como en el runner (un *worktree* con `core.autocrlf=false`): pasa con el código actual y falla en dos casos, con una columna nueva sin regenerar y con el archivo generado fuera del índice |
| Modificaciones del equipo | Cambia un *workflow* (SEC-AGT-05): se avisó al equipo (registrado el 04-12) |
| Lecciones | (1) En el repo los archivos generados están con LF, y el runner no convierte los fines de línea, así que el `git status` no da falsos positivos; en Windows con `core.autocrlf=true` sí podría marcar el archivo, por eso la prueba local se hizo con `autocrlf=false`. (2) `git diff --exit-code`, la propuesta original del Issue, no ve un archivo generado nuevo que nadie subió; `git status --porcelain` sí. (3) El *hook* de git bloqueó un `--no-verify` en la prueba; el caso se armó sin commit, sacando el archivo del índice |

### IA-97 · `ICommandService` con `Either` y `ExceptionAspect` (TEC-03, PR 1 de 2, D-160 y D-161) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "/implement-story TEC-03. Pero te digo ciertos lineamientos, quiero que los aspectos queden como el capitulo 10 del libro 08_2019_Mark Seemann, Steven van Deursen - Dependency Injection Principles, Practices, and Patterns, pero en vez de devolver void que sea un eather<l,r> o se le puede poner otro nombre para manejar errores y resultados, para no tener que envolver casos de uso varias veces con el mismo aspecto". Después: "necesito que ICommandService<TCommand>, su funcion regrese un eather <l, r>", "1 fijo, 2 [...] si falla en el momento de conectarse a la api ese error lo lanza el adaptador no?, 3 sí, pero sabiendo que no se pueden repetir aspectos sobre un mismo caso de uso [...], 4 sí entra", "volvamos al command service que dice el libro" y "Sí, dale, empieza con el PR 1" |
| Resultado | Issue #66, primera de dos partes (D-137). `ICommandService<TCommand, TResult>` con `Future<Either<AppFailure, TResult>>`, `Either`/`Left`/`Right`, la base `Aspect` (rechaza dos aspectos del mismo tipo en una cadena) y `ExceptionAspect` en `hexa_application`, que reemplazan a `UseCase`, `Result` y `ErrorHandlingAspect`; los 5 casos de uso devuelven `Right`, y `StartGameUseCase`, `Left(RuleFailure)` en vez de lanzar (`RuleException` se eliminó). `GameCubit`, `HexaLinesModule` y sus pruebas migrados; `.right` en `hexa_test_support`. Pruebas nuevas: `either_test`, `aspects/aspect_test`, `aspects/exception_aspect_test`. D-160 y D-161 en `DECISIONES.md`; ARQ-03 §1, §2, §3 y §5.1, ARQ-01, `clases.puml`, `clases-aplicacion.puml`, `.claude/rules/application.md` y el `architecture-reviewer` actualizados |
| Modificaciones del equipo | Claude recomendó mantener el nombre `Result<T>` (ya en ARQ-03); el usuario pidió `ICommandService` y `Either<L, R>`, como en el libro. Entre `L` fijo y genérico eligió `L` fijo en `AppFailure` después de una explicación con código. Pidió que los casos de uso no lancen sus fallos, y que un aspecto no se repita sobre un mismo caso de uso: Claude lo hizo cumplir en el código con la base `Aspect`. Pidió leer el libro antes de seguir: Claude lo leyó del PDF del usuario (cap. 10, §10.3) y la decisión dice en qué se aparta (resultado en lugar de `void` y sin abstracción aparte para las consultas). Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | Los subagentes `architecture-reviewer` y `security-reviewer` no encontraron bloqueantes; lo que señalaron se corrigió en la misma rama (ver §4.2). El primer plan se armó sobre una copia de `main` atrasada 34 commits y suponía que `hexa_application` estaba vacío; al actualizar la rama aparecieron 5 casos de uso, `ErrorHandlingAspect` y los IDs D-117 a D-120 ya usados, y el plan se rehízo en dos PR apilados. El PR abierto de NAV-01 (#146) usa los tipos viejos: el PR que se integre segundo ajusta unas 5 líneas |

### IA-98 · Registro en la consola de la plataforma y redacción (TEC-03, PR 2 de 3, D-163 y D-164) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Después del PR 1 de TEC-03: "El log, de los errores donde queda?", "aja y como nosotros detectamos errores si no tenemos logs??", "sigamos con el PR 2" y, ante un PR de unas 1.780 líneas, "A, dividelo en dos PR" |
| Resultado | Issue #66, segunda de tres partes (D-137). Puerto `ILogger`/`LogEntry`; `Redactor` (por clave y por la forma del valor: correo, JWT, `Bearer`, campos secretos dentro del texto de un objeto); `ExceptionAspect` registra un error inesperado con su tipo y su *stack*. `PlatformLogger` (todo en desarrollo; en *release*, solo advertencias y errores, del error solo su tipo y su *stack*, y con los datos redactados otra vez) e `installErrorHandlers` en `main.dart`. El módulo de Hexa Lines le pasa el *logger* a `ExceptionAspect`. `check_architecture.dart` busca `ILogger` e `IMetrics` también en la capa 3. D-163 en `DECISIONES.md`, D-164 abierta en `PENDIENTES.md`; ARQ-03 §4, §5.1, §6 y §10; `clases-aplicacion.puml`; trazabilidad. Pruebas: `redactor_test`, `exception_aspect_test`, `platform_logger_test`, `error_handlers_test` |
| Modificaciones del equipo | Claude propuso solo la consola de la plataforma; el usuario preguntó cómo se detectarían los errores sin registros, y la decisión se amplió: advertencias y errores también en *release* (sin datos), manejadores globales para lo que pasa fuera de los casos de uso, y el reporte remoto como decisión abierta (D-164, con la recomendación de no agregar un servicio para la entrega). El usuario eligió dividir el PR; la línea de corte original (capa 2 contra app) dejaba la app sin compilar, y Claude la cambió a "dónde va el registro" contra "los aspectos de la historia". Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | `security-reviewer` y `architecture-reviewer` encontraron que el manejador de errores por defecto de Flutter imprime el texto del error también en *release*; Claude lo comprobó en el código del SDK antes de corregirlo (ver §4.2) |

### IA-99 · Aspectos de registro y métricas y `AspectChain` (TEC-03, PR 3 de 3, D-162) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma conversación de IA-97 e IA-98: "quiero que los aspectos queden como el capitulo 10 del libro [...] pero en vez de devolver void que sea un eather<l,r>", "4 sí entra" (el aspecto de métricas), "Necesito que me expliques como va a quedar toda esta implementacion ahora" y "sigamos con el PR 2" |
| Resultado | Issue #66, última de tres partes (la cierra). `LoggingAspect` (inicio, fin, duración, resultado; los datos solo en desarrollo, redactados), `CommandDescriber` y `SilentDescriber` (Strategy), `MoveDescriber` (el tablero antes y después de cada movimiento, enunciado §3.5), `MetricsAspect` con presupuesto (RNF-31), puerto `IMetrics` y `AspectChain` (el `Decorate` del cap. 10, en orden fijo). En la app, `LogMetrics` y el módulo de Hexa Lines envolviendo cada caso de uso según la matriz de ARQ-03 §5.3. D-162 en `DECISIONES.md`; ARQ-03 §4, §5 y §7; T-09 (#152) y T-10 (#153) en el plan; diagrama; trazabilidad. Pruebas: `logging_aspect_test`, `metrics_aspect_test`, `move_describer_test`, `aspect_chain_test`, `log_metrics_test` |
| Modificaciones del equipo | El usuario confirmó que `MetricsAspect` entra en TEC-03 y que los reintentos y la sesión llegan con sus historias (T-09, T-10). Pidió una explicación completa de cómo queda la implementación antes de empezar. Ante la revisión, el usuario aceptó que la medición de `CheckMove` se escriba en el registro en cada paso del arrastre, solo en desarrollo (D-162). Aceptó también la recomendación de no redactar `displayName` (D-163). Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | `architecture-reviewer` encontró pruebas de `AspectChain` que pasaban aunque `wrap` dejara de pasar `budget`, `describe` o `verbose`, y que `_failureDetails` no tenía prueba (ver §4.2) |

### IA-100 · Revisión de los pendientes: diez decisiones abiertas y dos nuevas (D-121 a D-166) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Ok vamos con los pendientes, cuales son y dame sus opciones, recomendaciones y trazabilidad real que harian cada opcion en mi proyecto, tambien un porcentaje de seguridad que esa solucion arregla el problema". Después, una por una: "explícamela más a fondo", "Eligo B y la pregunta la i", "Elijo D", "Elijo A, la toma dicpc", "Elijo A+", "A y la pregunta la tienes que expandir como estas ahorita", "B con t2", "B con paired-change", "A en el mismo paired-change", "C′ y armame el mensaje a dicpc", "Pon el mensajes en sus PR respectivos, A sigamos" y "A, arma los PR" |
| Resultado | Sin Issue propio (decisiones). D-121, D-122, D-125, D-128, D-130, D-145, D-147, D-150 y D-164 cerradas en `DECISIONES.md`, y dos nuevas que salieron de la revisión: D-165 (la partida guardada de un nivel actualizado sigue con su versión) y D-166 (qué sonido toca cada evento y cuándo). D-20 sigue abierta, con la propuesta de cuadrados corregida (RN-TOP-21). Reglas nuevas RN-COM-114 y RN-COM-115, historia PRG-05 (Issue #157, @dicpc) y la mejora de los símbolos (#158); requisitos, trazabilidad, plan, ARQ-01, ARQ-02, ARQ-03, `.claude/rules/engine.md`, el sistema de diseño, REVISION-DISENO, ESTRATEGIA-PRUEBAS §9.1 y `README.md`. Un comentario en el PR #146 sobre el catálogo del inicio duplicado. Lo que cambia los documentos compartidos (D-121, D-122 en SECURITY-BASELINE; D-150 en ADR-001) va en un `/paired-change` aparte |
| Modificaciones del equipo | El usuario eligió cada opción después de pedir la explicación a fondo. En D-125 la recomendación cambió durante la revisión: la de `PENDIENTES.md` (A) no resolvía Continuar, y el usuario eligió B con el catálogo. Eligió que PRG-05 la tome @dicpc, que la mejora de los símbolos quede en el *backlog* (A+) y que D-121 y D-122 vayan juntas a SECURITY-BASELINE. Pidió expandir la pregunta de los sonidos con el mismo detalle que las demás, y de ahí salió D-166, que precisa D-32 a pedido explícito. En D-164 dijo "A" y quedó registrada con el procedimiento para leer un error del APK (A′) |
| Lecciones | Revisar cada pendiente contra el código cambió varias recomendaciones: la de D-125 (Continuar), la de D-130 (la lista de nombres prohibidos a mano dejaba pasar una variante nueva sin avisar) y el riesgo de D-122 y el alcance de D-164, que la descripción original exageraba o atribuía a un documento que no aplicaba (ver §4.2). Los porcentajes de seguridad son estimaciones de la IA, no mediciones |

### IA-101 · Despliegue y audio en los documentos compartidos (D-121, D-122 y D-150) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma revisión de los pendientes de la app: "B con paired-change" (D-121), "A en el mismo paired-change" (D-122), "A" (D-150) y "A, arma los PR" |
| Resultado | Sin Issue propio (decisiones; se implementan en TEC-10, api #16, y NAV-02, app #25). SECURITY-BASELINE: SEC-WEB-01 suma la clave del CI restringida al script de despliegue con el usuario `deploy` (D-121), y SEC-WEB-03 y el Environment `production` suman la huella del servidor en `EC2_KNOWN_HOSTS` (D-122). ADR-001 §2.1: el audio usa `audioplayers` (D-150), revisión 2.4. D-121, D-122, D-128 (las horas reales en el PR, en los dos repos) y D-150 en el `DECISIONES.md` de la API, con el mismo texto que en la app. Dos PR enlazados, uno por repo |
| Modificaciones del equipo | El usuario eligió B en D-121 (un usuario `deploy` con `sudo` solo para el script, en vez de restringir la clave de `ubuntu`) y pidió que el control quedara en SECURITY-BASELINE con `/paired-change` y no solo en `DEPLOY.md`. Pidió que D-122 fuera en el mismo cambio, y confirmó después que D-128 aplica también a la API |
| Lecciones | La descripción original de D-122 decía que sin verificar la huella el CI le entregaba la clave a un servidor falso; en SSH la clave privada nunca viaja (RFC 4252 §7), y el riesgo real es hablar con un impostor |

### IA-102 · Horas reales en cada PR (T-11, D-128) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 26-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma revisión de los pendientes: "Elijo D" (D-128), "D128 Sip" (también en la API) y "Sí, arranca con D-128, y mergea los PR que esten listos" |
| Resultado | Issues app #161 y api #65 (T-11). En los dos repos: la sección `## Real hours` de la plantilla de PR, el workflow `.github/workflows/pr-body.yml` (falla sin la línea `- Real hours: <n>`; corre también al editar la descripción, la lee por `env`, tiene su propio `concurrency` y no corre en los PR de Dependabot), y `/implement-story` y `/ai-usage`, que piden el número a la persona. En la app: `tool/hours_report.dart`, que suma las horas de los PR integrados de los dos repos por Issue, a partir de `Closes`/`Refs #n`, y las compara con `PLAN-ENTREGA.md` §5; el plan (§2, §4 y T-11 en M1), `README.md` y ESTRATEGIA-PRUEBAS §9. La expresión del workflow se probó con 9 descripciones de ejemplo (con CRLF, sin número, con texto, solo dentro de un comentario) y el reporte, contra los PR reales de M1 |
| Modificaciones del equipo | El usuario eligió D entre cuatro opciones y confirmó que aplica a los dos repos. La revisión obligatoria del *ruleset* y el campo **Horas reales** del tablero los hace él a mano. Las horas de este PR las anota él |
| Lecciones | GitHub guarda la descripción de un PR con CRLF, así que la comprobación quita `\r` antes de buscar la línea; sin eso, una descripción bien llena fallaba. La primera versión del workflow tenía un nombre de paso con `: ` sin comillas, que YAML lee como un mapa: GitHub no lo corrió y no avisó en el PR (solo marcó una ejecución fallida en el *push*). Se detectó porque el check `real-hours` no aparecía, y se validó después con el paquete `yaml` de Dart |

### IA-103 · `EXTENSIBILITY.md` con las rutas reales y un registro de variantes para las herramientas (TEC-02, D-130) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 27-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma revisión de los pendientes: "C′ y armame el mensaje a dicpc" (D-130) y "2 horas en cada uno, mergealos y sigue con D-130" |
| Resultado | Issue #65 (TEC-02), una parte. `docs/EXTENSIBILITY.md` reescrita con las rutas del código, un resumen en cinco grupos (lo que nunca cambia, clases nuevas, registro, configuración y datos, documentos) y pasos que faltaban: la carga del JSON en `dependencies.dart`, las carpetas de *assets* de `app/pubspec.yaml`, la tarjeta del inicio, el color del juego, `EventSounds`, el catálogo de niveles y cada esquema del contrato. `tools/variants.json`, el registro de variantes de las herramientas: `tool/check_architecture.dart` arma con él los nombres prohibidos en el motor y en los casos de uso, y falla si las carpetas de variantes o de niveles, o los `enum` del contrato, no coinciden; `check_ids.py` toma de ahí los prefijos y `levelcheck.py`, los conteos de niveles. `/new-variant` y sus evaluaciones, `.claude/rules/engine.md` y la fuente del diagrama de extensibilidad, al día. Cada falla nueva se probó rompiendo el caso a propósito: una carpeta sin registrar, una variante registrada que el motor nombra y que el contrato no conoce, un prefijo nuevo con IDs sin definir, una carpeta de niveles sin registrar y un conteo distinto |
| Modificaciones del equipo | El usuario eligió C′ (la guía completa y un solo registro para las herramientas, sin cambiar el `enum` del contrato ni RN-COM-01) entre tres opciones |
| Lecciones | La lista de nombres prohibidos del motor estaba escrita a mano: una variante nueva que alguien olvidara agregar podía aparecer en el motor sin que el CI fallara. Con el registro, el motor que nombra a `HexaFill` falla en cuanto la variante está registrada, y una carpeta sin registrar también falla. La imagen `extensibilidad.png` queda por exportar desde la fuente (R-04): en esta máquina no hay `mmdc` |

### IA-104 · El nivel de una partida nueva en `NewGameOptions.levelId` (TEC-01, D-125) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 27-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma revisión de los pendientes: "Eligo B y la pregunta la i" (D-125) y "ya puse la hora me que tarde, sigamos" |
| Resultado | Issue #64 (TEC-01), una parte. `NewGameOptions` suma el campo opcional `levelId` (en `==`, `hashCode` y `toString`), sin validarlo, porque si un id existe depende del catálogo de la fábrica; las fábricas que no son por niveles lo ignoran, así que Lines no cambia. `checkVariantFamilyContract` pide `levelBased`, obligatorio como `usesChance`: con `true`, el estado es `ILevelBased` con el id de las opciones y un id que falta o que no está en el catálogo lanza un `ArgumentError`; con `false`, el estado no es `ILevelBased` y la fábrica ignora el `levelId`. `FakeVariantFamily` puede jugarse por niveles (un catálogo de id a ancho del tablero y un `FakeLevelState`), y una prueba del motor le pasa el contrato con y sin niveles, así las pruebas por niveles ya corren. Seis pruebas nuevas de `NewGameOptions` (grupo D-125) y `EXTENSIBILITY.md` al día. Antes del PR, `architecture-reviewer` y `security-reviewer` revisaron el cambio; de ahí salieron la fábrica falsa por niveles, la prueba de que se ignora el nivel y los ids neutros (`level-001`) en las pruebas del motor |
| Modificaciones del equipo | El usuario eligió B con el catálogo ya cargado en la fábrica, entre tres opciones, y que una partida guardada siga con su versión del nivel (D-165). Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | En la primera versión, las pruebas por niveles del contrato no las corría ninguna fábrica: se habrían estrenado con Fit o con Sort. Con la fábrica falsa por niveles se comprobó que fallan si la fábrica no lanza el error con un id desconocido o si el estado no guarda el nivel. Un id como `fit-hex-001` en las pruebas del motor no lo detecta el CI, pero nombra una variante y una figura: se usó `level-001`. Hacer `levelBased` obligatorio obliga a Fit, Sort y Merge a declararlo, como pasa con `usesChance` |

### IA-105 · Dos decisiones abiertas que salieron de las revisiones (D-167 y D-168) y horas reales opcionales y fuera del CI (D-169) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 27-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "si haces codigo o arreglas cosas estas chequeando con los skills de arqui y seguridad…" "las nuevas solo anotalas y despues vemos" y, sobre las horas reales, "Las tareas a mano de D-128" (no se van a hacer) y "si lo de validar horas ya no es obligatorio, pues quitalo del ci y descarta" |
| Resultado | `architecture-reviewer` y `security-reviewer` revisaron los PR #160 a #164 y api #64 y #66. Dos de sus hallazgos son decisiones del equipo y quedan abiertas en `PENDIENTES.md`, cada una con sus opciones y una recomendación: D-167 (qué recibe el jugador si su nivel ya no está al empezar) y D-168 (si se validan las horas reales). Los demás hallazgos quedaron anotados en los Issues que los van a resolver. D-169, en los dos repos: se borra `pr-body.yml`, la línea `- Real hours:` de la plantilla queda opcional, `/implement-story` y `/ai-usage` solo ofrecen anotarla, no se crea el campo del tablero y no se completan las horas de M1; `tool/hours_report.dart` sigue. D-168 se descartó porque, sin el *check*, no hay nada que validar. `PLAN-ENTREGA.md`, `ESTRATEGIA-PRUEBAS.md` y `README.md` al día |
| Modificaciones del equipo | El usuario pidió solo anotar D-167 y D-168, sin decidir todavía, y eligió no hacer las tareas a mano de D-128 entre tres alcances (solo el arreglo del reporte, las tareas a mano o todo D-128) y después pidió sacar el *check* del CI y descartar D-168 |
| Lecciones | Correr solo los scripts del CI no reemplaza a los revisores: desde ahora, los dos revisores corren antes de abrir cada PR |

### IA-106 · `Either` como mónada y CQS en ARQ-03 (T-12, D-170) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 27-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | El usuario pegó cinco observaciones sobre los aspectos ("`Either<L, R>` está implementado como tipo suma, pero aún no expone operaciones de mónada", CQS en `ICommandService`, la unidad de trabajo y `Left`, el guardado sin espera y el orden de métricas y registro) y pidió "Dime como podemos solucionarlas"; después, "acepto tus recomendaciones" |
| Resultado | Issue #166 (T-12), que salió de las observaciones 1 y 2; las demás quedaron en #167 y #168. La IA contrastó cada observación con el código y con D-41, D-158, D-160 y D-161, y propuso opciones con una recomendación para cada una. Aquí: la extensión `EitherOperations` con `fold`, `map` y `flatMap`, y 12 pruebas nuevas (grupo D-170) que comprueban las leyes del funtor y de la mónada, que un `Left` no llama a la función, que un `Right` la llama una vez y que funciona con un tipo de fallo más estrecho en ejecución. ARQ-03 §1 explica la mónada y por qué `ICommandService` también sirve a las consultas (CQS, D-160 no cambia), y la matriz de §5.3 suma la columna «Lee / escribe». `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó las recomendaciones de las cinco observaciones: agregar las operaciones, no reabrir D-160 y documentar la compensación con CQS. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | La primera versión puso los tres métodos en la clase sellada, como en la propuesta pegada. `architecture-reviewer` notó que, por la covarianza de los genéricos de Dart, `flatMap` sobre un `Left<NetworkFailure, int>` visto como `Either<AppFailure, int>` lanza un `TypeError`; una prueba lo confirmó y la extensión lo resuelve. También señaló una prueba de `fold` que pasaba con cualquier `RuleFailure`, porque comparaba su `toString`, y un ejemplo de ARQ-03 (encadenar guardar y sincronizar) que no se puede escribir con un `flatMap` síncrono |

### IA-107 · Fallos de persistencia que no llegan al `Either` (T-13, D-171, D-172) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 27-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma revisión de los aspectos (IA-106), observaciones 3 y 4: "Transacciones (`IUnitOfWork`) viven dentro del caso de uso… cuidado con `Left` + rollback" y "Operaciones de persistencia fire-and-forget escapan de `ExceptionAspect`"; "acepto tus recomendaciones" y, sobre dos hallazgos de los revisores, las opciones (a) |
| Resultado | Issue #167 (T-13). D-171: la extensión `runEither` sobre `IUnitOfWork`, que ante un `Left` lanza una señal privada que no es una `Exception` (si lo fuera, `runDrift` la convertiría en `PersistenceException`), la atrapa afuera y devuelve el `Left` sin cambios; el doc del puerto exige que `run` relance sin cambios lo que lanza `work`, y `FakeUnitOfWork` cuenta en `failed` las unidades que la base de datos desharía. Pruebas en la capa 2 (grupo D-171, con un `Left` de tipo más estrecho) y con Drift real: un `Left` no deja nada escrito y un `runEither` anidado solo deshace su *savepoint*. D-172: el contrato de `ISavedGameRepository` para las escrituras de la cola que fallan (no escapan, se registran solo con `runtimeType`, quedan pendientes por clave, `flush()` las reintenta y lanza, y `load` y `exists` cuentan primero lo pendiente); lo implementa NAV-04. La redacción de RNF-10 en ARQ-03 y `.claude/rules/application.md` coincide ahora con D-163 y el CI. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó no crear todavía un `TransactionAspect` (D-158) y la opción A del guardado sin espera. Entre los hallazgos de los revisores eligió que `load` y `exists` cuenten primero lo pendiente, en vez de hacer `flush()` antes de leer, y ajustar la redacción de RNF-10, en vez de pasarle al repositorio una función en lugar de `ILogger`. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | La primera versión de D-172 prometía que un borrado fallido no dejaba una partida terminada para «Continuar», pero solo `flush()` la reintentaba y `load` leía el disco: lo encontró `architecture-reviewer`, que también notó que la cola tenía que ser por clave y que D-156 deja el repositorio en NAV-04, no en PRG-03. `security-reviewer` notó que «el tipo del error» dejaba abierto registrar el `toString()` de una `SqliteException`, que puede traer la sentencia con el estado de la partida |

### IA-108 · Las métricas por dentro del registro (T-14, D-173) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 27-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | La misma revisión de los aspectos (IA-106), observación 5: "Orden `MetricsAspect` → `LoggingAspect` puede inflar el tiempo medido del frameBudget (16 ms)"; "acepto tus recomendaciones" |
| Resultado | Issue #168 (T-14). D-173 reabre el orden de D-41 y D-161: de afuera hacia adentro, sesión → reintentos → registro → métricas → excepciones → caso de uso. `AspectChain` cambia de lugar los dos aspectos y `LoggingAspect` empieza a contar su `ms` después de describir el comando. Pruebas nuevas (grupo D-173): con un describidor lento, las métricas miden solo el caso de uso y no avisan de los 16 ms, y el `ms` del registro no cuenta la descripción; antes del cambio, la primera medía 21 ms para un caso de uso de 1 ms. ARQ-03 §5, `.claude/rules/application.md`, `clases-aplicacion.puml` y `capas.mmd` al día. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó reabrir el orden (opción A) en vez de dejarlo y escribir que el presupuesto solo vale fuera de *debug*. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | ARQ-03 §5.1 ya decía que las métricas medían el volcado del tablero en desarrollo: el problema estaba documentado, pero no resuelto. `architecture-reviewer` encontró el orden viejo en `capas.mmd`, que la búsqueda de la IA no cubrió porque el diagrama usa los nombres en inglés |

### IA-112 · El aspecto de sesión y el puerto `ISessionStore` (T-10, D-174, D-175) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story T-10`; "sí, van las cuatro recomendaciones, tambien dejar comentario en API 1 para que arregle aspect chain"; ante el punto de los revisores, "explicame bien que hacemos con esa desicion, por que deberiamos garantizar la integridad de la sesion" y "vamos con la A y si tenemos que dejar comentarios en otros PR avisa" |
| Resultado | Issue #153 (T-10). `Session(accessToken, expiresAt)` con `isValidAt` y un `toString` sin el token; el puerto `ISessionStore`, cuyo `read()` nunca lanza; `SessionAspect` (Proxy de protección), que sin sesión devuelve `SessionFailure(expired: false)`, con una vencida `expired: true`, no borra el token y registra `<nombre> skipped`; `AspectChain` con un `ISessionStore` opcional, el reloj `IClock` y `requiresSession`, que pone la sesión afuera de todo y lanza `ArgumentError` sin un store; `InMemorySessionStore` en `hexa_test_support`. Pruebas en `session_test`, `session_aspect_test` y `aspect_chain_test` (grupos D-40, D-174, D-175 y SEC-WEB-06). D-174 y D-175, ARQ-03 §2, §4, §5.1, §5.2 y §10, `clases-aplicacion.puml` y `05-TRAZABILIDAD.md` al día. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR. Un comentario en el Issue de API-01 (#58) deja lo que falta: `SecureSessionStore`, `expiresAt`, pasar el store a la cadena y decidir quién borra el token en un 401 |
| Modificaciones del equipo | El usuario eligió las cuatro recomendaciones: el puerto ahora y sin adaptador, una fecha de vencimiento guardada en vez de leer el `exp` del JWT, distinguir la sesión que falta de la vencida y que el aspecto registre lo que rechaza (opción b del Issue). Ante el punto de los revisores, pidió una explicación a fondo de por qué garantizar la integridad de la sesión antes de elegir que `read()` nunca lance (opción A), y pidió avisar si había que comentar otros PR (no hizo falta: los de NAV-01 no usan `AspectChain`). Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | El diseño inicial no veía que `SessionAspect`, al ser el más externo, llama al store por fuera de `ExceptionAspect`: lo encontraron los dos revisores. La primera versión de la opción A borraba la sesión ante cualquier fallo de lectura, y al explicarla a fondo la IA vio que un fallo pasajero (el llavero de iOS bloqueado) cerraría la sesión sin motivo |

### IA-113 · Las pruebas frente a la arquitectura de pruebas del curso (D-176, #174) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "El profesor sigue el esquema de pruebas de Unit Testing Vladimir K. Cap 2,3,4 y clean arquitecture de R. martin cap 28, estan en descarga los libros, entonces como seria aplicado a mi proyecto y si lo que tenemos sirve hasta ahora o que deberiamos hacer". Después, en el mismo hilo: "no deberiamos usar alguna libreria de pruebas?"; con las dos clases de testing del profesor adjuntas, "cumplimos con eso?"; "cual seria la opcion para hacer la refactorizacion de todos los test a este modelo?"; "escribe la decisión y el Issue, deja detallado bien el issue para que no se pierda contexto"; y "sube la rama y abre el PR" |
| Resultado | Un contraste de las 72 pruebas del repo con Khorikov (cap. 2 a 4) y Martin (cap. 28), citando páginas de los PDF, y con las dos clases del profesor. Resultado: el nivel 1 de la arquitectura de pruebas del curso se cumple casi entero, el 2 (Testing API) no existe y el 3 (Object Mother) está a medias. La IA no recomendó librerías nuevas: la Testing API es código propio. D-176 se abrió en `PENDIENTES.md` con las opciones A, B y C y la recomendación de A, y después se cerró en `DECISIONES.md`. El Issue #174 tiene el plan completo: contexto, convención, regla nueva del CI, tabla de piezas, hallazgos H1 a H6 con archivo y línea, 10 subtareas (unas 73 h), cómo verificar cada PR y las fuentes. No cambia código ni pruebas. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario eligió instalar un lector de PDF para leer los capítulos, en vez de adjuntarlos o de que la IA respondiera de memoria. Primero la IA recomendó migrar solo una parte (B); el usuario pidió el plan para migrar todas las pruebas, y la decisión recomienda A. También pidió un Issue detallado para no perder contexto. Después de ver las opciones, el usuario cerró D-176 con la opción A el mismo día |
| Lecciones | El criterio del curso es más estricto que el libro: Khorikov acepta las funciones fábrica locales, pero las clases del profesor piden Testing API y Object Mother. Conviene pedir primero el material del curso. La herramienta de lectura de Claude Code no abría los PDF (le faltaba `poppler`): el texto se sacó con `pypdf`, en un entorno virtual temporal fuera del repo. los dos IDs siguientes ya estaban en un PR abierto, así que la decisión tomó D-176 |

### IA-114 · Convención, reglas del CI y prueba de referencia de la arquitectura de pruebas (#174, subtarea 1/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de un pedido largo que empieza: "Vamos a implementar la subtarea 1/10 del Issue #174 […]: convención, reglas del CI y prueba de referencia de la arquitectura de pruebas del curso". Pedía leer #174 entero y respetar D-176 (opción A). El alcance: §5.1 en `ESTRATEGIA-PRUEBAS.md` y `.claude/rules/tests.md`; la regla nueva en `tool/check_architecture.dart` con `tool/test_api_pending.txt`; `hexa_test_support` en `_allowedDependencies` y en `_checkIdentifiers`; la comprobación de que ningún `lib/` importa algo de `test/`; y una `GameUseCasesTestApi` mínima con `apply_move_use_case_test.dart` migrado y H2 corregido. También pedía probar primero que la regla detecta un caso que debe fallar, verificar lo de §5 del Issue, correr los dos revisores, citar `Refs #174` sin cerrar el Issue, marcar la subtarea y consultar antes de decidir algo que no estuviera en D-176 ni en #174. Después: `/ai-usage las pruebas la revise yo` |
| Resultado | Issue #174, subtarea 1/10. La §5.1 de `ESTRATEGIA-PRUEBAS.md` (los tres niveles, los nombres, la excepción, dónde vive cada pieza, lo que no cambia, las reglas del CI, la prueba de referencia y las fuentes con páginas) y su resumen en `.claude/rules/tests.md`. En `tool/check_architecture.dart`, cuatro reglas nuevas: (1) ningún `.dart` de una carpeta `test/` fuera de `test/support/` construye un `…UseCase`, un `GameCubit` ni un `GameEngine`, con `.paused` y `.new` incluidos; (2) `tool/test_api_pending.txt` con los 20 archivos que faltan, y el script falla si uno ya cumple; (3) el `pubspec` y los identificadores de `hexa_test_support` quedan revisados; (4) ningún `lib/` importa ayudantes ni librerías de prueba, ni siquiera en un import condicional, y `hexa_test_support` solo es `dev_dependency`. `GameUseCasesTestApi` en `hexa_test_support/lib/src/api/` y `apply_move_use_case_test.dart` migrado como prueba de referencia: comprueba el estado guardado en vez de `saved.calls` (H2). Se verificó lo de §5 del Issue: los mismos 140 IDs de `group`, 5 pruebas antes y después y cobertura de D-58 cumplida. Seis mutaciones de `ApplyMoveUseCase` hacen fallar al menos una prueba, y cada regla se probó con infracciones inyectadas. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario fijó de antemano el alcance, la rama y la forma de verificar. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59). La regla del CI solo cubre las tres construcciones que nombra D-176, y §5.1 dice que las Testing API de los aspectos, las reglas y las topologías se revisan en el PR. Ampliar la regla quedaría como una decisión nueva del equipo |
| Lecciones | La primera tanda de mutaciones dio dos "pruebas que pasan" falsas: los cambios no se habían aplicado, porque el archivo tiene finales de línea CRLF y el patrón solo buscaba LF. Se detectó al exigir que cada mutación mostrara su `git diff` antes de leer el resultado. Una mutación que no cambia nada no prueba nada. Sin `python3` en la shell, los scripts de `tools/docs-check` se corrieron con un entorno virtual temporal (`py -3 -m venv`) fuera del repo |

### IA-115 · Las pruebas de los casos de uso con su Testing API y sus Mothers (#174, subtarea 2/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con la subtarea 2/10 del Issue #174". Ante las dos preguntas de la revisión, eligió las opciones recomendadas. Después: `/ai-usage las pruebas las revisé yo` |
| Resultado | Issue #174, subtarea 2/10, en un PR apilado sobre el de la subtarea 1/10 (D-137). Nuevas Testing API en `hexa_test_support/lib/src/api/`: `ProgressTestApi`, `UnitOfWorkTestApi` y `GameUseCasesTestApi` ampliada para revisar un movimiento y para empezar o continuar una partida. Mothers nuevos en `lib/src/mothers/`: `ProgressMother` y `ProfileMother`. Pruebas migradas: `check_move`, `get_progress`, `save_progress`, `start_game` y `ports/unit_of_work_test`, más `profile_test` y `progress_test` con su Mother (objetos de valor, sin Testing API). H2 corregido: las pruebas comprueban lo guardado, no las llamadas, y los *fakes* dejan de registrar `calls`, `newGames` y `continued`. H3 corregido en esta área: sin comparar `toString`. `tool/test_api_pending.txt` queda con 19 archivos, y ESTRATEGIA-PRUEBAS §5.1 muestra una prueba de referencia con los tres niveles. Se verificó lo de §5 del Issue: los mismos 140 IDs de `group`, el mismo número de pruebas en cada archivo (41) y cobertura de D-58 cumplida (casos de uso 93,0 %). Se rompieron 18 veces los casos de uso y 3 veces `runEither`, y alguna prueba falla en cada caso, salvo la del empate elegida por el equipo. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | Ante dos puntos de la revisión, el usuario eligió la recomendación de la IA. (1) La primera prueba de D-158 contaba las unidades de trabajo, y usar una no deja estado visible: pasó a ser un segundo caso de concurrencia (un récord de 80 y llegan 100 y 90 a la vez), que falla sin la unidad. (2) El empate de RN-COM-83 con la misma fecha compara por valor, porque reescribir un valor igual hoy no se ve; queda un comentario para revisarlo con la cola de sincronización de API-03. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | Reemplazar una comprobación de llamadas por una de estado no siempre es posible: si el comportamiento no deja estado (usar una unidad de trabajo, no reescribir un valor igual), hay que buscar el escenario donde sí se ve, o aceptar que no es observable. Tres mutaciones no compilaban o no se aplicaron por cómo estaban escritas: se rehicieron antes de sacar conclusiones. La cobertura bajó un punto por los `toString` que H3 pide dejar de probar |

### IA-116 · Las pruebas del dominio de Hexa Lines con su Testing API y sus Mothers (#174, subtarea 3/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de un pedido largo que empieza: "Vamos a implementar la subtarea 3/10 del Issue #174: las pruebas del dominio de Hexa Lines con la arquitectura de pruebas del curso". Pedía: mirar antes si los PR de las subtareas 1/10 y 2/10 ya se habían integrado; leer #174 entero; migrar los 9 archivos de `hexa_variants/test/hexa_lines/` a `HexaLinesTestApi`, `LinesStateMother` y `LinesPieceMother` en `hexa_variants/test/support/`; que los Mothers absorbieran `hex_catalog.dart` y los `stateWith`; sacar dos archivos de `tool/test_api_pending.txt`; aplicar la excepción de D-176 a los objetos de valor y a las funciones puras; proponer opciones si hacía falta `HexMother`; guardar antes los IDs de `group` y contar las pruebas; comprobar estado y no llamadas; romper a propósito el código de Hexa Lines y ver fallar alguna prueba migrada, mirando cada `git diff`; verificar lo de §5 del Issue y los documentos; correr los dos revisores; citar `Refs #174` sin cerrar el Issue; marcar la subtarea y consultar antes de decidir algo que no estuviera en D-176 ni en #174. Después: `/ai-usage las pruebas las revise yo` |
| Resultado | Issue #174, subtarea 3/10, en un PR apilado sobre el de la subtarea 2/10 (D-137). Tres piezas nuevas en `packages/hexa_variants/test/support/`: (1) `HexaLinesTestApi<C>`, con `onHexagons()` y `onTwoCellTypes()`, que arma la fábrica, las reglas y el motor y juega un turno con las reglas o con el motor; (2) `LinesStateMother`, con estados válidos, `fullBut` y los tableros de E-HL-1 y E-HL-2; (3) `LinesPieceMother`, con el catálogo y la tabla de orientaciones de RN-HL-23, las piezas, la fuente y el catálogo de dos tipos de celda. Se borró `hex_catalog.dart`, y los `stateWith` de 6 archivos pasaron a los Mothers. Los 9 archivos están migrados: las reglas, la fábrica y el motor van por la Testing API, y ninguna prueba arma un `GameEngine`. El puntaje, la fuente de piezas y el estado se prueban directo, con los Mothers. `hexa_lines_game_over_test.dart` y `hexa_lines_tray_test.dart` salieron de `tool/test_api_pending.txt`, que queda con 14 archivos. No hizo falta `HexMother`, porque `HexCoord` se construye directo (excepción de D-176). Ningún hallazgo de §3 cae en estos archivos. El código de producción no cambió. Se verificó lo de §5 del Issue: los mismos 140 IDs de `group`, las mismas 103 pruebas en cada archivo y la misma cobertura archivo por archivo (dominio 95,0 %). De 41 mutaciones del código de Hexa Lines, 35 hacen fallar alguna prueba migrada. Las 6 que sobreviven eran huecos que ya tenían las pruebas originales. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario fijó de antemano el alcance, la rama y la forma de verificar. La IA preguntó si las políticas de puntaje y la fuente de piezas entraban en la excepción de D-176 para funciones puras, que nombra solo cinco clases, o si iban por la Testing API. El usuario eligió la recomendación de la IA (opción A): son funciones puras, se prueban directo con los Mothers y §5.1 no cambia. Quedan dos puntos para el equipo: (1) con una fuente simulada, la API arma el puntaje igual que la fábrica, y evitarlo exige tocar producción; (2) cerrar los 6 huecos pide pruebas nuevas, que ya no son un refactor. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | El permiso de la sesión denegó dos formas de repetir las mutaciones sobre las pruebas originales: volver `test/` al commit base con `git checkout` y copiarlas a una carpeta temporal dentro del repo. Para mostrar que las 6 supervivientes ya eran huecos antes, se leyeron las pruebas originales y se explicó por qué ninguna las detectaba. Una mutación coincidía en dos lugares y el guion la saltó en vez de aplicarla a ciegas; se rehízo con un patrón que apuntaba solo a `LinesState`. Un `Set` constante de `HexCoord` no compila, porque la clase redefine `==`. El revisor encontró varias cosas que las pruebas no detectaban (ver §4.2) |

### IA-117 · Las pruebas de la pantalla de Hexa Lines con su driver, y el código de prueba compartido fuera de producción (#174, subtarea 4/10, D-176 y D-177) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con la subtarea 4/10 del Issue #174". Después respondió tres preguntas de la IA. Sobre dónde van los Mothers que usa la app: "estoy de acuerdo con la recomendacion, pero es lo que te queria decir, el codigo que se compila para la aplicacion no deberia tener adentro las pruebas, asi que deberiamos sacar las pruebas a otra carpeta que no src". Al pedirle que lo precisara: "una carpeta que no este con el codigo de produccion ya que si quiero compilar el codigo de produccion solo sin las pruebas debria hacerlo, tambien si quiero solo hacer las pruebas deberia poder hacerlo sin compilar el codigo de produccion". Para las otras dos preguntas eligió las opciones recomendadas. Al final: `/ai-usage las pruebas las revise yo` |
| Resultado | Issue #174, subtarea 4/10, en un PR apilado sobre el de la 3/10 (D-137). **D-177:** el código de prueba compartido vive en `testing/`, aparte de `packages/`, que queda solo para producción. Los Mothers de las variantes pasaron a `testing/hexa_variants_test_support/`, que es `dev_dependency` de `hexa_variants` y de la app. `tool/check_architecture.dart` controla cuatro cosas: (1) sus dependencias; (2) que solo sea `dev_dependency`; (3) que ningún `lib/` de producción lo importe, ni con `package:` ni con una ruta relativa o `file:`; (4) que un paquete sin registrar en `testing/` o en `packages/` falle. **Producción:** solo se agregaron `Key` (`GamePageKeys` y `LinesKeys`). **Pruebas:** dos drivers nuevos en `app/test/support/`. `HexaLinesScreenDriver` abre la pantalla o la app, arrastra y suelta las piezas como el jugador y lee por `Key` lo que se ve. `BoardViewDriver` cubre el tablero genérico. Se migraron `hexa_lines_game_test`, `board_view_test`, `lines_drag`, `lines_game_over`, `lines_score` y `lines_preview`, este último como función pura. H6 quedó corregido. Tres archivos salieron de `tool/test_api_pending.txt` (quedan 11), y el tablero de E-HL-4 quedó en un solo Mother. **Verificación:** los mismos 140 IDs de `group`, las mismas pruebas en cada archivo y ninguna baja de cobertura. Alguna prueba migrada falla en 17 de las 18 mutaciones de la pantalla, y las 9 infracciones inyectadas de las reglas del CI fallan. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó el paquete de Mothers que recomendó la IA, pero pidió una regla más general: el código de prueba vive en una carpeta aparte de producción. La IA aclaró que una prueba siempre compila el código que prueba; lo que sí se garantiza es que la app compila sin las pruebas. Eligió también las recomendaciones de los otros dos puntos: (1) el driver lee lo que se le pide pintar al tablero, y producción solo cambia por los `Key`; (2) `board_view_test` usa un `BoardViewDriver` propio. Las pruebas las escribió Claude y las revisó @DanielHaro28 (D-59) |
| Lecciones | La tabla de #174 suponía que la app podía "reusar" los Mothers del dominio, pero un paquete no puede importar el `test/` de otro. Se detectó antes de escribir código, al leer de dónde venía cada pieza. Una vez la IA escribió un archivo de prueba incompleto, con `UnimplementedError`, y lo reescribió antes de correr nada. La prueba de PRG-03 falló en Windows porque los `addTearDown` corren en orden inverso: se borraba el archivo antes de cerrar la base. El análisis mostró que `kDragSlopDefault` no es pública. Como las pruebas de puntaje ahora juegan arrastrando, detectan dos mutaciones que las anteriores no veían |

### IA-118 · El paquete de dobles compartidos a `testing/` (#174, entre las subtareas 4/10 y 5/10, D-177) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "Verifica que los otros 3 PR tengan lo de separacion en las carpetas que van." Ante la pregunta de cuándo mover `hexa_test_support`, eligió la opción recomendada: "Ahora, en un PR nuevo". Después: `/ai-usage las pruebas las revise yo` |
| Resultado | Issue #174, en un PR apilado sobre el de la subtarea 4/10. **La revisión de los PR de las subtareas 1 a 3:** en ninguno el código de prueba llega a producción. Ningún `lib/` de producción importa pruebas, y los paquetes de prueba solo son `dev_dependency`. Pero las Testing API y los Mothers compartidos de las subtareas 1 y 2 estaban en `packages/hexa_test_support/`, junto a producción. **El traslado:** `hexa_test_support` pasó a `testing/hexa_test_support`, en 32 archivos renombrados, y se actualizaron las rutas de los siete `pubspec`. `tool/check_architecture.dart` sigue controlando lo mismo que antes y además falla si un paquete de pruebas vuelve a `packages/`. El bucle de pruebas de `ci.yml` y `tool/check_examples_covered.dart` recorren también `testing/*`. **Documentos:** D-177 pasó a decir "todo el código de prueba compartido", y se actualizaron ESTRATEGIA-PRUEBAS, ARQ-01, `.claude/rules/tests.md` y una fila de `CLAUDE.md`. **Verificación:** los mismos 140 IDs de `group`, contando `testing/*/test`; los mismos totales en cada suite; la cobertura sin cambios. Fallan las 13 infracciones inyectadas de las reglas del CI. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario pidió comprobar la separación de carpetas en los PR anteriores, y eso mostró que `hexa_test_support` seguía en `packages/`. Ante las tres opciones (moverlo ahora en un PR nuevo, en la subtarea 10/10 o corrigiendo los PR anteriores), eligió la recomendada: ahora, antes de que las subtareas 5 a 9 le agreguen más Testing API y Mothers. Queda para el equipo: `CODEOWNERS`, porque el paquete pasa de `/packages/` (@DavidCR20) a la regla general. No cambia pruebas ni producción; @DanielHaro28 revisó el cambio (D-59) |
| Lecciones | La primera versión de D-177 dejaba `hexa_test_support` en `packages/` y decía "el código de prueba compartido que no es un doble", y eso no seguía el principio que había pedido el usuario. Lo mostró su pedido de revisar los PR anteriores. La regla nueva de construcción no podía aplicarse al `lib/` de `hexa_test_support`, porque sus Testing API y dobles sí arman casos de uso y motores (D-176): se excluyó a propósito. La comparación de IDs de §5 de #174 tuvo que incluir `testing/*/test`, porque las pruebas de los dobles se movieron allí |

### IA-119 · Las pruebas del presentador de la partida con su Testing API (#174, subtarea 5/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 28-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de un pedido largo: "Vamos a implementar la subtarea 5/10 del Issue #174: las pruebas del GameCubit con la arquitectura de pruebas del curso". El pedido detallaba el alcance: que `game_cubit_test.dart` use una `GameCubitTestApi` en `app/test/support/` y salga de `tool/test_api_pending.txt`; corregir H5 con un `given…` que deje el estado y un solo `when…`; que ninguna prueba construya el `GameCubit` ni un caso de uso, tampoco con un `typedef`; reemplazar `progress.saves` por el estado visible y quitarlo del *fake* si nadie más lo usa; usar `ProgressMother` y `ProfileMother`; decidir si la API usa `bloc_test`; y, si comprobar la secuencia de estados o solo el final no estaba decidido, proponer opciones y esperar. Ante las opciones eligió la recomendada: "C: final + emitido". Después: `/ai-usage las pruebas las revise yo` |
| Resultado | Issue #174, subtarea 5/10. **La Testing API:** `app/test/support/game_cubit_test_api.dart` arma el `GameCubit` con sus casos de uso, sus aspectos y los dobles. Los `given…` dejan pasos que el `when…` ejecuta en orden, y la API rechaza un segundo `when…`. Los `then…` leen el último estado. Solo `thenOnlyThePreviewOfWasShown` y `thenNoPreviewWasShown` leen lo emitido desde la acción. **Las pruebas:** las 32 de `game_cubit_test.dart` hablan solo con la API, sin `skip:` ni varias acciones en el `// Act` (H5). Los dos `group` repetidos se unieron. **El *fake*:** `FakeProgressRepository` ya no cuenta llamadas (`saves`), y las tres pruebas que lo usaban comprueban el récord guardado. **Documentos:** una decisión nueva en `DECISIONES.md` sobre cómo se comprueba un presentador, y una viñeta en ESTRATEGIA-PRUEBAS §5.1. **Verificación:** los mismos 140 IDs de `group`; los mismos totales (32 en el archivo, 128 en `app/`); la cobertura de `game_cubit.dart` sin cambios (100 de 102 líneas). De 8 mutaciones de `GameCubit` inyectadas a mano, la prueba vieja dejaba vivas 2 y la nueva las mata todas. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | Entre tres opciones para comprobar el presentador (A: solo el estado final; B: la secuencia completa en cada prueba; C: el estado final, más lo emitido donde lo que se ve en medio es el comportamiento), el usuario eligió C. `bloc_test` queda en el `pubspec` sin uso porque ADR-001 la nombra, y sacarla es un cambio de los dos repos que decide el equipo. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | Las mutaciones mostraron dos huecos de la prueba vieja. `should_emit_nothing_when_clearing_and_there_is_no_preview` no detectaba nada, porque `Cubit.emit` descarta un estado igual al actual: se reemplazó por una prueba que comprueba que se sigue viendo el motivo de un rechazo. Y nada fallaba si `submit` dejaba de invalidar una vista previa en camino. El revisor de arquitectura también detectó este segundo hueco, pero afirmó que la prueba vieja sí lo cubría, y la mutación contra esa prueba lo desmintió: lo que diga un revisor sobre la cobertura hay que comprobarlo ejecutando |

### IA-120 · Los datos de las pruebas del tablero con sus Mothers (#174, subtarea 6a/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con 6/10". Ante las dos preguntas eligió las opciones recomendadas: "A: motor y reglas" y "6a + 6b". Después: "haz commit y PR" y `/ai-usage las pruebas las revise yo` |
| Resultado | Issue #174, subtarea 6a/10, en un PR apilado sobre el de la 5/10. **Los Mothers:** `BoardMother` (rectángulos de `FakeTopology`, de 3 × 1 si la prueba no dice otra cosa) y `ShapeMother` (la L, el dominó, el bloque y la figura compuesta), en `testing/hexa_test_support/lib/src/mothers/`. **Las pruebas de `board/`:** `board_test`, `shape_test`, `grid_topology_test` y el contrato de `FakeTopology` usan los Mothers en lugar de `board3x2()`, la `ell` local y los `ShapeSpec` escritos a mano. Las dos pruebas con dos acciones (`contains` dentro y fuera, `isFull` falso y verdadero) se separaron, y dos `as` pasaron a `isA().having`. **H3:** se borraron las pruebas del texto exacto de `toString` de `Board` y de `Shape`. **Documentos:** la lista de la excepción de ESTRATEGIA-PRUEBAS §5.1 suma los objetos de valor del motor y lo que el equipo decidió en la 3/10. En #174, la 6/10 pasó a ser dos líneas, 6a y 6b. **Verificación:** los mismos 140 IDs de `group`; 308 pruebas en `hexa_engine`, como antes (2 más por las divisiones y 2 menos por H3); la cobertura del dominio en 94,5 % (antes 95,0 %), por los dos `toString`. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario eligió la opción A entre dos. En A, los objetos de valor y las funciones puras del motor (`Board`, `Shape`, `ShapeSpec`, `Axis`, `Direction`, `Rotation`, `GamePhase` y `GridTopology`) usan la excepción de D-176, y `GameRules.playTurn` pasa por la Testing API, como las reglas de Hexa Lines en la 3/10. La opción B dejaba también las reglas con la excepción. Además, eligió partir la 6/10 en dos PR apilados (D-137), porque pasaba de 8 h y de 600 líneas. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | La decisión de la 3/10 sobre qué cuenta como función pura no había quedado escrita: §5.1 seguía con la lista original. Se escribió en este PR, junto con la de hoy. La primera migración dejó una fábrica local (`board3x2()`) que solo llamaba al Mother; la IA la notó al releer y la quitó. El revisor de arquitectura encontró un comentario que no coincidía con el tamaño por defecto, un texto de §5.1 que mezclaba los dobles del motor con las reglas de las variantes y el comentario de la librería con líneas cortadas |

### IA-121 · Las pruebas del motor y de sus reglas con su Testing API (#174, subtarea 6b/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con 6b". Después: "haz commit y PR" y `/ai-usage las pruebas las revise yo`. El alcance viene de lo que el usuario eligió en la 6a: la opción A y partir la subtarea en dos |
| Resultado | Issue #174, subtarea 6b/10, en un PR apilado sobre el de la 6a. **La Testing API:** `GameEngineTestApi`, en `testing/hexa_test_support/lib/src/api/`, arma las reglas, el motor y sus oyentes. Los `given…` configuran la partida o dejan pasos para el motor. Un solo `when…` juega por el motor o por las reglas solas (el Template Method, D-36), o pausa, restaura o cierra. Los `then…` leen el resultado, el estado, la fase y lo que el motor publicó y comprometió. Si un `when…` falla y ningún `then…` lo esperaba, la prueba falla al terminar. **Las pruebas:** `game_engine_test` pasa de 53 a 63 pruebas y `game_rules_test` de 14 a 16, porque se separaron las que tenían varias acciones y se agregó la del motivo de una jugada fuera del tablero. En `game_event_test`, la prueba de D-95 pasa por la API y se borró la del texto exacto de los eventos (H3). En `game_phase_test` se separaron pausar y reanudar. **Lista de pendientes:** salen `game_engine_test` y `game_event_test`. **Verificación:** los mismos 140 IDs de `group`; `hexa_engine` pasa de 308 a 320 pruebas. De 23 mutaciones del motor y de las reglas inyectadas a mano, las pruebas viejas mataban 22 y las nuevas las matan todas. La cobertura del dominio queda en 92,6 %, y lo que quedó sin cubrir son solo métodos `toString` (H3). `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario había elegido en la 6a que las reglas (`GameRules.playTurn`) pasaran por la Testing API y que los objetos de valor usaran la excepción de D-176 (opción A), y también partir la 6/10. Quedan para el equipo tres puntos que vienen de antes: algunos nombres de prueba con "and", pruebas de `game_phase_test` sin `// Arrange`, y si D-95 necesita la prueba del texto de `NotAcceptingMoves` que #174 H3 mantiene. @DanielHaro28 revisó las pruebas (D-59). **Revisión de la pila (30-11):** el usuario pidió revisar todos sus PR abiertos (literal: "Revisa todos mis PR abiertos en general si todo esta bien, las pruebas donde van si la logica general de las pruebas estan bien") y después "sí, actualiza el texto y separa las tres pruebas". Claude separó en una prueba por caso las pruebas de tabla de `game_phase_test` (RN-COM-30, con el `switch` exhaustivo en una función del archivo, y RN-COM-31) y de `game_event_test` (D-94), que filtraban varios casos con un `for` y un `if` en el Act (el patrón de H4): `hexa_engine` pasa de 320 a 336 pruebas en esta rama. Claude escribió esas pruebas y @DanielHaro28 las revisó (D-59). |
| Lecciones | Las mutaciones mostraron un hueco de las pruebas viejas: si el motor se tragaba el error de las reglas y lanzaba uno propio, nada fallaba, porque el doble lanzaba un `StateError` y la prueba solo miraba el tipo. Lo señaló el revisor de arquitectura y la mutación lo confirmó; ahora las reglas rotas lanzan un error propio y la prueba exige que llegue ese mismo. Los ganchos de `FakeRules` (si se aplicó una jugada, la fase vista al resolver, los estados evaluados) quedaron como espías dentro de la API: es la única forma de ver el contrato del esqueleto del turno, y D-56 permite comprobar que algo no se llamó. Una mutación hecha a mano intentó copiar el motor fuera del repo; la copia falló y no quedó nada |

### IA-122 · Las pruebas de deshacer con su Testing API (#174, subtarea 7a/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de un mensaje largo: implementar la subtarea 7/10 de #174 (las pruebas de `undo/`, `time/`, `session/`, `strategy/` y `random/` de `hexa_engine`) con `UndoTestApi`, `TimerTestApi`, `SessionTestApi` y `SnapshotMother` en `testing/hexa_test_support`; proponer antes qué archivos usan una Testing API y cuáles la excepción de D-176, y esperar la respuesta; borrar los dos `toString` de H3; un solo `when…` por prueba; verificar con mutaciones a mano contra las pruebas viejas y las nuevas; si pasa de unas 600 líneas o de 8 h, proponer partirla (D-137). Después, literal: "acepto las recomendaciones" y `/ai-usage las pruebas las revisé yo` |
| Resultado | Issue #174, subtarea 7a/10, en un PR apilado sobre el de la 6b. **Las piezas:** `UndoTestApi` (`testing/hexa_test_support/lib/src/api/`) arma las reglas, el motor y el historial de una partida en una fila, con azar o sin él. Nombra cada estado por el orden en que la partida lo alcanzó. Los `given…` configuran el límite, el rehacer, la victoria, el azar, lo que se conserva al deshacer (D-109), una partida guardada o un oyente que deshace, o dejan jugadas. Un solo `when…` juega, deshace, rehace, guarda el historial, crea el historial o cierra el motor. Los `then…` miran el estado (por identidad o igualdad), la fase, qué se puede deshacer o rehacer y qué guarda el historial. `SnapshotMother` (`mothers/`) arma el inicio de esa partida y las partidas guardadas con su historial (D-107). **Las pruebas:** los cuatro archivos de `undo/` pasan por la API. Se borró la del texto exacto de `MoveCommand.toString` (H3). Se separaron las dos que hacían dos acciones (pausado: deshacer y rehacer; sin turnos: deshacer y rehacer). Se agregó una prueba de que un historial sin rehacer no guarda nada para rehacer, y la del snapshot continuado guarda ahora dos estados para rehacer. **Lista de pendientes:** salen los cuatro archivos de `undo/` (quedan 4). **Verificación:** los mismos 138 IDs de `group`; `undo/` pasa de 38 a 40 pruebas y `hexa_engine` de 320 a 322. De 27 mutaciones a mano en `UndoHistory`, `MoveCommand` y `GameEngine.restore`, las pruebas viejas mataban 22 y las nuevas 25. De las dos que sobreviven, una es equivalente (`canRedo` sin `allowsRedo`) y la otra, el guardia de fase de `restore`, la matan las pruebas de `game/`. La cobertura queda en 92,4 % del dominio, 93,0 % de los casos de uso y 90,2 % en total. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó las tres recomendaciones: (1) la tabla de qué archivos usan una Testing API y cuáles la excepción, con `MoveCommand` por `UndoTestApi` y no con un doble nuevo, porque su `undo` actúa sobre el motor y no es una función pura; (2) partir la 7/10 en 7a (`undo/`) y 7b (`time/`, `session/`, `strategy/` y `random/`); (3) corregir en la 7b los `if` del contrato de las familias de variantes, que tienen el patrón de H4. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | Las mutaciones mostraron tres huecos de las pruebas viejas: guardar estados para rehacer cuando el historial no lo permite, guardarlos en el orden inverso, y deshacer desde un oyente mientras el motor publica sin que el motor lo rechace. Las pruebas nuevas los cubren; el último, porque el oyente se suscribe en el `when…` y debe ser rechazado cada vez. Una variante de `GameState` con azar no cabe en una sola API sin genéricos: la API guarda la partida como `_Game<S>` vista por covarianza, y el revisor de arquitectura señaló que así un miembro que recibe `S` falla recién en ejecución. Ahora `_Game` solo expone lo que no recibe un estado de afuera |

### IA-123 · Las pruebas del tiempo activo, la sesión, las estrategias y el azar con su Testing API (#174, subtarea 7b/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con 7b", para seguir el pedido de la subtarea 7/10 de #174 que se registró en IA-122 (las pruebas de `time/`, `session/`, `strategy/` y `random/` de `hexa_engine` con `TimerTestApi`, `SessionTestApi` y `SnapshotMother`; H3 de `new_game_options_test`; un solo `when…` por prueba; mutaciones a mano contra las pruebas viejas y las nuevas; los dos revisores antes del PR). Después, literal: `/ai-usage las pruebas las revisé yo` |
| Resultado | Issue #174, subtarea 7b/10, en un PR apilado sobre el de la 7a. **Las piezas:** `TimerTestApi` (`testing/hexa_test_support/lib/src/api/`) arma las reglas, el motor y el cronómetro con un `FakeClock` que arranca en 1000 ms, para que un cronómetro que confunda la lectura del reloj con el tiempo jugado falle. Sus `given…` configuran la victoria, la duración de cada turno, el tiempo ya jugado y una partida que sigue pausada (D-111), o dejan pasos (tiempo, jugar, pausar, reanudar, seguir después de ganar, cerrar el motor). Un solo `when…` deja pasar el tiempo, juega, deshace o crea el cronómetro. `SessionTestApi` arma la sesión con las capacidades que pide la prueba (D-33), o sigue una partida guardada pausada con su historial y su tiempo, y sus `then…` miran las capacidades, el estado y lo que guarda la partida (D-113). `SnapshotMother.savedGame` acepta el tiempo activo. **Las pruebas:** `active_timer_test` (14 → 15) y `game_session_test` (8 → 9) pasan por las API y salen de la lista de pendientes (quedan 2). Con la excepción de D-176: se borró la del texto exacto de `NewGameOptions.toString` (H3), y en `strategy/` y `xorshift32_test` se separaron las pruebas con dos acciones (`xorshift32_test` 15 → 21, `progress_model_test` 4 → 5). En el contrato de las familias de variantes, cada `if` del Assert pasó al registro y la prueba de reanudar y jugar quedó en dos. ESTRATEGIA-PRUEBAS §5.1 nombra ahora `NewGameOptions` y las estrategias del motor en la excepción. **Verificación:** los mismos IDs de `group`; `hexa_engine` pasa de 322 a 332 pruebas. De 29 mutaciones a mano en `ActiveTimer`, `GameSession`, `NewGameOptions` y `Xorshift32`, las pruebas viejas matan 28 y las nuevas 29. La cobertura queda en 92,1 % del dominio (bajan las dos líneas del `toString` de H3), 93,0 % de los casos de uso y 90,1 % en total. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario había aceptado antes la tabla de qué archivos usan una Testing API y cuáles la excepción (`NewGameOptions`, `strategy/*` y `Xorshift32` con la excepción; el contrato de `FakeVariantFamily` queda como está) y corregir los `if` del contrato en esta subtarea. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | La mutación que reemplaza el tiempo cerrado en lugar de sumarle el tramo nuevo sobrevivía a las pruebas viejas y a la primera versión de las nuevas: ninguna pausaba dos veces. Se agregó `should_add_up_every_stretch_when_paused_twice`. El revisor de arquitectura mostró que un `then…` que compara por identidad pasa cuando los dos lados son `null`, y que un `given…` que descarta el resultado de la jugada deja armar un escenario distinto del que dice la prueba sin que nadie se entere |

### IA-124 · Las pruebas de las topologías con su Mother (#174, subtarea 8/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con la 8/10". Después de la propuesta de Claude, literal: "acepto las recomendaciones" y `/ai-usage las pruebas las revisé yo` |
| Resultado | Issue #174, subtarea 8/10, en un PR apilado sobre el de la 7b. **La pieza:** `HexMother` (`packages/hexa_topologies/test/support/`, como dice ESTRATEGIA-PRUEBAS §5.1) arma la especificación, las celdas y el tablero de un hexágono de radio 2 si la prueba no pide otro, y el arco de E-HEX-1. **Las pruebas:** `hex_board_test`, `hex_coord_test` y `hex_topology_test` usan la excepción de D-176 con `HexMother`, sin Testing API. Las que repetían Act y Assert dentro de un `for` pasaron a pruebas parametrizadas, una por eje, forma inválida o radio, con el caso en el nombre. Se partió la del diámetro, que hacía dos acciones, y se borró la del texto exacto de `HexCoord.toString`, con el patrón de H3. **Los documentos:** la tabla y la excepción de ESTRATEGIA-PRUEBAS §5.1, la tabla de dobles de §3, EXTENSIBILITY §4 (una figura nueva crea su `XMother` y prueba sus operaciones directo) y `.claude/rules/tests.md`, que decía que una topología tiene su Testing API. **Verificación:** los mismos IDs de `group`; `hexa_topologies` pasa de 77 a 91 pruebas. De 28 mutaciones a mano en `HexCoord` y `HexTopology`, las pruebas viejas y las nuevas matan las 28. La cobertura no cambia (92,1 % del dominio, 93,0 % de los casos de uso y 90,1 % en total). `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó las dos recomendaciones: (1) las topologías usan la excepción con su Mother y no una `HexTopologyTestApi`, aunque la tabla de §5.1 y la de #174 la nombraban, porque sus operaciones son funciones puras y la subtarea 6a ya había puesto las operaciones de `GridTopology` en la excepción; (2) borrar la prueba de `HexCoord.toString`, que ningún documento pide. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | Las mutaciones no mostraron huecos: las pruebas viejas ya eran fuertes, y lo que ganó la migración es que cada prueba tenga una sola acción y diga qué caso prueba. El revisor de arquitectura encontró pruebas que dependían, sin decirlo, del radio por defecto del Mother: una celda es un borde o una esquina solo en radio 2. También encontró constantes del Mother con nombres de variantes en el soporte de pruebas de una topología. Ahora cada prueba nombra su radio y el Mother solo tiene un radio por defecto |

### IA-125 · Las pruebas de la cadena de aspectos con su Testing API (#174, subtarea 9a/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de un pedido largo: implementar la subtarea 9/10 de #174, las pruebas de `hexa_application/test/aspects/` con la arquitectura de pruebas del curso. Pedía: `AspectsTestApi` en `testing/hexa_test_support` con los dobles que ya existen; que ninguna prueba construya un `AspectChain` ni un aspecto; proponer antes de escribir código qué archivos usan la API y cuáles la excepción de D-176; arreglar H1 (comprobar el orden de los aspectos por lo que se ve, Khorikov, listados 4.2 a 4.4) y H4 (el ternario); un solo `when…` por prueba; mutaciones a mano contra las pruebas viejas y las nuevas; y partir en dos PR si pasaba de unas 600 líneas. Después de la propuesta de Claude, literal: "acepto las recomendaciones" y `/ai-usage ya revise las pruebas` |
| Resultado | Issue #174, subtarea 9a/10, en un PR apilado sobre el de la 8/10. **La pieza:** `AspectsTestApi` (`testing/hexa_test_support/lib/src/api/`). Envuelve un caso de uso de inicio de sesión, o el `ApplyMove` genérico, siempre con `AspectChain`, como el *composition root*. Sus `then…` solo miran el resultado, las líneas del log, las mediciones y si se rechazó envolverlo. Las combinaciones de `given…` que no van juntas lanzan un `StateError`, y un rechazo que nadie esperaba hace fallar la prueba. **Las pruebas:** `aspect_chain_test` (H1, H4) y `aspect_test` (la base `Aspect`, D-160, vista a través de la cadena). El orden de D-173 se comprueba par por par: lo que la sesión rechaza solo deja su `skipped` y no se mide; el aviso de presupuesto cae entre el inicio y el fin del registro, y describir no se mide; lo que lanza el caso de uso se registra como `failed` y se mide. La sesión frente a las excepciones no se compara directo, porque con un almacén que nunca lanza (D-174) los dos órdenes dan lo mismo; queda fijada por transitividad. `aspect_chain_test` sale de `tool/test_api_pending.txt`. **Verificación:** los mismos IDs de `group`; los dos archivos pasan de 20 a 24 pruebas, y `hexa_application`, de 141 a 145. De 23 mutaciones a mano en `AspectChain`, `Aspect` y `LoggingAspect`, las pruebas nuevas matan las 23 y las viejas de esos dos archivos, 22: no veían que el fin del registro dejara de describir el resultado. Cada cambio de orden lo mata la prueba de ese par. La cobertura de los casos de uso pasa de 93,0 % a 93,2 %. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó todas las recomendaciones de la propuesta: (1) la Testing API para todos los archivos de `aspects/`, también `aspect_test` y `move_describer_test`, y la excepción solo para `redactor_test` y la prueba del *hash* de los fallos; (2) la API siempre arma con `AspectChain`, nunca un aspecto suelto, y sin Mother; (3) H1 con una prueba observable por cada par del orden, y la sesión frente a las excepciones por transitividad; (4) los hallazgos del mismo patrón en el resto del área, para la 9b; (5) partir la subtarea en 9a (la cadena, H1 y H4) y 9b (cada aspecto). Los nombres de `aspect_test` quedaron con las palabras de D-160. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | El revisor de arquitectura encontró un *cast* del describidor en la API que solo no fallaba por guardas puestas en otros métodos, dos pruebas duplicadas y pruebas en el grupo de una regla que no comprobaban. Los dos revisores notaron que ninguna prueba miraba el fin del registro, así que la redacción del resultado no se comprobaba en esta cadena. La mutación de la línea `finished` mostró que las pruebas viejas de estos dos archivos tampoco lo veían |

### IA-126 · Las pruebas de cada aspecto con su Testing API (#174, subtarea 9b/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con la 9b" y `/ai-usage ya revise las pruebas`. Sigue el pedido de la subtarea 9/10 de #174, que el equipo partió en dos, y las recomendaciones que el usuario aceptó al empezarla |
| Resultado | Issue #174, subtarea 9b/10, en un PR apilado sobre el de la 9a. **La pieza:** `AspectsTestApi` suma lo que necesita cada aspecto: la sesión y el paso del tiempo, una descripción que falla, las jugadas de una partida descritas con `MoveDescriber`, el puntaje de cada jugada y la duración de la sesión que la prueba nombra, y un `then…` por lo que registra cada aspecto. **Las pruebas:** `exception_aspect_test`, `logging_aspect_test`, `metrics_aspect_test`, `session_aspect_test` y `move_describer_test` pasan por la API, siempre a través de `AspectChain`. `MoveDescriber` se ve donde se usa, en el registro de desarrollo de `ApplyMove`, y se compara con el texto de los mismos objetos, no con el `toString` exacto de los dobles. **Los hallazgos del mismo patrón:** el `for` con ternario de D-175 pasa a dos pruebas; la prueba del *hash* de los fallos, que tenía un `for` en el Assert, pasa a `errors_test.dart`, parametrizada y construida directo (excepción de D-176, que ahora nombra los fallos en ESTRATEGIA-PRUEBAS §5.1); que el caso de uso no corra se ve en lo que hizo y no en un contador; y los tres `group('RNF-10')` del registro quedan en uno. **Pruebas nuevas:** una para `SilentDescriber`, una por tipo de fallo que distingue valores distintos, una para un JWT sin `Bearer` en `redactor_test` y una para los campos de validación en *release*. **Verificación:** los mismos IDs de `group`. Los ocho archivos de `aspects/` y la igualdad de los fallos pasan de 71 a 83 pruebas, y `hexa_application`, de 145 a 153. De 88 mutaciones a mano en los aspectos, `AspectChain`, `Aspect`, `MoveDescriber`, `SilentDescriber`, `errors.dart` y `Redactor`, las pruebas nuevas matan las 88 y las viejas, 82. La cobertura de los casos de uso pasa de 93,2 % a 93,8 %. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario había aceptado al empezar la subtarea las recomendaciones de la propuesta, que aquí se aplican: la Testing API para cada aspecto y para `MoveDescriber` (visto en el registro de desarrollo), la excepción solo para `redactor_test` y la igualdad de los fallos, una prueba nueva para `SilentDescriber` y los hallazgos del mismo patrón. Quedan para el equipo tres puntos de los revisores: en qué `group` va la prueba del error de una descripción, que ninguna regla nombra; si `thenNoSecretIsLogged` debe mirar también el error de cada línea; y si la parte de la partida de la API va en una API propia. @DanielHaro28 revisó las pruebas (D-59) |
| Lecciones | Borrar dos pruebas del registro por repetir las de la cadena debilitó ese archivo: una mutación que registraba los detalles en *release* dejó de morir en él, y se agregó una prueba distinta que la mata. Las mutaciones encontraron dos huecos que las pruebas viejas tampoco veían: ninguna prueba distinguía dos fallos con valores distintos, y ninguna tapaba un JWT sin `Bearer` delante. El revisor de arquitectura encontró pruebas repetidas entre la cadena y cada aspecto, valores que la prueba no veía porque vivían en la API (el puntaje y la duración de la sesión) y una comprobación del tablero anterior que repetía la expresión de producción |

### IA-127 · Las pruebas de la persistencia con su Testing API (#174, subtarea 10a/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 29-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "vamos con la 10/10". Después de la propuesta de Claude, literal: "acepto las recomendaciones", "sigue con la 10a", "borra la carpeta temporal si sigue ahí" y `/ai-usage ya revise las pruebas` |
| Resultado | Issue #174, subtarea 10a/10, en un PR apilado sobre el de la 9b. **La pieza:** `PersistenceTestApi` (`app/test/support/`) arma la base de Drift en memoria (D-57), o en un archivo para reabrir la app, con un `FakeClock`, y sobre ella los repositorios de perfiles y de progreso, la unidad de trabajo y el repositorio de partidas en memoria. Lo que solo sabe la base (las marcas de sincronización de D-49, los perfiles que guarda el dispositivo y el progreso que queda al borrar un perfil) lo lee de sus tablas, con los nombres del esquema, así que ninguna prueba toca la base. `ProfileMother` recibe la fecha de creación, porque la base fecha al invitado con su reloj. **Las pruebas:** `drift_unit_of_work_test`, `drift_profile_repository_test`, `drift_progress_repository_test` y `memory_saved_game_repository_test`. Las que guardaban y cargaban, activaban y leían, o cerraban y reabrían en el mismo Act quedan con un solo `when…`; el «Act & Assert» de las escrituras rechazadas pasa a un `when…` y su `then…`; y la prueba que aislaba cuatro progresos pasa a una parametrizada por caso. **Huecos que mostraron las mutaciones:** cuatro pruebas nuevas, para la revisión de un nivel que cambia, una partida guardada solo por otro perfil, la carga por clave y una `AppException` que una unidad de trabajo debe dejar pasar sin convertir (D-39). `tool/test_api_pending.txt` queda **vacío**. **Verificación:** los mismos IDs de `group`; las pruebas de persistencia pasan de 29 a 42 y la app, de 128 a 141. De 34 mutaciones a mano en los repositorios, la unidad de trabajo, `runDrift`, la base y el repositorio en memoria, las pruebas nuevas matan 33 y las viejas, 29. La cobertura de la app no cambia (87,2 %). `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario aceptó las recomendaciones de la propuesta de la 10/10: `PersistenceTestApi` para los repositorios y la unidad de trabajo, también el de partidas en memoria; `PlatformTestApi` para la plataforma y las métricas; la excepción con un Mother nuevo para el *mapper* de la configuración y para la geometría del tablero; dejar fuera de #174 `registries_test` y `hexablock_app_test`, que cambian los PR abiertos de otro integrante; y partir la subtarea en 10a y 10b. Quedan para el equipo: si dos intentos de un nivel que solo difieren en la fecha son un cambio (la única mutación que sobrevive a las dos suites); el ID del grupo de las pruebas de activar perfiles, que cita una regla que no comprueban; y la prueba del borrado en cascada, que borra un perfil con SQL porque la app todavía no borra perfiles. @DanielHaro28 revisó las pruebas (D-59). **Decisiones del equipo (30-11):** en la revisión de la pila, el usuario aceptó las recomendaciones de Claude (literal: "acepto tus recomendaciones"). Dos intentos de un nivel que solo difieren en la fecha sí son un cambio, porque D-156 desempata por la fecha más antigua: una prueba nueva en el grupo `D-156` mata la mutación que sobrevivía. Las pruebas de perfiles pasan de `RN-COM-88 / RN-COM-89` a `RN-COM-89` y `RNF-35`, con la fila RF-60 de la trazabilidad al día. La prueba de la cascada se queda en `RNF-35`. Claude escribió la prueba nueva y @DanielHaro28 la revisó (D-59). |
| Lecciones | La primera versión de la API borraba el archivo de la base antes de cerrarla, porque `addTearDown` corre en orden inverso, y una prueba dejó una carpeta en el temporal del sistema, que se borró a pedido del usuario. Un `sed` mal escapado en el *script* de mutaciones creó tres copias de un archivo de producción con nombres basura en `app/lib/`; se detectaron en el `git status`, se compararon con el original y se borraron. El revisor de arquitectura mostró que silenciar el aviso de Drift sobre bases duplicadas no hacía falta y podía esconder el de otra prueba |

### IA-128 · Las pruebas de la plataforma y del resto de la app con su Testing API (#174, subtarea 10b/10, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: "continua con 10b" y `/ai-usage ya revise las pruebas`. Sigue la propuesta de la 10/10, que el usuario aceptó al empezarla |
| Resultado | Issue #174, subtarea 10b/10, la última, en un PR apilado sobre el de la 10a; cierra el Issue. **Las piezas:** `PlatformTestApi` (`app/test/support/`) instala los manejadores de errores sobre un `FakeLogger` y repone los de Flutter y de la plataforma antes de que su `when…` termine, así que ninguna prueba toca ese estado global; también arma el registro de la consola, las métricas en el registro y el reloj del dispositivo. `LinesConfigJsonMother` da el archivo de configuración de Hexa Lines que trae la app y versiones rotas que cambian una sola cosa de él. **Las pruebas:** `error_handlers_test`, `platform_logger_test`, `system_clock_test` y `log_metrics_test` pasan por la API. **H4:** el `for` con un ternario en el nombre y un `if` en el Assert de los manejadores de errores, y el mismo patrón del grupo SEC-MOB-05, pasan a pruebas separadas. El *mapper* de la configuración y la geometría del tablero usan la excepción de D-176: las 8 familias de RN-HL-23 son una prueba cada una, la prueba de la fábrica actúa sobre `createSession` y las esquinas de un hexágono se miden en el Act. **Pruebas nuevas:** una celda con un valor que no es número, un peso que no es número y una familia sin celdas (la prueba vieja de la familia mal formada fallaba antes, por la puntuación que faltaba), el error de Flutter registrado en *release* y los datos redactados en desarrollo. ESTRATEGIA-PRUEBAS §5.1 suma el *mapper* y la geometría a la excepción y el Mother a la tabla de la app. **Verificación:** los mismos IDs de `group`; estos siete archivos pasan de 32 a 46 pruebas y la app, de 141 a 153. De 39 mutaciones a mano en los manejadores de errores, el registro de la consola, el reloj, las métricas, el *mapper* y la geometría, las pruebas nuevas matan las 39 y las viejas, 34. La cobertura pasa la puerta de D-58 (92,1 % del dominio, 93,8 % de los casos de uso y 90,3 % en total). `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario había aceptado al empezar la 10/10 las recomendaciones que aquí se aplican: `PlatformTestApi` también para el reloj y las métricas, la excepción con un Mother nuevo para el *mapper* y para la geometría, y `registries_test` y `hexablock_app_test` fuera de #174; a pedido del usuario, el mensaje que pide aplicar §5.1 en esos archivos y en las pruebas de NAV-01 quedó como comentario en el PR de su autor. Quedan para el equipo, de los revisores: si la prueba de la fábrica se queda en el archivo del *mapper* o se borra, porque arma un motor; si el lector de celdas hexagonales de producción se hace público para que la prueba no lo copie; el ID del grupo de la fecha en UTC del reloj; y los nombres y las llamadas en el Assert de `board_geometry_test`, que no cambió. @DanielHaro28 revisó las pruebas (D-59). **Decisiones del equipo (30-11):** en la revisión de la pila, el usuario aceptó las recomendaciones de Claude (literal: "acepto tus recomendaciones"). Se borra la prueba de la fábrica del *mapper*, porque `HexaLinesScreenDriver` ya juega la configuración incluida con las dependencias de `main`. El lector de celdas de producción sigue privado. La fecha en UTC del reloj pasa al grupo `D-46`. Las tres pruebas de `board_geometry_test` sin `_when_` lo ganan. La app queda en 153 pruebas. Claude escribió esos cambios y @DanielHaro28 los revisó (D-59). |
| Lecciones | El revisor de arquitectura encontró que la prueba vieja de la familia mal formada pasaba por otro motivo: su configuración no tenía puntuación y el *mapper* fallaba antes de mirar la familia, así que quitar la validación del peso o de las celdas no la hacía fallar; dos mutaciones nuevas lo confirmaron. Comparar un *record* con un mapa adentro falla aunque los valores sean iguales, porque el `==` de un mapa es por identidad. Las líneas exactas del registro dependían del texto de `StateError`, que es del SDK; las pruebas usan un error propio |

### IA-130 · Revisión de la pila de T-15, su integración en `main` y los documentos al día (#174, D-176) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal, en orden: "Revisa todos mis PR abiertos en general si todo esta bien, las pruebas donde van si la logica general de las pruebas estan bien."; "sí, actualiza el texto y separa las tres pruebas, dame las preguntas abiertas con recomendacion"; "acepto tus recomendaciones"; "sí, agrega la línea en cada IA,marca el CI y AI usage, despues mergea todos en orden"; "sí, marca la casilla de #174 y registra D-59, tambien revisa que los documentos esten al dia para futuras sesiones"; y "sí, ponle M1 a #174 y corre /ai-usage yo revise las pruebas" |
| Resultado | Issue #174 (T-15). **La revisión:** Claude revisó juntos los 10 PR apilados de la migración (#181 a #190): el CI, las pruebas de todos los paquetes en la punta de la pila, que no se perdiera ningún ID de `group`, dónde vive cada Testing API y cada Mother (D-177), y que los `then…` miraran el estado visible y no las llamadas. No encontró errores de lógica. Encontró tres pruebas de tabla con un `for` y un `if` en el Act, dos textos de PR desactualizados y casillas sin marcar. **Los cambios en la pila:** las tres pruebas se separaron en una por caso (#183); las diez preguntas abiertas de #188, #189 y #190 se respondieron con las recomendaciones, y las que cambiaban código se aplicaron en sus PR (IA-121, IA-127 e IA-128 dicen qué). **La integración:** los 10 PR se fusionaron en `main` en orden, con *squash*, y #190 cerró #174. Antes de cada uno, Claude cambió la base a `main` y trajo la rama anterior y `main` comprobando que el contenido de la rama no cambiara; `main` quedó idéntico a la última rama. **Los documentos (#191):** ESTRATEGIA-PRUEBAS dice que la migración terminó y qué archivos quedaron fuera, y corrige la comprobación de D-36, que citaba una prueba que nunca existió; `.claude/rules/tests.md` y `variants.md`, las skills `new-variant` e `implement-story`, EXTENSIBILITY y PLAN-ENTREGA quedaron al día; IA-121, IA-127 e IA-128 registran la revisión D-59. #174 quedó en M1. `architecture-reviewer` y `security-reviewer` revisaron los cambios antes del PR de documentos |
| Modificaciones del equipo | El usuario aceptó todas las recomendaciones de las preguntas abiertas: en los aspectos, nada cambia; en la persistencia, la fecha de un intento sí es un cambio (D-156), las pruebas de perfiles pasan a `RN-COM-89` y `RNF-35` y la de la cascada se queda; en la plataforma, se borra la prueba de la fábrica del *mapper*, el lector de celdas sigue privado, la fecha en UTC va en `D-46` y tres nombres ganan `_when_`. Pidió fusionar los 10 PR aunque ninguno tenía revisión de otra área (D-62): el ruleset de `main` no exige aprobaciones. Las casillas de cambios sensibles de #186 y de este PR quedan para el usuario, después de avisarle al equipo. @DanielHaro28 revisó las pruebas que Claude escribió en la sesión (D-59); el PR de documentos no tiene pruebas |
| Lecciones | Revisar la pila entera encontró lo que cada subtarea por separado no vio: las pruebas de tabla eran de antes de la migración y la 6b las había dejado. Comprobar que existe cada archivo que citan los documentos encontró un error viejo de ESTRATEGIA. Al integrar PR apilados con *squash*, `AI_USAGE.md` choca siempre, porque `main` y la rama agregan entradas en el mismo lugar: la solución segura fue exigir que cada rama contenga a la anterior y que el árbol no cambie al traer `main`. El primer script se detuvo bien en los dos casos que no había previsto: el conflicto y una rama anterior que ya tenía un merge de `main` |

### IA-131 · Seed de niveles: publicar al desplegar los niveles incluidos en la app (D-61) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | "prosigue con las tareas, arranca con cada una, lo que falte [...] respetar las reglas, normas, instrucciones que tiene el proyecto [...] arquitectura clean, principios SOLID [...] los patrones de diseño", después de proponer como siguiente paso el *seed* de niveles de D-61, que no tenía Issue |
| Resultado | Issue hexablock-api#72, creado en esta sesión. **API:** la copia `prisma/seed/levels/` (los 25 niveles de `app/assets/levels/`, el mismo árbol de git), el puerto `IBundledLevelSource` y su adaptador `FileBundledLevelSource`, `PublishBundledLevelsUseCase` (valida todo con el `LevelValidator` de LVL-02 antes de escribir, crea lo que falta y solo actualiza con una versión mayor), la raíz de composición `src/seed.ts` y `seed.module.ts`, y el paso del `Dockerfile` que lo corre entre `prisma migrate deploy` y la API. Pruebas unitarias del caso de uso y del adaptador (incluida una que valida los 25 niveles reales) e integración con PostgreSQL (publica 25, la segunda vez no cambia ni el `change_seq`, respeta una versión mayor). ARQ-01, ARQ-03, ARQ-04 §5 y la trazabilidad. **App:** `tools/docs-check/check_shared.py` compara la copia de la API con la de la app (D-61) y su README |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) El admin inicial que SEC-API-05 pone en el *seed* quedó fuera: no está decidido de dónde salen su correo y su contraseña en producción, y eso lo decide el equipo (regla 5 de `CLAUDE.md`). (2) La comprobación de la copia se probó a mano en los dos sentidos: un byte de más en un nivel y un archivo que falta hacen fallar `check_shared.py`. (3) El PR de la app debe integrarse después del de la API: si entra antes, el CI de `main` de la app falla porque `main` de la API todavía no tiene la copia. (4) El *seed* compilado se corrió dos veces contra una base nueva: 25 creados y luego 25 sin cambios. (5) Las revisiones de los subagentes `architecture-reviewer` y `security-reviewer` no encontraron nada bloqueante. Por ellas se agregó una prueba que arranca el `SeedModule` real (ninguna cubría su inyección ni la ruta de la copia), el cableado pasó a `LevelsSeedModule` para no ampliar lo que exporta `LevelsModule`, la prueba de los 25 niveles quedó en su propio archivo y `check_shared.py` rechaza los enlaces simbólicos en lugar de seguirlos |

### IA-132 · HM-01 (parte 1): deslizar y fusionar en las seis direcciones, dominio (#49) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Empecemos con lo de hexa merge si lo recomiendas, revisa como funciona en las instrucciones y vamos iterando el juego. No esperes mi procede" |
| Resultado | Issue #49, primera de dos partes apiladas (D-137); el resto de Merge (HM-02 a HM-05) va en PR apilados encima. **Motor:** `Mergeable<T extends Mergeable<T>>`, donde lo ubica ARQ-02 §4 (D-30). **Variante:** `Tile`, `MergeState` (con el generador y la semilla, `IRandomSeeded`), `Slide`, los eventos `TilesSlid` y `TilesMerged`, `SlideMergeResolver<C, T extends Mergeable<T>>` (RN-HM-40 a 42, genérico en la figura y en el contenido) y `HexaMergeRules` (`validMoves`, `rejectionOf` y `apply`; el fin de partida es el `evaluate` por defecto). **Pruebas:** `HexaMergeTestApi` y `MergeStateMother` (D-176, D-177); E-HM-1, E-HM-3 y E-HM-4, RN-HM-30, 41 y 52, la ficha como objeto de valor y la misma regla sobre cuadrados (RNF-04). **Documentos:** la trazabilidad de RF-50, la tabla y el esbozo de `Mergeable` de ARQ-02 y D-179 abierta en `PENDIENTES.md` |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). D-179 cerrada el 14-12 con la opción A en `docs/DECISIONES.md` |
| Lecciones | (1) La tabla de ARQ-02 ponía la fusión en `resolve`, pero `resolve` no recibe el movimiento: seguirla obligaba a guardar la dirección en el estado. Se dejó en `apply` y se abrió D-179 en lugar de decidirlo solo. (2) El revisor de arquitectura notó que el esbozo de ARQ-02 leía `mergePoints` en la ficha que se fusiona (`value * 2`) y el código en la ficha producida (`value`): las dos dan RN-HM-60, pero mezclarlas duplica o parte el puntaje, así que se alineó el esbozo antes de HM-02. (3) Dart no admite mapas `const` con claves que redefinen `==` (`HexCoord`), así que los tableros de las pruebas son mapas sin `const`. (4) La máquina no tenía el SDK: se instaló Flutter 3.50.0, la versión que fija el CI |

### IA-133 · HM-02: fusionar fichas iguales y el puntaje (#50) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Empecemos con lo de hexa merge si lo recomiendas, revisa como funciona en las instrucciones y vamos iterando el juego. No esperes mi procede" (el mismo pedido de IA-132) |
| Resultado | Issue #50, en un PR apilado sobre la parte 1 de HM-01 (D-137). `MergeScoring` (RN-HM-60, 61, D-98): cada fusión suma el valor de la ficha producida, leído con `mergePoints`; las reglas la reciben inyectada (D-100). Pruebas: E-HM-2 (tres filas, con sus puntos), los puntos de E-HM-1 y E-HM-3 y RN-HM-60; la Testing API pasó a armar las reglas con la puntuación |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La regla de una fusión por ficha (RN-HM-42) ya la cumplía el algoritmo de HM-01, porque recorre cada línea una sola vez desde el frente; aquí se prueba con E-HM-2. El esbozo de ARQ-02 se había alineado antes, así que la puntuación lee `mergePoints` en la ficha producida sin duplicar ni partir el puntaje |

### IA-134 · HM-03: la ficha nueva y la fábrica de una partida nueva (#51) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Empecemos con lo de hexa merge si lo recomiendas, revisa como funciona en las instrucciones y vamos iterando el juego. No esperes mi procede" (el mismo pedido de IA-132) |
| Resultado | Issue #51, en un PR apilado sobre HM-02. `TileSpawned`, `RandomTileSource` (90 % de 2 y 10 % de 4, D-13) y `spawnTile` (primero la celda y después el valor, con el mismo generador, RN-HM-21), `afterResolve` de las reglas, y `HexaMergeFactory` con `MergeConfig` (tablero, probabilidad de un 4): partida nueva con 2 fichas (RN-HM-11) y continuada en pausa (D-111). Pruebas: E-HM-6 (las dos fichas exactas de la semilla 12345), RN-HM-11, 20 a 22 y 61, la configuración y el contrato de la fábrica (`checkVariantFamilyContract`, D-116). La Testing API deja fuera la ficha nueva al comparar los ejemplos de deslizamiento, como dice §13 de las reglas |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) Con la ficha nueva en `afterResolve`, las pruebas de HM-01 que comparaban el tablero entero habrían fallado: los ejemplos de deslizamiento no la incluyen (RN-HM §13), así que la Testing API la separa en lugar de buscar una semilla que la ponga lejos. (2) El revisor de arquitectura pidió validar en el constructor que el tablero tenga lugar para las dos fichas iniciales, en vez de fallar tarde con un `StateError` |

### IA-135 · HM-04: deshacer el último movimiento (#52) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Empecemos con lo de hexa merge si lo recomiendas, revisa como funciona en las instrucciones y vamos iterando el juego. No esperes mi procede" (el mismo pedido de IA-132) |
| Resultado | Issue #52, en un PR apilado sobre HM-03. La fábrica arma la sesión con `UndoHistory(engine, limit: 1)`, sin rehacer y sin `carryOver` (D-33, D-109), tanto en una partida nueva como en una continuada (`from: saved.undo`, D-107). Pruebas: E-HM-7 (vuelven el tablero, el puntaje y el generador; deshacer queda deshabilitado; repetir el deslizamiento da la misma ficha nueva), RN-HM-80 y 81. La Testing API juega con la sesión de la fábrica (`continueSession` y `resume`) para probar el deshacer como lo usa la pantalla |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El generador vive en el estado (RN-COM-42), así que deshacer no necesitó ningún código propio de Merge: solo componer el historial con el límite de la variante. El botón y el caso de uso de deshacer de la app (`UndoMoveUseCase`, ARQ-03) quedan para la parte de la app |

### IA-136 · HM-05: ganar una vez con la ficha objetivo y perder sin deslizamientos, dominio (#53) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Empecemos con lo de hexa merge si lo recomiendas, revisa como funciona en las instrucciones y vamos iterando el juego. No esperes mi procede" (el mismo pedido de IA-132) |
| Resultado | Issue #53, primera parte, en un PR apilado sobre HM-04. `MergeState.targetAlreadyReached`, que `apply` marca si la ficha objetivo ya estaba antes del deslizamiento, y `evaluate`, que anuncia `Victory(canContinue: …)` solo la primera vez y después usa la derrota por defecto (RN-HM-43, 50 a 53). El objetivo se configura en `MergeConfig` (2048 por defecto) y se valida. Pruebas: E-HM-5, la derrota en un turno sobre cuadrados, la victoria con el objetivo por defecto y con otro, no volver a anunciarla, seguir jugando, deshacer la jugada ganadora y volver a ganar (D-115), y deshacer el turno siguiente sin volver a anunciarla. Documentos: D-180 y D-181 abiertas y la fila del estado de Merge en ARQ-02 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) Anunciar la victoria una sola vez sin `carryOver` (D-109 solo admite contadores): el estado guarda si la ficha objetivo ya estaba al empezar el turno, así que deshacer la jugada ganadora la vuelve a anunciar (D-115) y deshacer el turno siguiente no. Las mutaciones de las dos mitades hicieron fallar las pruebas. (2) El revisor de arquitectura marcó dos precisiones que no estaban en DECISIONES (ganar sin poder seguir cuando no queda ningún deslizamiento, y que el objetivo sea mayor que 4): se abrieron D-180 y D-181 con su recomendación en lugar de dejarlas solo en el código |

### IA-148 · Correcciones de la revisión de #144 (NAV-01, 1/3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | "Revisa los comentarios de mi compañero de mis push recientes" y, después del resumen: "Sí, empieza por el 144" |
| Resultado | Issue #24 (rama `feat/nav-01-theme`). `main` integrado con merge (D-137). `hexablock_app_test` pasa a una Testing API, `HexaBlockAppDriver` (D-176), y la prueba del español compara con el texto real. Los 15 roles de `TextTheme` tienen estilo, con una prueba. El panel del tablero usa `radius-board` y `space-16`, y los marcadores 12/16. La prueba de *tokens* lee valores negativos y comprueba qué sombra es interior. TODO en `LinesCellPainter`. ESTRATEGIA-PRUEBAS §5.1 al día. Procedencia de los SVG anotada en IA-89 |
| Modificaciones del equipo | @dicpc pidió empezar por #144. @dicpc revisó las pruebas escritas por la IA (D-59). @dicpc decidió que la paleta siga las reglas del diseño: las piezas usan los 8 pasteles y la vista previa válida el 45 % (HexCell). Dio la fecha y el modelo del sistema de diseño para IA-89 y pidió que la IA redactara el prompt |
| Lecciones | La prueba anterior del español comparaba dos textos de Material entre sí, así que también pasaba en inglés; lo vio quien revisó el PR |

### IA-144 · Los subagentes revisores corren en Sonnet con esfuerzo alto — compartido

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagente `security-reviewer` |
| Prompt | Literal, en orden: "quiero que los sub agentes que lanzar architecture y seguridad sean sonnet lo que no se si medium o high"; "sonnet en high gasta mas que opus en medium?"; "entonces pon las 2 en high"; "sí, aplícalo en la api sin issue"; y "sí, hazlo en los dos repos" |
| Resultado | Sin Issue, a pedido del usuario. En los dos repos, el frontmatter de `.claude/agents/architecture-reviewer.md` y `security-reviewer.md` pasa de `model: inherit` a `model: sonnet` con `effort: high`; las herramientas (`Read, Glob, Grep`) y las instrucciones no cambian. Desde este cambio, las revisiones de estos subagentes corren en Sonnet y no en el modelo de la sesión. `security-reviewer` revisó el cambio en cada repo antes del PR: sin bloqueantes; APPROVED-TOOLS aprueba la herramienta, no el modelo |
| Modificaciones del equipo | Claude recomendó `high` para el revisor de arquitectura y `medium` para el de seguridad; el usuario preguntó por el costo y eligió `high` para los dos. Pidió el mismo cambio en `hexablock-api` y sin Issue. Queda para el equipo, de los revisores: si fijar el modelo de los revisores se registra como decisión |
| Lecciones | Por precio, Sonnet cuesta la mitad por token que Opus, y el esfuerzo cambia cuántos tokens genera, no su precio; en los revisores casi todo el gasto es la lectura de documentos, que el esfuerzo casi no cambia, así que Sonnet en `high` sale más barato que Opus en `medium` |

### IA-138 · El aspecto de reintentos para los casos de uso con red (T-09, #152) y el cierre de D-167 — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal, en orden: "Hola, que issue deberia hacer hoy"; "D-167 opción B, empecemos con t9 y despues g07"; "sí, 1A, 2B aunque aqui deberia mostrar el error por intentos y 3C, y unelo aqui D-167"; "1B y 2A"; y `/ai-usage yo revise las pruebas` |
| Resultado | Issue #152 (T-09). **Código:** `RetryAspect` (Decorator) reintenta un `Left` según una `RetryPolicy` (Strategy) y espera con el puerto nuevo `IDelay`. `NetworkRetryPolicy` solo reintenta un `NetworkFailure`: 2 reintentos tras 0,5 s y 1 s; en un 429 espera lo que pide `Retry-After`, y como mínimo la espera de siempre; si pide más de 5 s, no reintenta. `NetworkRetryPolicy.connectionOnly` no reintenta un tiempo agotado. `NetworkException` y `NetworkFailure` llevan `timeout` y `retryAfter`, `ExceptionAspect` los copia, `LoggingAspect` los registra y `NetworkFailure.tooManyRequests` le dice a la pantalla que muestre el error de demasiados intentos. `AspectChain` recibe el `IDelay` y `wrap(retry:)`, y pone los reintentos entre la sesión y el registro (D-173). En la app, `SystemDelay` (un `Future.delayed`) se conecta en `dependencies.dart`. **Pruebas:** `retry_aspect_test` (20 pruebas, por `AspectsTestApi` con un `FakeDelay` que adelanta el `FakeClock`), casos nuevos en `errors_test`, `exception_aspect_test` y `logging_aspect_test`, y `system_delay_test`, que comprueba el temporizador en una *zone* sin esperar de verdad. `hexa_application` pasa de 153 a 180 pruebas y la app, de 153 a 154. **Documentos:** D-167 (opción B) y D-182 a D-184 en DECISIONES; D-167 sale de PENDIENTES; ARQ-03 §2 a §5 y §10, ESTRATEGIA-PRUEBAS, `clases-aplicacion.puml` y `capas.mmd`. `architecture-reviewer` y `security-reviewer` revisaron el cambio antes del PR |
| Modificaciones del equipo | El usuario eligió las opciones de cada decisión que Claude propuso con ventajas, desventajas y recomendación: D-167 opción B (el caso de uso devuelve un `RuleFailure` si el nivel ya no está); el `Retry-After` dentro del `NetworkFailure` (A); el tope de 5 s (B), pero **cambió la propuesta**: la pantalla no dice "sin conexión", sino que hubo demasiados intentos, y de ahí sale `tooManyRequests`; y `Register` sin reintentar un tiempo agotado (C). Pidió que D-167 fuera en este PR y no en uno aparte, aunque es de HF-01 y HS-01. Después de las revisiones, eligió que `Login` también use `connectionOnly` (1B) y aceptar unos 10 s de espera con dos 429 seguidos (2A). @DanielHaro28 revisó las pruebas que Claude escribió (D-59) |
| Lecciones | Claude dejó `Login` con la política de siempre porque repetirlo no cambia datos; `security-reviewer` notó que un tiempo agotado igual gasta un intento del límite de 5 por minuto (SEC-API-04), y el equipo lo cambió. `architecture-reviewer` encontró dos casos de D-183 sin prueba (un 429 que se repite hasta el final y uno sin `Retry-After`). El orden fijo de la cadena obligó a llevar el dato del 429 en el `Left`: `RetryAspect` nunca ve la excepción. Un `sed` por número de línea dejó una línea repetida en un comentario, y el control de formato lo detectó antes del push |

### IA-139 · El dominio de los niveles de Hexa Sort: pila, nivel con su builder y generador de pilas (#44, HS-01 subtarea 1/6) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal, en orden: `/implement-story HS-01`; las respuestas a las cuatro preguntas del plan ("Reglas sin movimientos", "Cabecera + sección como datos", "Hacerlas genéricas aquí" y, sobre el estado de los niveles, "aqui no se que decidir por que hay otros modos de juegos que tambien vas debloqueando niveles entonces no sabria, recomiendame algo."); y "ok, dale con ese orden- > y sigue las tareas hasta que termines todas /ai-usage yo revise las pruebas." |
| Resultado | Issue #44 (HS-01), primera de seis subtareas en PR apilados (D-137); la lista quedó en el Issue. **Código (capa 1):** `TileColor` y `ColorStack` (RN-HS-01, 02, con el tamaño del bloque que cumple una meta), `SortGeneration`, `SortLevel<C>` y `SortLevelBuilder<C>` (Builder de ARQ-02 §11), que valida RN-HS-12 al final y lanza `InvalidSortLevel` con el problema, y `RandomStackSource` (RN-HS-21, D-60). **Pruebas:** `HexaSortTestApi` (`packages/hexa_variants/test/support/`), `ColorStackMother` y `SortLevelMother` (`testing/hexa_variants_test_support/`); `color_stack_test`, `random_stack_source_test` (E-HS-GEN con la pila y el estado del generador) y `sort_level_test` (cada validación de RN-HS-12, el tablero de RN-HS-10 y un nivel en una figura de dos tipos de celda, RNF-04). **Documentos:** trazabilidad (RF-40, RF-41) y ESTRATEGIA-PRUEBAS §5.1. **Verificación:** E-HS-GEN falló al volver a sortear el color repetido (la opción que D-60 descartó), como debía. `architecture-reviewer` revisó el cambio |
| Modificaciones del equipo | El usuario eligió el plan de seis subtareas, con PRG-04 en su propio PR dentro de la pila, y dijo que revisó las pruebas (D-59). De la revisión de arquitectura se aplicó: el builder ya no atrapa `ArgumentError` (un tablero vacío es un problema del nivel; una forma que la topología no conoce viene de la configuración y es un error de programación), el tamaño del bloque de meta pasó a `ColorStack`, la Testing API toma los valores del Mother, y se agregaron las pruebas en otra figura, la igualdad del nivel y el nivel sin id. Queda para el equipo qué es una generación «coherente» en RN-HS-12: el dominio comprueba solo lo que piden RN-HS-21 y 22, y el *mapper* de la 4/6 aplica los rangos del contrato |
| Lecciones | La primera prueba de «dos bloques seguidos nunca tienen el mismo color» era una tautología: calculaba los bloques como tramos del mismo color, así que nunca podía fallar; se borró y E-HS-GEN cubre la regla. El revisor encontró que atrapar `ArgumentError` en el builder habría escondido un error de configuración como si fuera un nivel inválido |

### IA-140 · El estado, las reglas sin movimientos y la fábrica de Hexa Sort con su catálogo de niveles (#44, HS-01 subtarea 2/6) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | El mismo de IA-139: `/implement-story HS-01` y "ok, dale con ese orden- > y sigue las tareas hasta que termines todas /ai-usage yo revise las pruebas." |
| Resultado | Issue #44, subtarea 2/6, apilada sobre la 1/6. **Código (capa 1):** `SortState<C>` (`IRandomSeeded`, `ILevelBased`; guarda el nivel, como pide D-165), `PlaceStack<C>`, `HexaSortRules<C>` sin movimientos válidos (colocar llega con HS-02, como eligió el usuario) y `HexaSortFactory<C>`, que recibe el catálogo de la figura (D-125), arma la partida con el tablero y las pilas iniciales del nivel y la primera pila de su generador, y rechaza un catálogo cuyas claves no son el id de su nivel. **Pruebas:** la parte de la partida de `HexaSortTestApi`, `SortStateMother`; `hexa_sort_factory_test` (al abrir un nivel se ven las metas, el tablero y la pila de la bandeja, RN-HS-72; la semilla del nivel, RN-HS-21; D-125; continuar con el nivel guardado, D-165; sin deshacer ni cronómetro; la misma partida en otra figura) y `sort_state_test`. **Documentos:** trazabilidad, ESTRATEGIA-PRUEBAS §5.1 y dos decisiones abiertas en PENDIENTES. `architecture-reviewer` revisó el cambio |
| Modificaciones del equipo | El usuario eligió que HS-01 traiga las reglas sin movimientos para no mezclar HS-02 en el PR, y dijo que revisó las pruebas (D-59). De la revisión de arquitectura se aplicaron las sugerencias (claves del catálogo, la prueba sin cronómetro, un movimiento rechazado no cambia el estado, los `group` de cada regla) y quedaron abiertas, para decidir antes de HS-02, cómo reciben las reglas la fuente de pilas y si el contrato de la fábrica acepta la semilla del nivel en lugar de la de `NewGameOptions` |
| Lecciones | `checkVariantFamilyContract` no se puede usar todavía: necesita dos turnos jugables, y además comprueba que el estado registre `options.seed`, que choca con RN-HS-21 (el nivel trae su semilla). El revisor encontró que la fuente de pilas depende del nivel, así que `createRules()` no puede inyectarla como dice el diagrama de clases |

### IA-141 · Los niveles en los casos de uso: `LevelDefinition`, `ILevelRepository`, `LoadLevelsUseCase` y el nivel que ya no está (#44, HS-01 subtarea 3/6) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | El mismo de IA-139: `/implement-story HS-01`, la respuesta "Cabecera + sección como datos" y "ok, dale con ese orden- > y sigue las tareas hasta que termines todas /ai-usage yo revise las pruebas." |
| Resultado | Issue #44, subtarea 3/6, apilada sobre la 2/6. **Código (capa 2):** `LevelDefinition` (la parte común del nivel y la sección de la variante como datos, D-185), `joinLevels` (RN-COM-72), `LevelStatus` y `LevelSummary`; el puerto `ILevelRepository` (`bundled`, `downloaded`); `LoadLevelsUseCase`, que junta, ordena y marca completados los niveles del perfil activo (RN-COM-74, RN-HS-72); y en `StartGameUseCase`, el nivel elegido que ya no está devuelve `RuleFailure('level-not-found')` y conserva la partida guardada (D-167). **Pruebas:** `LevelsTestApi`, `FakeLevelRepository` y `LevelMother` en `hexa_test_support`; `load_levels_use_case_test` y el grupo D-167 de `start_game_use_case_test`, con sus `given…` en `GameUseCasesTestApi`. **Documentos:** D-185 en DECISIONES, ARQ-01 y ARQ-03 §3 y §4, ESTRATEGIA-PRUEBAS §5.1, trazabilidad (RF-02) y una decisión abierta para LVL-01. `architecture-reviewer` revisó el cambio |
| Modificaciones del equipo | El usuario eligió la opción A de D-185 (cabecera y sección como datos) frente a un nivel tipado o dos puertos, y que estas piezas sean genéricas para que HF-01 las reutilice; dijo que revisó las pruebas (D-59). De la revisión se aplicó: el `switch` sobre el progreso es exhaustivo, la capa 2 no nombra ninguna variante ni en los comentarios, `then…` sin *matchers* en las pruebas y un id de nivel desconocido en la Testing API falla. Se mantuvo opcional el repositorio de niveles en `StartGameUseCase`, para no tocar el módulo de Lines antes de tener el repositorio real; la 6/6 agrega una prueba de composición. Quedó abierta, para antes de LVL-01, que el catálogo de la fábrica y el repositorio no se separen tras una descarga |
| Lecciones | El cierre de D-167 está en un PR abierto de otra tarea (#200), así que este PR depende de que ese entre primero. El revisor notó que, como los niveles no se borran (RN-COM-77), el caso real de D-167 es el contrario del que se probó: un nivel nuevo que la fábrica no conoce |

### IA-142 · Desbloquear los niveles en orden para todas las variantes por niveles (#57, PRG-04) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Al planear HS-01, sobre dónde calcular el estado de cada nivel, literal: "aqui no se que decidir por que hay otros modos de juegos que tambien vas debloqueando niveles entonces no sabria, recomiendame algo."; y, tras la recomendación, "ok, dale con ese orden- > y sigue las tareas hasta que termines todas /ai-usage yo revise las pruebas." |
| Resultado | Issue #57 (PRG-04), en su propio PR dentro de la pila de HS-01 (#44), con base en la subtarea 3/6. **Código (capa 2):** `LoadLevelsUseCase` marca disponible el primer nivel por `order` y el siguiente a uno completado, y bloquea los demás (RN-COM-73); un completado nunca se vuelve a bloquear, porque el progreso no se borra. No conoce ninguna variante, así que sirve igual a Fit, a Sort y a una quinta. **Pruebas:** cuatro en el grupo RN-COM-73 de `load_levels_use_case_test`, con `LevelsTestApi`; tres fallaron antes de implementarlo, por la razón esperada. **Documentos:** ARQ-03 §3 y trazabilidad (RF-61) |
| Modificaciones del equipo | El usuario no sabía dónde calcular el estado, porque otras variantes también desbloquean niveles, y pidió una recomendación; aceptó la de Claude: calcularlo una sola vez y de forma genérica en el caso de uso, en un PR propio de PRG-04 para no mezclar Issues. Dijo que revisó las pruebas (D-59) |
| Lecciones | El cálculo a partir del progreso cumple «nunca se vuelve a bloquear» para los niveles completados, pero no para uno disponible y sin completar si una descarga mete un nivel nuevo antes que él; ese caso queda para LVL-01 (#63) |

### IA-143 · Los adaptadores de los niveles: mappers del contrato y de Hexa Sort, niveles incluidos y presentador de la selección (#44, HS-01 subtarea 4/6) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 30-11-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | El mismo de IA-139, y después "pausa", "ahora si sigue" y "sí a los dos, sigue" |
| Resultado | Issue #44, subtarea 4/6, apilada sobre el PR de PRG-04. **Código:** `LevelMapper` (capa 3) lee la parte común del contrato y `SortLevelMapper` la sección de Hexa Sort como director de `SortLevelBuilder`; los dos comprueban el contrato en el borde (SEC-MOB-06), con errores que no muestran valores. `AssetLevelRepository` (capa 4) lee los niveles incluidos de un juego y una figura (RN-COM-75); `LevelSelectCubit` (capa 3) muestra la lista con el estado de cada nivel y el que abre el botón de jugar, como en el diseño `niveles-sort`. `app/pubspec.yaml` declara los niveles de Sort. **Pruebas:** `LevelJsonMother` sobre los ejemplos del contrato, `LevelSelectCubitTestApi`, `BundledLevelsTestApi` y `FakeAssetBundle`; `level_mapper_test`, `sort_level_mapper_test`, `level_select_cubit_test` y `asset_level_repository_test`, que comprueba que la app trae al menos 10 niveles de Sort en hexágonos y que todos cumplen RN-HS-12. **Documentos:** ARQ-03 §4, ESTRATEGIA-PRUEBAS §5.1, trazabilidad y EXTENSIBILITY (el *mapper* de niveles en el Paso 4). `architecture-reviewer` (dos pasadas) y `security-reviewer` revisaron el cambio |
| Modificaciones del equipo | El usuario pidió pausar la sesión a mitad de la subtarea y retomarla; dijo que revisó las pruebas (D-59). De las revisiones se aplicó: los límites del contrato en las celdas (−64 a 64), las celdas repetidas del tablero, `null` explícito en `board` e `initialStacks`, Fit con topología `any` rechazado, un archivo de otro juego en la carpeta falla, las pruebas leen las celdas tan estricto como la app y el repositorio se prueba también con un *bundle* en memoria. Se dejó privado el lector de celdas hexagonales de la app, como el equipo decidió en IA-128, aunque el revisor proponía hacerlo público. Las pantallas (5/6 y 6/6) esperan el tema, los componentes y la navegación de NAV-01, que están en PR abiertos de otro integrante |
| Lecciones | Claude cambió de rama mientras el revisor de arquitectura leía los archivos y el revisor no alcanzó a ver las pruebas; hubo que lanzarlo de nuevo sin tocar el *checkout*. La segunda pasada encontró que las pruebas leían las celdas con más permiso que la app, así que un nivel con celdas de tres números habría pasado la prueba |

### IA-149 · Correcciones de la revisión de #145 (NAV-01, 2/3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | "Ahora sigue con el 145" |
| Resultado | Issue #24 (rama `feat/nav-01-components`). Integrada la rama del tema (D-137). `HexaRoundIconButton` exige `badgeLabel` cuando hay `badge`; el botón de `HexaMenu` anuncia si está abierto y el menú se cierra con Atrás; `HexaVariantCard` mide su contenido, sin bajar de 212; comentario de `HexaIcon` precisado. Las pruebas de los componentes pasan a *drivers* en `app/test/support/` (D-176) y buscan por `ComponentKeys`. Pruebas nuevas: estados desactivado, presionado y con foco de `HexaTappable`, cierre del menú con Escape y Atrás, estado expandido y la etiqueta obligatoria del contador |
| Modificaciones del equipo | @dicpc pidió seguir con #145. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La prueba nueva de Atrás mostró que el menú no se cerraba, aunque su comentario lo prometía. La prueba de altura de la tarjeta no podía fallar porque la tarjeta se estiraba al alto disponible; lo vio quien revisó el PR |

### IA-150 · Correcciones de la revisión de #146 (NAV-01, 3/3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | "Sí, sigue con el 146" |
| Resultado | Issue #24 (rama `feat/nav-01-home`). Integradas la rama de los componentes y `main` (D-137). `HomeCubit` usa `GetProgressUseCase` envuelto en `AspectChain`, y el progreso de niveles no muestra estado hasta HF-01 y HS-01. La pantalla busca por `HomeKeys` y evita el doble toque sobre una tarjeta. D-154 y D-155 quedan abiertas en `PENDIENTES.md`. Las pruebas pasan a `HomeCubitTestApi`, `HomeScreenDriver` y `HomeViewDriver` (D-176), con base de datos en memoria. Pruebas nuevas: doble toque, agrupación de miles en español e inglés (0, 999, 1 000 y 1 000 000) y vuelta a la pantalla de inicio con un récord nuevo |
| Modificaciones del equipo | @dicpc pidió seguir con #146. @dicpc revisó las pruebas escritas por la IA (D-59). D-154 y D-155 las decide el equipo |
| Lecciones | El separador de miles en español es un espacio duro (U+00A0), así que una prueba con espacio normal falla sin que se vea la diferencia. La base de datos real exige `runAsync` en las pruebas de widgets, o la prueba no termina |

### IA-162 · Cambiar el idioma y la pantalla de Ajustes (NAV-03) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | "/implement-story NAV-03", con el contexto de las pantallas Ajustes y AjustesIngles, ChoiceChips para el idioma, `GetSettingsUseCase` y `UpdateSettingsUseCase`, `SettingsCubit` y el adaptador de `shared_preferences`. Luego "Sí, adelante" al plan |
| Resultado | Issue #26, en tres PR apilados (D-137): `feat/nav-03-settings-data`, `feat/nav-03-settings-controls` y `feat/nav-03-settings-screen`. Capa 2: `Settings`, `AppLanguage`, `ISettingsRepository` y los dos casos de uso. Capa 4: `PrefsSettingsRepository` (`SharedPreferencesAsync`, verificado en pub.dev: publicador flutter.dev, repositorio flutter/packages, SEC-AGT-04), `HexaChoiceChips`, `SettingsScreen` y el idioma de `HexaBlockApp` sin reiniciar. Capa 3: `SettingsCubit`. Pruebas con Testing API en `testing/hexa_test_support` y `app/test/support/`. D-191 cerrada y D-192 abierta. Con NAV-01 ya en `main`, la ruta de Ajustes abre la pantalla desde el inicio y muestra la versión de `pubspec.yaml` |
| Modificaciones del equipo | @dicpc eligió ChoiceChips para el idioma y aceptó las cinco decisiones del plan (D-191). Se aplicaron las sugerencias de la revisión de arquitectura (cierre del Cubit, lista vacía de idiomas, código muerto). @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La capa 2 no estaba vacía y el código de prueba compartido vive en `testing/`, no en `packages/`. El prototipo difería del sistema de diseño (control del idioma, título). Un `sed` mío borró una fila de `ESTRATEGIA-PRUEBAS.md` y se vio al releer el archivo. Al integrar `main` hubo conflictos en los ARB, el composition root y los documentos |

### IA-158 · Citar las fuentes de xorshift32 y de la rejilla hexagonal (R-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 02-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "/implement-story R-02"; tras el plan: "ok, empieza y dejale siempre los comentarios en los PR involucrados" |
| Resultado | Issue #76 (rama `docs/r-02-cite-algorithm-sources`). Solo comentarios y documentos, sin cambios de comportamiento ni pruebas nuevas (E-COM-1 y E-HEX-1 ya cubren los algoritmos). La fuente va en el comentario de `Xorshift32`, `HexCoord` y `HexTopology`, en `tools/reference-sim/hexsim.py`, junto a RN-COM-43 y en el Anexo A de `02-RN-TOPOLOGIAS.md`; la sección 5 de este archivo agrega el DOI, la URL y las clases. Las fuentes se comprobaron antes de citarlas: el artículo de Marsaglia en el texto extraído del PDF y la página de Patel con sus secciones y fórmulas. Revisión con `architecture-reviewer` y `security-reviewer`, sin bloqueantes |
| Modificaciones del equipo | @DanielHaro28 aprobó el plan sin cambios y pidió dejar siempre un comentario en los PR involucrados. Se comentó en #216 y #220, que usan el mismo ID de este registro |
| Lecciones | Una cita también se comprueba: el ejemplo de 32 bits del artículo tiene una errata (`y=(y>>17)` en lugar de `y^=y>>17`), y copiarlo tal cual daría otro generador. La primera redacción del comentario de `Xorshift32` era imprecisa y la corrigió la revisión (sección 4.2) |

### IA-159 · La partida de Hexa Sort en pantalla: módulo, configuración, catálogo al empezar (D-188) y pantalla con metas, tablero y bandeja (#44, HS-01 subtarea 6/6) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "hola , que me falta por hacer", "hagamos la 6/6 de HS-01" y, tras la explicación de D-188, "A, ciérrala y sigue con la 6/6" |
| Resultado | Issue #44, subtarea 6/6, apilada sobre la 4/6 (#205) y adelantada a la 5/6, que espera NAV-01. **Código:** `assets/config/hexa-sort.json` con el tablero por figura (RN-TOP-11) y `BoardConfigMapper` (capa 3); `LevelCatalogStartGame` (capa 4) lee los niveles una vez por partida y le da los mismos a la fábrica y a la comprobación de D-167 (D-188, opción A); `HexaSortModule` registrado en `registerDependencies`, que recibe además el repositorio de niveles; `openGame` con `levelId`; `SortGameScreen`, `SortTray` y `SortCellPainter` sobre `GamePage`, que gana el espacio `statusOf` (las metas) y el texto «Este nivel ya no está disponible»; textos en es y en. **Pruebas:** `HexaSortScreenDriver` abre un nivel como lo hace la app (metas, pilas iniciales, bandeja, tablero por defecto, textos, nivel que ya no está y nivel descargado después de abrir la app); `board_config_mapper_test` con `BoardConfigJsonMother`; `FakeLevelRepository.download`. **Documentos:** D-188 cerrada (`DECISIONES.md`, `PENDIENTES.md`), ARQ-03, EXTENSIBILITY, trazabilidad y Hexa Sort en `clases-variantes.puml`. `architecture-reviewer` y `security-reviewer` revisaron el cambio |
| Modificaciones del equipo | El usuario pidió una explicación a fondo de D-188 antes de elegir y eligió A; decidió que la partida se vea solo en pruebas hasta la 5/6 (`main` sigue abriendo Hexa Lines, D-136) y que cierre el Issue la 5/6. De las revisiones se aplicó: el *driver* lee los niveles antes de abrir la pantalla, sin esperas reales; el doble de niveles pasó a `testing/`; un Mother para la configuración; los tamaños del pintor en `AppSizes`; errores sin valores en `BoardConfigMapper` (SEC-MOB-06). Quedan para el equipo: que un nivel descargado inválido no impida jugar los demás (LVL-01) y si `LevelCatalogStartGame` debería pasar a la capa 2. El usuario revisó las pruebas escritas por Claude (D-59) |
| Lecciones | Las pruebas de widget que leían los niveles con `rootBundle` pasaban solas y fallaban juntas: la caché del *bundle* guardaba una lectura hecha bajo el reloj falso de la prueba anterior, que nunca termina. La primera solución, esperar en tiempo real, rompía la regla de pruebas; el revisor propuso leer los niveles antes de abrir la pantalla |

### IA-160 · Decisión de la fuente de pilas de Hexa Sort (D-186) y de la semilla del nivel frente a la de la partida (D-187) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | "decidamos D-186 y D-187"; ante el primer cuadro de opciones, "Explicame de nuevo" en las dos; después, "B y B" |
| Resultado | Sin Issue propio: es una decisión que salió de la revisión de arquitectura de HS-01 (#44) y se aplica en HS-02 (#45); el commit va en la rama de HS-01 6/6 porque las dos decisiones solo existen en esa pila. **Documentos:** D-186 y D-187 cerradas con la opción B en `DECISIONES.md` (con las opciones descartadas y por qué), quitadas de `PENDIENTES.md`, y RF-41 en `05-TRAZABILIDAD.md` ya no dice "abierta". Sin cambios de código |
| Modificaciones del equipo | La primera explicación (boceto de código, ventajas y desventajas, cumplimiento de D-96, D-100, D-36 y RNF-03) no le bastó al usuario, que pidió que se explicaran de nuevo las dos; la segunda, con el problema contado desde el juego, una tabla de qué pasa en la defensa con cada opción y un ejemplo de semillas concretas, sí. El usuario eligió B en las dos, las opciones recomendadas |
| Lecciones | Una explicación correcta pero escrita en términos de firmas y reglas cerradas no alcanza para decidir: sirvió más contar primero qué falla y cuándo (la pila siguiente en HS-02, la prueba común que se rompe) y comparar las opciones por su efecto en el cambio de regla de la defensa |

### IA-161 · Respuesta al informe de revisión de la pila de Hexa Sort (#210 a #216): integrar `main`, IDs repetidos y el aviso de fin — solo app

| Campo | Contenido |
|---|---|
| Fecha | 02-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal: "tengo esas Observaciones.", con un informe de revisión de los siete PR adjunto (`revision_prs_hexablock_app.md`), hecho con Antigravity y Gemini Neon, según dijo el usuario; después "haz /ai-usage de esta sesión", "muéstrame las dos pruebas nuevas con detalle" y "haz ese cambio y corre el caso en el simulador, informe gemini neon" |
| Resultado | Issues #44 a #48, PR #210 a #216. Claude comprobó cada observación contra el repo antes de cambiar nada. **#210:** `main` integrado con la base real de la rama (10 conflictos en vez de los 18 que aparecían por el historial sin *squash*), la pantalla de Sort con el tema nuevo de NAV-01 y las entradas IA-149 e IA-150, ya usadas en `main`, como IA-159 e IA-160. **#211 a #216:** el *merge* hacia arriba, sin reescribir ramas, y la entrada de `AI_USAGE.md` de cada PR en su propia rama. **#214:** §11 de las reglas de Hexa Sort dice dónde va el evento de cada meta. **#215 y #216:** las dos decisiones de Sort que repetían D-191 y D-192 toman los dos IDs libres siguientes. **#215:** la prueba del caso borde de §12 (las metas se cumplen a mitad de la cascada). **#216:** el aviso de fin espera a que termine la animación, con su prueba; el PR pasa a borrador hasta que se integren #207 a #209. Se actualizaron los cuerpos de los siete PR |
| Modificaciones del equipo | DanielHaro28 eligió entre las opciones que propuso Claude: integrar `main` ahora con *merge* (no con el *rebase* y el *force push* que pedía el informe, ni esperar a #207 a #209, que era su plan anterior); repartir las entradas de `AI_USAGE.md`, una por PR (antes había pedido dejarlas todas en #216); y que a la animación la espere solo el aviso de fin, no el puntaje ni las metas. Revisó con detalle las dos pruebas nuevas, la de §12 en #215 y la del aviso en #216 (D-59), y pidió que la primera comprobara también el tablero final y que el caso se corriera en el simulador de referencia: da el mismo tablero, 2 metas y 203 puntos. La del aviso quedó sin cambios |
| Lecciones | (1) Un informe de revisión también se comprueba: pedía renumerar ocho entradas de este archivo y solo chocaban tres, y pedía solicitar revisiones que ya estaban solicitadas. (2) Los primeros reemplazos de Claude para resolver los conflictos fallaron sin avisar en varios archivos, porque la copia de trabajo usa CRLF; los repitió con un script que se detiene si no encuentra el texto. (3) Al repartir las entradas quedaron citas a IDs de PR posteriores, y `check_ids.py` las marcó. (4) `architecture-reviewer` dijo que los cuadros se recalculan en cada fotograma; al leer el código no es así, y no se cambió nada. (5) Los permisos rechazaron un comando que, además del commit, borraba una carpeta temporal y extraía una copia del repo de la API; Claude descartó esa parte y repitió solo el commit, y la comparación con la API la hizo el CI. (6) El encabezado del archivo de la prueba de §12 dice que sus valores salen del simulador, y Claude la había agregado sin correrlo; lo dijo al explicar la prueba |

### IA-151 · Colocar la pila de la bandeja en Hexa Sort (#45, HS-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`): una sesión principal y un subagente con su propio contexto para cada historia o subtarea |
| Prompt | Literal, el mismo para las entradas de #211 a #216: "Te doy permiso para que empiezes a hacer uno por uno los issue, cada issue en su sesion y si salen tareas en su issue cada uno en su sesion, te doy permiso para que lanzes los PR pero no hagas merge, tambien acepto las recomendaciones siempre que tomes en cuenta el proyecto y en que capa deberia estar todo, cuando llegues a 90% del limite de 5 horas para y realiza un informe de lo hecho, ai usage lo corro yo en la noche deja en ese informe los PR que le falte ai usage. Gasta los menos tokens posible." Después: "tambien te doy permiso que uses otros modelos como sonnet para tareas diferentes." y, con HS-05 en curso, "en lo que termines HS-05 detente" |
| Resultado | Issue #45, PR #211, apilado sobre HS-01 6/6. **Código:** `HexaSortRules` acepta la pila en cualquier celda vacía y rechaza una ocupada o fuera del tablero sin cambiar nada (RN-HS-30, 31); la bandeja ofrece la pila siguiente del generador del nivel (RN-HS-20); eventos `StackPlaced` y `StackOffered`; `HexaSortFactory` pasa a las reglas la función que arma la fuente de pilas (D-186); `GamePage` gana `onCellTap` y la pantalla de Sort lo usa. **Pruebas:** `hexa_sort_place_test` (E-HS-6, también en una figura de dos tipos de celda, RNF-04), las pruebas de pantalla de E-HS-6 y el contrato de las variantes, que ahora repite la partida con la semilla registrada (D-187) y ya se aplica a Sort. Las pilas esperadas salen del simulador (`levelkit.tray_sequence`). **Documentos:** trazabilidad, `clases-variantes.puml` y EXTENSIBILITY. `architecture-reviewer` y `security-reviewer` revisaron el cambio, sin bloqueantes |
| Modificaciones del equipo | El usuario no intervino durante la historia: dio permiso para abrir los PR, no para integrarlos, y aceptó de antemano las recomendaciones. D-186 y D-187 ya las había elegido él mismo (IA-160). De la revisión de arquitectura se aplicó la mejora de la prueba de los movimientos válidos. El usuario dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | Una prueba comparaba los movimientos válidos con las celdas vacías, es decir, repetía la implementación; el revisor lo notó y ahora comprueba 18 movimientos y que la celda ocupada no está. `security-reviewer` no puede ejecutar `git diff` y tuvo que deducir los archivos del cambio; desde la historia siguiente se le pasó la lista |

### IA-152 · La cascada de transferencias de Hexa Sort (#46, HS-03 subtarea 1/2, D-189) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con un subagente para la subtarea |
| Prompt | El mismo de IA-151. Al confirmar la decisión, el 02-12: "muestrame las mias con detalle" y "apruebo, confirmo mis desiciones" |
| Resultado | Issue #46, subtarea 1/2, PR #212, apilado sobre HS-02. **Código (capa 1):** `HexaSortRules.resolve` resuelve la cascada desde la celda colocada (RN-HS-40 a 44), con el desempate de RN-HS-43, y cuenta cada transferencia en orden con el evento `StackTransferred` (RN-HS-45); `SortState.lastPlaced` guarda dónde empieza (D-189). **Pruebas:** `hexa_sort_cascade_test` (E-HS-1, E-HS-2, E-HS-3 y E-HS-8), con los tableros esperados comprobados con `sort_resolve` de `hexsim.py`, y casos nuevos en `color_stack_test` y `sort_state_test`; fallaron antes de implementar la cascada, por la razón esperada. **Documentos:** D-189 en DECISIONES, trazabilidad y `clases-variantes.puml`. `architecture-reviewer` y `security-reviewer` revisaron el cambio, sin bloqueantes |
| Modificaciones del equipo | Claude cerró D-189 con la opción recomendada por la autorización previa del usuario, que la confirmó el 02-12 después de pedir el detalle de cada opción; el equipo la revisa en el PR. De la revisión de arquitectura se aplicó: sin `!` en la cascada, los comentarios y la redacción de D-189. El usuario dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | La primera versión usaba cuatro `!` que dependían de una invariante y no del tipo. Era correcta, pero HS-04 iba a eliminar bloques dentro del mismo bucle y el destino podía quedar vacío: el revisor lo vio antes de que fuera un fallo. El campo nuevo del estado tiene un costo: el guardado de la partida (NAV-04) tendrá que incluirlo |

### IA-153 · La animación de la cascada, paso a paso (#46, HS-03 subtarea 2/2, D-190) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con un subagente para la subtarea |
| Prompt | El mismo de IA-151. Al confirmar la decisión, el 02-12: "muestrame las mias con detalle" y "apruebo, confirmo mis desiciones" |
| Resultado | Issue #46, subtarea 2/2, PR #213, apilado sobre la 1/2. **Código (capa 4):** `GamePage` recibe de la variante un `framesOf` opcional y `MoveAnimation`, común a todas, muestra esos cuadros en orden y no acepta toques en las celdas mientras tanto; `SortTransferFrames` arma los de Sort deshaciendo los `StackTransferred` desde el tablero final, ficha por ficha, con los tiempos del diseño en `AppMotion`. El motor, los casos de uso y `GameCubit` no cambian. **Pruebas:** grupo RN-HS-45 de `hexa_sort_game_test`, con los cuadros esperados comprobados con `sort_resolve` sobre `sort-hex-007`. **Documentos:** D-190 en DECISIONES, ARQ-03 y trazabilidad. `architecture-reviewer` y `security-reviewer` revisaron el cambio, sin bloqueantes |
| Modificaciones del equipo | Claude cerró D-190 con la opción recomendada por la autorización previa del usuario, que la confirmó el 02-12; el equipo la revisa en el PR. De la revisión de arquitectura se aplicó: un redibujado sin movimiento no corta la animación, `withBlockOnTop`, sin `!`, el paso del *driver* sale de `AppMotion` y una prueba de una jugada sin transferencias. Quedan para T-05 «Reducir movimiento», saltar la animación y el vuelo de las fichas. El usuario dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | El comentario de `MoveAnimation` prometía que volver a dibujar la pantalla no afectaba la animación, pero `GameCubit` emite las vistas previas y los récords sin eventos, y eso la cortaba. En Sort no se notaba; en Lines habría sido un fallo. Un mecanismo común hay que revisarlo pensando en las otras variantes, no solo en la que lo estrena |

### IA-154 · Completar un bloque de 10 y cumplir una meta (#47, HS-04) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026; revisión del CI, 02-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con un subagente para la historia |
| Prompt | El mismo de IA-151 y, al ver el CI, "hay un pr que no paso la prueba, revisa" |
| Resultado | Issue #47, PR #214, apilado sobre HS-03 2/2. **Código:** después de cada transferencia, un bloque de cima de 10 fichas o más sale del tablero y cumple una meta (RN-HS-50); las pilas del grupo que no transfirieron y el destino vuelven a la cola (RN-HS-51); evento `GoalCompleted` justo después de su transferencia; `SortTransferFrames` saca el bloque en su propio cuadro (`AppMotion.clear`). **Pruebas:** `hexa_sort_goal_test` (E-HS-4 y E-HS-5, comprobados con `sort_resolve`) y el grupo RN-HS-50 de la pantalla; las de dominio fallaron antes de implementarlo, por la razón esperada. **Documentos:** trazabilidad y `clases-variantes.puml`. Sin decisiones nuevas: aplica D-189 y D-190. `architecture-reviewer` y `security-reviewer` revisaron el cambio, sin bloqueantes |
| Modificaciones del equipo | El usuario vio que el CI de un PR había fallado y pidió revisarlo: era el *job* `docs` de #214. De la revisión de arquitectura se aplicó: el `switch` recorre todos los `SortEvent` sin un filtro previo, `_beforeGoal` también dibuja sin animación si el tablero no cuadra y el nivel de prueba pasó a `LevelJsonMother`. Queda para el equipo aclarar la redacción del §11 de 02-RN-HEXA-SORT: el código avisa cada meta justo después de su transferencia (RN-HS-42, RN-HS-45). El usuario dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | Claude corrió `check_ids.py` pero no `check_tables.py`, y dos filas de la trazabilidad quedaron con una celda de más; lo detectó el CI. El arreglo entró primero en HS-05 1/2 (#215) y, a pedido del usuario, también en #214; las dos ramas cambiaban las mismas filas, así que hubo que resolver el conflicto en la pila. Antes de un PR hay que correr todos los chequeos de documentos del CI, no solo el de los IDs |

### IA-155 · Puntaje, movimientos, victoria y derrota de Hexa Sort (#48, HS-05 subtarea 1/2, D-193) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con un subagente para la subtarea |
| Prompt | El mismo de IA-151. Al confirmar la decisión, el 02-12: "muestrame las mias con detalle" y "apruebo, confirmo mis desiciones" |
| Resultado | Issue #48, subtarea 1/2, PR #215, apilado sobre HS-04. **Código:** la política `SortScoring` (RN-HS-60: 1 punto por ficha transferida y 100 por meta), con sus valores en la sección `scoring` de `hexa-sort.json` (RNF-11, D-193), que lee `SortScoringMapper` (capa 3); `SortState.moves` cuenta las pilas colocadas (RN-HS-61); `HexaSortRules.evaluate` da la victoria al alcanzar las metas, aunque el tablero esté lleno, y si no, la derrota por defecto (RN-HS-52 a 54). **Pruebas:** `hexa_sort_end_test` (E-HS-7), `sort_scoring_test`, `sort_scoring_mapper_test`, los 104 puntos de E-HS-4 y el puntaje en pantalla. **Documentos:** D-193 en DECISIONES, ARQ-02, `clases-variantes.puml`, trazabilidad y las dos filas que hacían fallar `check_tables.py` en la rama base. `architecture-reviewer` y `security-reviewer` revisaron el cambio, sin bloqueantes |
| Modificaciones del equipo | Claude cerró D-193 con la opción recomendada por la autorización previa del usuario, que la confirmó el 02-12; el equipo la revisa en el PR. De la revisión de arquitectura se aplicó: las pruebas del final comprueban el motivo `NotAcceptingMoves`, la derrota se prueba en una figura de dos tipos de celda (RNF-04), `_createScoring` en la fábrica como en Lines y `afterResolve` puntúa como los demás pasos (D-98). No se aplicaron dos sugerencias de limpieza de las pruebas: compartir `openLevel` y un Mother para los valores de D-12. El usuario dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | La prueba de que no se puede colocar después de perder pasaba aunque la regla no existiera, porque con el tablero lleno la celda ya estaba ocupada: un rechazo se comprueba con su motivo. El PR agrega 870 líneas, más de las 600 de D-137; la mayoría son pruebas, pero la subtarea debió partirse |

### IA-156 · El aviso de nivel superado y el marcador de movimientos (#48, HS-05 subtarea 2/2, D-194) y la confirmación de D-189, D-190, D-193 y D-194 — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 y 02-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con un subagente para la subtarea |
| Prompt | El mismo de IA-151. El 02-12, literal y en orden: "muestrame las desiciones que se tomaron en los PR abiertos"; "muestrame las mias con detalle" y, sobre el choque de los avisos, "no deberia haber problemas por que ese mensaje de victoria deberia servir para los dos por que deberia ser generico no? o abstraer ese mensaje de victoria ya que lo usan 2 distintos."; "apruebo, confirmo mis desiciones, deja el mensaje a david en su PR respectivo y por ahora deja el merge asi"; "registra mi aprobación en DECISIONES.md en #216"; y, para las entradas IA-151 a IA-156, "haz /ai-usage en el ultimo con todos los cambios que hubo de los anteriores PR, es decir una entrada por cada PR" |
| Resultado | Issue #48, subtarea 2/2, PR #216, apilado sobre la 1/2. **Código (capa 4):** `GamePage` muestra «¡Nivel superado!» / «Level cleared!» en lugar de la bandeja cuando la victoria no deja seguir (RN-HS-52), el tablero ignora los toques con la partida terminada y `movesOf` agrega el marcador de movimientos antes del puntaje (DIS-09); textos en es y en. **Pruebas:** grupos DIS-09, RN-HS-52, RN-HS-53 y HS-05 de `hexa_sort_game_test`, con los niveles `sort-hex-902` y `sort-hex-903` en `LevelJsonMother`. **Documentos:** D-194 en DECISIONES, trazabilidad y, el 02-12, la confirmación de D-189, D-190, D-193 y D-194 y la precisión de D-194. Las seis entradas de esta pila se escribieron en este PR, a pedido del usuario, y después cada una pasó al suyo. `architecture-reviewer` y `security-reviewer` revisaron el cambio de código, sin bloqueantes |
| Modificaciones del equipo | El usuario confirmó D-189, D-190, D-193 y D-194 y corrigió D-194: el aviso de victoria debe ser uno solo y genérico, porque lo usan Sort y Merge. La precisión (el título lo da cada variante con `victoryTitleOf`, sobre el aviso de #209) quedó en DECISIONES; falta aplicarla en el código y el acuerdo de DavidCR20, a quien Claude le escribió en #209 y #207 a pedido del usuario. El usuario decidió dejar las integraciones para después. De la revisión de arquitectura se aplicó: se quitó la prueba de tocar después de perder y se completaron los nombres de las pruebas. El usuario dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | Claude cerró D-194 mirando solo su pila, y otro PR abierto (#209) agrega su propio aviso de victoria a la misma pantalla: antes de decidir algo de una pantalla común hay que mirar los PR abiertos de los demás. Al explicar D-190, Claude leyó en el código que el aviso final, el puntaje y las metas están fuera de `MoveAnimation` y aparecerían antes de que termine la cascada; se corrigió en IA-161: el aviso espera a la cascada y el puntaje, los movimientos y las metas cambian al instante, como eligió el usuario |

### IA-163 · Llevar a `main` los ajustes de NAV-03, revisar el PR y corregirlo — solo app

| Campo | Contenido |
|---|---|
| Fecha | 02-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | "Nav 03 hice merge hacia main hace poco", tras el aviso de que solo había llegado el primero de los tres PR apilados; "Sí, abre el PR"; "Revisa el pr 220"; "Sí, corrige y sube"; "/ai-usage" |
| Resultado | Issue #26. PR #220 desde `feat/nav-03-settings-controls`, con los PR 2 y 3 de NAV-03 que se habían fusionado en sus ramas base y no en `main`. Revisión con `/code-review` (5 hallazgos). Correcciones: un fallo al leer los ajustes ya no muestra el aviso de que no se pudo guardar (`SettingsCubit`, una prueba cambiada y otra nueva), se quitó la copia repetida de IA-90, se integró `main` resolviendo conflictos en `AI_USAGE.md` y `dependencies.dart`, el driver de la pantalla de Hexa Sort prepara las preferencias en memoria, y la entrada de NAV-03 pasó de IA-151 a IA-162 porque `main` ya usaba ese ID |
| Modificaciones del equipo | @dicpc avisó que ya había fusionado NAV-03, pidió abrir el PR y revisarlo, y aceptó la recomendación de corregir el duplicado, la descripción y el aviso de lectura. No pidió cambiar los otros hallazgos. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) «Merged» en un PR apilado no significa que esté en `main`: hay que mirar la rama base. (2) La IA escribió en la descripción del PR que IA-90 faltaba en `main` sin comprobarlo; lo detectó su propia revisión. (3) Una fusión sin conflictos no basta: dejó dos entradas con el mismo ID y 7 pruebas de Hexa Sort fallando, que solo se vieron al comprobar los IDs y correr las pruebas |

### IA-164 · Componentes de la selección de niveles (#44, HS-01 5/6, parte a) y decisiones D-195 a D-197 — solo app

| Campo | Contenido |
|---|---|
| Fecha | 02-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | `/implement-story HS-01 5/6`; ante las opciones y el plan, "ok, 1A, 2A, 3A y los dos PR, acuerdate como hacer los PR por aparte" |
| Resultado | Issue #44. `HexaPillButton`, `HexaStatChip` y `HexaLevelBubble` según el sistema de diseño, con sus *drivers* y 21 pruebas de *widget*; D-195 a D-197 en `DECISIONES.md`; el estado `selected` en `LevelBubble.md`; el Issue #222 (guardar el nivel completado). La pantalla y la navegación van en el PR siguiente |
| Modificaciones del equipo | DanielHaro28 eligió la opción A en las tres decisiones y dividir la 5/6 en dos PR. DanielHaro28 dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | (1) Antes de escribir la pantalla, Claude encontró que nadie guarda el nivel completado: las historias anteriores lo habían dejado «para PRG-03 y PRG-04», que ya estaban cerradas. (2) Claude escribió los componentes antes que sus pruebas, al revés de lo que pide la skill; después comprobó con tres cambios a propósito en la burbuja (contorno y `selected`) que las pruebas fallan. (3) `architecture-reviewer` encontró que el contorno de la burbuja usaba el mismo radio que el relleno, y se corrigió |

### IA-165 · Pantalla de selección de niveles y su navegación (#44, HS-01 5/6, parte b) y decisión D-198 — solo app

| Campo | Contenido |
|---|---|
| Fecha | 02-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | `/implement-story HS-01 5/6 b`; ante el plan y las opciones, "ok, 1B y 2A" |
| Resultado | Issue #44. `LevelSelectScreen` y `LevelPath`, `GameRoute` con el nivel, la lista conectada en `app_pages.dart`, el color y el chip de cada juego en el catálogo (D-196), el botón «Volver a los niveles» (D-197), textos en es y en, 22 pruebas de pantalla con `LevelSelectScreenDriver` y 3 del presentador; D-198 en `DECISIONES.md` |
| Modificaciones del equipo | DanielHaro28 eligió un solo PR en lugar de los dos que recomendó Claude, y que el aviso del candado dure 3 s. DanielHaro28 dijo que revisó las pruebas escritas por Claude (D-59) y no pidió cambios |
| Lecciones | (1) Las pruebas se escribieron antes que la pantalla, y una encontró que el aviso del candado se quedaba con el toque del nivel que tapaba. (2) `architecture-reviewer` encontró que la pantalla deducía qué nivel abre al bloqueado, y las medidas del camino escritas en el *widget*: pasaron al estado del presentador y al tema |

### IA-176 · Revisión de #223: integrar `main` y aplicar los cambios pedidos (HS-01 5/6, parte a) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal: "arregla el PR que no corre CI, tambien revisa mis PR que tienen solicitud de cambio" |
| Resultado | Issue #44. *Merge* de `main` (sin *rebase*, D-137) con los tres conflictos de #220 resueltos dejando los dos lados (IA-163 antes de IA-164, la fila RF-03 de `main`, los *drivers* de Ajustes). La nota del estado `selected` sale de la copia del sistema (`sistema/componentes/LevelBubble.md`, D-144) y pasa a DIS-26 en `REVISION-DISENO.md` (D-66), junto con el *padding* vertical de `HexaPillButton`. Una burbuja bloqueada nunca lleva contorno, aunque esté elegida, con su prueba y `thenItLooksLocked` comprobando que no hay contorno |
| Modificaciones del equipo | @DavidCR20 revisó la prueba nueva (`should_not_be_outlined_when_a_locked_level_is_selected`) al revisar el PR el 05-12 y la aprobó sin cambios (D-59) |
| Lecciones | (1) Al resolver `AI_USAGE.md`, git mezcló línea a línea dos entradas distintas (IA-163 e IA-164); se rehízo desde la versión de `main` agregando la entrada de la rama, en vez de elegir trozos de cada lado. (2) DIS-26 ya existía en #224 (apilado encima): se creó aquí y se juntó con la fila de #224 al integrarlo, para no usar dos IDs para el mismo componente |

### IA-177 · Revisión de #224: integrar #223 y llevar RN-COM-73 al caso de uso (HS-01 5/6, parte b) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal, el mismo de IA-176: "arregla el PR que no corre CI, tambien revisa mis PR que tienen solicitud de cambio" |
| Resultado | Issue #44. *Merge* de #223 (y con él, `main`): textos de los dos lados en los ARB, DIS-26 en una sola fila, el *driver* de la pantalla con preferencias en memoria como los demás desde NAV-03. `LevelSummary.unlockedBy` lo llena `LoadLevelsUseCase` (RN-COM-73, con su prueba y un `assert`: solo un nivel bloqueado lo tiene); `LevelsShown.openerOf` y su prueba en el presentador se quitan. Al volver de una partida la lista no pasa por `LevelsLoading`, así que no parpadea ni pierde el *scroll*. La prueba de «celebrar y volver a jugar» se divide en dos y el nombre del parametrizado se corrige. ARQ-03 y la trazabilidad de RF-02, al día |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas nuevas (`unlockedBy` en `load_levels_use_case_test`, la recarga sin parpadeo y las dos de la victoria, ya separadas) al revisar el PR el 05-12 y las aprobó sin cambios (D-59) |
| Lecciones | (1) La prueba de recargar sin parpadeo pasaba vacía: los estados del *stream* llegan después del `await`, así que espera la cola de eventos y exige al menos un estado; se comprobó que falla sin el arreglo. (2) La navegación de «Volver a los niveles» por `AppNavigator` (D-149) no se cambió: el módulo de la variante no recibe el navegador y habría que cambiar `VariantModule.open` y las tres pantallas |

### IA-145 · HM-01 (parte 2): la pantalla de Hexa Merge con el gesto de deslizar (#49) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Continua con lo que falta, y mergea los PRs con lo que ya esta hecho que ya se aprobo te doy permiso. Sigue buenas practicas y continua hasta terminar sin esperar mi procede." |
| Resultado | Issue #49, segunda parte. `assets/config/hexa-merge.json` y `MergeConfigMapper` (tablero por topología, probabilidad de un 4 y ficha objetivo), `HexaMergeModule` registrado en `VariantRegistry` (los casos de uso del juego se arman en `GameWiring`, que ahora usa también `HexaLinesModule`), `MergeGameScreen` sobre `GamePage` sin bandeja, `SwipeDirection` (el gesto a la dirección de la topología más cercana a su ángulo, para cualquier figura de celda), `MergeCellPainter` con la escala de colores del diseño y el anillo desde 512, y el título en es y en. Pruebas: el mapper con su Mother, el gesto, los colores y la pantalla con `HexaMergeScreenDriver` (E-HM-1, E-HM-4, RN-HM-11 al abrirla desde la app, RN-HM-20, el récord y los textos) |
| Modificaciones del equipo | El usuario (DavidCR20) revisó las pruebas escritas por Claude y las aprobó sin cambios el 04-12 (D-59) |
| Lecciones | (1) El gesto se resuelve sin geometría particular: cada dirección se dibuja como el paso de la celda central del tablero a su vecina (`GridTopology.step` y `TopologyLayout.centerOf`). En hexágonos y cuadrados todas las celdas ven a sus vecinas en los mismos ángulos; en triángulos dependen de la celda, y eso se decide cuando exista esa topología. El revisor de arquitectura marcó que la primera versión medía desde una esquina del tablero. (2) Probar la igualdad exacta entre dos direcciones depende del redondeo del ángulo; se quitó esa prueba y la promesa del comentario en lugar de dejar una prueba que acepta cualquiera de las dos. (3) El revisor también marcó que el cableado de los casos de uso de `HexaMergeModule` copiaba el de `HexaLinesModule`: quedó en `GameWiring`, que usan los dos, para que Sort y Fit no lo copien otra vez. |

### IA-146 · HM-04 en la app: `UndoMoveUseCase` y el botón de deshacer (#52) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal, el mismo de IA-145: "Continua con lo que falta, y mergea los PRs con lo que ya esta hecho que ya se aprobo te doy permiso. Sigue buenas practicas y continua hasta terminar sin esperar mi procede." |
| Resultado | `UndoMoveUseCase` genérico en la capa 2 (ARQ-03 §3): deshace con la capacidad `IUndoable` de la sesión, guarda la partida después (D-113) y devuelve `RuleFailure(nothing-to-undo)` si no hay turno que deshacer. `GameCubit.undo()` y `GameReady.canUndo` (`null` si la partida no deshace, D-33); `GameWiring` lo arma con el aspecto `Undo`; `GamePage` muestra el botón "Deshacer" / "Undo" solo si la partida deshace, deshabilitado cuando no hay turno (RN-HM-81). `FakeVariantFamily` y `StubStartGame` aceptan un límite de deshacer. Pruebas: el caso de uso (restaurar, guardar, sin capacidad, sin turnos, límite 1, después de la derrota), el presentador y la pantalla de Merge (E-HM-7, RN-HM-80, 81). Tras la revisión de @dicpc y @DanielHaro28: el botón es `HexaRoundIconButton` del sistema de diseño (RoundIconButton, deshabilitado sin opacidad), `undo()` ignora un segundo toque mientras el primero no responde, `_undoMove` se limpia en una sesión sin deshacer, y pruebas de D-37 y D-113 en el caso de uso, del doble toque en el presentador y de RN-HM-82 y el botón deshabilitado en la pantalla |
| Modificaciones del equipo | El usuario (DavidCR20) revisó las pruebas escritas por Claude y las aprobó sin cambios el 04-12 (D-59) |
| Lecciones | (1) El botón va en `GamePage` y no en la pantalla de Merge: la pantalla lo muestra según la capacidad de la sesión, sin preguntar qué variante es (D-33), así que Hexa Fit (HF-05) lo recibe sin cambios. (2) `RedoMoveUseCase` no se escribió: Merge no rehace (RN-HM-80) y queda para HF-05 |

### IA-147 · HM-05 (parte 2): seguir jugando o nueva partida tras la victoria, y el récord (#53) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 01-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal, el mismo de IA-145: "Continua con lo que falta, y mergea los PRs con lo que ya esta hecho que ya se aprobo te doy permiso. Sigue buenas practicas y continua hasta terminar sin esperar mi procede." |
| Resultado | `ContinuePlayingUseCase` genérico en la capa 2 (ARQ-03 §3): sigue jugando solo desde una victoria que lo permite y guarda la partida (D-112); si no, `RuleFailure(cannot-continue)`. `GameCubit.continuePlaying()` y `GameCubit.newGame()`, que guarda el récord de la partida que se deja si seguía en juego (RN-HM-70) y empieza otra con una semilla nueva. `GamePage` muestra en lugar de la bandeja el aviso "¡Ganaste!" / "You won!" con "Seguir jugando" y "Nueva partida". `GameWiring` recibe la fuente de semillas. Pruebas del caso de uso, del presentador y de la pantalla de Merge (ganar, seguir con el 2048 y el puntaje, nueva partida con el récord). Tras la revisión de @DanielHaro28: D-180 y D-181 cerradas con la opción A (`DECISIONES.md`, §12 y RN-HM-50 de `02-RN-HEXA-MERGE.md`); `SeedSource` sale de `game_launcher.dart` sin duplicarse; el aviso usa `HexaTypography` y los `HexaPillButton` del sistema de diseño (#223); `continuePlaying()` ignora un segundo toque; `_show()` limpia `_undoMove` en una sesión sin deshacer; deshacer queda deshabilitado mientras la victoria espera la elección y vuelve al seguir jugando (RN-HM-83, D-115), y el botón no se muestra junto al aviso. Pruebas nuevas: `ContinuePlayingUseCase` no guarda cuando rechaza y responde sin esperar el guardado (D-37); en el presentador, el doble toque, deshacer en la victoria y al seguir, y ninguna partida nueva si la pantalla no la ofrece |
| Modificaciones del equipo | El usuario (DavidCR20) revisó las pruebas escritas por Claude y las aprobó sin cambios el 04-12 (D-59) |
| Lecciones | (1) Una partida que terminó ya guardó su récord con el último movimiento; `newGame` solo lo guarda si la partida seguía en juego, para no escribirlo dos veces. (2) El aviso es genérico: lo muestra la fase `VictoryPhase` y no la variante, así que la pantalla de victoria del diseño (PRG-01) puede reemplazarlo sin tocar Merge. (3) El revisor de arquitectura encontró dos fallas de concurrencia en la primera versión de `newGame`: dos toques creaban dos partidas y dejaban un motor sin cerrar, y la respuesta tardía de una jugada de la partida vieja se mostraba encima de la nueva. Ahora la partida nueva se crea primero, un segundo toque no hace nada y toda respuesta comprueba que su sesión sigue en pantalla; las dos pruebas nuevas fallan si se quita cada guarda. La primera prueba de la respuesta tardía pasaba sin la guarda, porque la jugada respondía antes: hubo que retenerla hasta después de la nueva partida |

### IA-169 · Descargar los niveles publicados desde el último cursor (LVL-01 1/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Claude Code (CLI, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: implementar el Issue #63 LVL-01 con `/implement-story`, sin esperar el "ok": aceptar de antemano la recomendación de cada decisión y registrarla cerrada; si la historia pasa de ~600 líneas, dividirla en subtareas (D-137), hacer solo la primera y dejar el relevo en el Issue; resolver cómo se descarta un nivel descargado inválido sin detener cada inicio de Hexa Sort (RN-COM-76, SEC-MOB-06); correr los revisores de arquitectura y seguridad y abrir el PR |
| Resultado | Issue #63, subtarea 1/4. Capa 2: puertos `ILevelGateway` (con `LevelPage`) e `ILevelValidator`, `cursor` y `store` en `ILevelRepository`, `LevelDefinition.isFor` y `DownloadLevelsUseCase` con su resultado `LevelDownload`. `hexa_test_support`: `LevelDownloadTestApi`, `FakeLevelGateway`, `FakeLevelValidator`, `FakeLevelRepository` con `store` y `cursor`, y `LevelMother` con juego y figura. App: `AssetLevelRepository` guarda en memoria los descargados hasta las tablas de Drift (2/4). 20 pruebas nuevas de la capa 2 (14 del caso de uso, 6 de `LevelPage`) y una de la app. Decisiones D-200 (un nivel inválido se descarta solo al descargarlo y la descarga sigue) y D-201 (cada página se guarda con su cursor, hasta 20 páginas). ARQ-03, ARQ-04 §5, 05-TRAZABILIDAD y ESTRATEGIA-PRUEBAS al día |
| Modificaciones del equipo | @DanielHaro28 aceptó de antemano la recomendación de cada decisión (D-200, D-201) y el reparto en subtareas. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) El subagente `architecture-reviewer` detectó que `isLast` no tenía una prueba con una página llena de niveles rechazados, que la comprobación de juego y figura estaba repetida en dos clases y que las pruebas tenían a mano 100, 101 y 2000; se corrigió en el mismo PR. (2) `security-reviewer` pidió acotar el cursor por el contrato (200 caracteres) y dejó requisitos para el *gateway* y el validador real (que nunca lance), anotados en el Issue para 3/4 y 4/4. (3) Una revisión independiente del PR pidió quitar `withdraw` del doble (contradecía RN-COM-77), cortar ante un cursor repetido, separar una prueba con dos comportamientos y aclarar que el registro de lo descartado llega en 4/4; se corrigió. (4) Una prueba de mutación (quitar el validador y el corte de página) confirmó que las pruebas fallan por la razón esperada |

### IA-170 · Guardar los niveles descargados en Drift (LVL-01 2/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Claude Code (CLI, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: hacer la subtarea 2/4 (Drift) del Issue #63 LVL-01 según el relevo del Issue: tablas, migración a la versión 2 del esquema y `DriftLevelRepository` en lugar de la memoria interina de `AssetLevelRepository`, con la clave `(gameId, id)` que pidió `security-reviewer`; rama apilada sobre la de 1/4; leer D-200, D-201 y ARQ-04 §5 antes de diseñar, probar la migración desde la versión 1, aceptar de antemano la recomendación de cada decisión y dejar el relevo para 3/4 |
| Resultado | Issue #63, subtarea 2/4. `DriftLevelRepository` (capa 4) da los incluidos con `AssetLevelReader` (la parte de lectura de `AssetLevelRepository`, renombrada) y guarda los descargados y el cursor en Drift, en una transacción por página; `LevelMapper.toJson` escribe el JSON del contrato que se vuelve a leer con `fromJson`. Esquema versión 2: la clave de `downloaded_levels` pasa a `(gameId, id)`, con su volcado, los pasos de `drift_dev schema steps` y el esquema de cada versión para las pruebas (`schema generate`). **Pruebas:** `DownloadedLevelsTestApi` y `DatabaseMigrationTestApi`; 15 de `drift_level_repository_test`, 3 de `app_database_migration_test` (esquema, progreso y descargados al migrar desde la versión 1) y 1 de `level_mapper_test`. Decisión D-202. ARQ-03 §4, ARQ-04 §2, §5, §6 y §7, `datos.mmd`, 05-TRAZABILIDAD y ESTRATEGIA-PRUEBAS al día |
| Modificaciones del equipo | @DanielHaro28 aceptó de antemano la recomendación de D-202. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) La primera versión daba `PersistenceException` ante una fila descargada rota: `security-reviewer` y `architecture-reviewer` vieron que una sola fila dejaría sin lista a toda la variante, incluidos los niveles de la app, sin forma de repararla porque el cursor ya avanzó; ahora la fila rota se omite (SEC-MOB-06) y se corrigió D-202 antes del PR. (2) `architecture-reviewer` pidió sacar de la Testing API la fábrica del nivel del contrato (va a `LevelJsonMother`), no fijar la versión 2 en la prueba de migración y no nombrar el nivel entero en el `ArgumentError`. (3) Se comprobó que la prueba de migración falla si se quita el paso 1 → 2 (la clave no coincide con el volcado). (4) Una revisión independiente del PR vio que la rama de columnas distintas del JSON no tenía prueba y que `order` y `version` no se comparaban; se agregaron las pruebas y la comparación, y D-202 deja escrito que la fila rota se omite sin rastro |

### IA-171 · Cliente HTTP con dio y `HttpLevelGateway` (LVL-01 3/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Claude Code (CLI, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: hacer la subtarea 3/4 (red) del Issue #63 LVL-01 según el relevo: agregar `dio` (ADR-001, envuelto en un Adapter) verificándolo en pub.dev, un cliente HTTP reutilizable con la URL base de la configuración y sin autenticación todavía (lo reusará el inicio de sesión), y `HttpLevelGateway` contra el *endpoint* de niveles de `docs/contracts/`; aplicar los requisitos de seguridad del Issue (límites y tiempos, tamaño de la respuesta, solo HTTPS, errores de dio traducidos a excepciones de la aplicación según ARQ-03); probar con un adaptador HTTP falso, sin red; rama apilada sobre la de 2/4, sin cablearlo a la pantalla (4/4); aceptar de antemano la recomendación de cada decisión y dejar el relevo para 4/4 |
| Resultado | Issue #63, subtarea 3/4. `ApiClient` (capa 3, `getJson(path, {query})`) y `DioApiClient` (capa 4), que envuelve dio: solo HTTPS hacia `API_BASE_URL` (`config/api_config.dart`), sin redirecciones, 10 s para conectar o enviar, 15 s sin recibir datos (antes del primer byte y entre partes), 30 s en total medidos con `IDelay`, 4 MiB como máximo, y cada error traducido a su `AppException` (401, 409, 400, 429 con `Retry-After`, y la respuesta inutilizable). `HttpLevelGateway` pide `GET /v1/levels` con `limit=100`, comprueba la forma del `LevelPage` y lee cada nivel con `LevelMapper` (el que falla cuenta en `rejected`). **Pruebas:** `ApiClientTestApi` y `LevelGatewayTestApi` sobre un `HttpClientAdapter` falso (`FakeServer`), `HeldDelay` (en `hexa_test_support`, junto a `FakeDelay`) y `ProblemJsonMother` con los ejemplos del contrato; 36 de `dio_api_client_test` y 18 de `http_level_gateway_test`. `dio` 5.11.1 verificado en pub.dev. Decisiones D-203 y D-204. ARQ-03 §2, §4 y §7 y 05-TRAZABILIDAD al día |
| Modificaciones del equipo | @DanielHaro28 aceptó de antemano la recomendación de D-203 y D-204. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) Un *fake* que entrega la respuesta sin pausas no muestra el corte por tamaño: dio lee el *stream* por su cuenta, así que la prueba comprueba que el cliente no leyó la respuesta entera y no un número exacto de partes. (2) `security-reviewer` sugirió que en dio 5 `receiveTimeout` solo llega hasta que empieza la respuesta, y la IA lo "confirmó" mirando solo `io_adapter.dart` y cambió el comentario; una revisión independiente del PR mostró que `handleResponseStream` (`response_stream_handler.dart`) lo reinicia con cada parte, así que sí cubre un cuerpo detenido: el comentario volvió a decir "15 s sin recibir datos" y se agregó una prueba del plazo total con el cuerpo detenido. Hay que leer todo el camino del código antes de dar por confirmada una afirmación. `security-reviewer` vio también que un `Retry-After` enorme desbordaba la `Duration` (ahora se acota a un día, con prueba); la revisión independiente, que un `Retry-After` repetido hacía lanzar a `headers.value` y que el comentario llamaba "el doble de una página llena" a un tope de 2 MiB cuando el peor caso de Hexa Sort ronda 1,46 MiB según `level.schema.json` (ahora 4 MiB). También pidió pruebas de una URL base con *query* o fragmento, mover `HeldDelay` a `hexa_test_support` y que ARQ-03 §2 diga que es `ApiClient` quien lee `status` y `code`. (3) `architecture-reviewer` pidió que las pruebas no importen tipos de dio: la Testing API nombra lo que falla (sin conexión, certificado, tiempo agotado al conectar, enviar o esperar). (4) Quedan para 4/4 el permiso `INTERNET` del manifiesto principal y qué hacer si la compilación no trae `API_BASE_URL` |

### IA-172 · Conexión de la descarga de niveles (LVL-01 4/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Claude Code (CLI, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: hacer la última subtarea (4/4, conexión) del Issue #63 LVL-01 según el relevo: un validador real de niveles de Hexa Sort (`ILevelValidator`) que nunca lance, con la validación completa, geométrica incluida; descargar al abrir la selección de niveles y, sin red, usar los incluidos y los descargados; `RetryAspect` donde dicen los documentos; el `CommandDescriber` de `LevelDownload`; el registro en `get_it` sin fallar si falta `API_BASE_URL`; el permiso `INTERNET`; cubrir los criterios de la historia y los ejemplos `E-*` que apliquen; el motor y los casos de uso sin conocer las variantes; la pantalla está en los PR abiertos #223 y #224, así que conectar al nivel del Cubit y anotar lo que falte; rama apilada sobre la de 3/4, con `Closes #63`; aceptar de antemano la recomendación de cada decisión |
| Resultado | Issue #63, subtarea 4/4. `LevelDownloadDescriber` (capa 2). `LevelSelectCubit` muestra los niveles locales, descarga y vuelve a leer si llegaron niveles, conservando el que eligió el jugador. `SortLevelValidator` (arma el nivel con `SortLevelMapper` y `SortLevelBuilder` sobre la topología del juego) y `LevelValidatorRegistry` por `gameId` en la configuración. `OfflineApiClient` para una compilación sin `API_BASE_URL`, `ApiClient.close()`, el registro en `registerDependencies` de `DownloadLevels` con `NetworkRetryPolicy` y su descriptor, y `INTERNET` en el manifiesto principal. **Pruebas:** 36 nuevas: 25 de `sort_level_validator_test` (RN-HS-12, geométricas, secciones mal formadas sin lanzar), 5 del Cubit (LVL-01), 4 de la descarga cableada con `FakeServer` y Drift en memoria (`level_download_wiring_test`), 1 del registro y 1 del registro de desarrollo; Testing APIs `LevelValidatorTestApi` y `LevelDownloadWiringTestApi`. Ningún `E-*` aplica a los niveles de Hexa Sort (E-HF-NIVEL es de Hexa Fit). Decisiones D-205 a D-207. ARQ-03, ARQ-04, EXTENSIBILITY, ESTRATEGIA-PRUEBAS, 05-TRAZABILIDAD y `capas.mmd` al día |
| Modificaciones del equipo | @DanielHaro28 aceptó de antemano la recomendación de D-205 a D-207; D-206 cambia lo que decía el relevo de 3/4 («descargar antes de listar») para no dejar la pantalla cargando sin red. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) `architecture-reviewer` vio que el `dispose` preguntaba por el tipo concreto (`DioApiClient`) para cerrar el cliente: ahora `ApiClient` declara `close()`. También pidió `TopologyRegistry.contains`, quitar del localizador el *gateway* y el validador que nadie resolvía, actualizar el comentario de `VariantModule` y usar el Mother en vez de JSON escrito en la prueba. (2) `security-reviewer` señaló que el *workflow* de *release* compila sin `--dart-define=API_BASE_URL`: con D-207 ese APK funcionaría sin conexión sin avisar; queda abierta como D-208 en `PENDIENTES.md`, sin tocar el CI. (3) Una revisión independiente del PR vio que el Cubit solo volvía a leer la lista si la descarga terminaba bien con niveles nuevos, así que una descarga cortada en la segunda página no mostraba la primera, que ya estaba guardada: ahora vuelve a leer termine como termine, conserva la lista si esa lectura falla y no emite nada si la pantalla se cerró, con pruebas. También pidió un `on Object` final en el validador, para que nunca lance por construcción, y `Refs #63` en vez de `Closes #63`: la ruta de la selección de niveles está en #224, sin integrar, y el validador de Hexa Fit llega con HF-01, así que se agregó la subtarea 5/5 |

### IA-173 · Pendientes de extensibilidad (TEC-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Antigravity (Google) con Gemini 4 Neon (High) |
| Prompt | Literal: "Impleta la issue TEC -02, fijate en los pasos que tienes que seguir de implement story" y, tras la pregunta sobre `extensibilidad.png` y el plan, "B, OK" |
| Resultado | Issue #65 (rama `docs/tec-02-extensibility-review`): añade el control de identificadores de variante (`RNF-03`) sobre las partes genéricas de la app (`app/lib/adapters/presentation/game/`, `app/lib/frameworks/ui/board/`, `app/lib/frameworks/ui/game/`, `app/lib/config/registries.dart` y `variant_module.dart`) en `tool/check_architecture.dart` (verificado primero inyectando un identificador en `registries.dart` para confirmar que falla), precisa el comentario de `dart` en `tools/variants.json` y el comentario de `VariantModule`, actualiza `ARQ-01-APP-GENERAL.md` §8 (control desde `tools/variants.json`, partes genéricas y `_checkVariantRegistry`, moviendo la nota fuera de la tabla), `docs/EXTENSIBILITY.md` (estado integrado de `NAV-01`, `frameworks/ui/game/` y `VALIDATED` en `levelcheck.py`), `.claude/skills/new-variant/SKILL.md` (pasos 7 y 8 y lista de pruebas del paso 8) y `docs/requirements/05-TRAZABILIDAD.md` (`TEC-02`). Verificado con `dart format`, `dart analyze`, `tool/check_architecture.dart`, `tool/check_examples_covered.dart`, `flutter test` en `app/` (365 pruebas), `check_tables.py`, `check_binaries.py` y `check_ids.py`, y revisado con un subagente siguiendo `.claude/agents/architecture-reviewer.md` |
| Modificaciones del equipo | El usuario eligió la Opción B (dejar la exportación de `docs/diagrams/extensibilidad.png` para R-04 / #23 y referenciar #65 con `Refs #65`) y aprobó el plan. No se pasó `architecture-reviewer` de Claude Code porque el PR se hizo con Antigravity, aunque D-159 lo pide antes de abrirlo. El PR #230 se integró sin revisión de otra persona (D-62) |
| Lecciones | (1) En el entorno local quedaba una carpeta residual sin rastrear (`packages/hexa_test_support/`) con artefactos previos a D-177 que hacía fallar `check_architecture.dart`. (2) La primera versión de la regla de partes genéricas omitía en silencio rutas inexistentes; el revisor de arquitectura lo detectó y se corrigió para fallar explícitamente |

### IA-174 · API-05 · Jugar como invitado (#60) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Antigravity con Gemini 4 Neon (High) |
| Prompt | Literal: «Impleta la issue API-05, fijate en los pasos que tienes que seguir de implement story» y «1A, 2A, OK, deja los comentarios en los issue que se ven afectados por las desiciones» |
| Resultado | Issue #60 (`API-05 · Jugar como invitado`). `DriftProgressRepository.save` guarda el progreso de `ProfileId.guest` con `pending = false` y solo marca `pending = true` las cuentas (`D-209`), con precisión en `ARQ-04-APP-DATOS.md` §3 y trazabilidad de `RF-62` en `05-TRAZABILIDAD.md`. Pruebas: `GuestModeTestApi` en `testing/hexa_test_support` y `packages/hexa_application/test/use_cases/guest_mode_test.dart` (`RN-COM-81` y `RN-COM-107`: juego, récords y niveles sin sesión y bloqueo de sincronización en `SessionAspect`), `app/test/frameworks/persistence/drift_progress_repository_test.dart` (con `PersistenceTestApi`: invitado sin `pending` al crear y actualizar, y `D-49` sobre cuenta) y `app/test/frameworks/ui/screens/home_screen_test.dart` (con `HomeScreenDriver`: arranque con perfil invitado activo y las 4 variantes disponibles). Comentarios en los Issues #10, #29, #30 y #61 |
| Modificaciones del equipo | El usuario eligió las opciones 1A (`pending = false` para `ProfileId.guest` en Drift) y 2A (cerrar `API-05` sobre la capa 2 genérica, la persistencia Drift y las variantes ya integradas en `main`), y pidió comentar los Issues afectados por `D-209`. Pruebas revisadas y aprobadas sin cambios por `@DanielHaro28` (D-59) |
| Lecciones | `DriftProgressRepository.save` marcaba `pending = true` también para `ProfileId.guest` y las pruebas de `D-49` usaban ese perfil; al separar `pending` según el perfil sin cambiar el esquema v1 de Drift (`D-209`), el progreso de invitado queda estrictamente local (`RN-COM-81`) y preparado para marcarse pendiente al importarse a una cuenta en `API-06`. Las revisiones automáticas detectaron un `as Right` innecesario, un `!` evitable en `HomeScreenDriver`, la política `NetworkRetryPolicy` en el doble de `SyncProgress` y la falta de prueba de actualización de nivel en invitado |

### IA-175 · Ajustes de la revisión técnica de LVL-01 (#226 a #229) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code, sesión de agente) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel: revisar y resolver los comentarios de un informe de revisión técnica de los PR #226 a #229 (LVL-01) que trajo el usuario |
| Resultado | Cada ajuste en la rama de su PR, propagado con *merge* a las ramas de arriba. #226: una página sin nada nuevo y con el mismo cursor no escribe nada (D-201). #228: si `hexablock-api` rechaza el cursor guardado con un 400 en `/cursor`, `HttpLevelGateway` pide una vez la primera página (D-204); un 400 que no es Problem Details es `NetworkException` y una URL base con ruta se rechaza (D-203). #229: un `load()` que llega mientras otro corre se une a él, y la lista no se vuelve a leer si la descarga terminó sin nada nuevo y nadie se unió (D-206); `SortLevelValidator` lee el tablero de `hexa-sort.json` fuera del `try`, así un error de configuración no descarta todos los niveles (D-205). Después, con las opciones A que eligió @DanielHaro28: `DioApiClient` mide el plazo de 30 s con `Future.timeout` y no con `IDelay` (D-203), lo que permitió la prueba de un reintento real sobre `FakeServer`, y `release.yml` exige la variable `API_BASE_URL` y la pasa al APK (D-208, README). 15 pruebas nuevas; se comprobó que las del *cubit* fallan sin el arreglo |
| Modificaciones del equipo | @DanielHaro28 eligió la opción A del plazo de D-203 y de D-208 (04-12). @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59, registrado el 04-12) |
| Lecciones | (1) La primera prueba de «no volver a leer» pasaba también sin el arreglo, porque el último estado del *stream* llega después del `await`; se vio al correrla contra el código anterior y ahora espera ese estado. (2) El 400 del cursor se ve en el código de `hexablock-api` (`ListLevelsUseCase`), no en el contrato, que lista el 400 pero no dice que un cursor que cumple el patrón puede rechazarse: conviene leer la API, no solo `openapi.yaml`, al escribir un *gateway*. (3) `security-reviewer` y `architecture-reviewer` vieron que unir las cargas y saltar la relectura dejaba viejo el progreso al volver de una partida durante la descarga; ahora la carga unida relee. También pidieron exigir `errors` en el 400, Mothers en vez de JSON en las Testing API y las pruebas del segundo rechazo del cursor y de la URL base con `/` final |

### IA-178 · API-01: `RegisterUseCase`, `IAuthGateway` y `HttpAuthGateway` (#58) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "sigue con los casos de uso de la API" |
| Resultado | PR apilado sobre la base de red (#233), con `Refs #58`: la pantalla de registro y su presentador siguen con @dicpc (D-78). En la capa 2: `NewAccount` (su `toString` no muestra el correo ni la contraseña), `SignedIn`, `PasswordRule` (15 a 128 caracteres contados como la API, D-52), el puerto `IAuthGateway` y `RegisterUseCase`, que comprueba la contraseña antes de enviar, activa el perfil de la cuenta y guarda la sesión. En la capa 3: `HttpAuthGateway` (`POST /v1/auth/register` con `ApiClient.postJson`; la sesión vence `expiresIn` segundos después de `IClock.now()` y la cuenta es el `sub` del JWT, como dice ARQ-04 §2, sin verificar la firma). El *composition root* registra el *gateway* y el caso de uso con `NetworkRetryPolicy.connectionOnly` (D-184). Pruebas: `AccountTestApi`, `FakeAuthGateway` y `AccountMother` en `hexa_test_support`; `AuthGatewayTestApi` (sobre `DioApiClient` y el `FakeServer` de LVL-01) y `AuthResponseMother` en la app. ARQ-03 §3 y §4, trazabilidad de RF-70 y ESTRATEGIA §5.1 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) ARQ-03 decía `Credentials` para registrarse y para iniciar sesión, pero el registro lleva el nombre visible: se separó en `NewAccount`, y `Credentials` queda para API-02. (2) El contrato no devuelve el id de la cuenta y ARQ-04 dice que el perfil es el `sub` del JWT; D-174 solo prohíbe que la capa 2 lea el token, así que lo lee el *gateway*. (3) Los dos números siguientes ya los habían tomado #223 y #224, que no están en `main`: antes de numerar se revisan también los PR abiertos, no solo `main`. (4) Al quedar una sola base de red (D-211), el *gateway* pasó de dio y `callApi` a `ApiClient.postJson`, y una respuesta que no cumple el contrato dejó de ser una `FormatException` (que terminaba en `UnexpectedFailure`) para ser una `NetworkException(timeout: true)`, como dice ARQ-03 §2: la cuenta pudo crearse y el jugador ve «sin conexión», no un error genérico |

### IA-179 · La base de red de la app: cliente HTTP, traductor de errores y sesión segura (#231, T-16) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 03-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Quiero continuar donde nos quedamos con respecto a todo este proyecto de desarrollo, el desarrollo de lo de las APIs, etcétera. Dime qué falta con respecto a las APIs y ya estaba todo listo. Y ya mis compañeros revisaron algunas cosas y me mandaron unos PRs a revisar, a arreglar, para luego mergearlos. Entonces vamos a mergear lo que falta, vamos a arreglar lo que falta y terminar lo que falta. También hay que tratar todo el tema de las conexiones de las APIs. ¿A qué me refiero yo con eso? Es decir, cómo se conecta la API en general con las pantallas y todo el funcionamiento, cómo se guardan las cosas, etcétera, sabes, como que ese otro apartado de APIs para que todo funcione correctamente, obviamente respetando la arquitectura Clean Code y todas las reglas que tenemos en el repo, que es importante que siempre tomes en cuenta, sin dejar deuda técnica en nada de eso, ok. Entonces dame eso." Y, a la pregunta de qué parte tomar: "Base + casos de uso (Recomendado)" |
| Resultado | Issue #231 (T-16), creado para esta base, y aviso en #58, #59, #29, #30, #11, #10, #61, #62 y #63 de qué parte toma cada uno. `dio` 5.11 y `flutter_secure_storage` 11.2 (y `flutter_secure_storage_platform_interface` para las pruebas), verificados en pub.dev (SEC-AGT-04). `SecureSessionStore` (capa 4) implementa `ISessionStore` según D-174. `createApiClient` y `SessionInterceptor` (capa 4) usan la URL de `API_BASE_URL` (SEC-MOB-02), ponen el token y lo borran ante el 401 de un token rechazado (SEC-MOB-04). `callApi` y `appExceptionOf` (capa 3) siguen la tabla de ARQ-03 §2: 400 con `errors`, 401, 409, 429 con `Retry-After` (D-183), sin red y tiempos agotados (D-184). El *composition root* registra la sesión y el cliente, y le da la sesión a `AspectChain`. D-211 y D-210 se abrieron y, con la autorización del usuario, se cerraron con la recomendación: 500 y 503 como sin red, y el login fallido como error del formulario. A pedido del usuario («que los errores que se muestren no muestren errores genéricos [...] sino un mensaje de error coherente y que lo diga la aplicación»), `failureText` da la frase de la app para cada `AppFailure`, en los dos idiomas. Pruebas con `SessionStoreTestApi` y `ApiTestApi`, `SessionMother` y `ProblemJsonMother` (sobre los ejemplos del contrato) **04-12, una sola base:** #228 (LVL-01 3/4) había hecho su propio cliente (`ApiClient` y `DioApiClient`, D-203) antes que este PR. Con la autorización del usuario («sigue con lo recomendado»), este PR pasa a ir sobre #229 y deja el de D-203: se borran `createApiClient`, `SessionInterceptor` y `callApi`, y `DioApiClient` suma `postJson`, la sesión (token y olvido ante un 401), D-210 y la precisión del `timeout` (D-211, reescrita). `HttpLevelGateway` marca con `timeout` una página que no cumple el contrato. Las pruebas de red son ahora las de `ApiClientTestApi` de #228, con 9 casos nuevos |
| Modificaciones del equipo | El usuario aceptó las recomendaciones de D-210 (B) y D-211 (A) y pidió que ningún error se muestre como uno de la plataforma o del navegador, sino con un texto de la app: de ahí `failureText`. La decisión y esta entrada se renumeraron a D-211 e IA-179: #232 había tomado D-209 e IA-174, y #229 integró antes en `main` su propia IA-175. El usuario (DavidCR20) revisó las pruebas escritas por Claude y las aprobó sin cambios el 04-12 (D-59). El 04-12 el usuario aceptó la recomendación de quedarse con la base de D-203 y pasarle lo de esta (D-211 reescrita), y el 05-12 revisó y aprobó sin cambios las pruebas de red nuevas de `dio_api_client_test` (API-01, SEC-MOB-01, SEC-MOB-04, D-210 y los dos casos nuevos de D-184) y las de @DanielHaro28 que pasaron a esperar `timeout` (D-59) |
| Lecciones | (1) El contrato responde un login fallido con 401 `invalid-credentials`, y la tabla de ARQ-03 §2 llevaba todo 401 a «tu sesión expiró». No se eligió en silencio: se propuso D-210 y el usuario la cerró. (2) ARQ-03 tampoco decía qué hacer con 403, 404, 413, 5xx ni con un 400 sin `errors`: con D-211, el servidor caído se trata como sin red y lo demás como un error de programación. (3) Un tiempo agotado al **conectar** no llegó al servidor, así que no lleva `timeout: true`; así `Register` y `Login` lo pueden reintentar sin romper D-184 (3) Al empezar API-01 se releyó el aviso de T-09 en #58: todo error después de enviar la petición debe ser `timeout: true`, o `Register` reintentaría un registro que llegó. Un 500 o 503, la conexión que el servidor cierra antes de responder (el `connectionError` de dio con un `HttpException`) y la que se corta mientras se lee la respuesta (un `unknown` con un `IOException`) eran un error de red sin `timeout` o quedaban sin traducir; ahora son `timeout: true`, con sus pruebas. Conviene releer los avisos de los Issues que dependen de una base antes de darla por terminada (4) Dos PR hicieron el mismo cliente HTTP en paralelo porque el aviso de qué tomaba cada uno llegó después de que #228 ya estaba abierto: antes de crear una base compartida conviene buscar en los PR abiertos (`gh pr list`, `gh pr diff --name-only`) si otro ya la empezó |

### IA-180 · Esfuerzo medio en los subagentes revisores — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Sonnet 5.5 (`claude-sonnet-5-5`); subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal: «cambiar los subagentes revisores a medium sonnet» y «hazlo» |
| Resultado | `.claude/agents/architecture-reviewer.md` y `security-reviewer.md` pasan de `effort: high` a `effort: medium`; el modelo ya era `sonnet`. Reemplaza en este repo el esfuerzo fijado en IA-144; `hexablock-api` sigue en `high`. Sin Issue |
| Modificaciones del equipo | El usuario pidió el cambio y que fuera en una rama y un PR aparte del trabajo de HS-01 |
| Lecciones | Con menos esfuerzo los revisores gastan menos, pero pueden pasar por alto algún hallazgo sutil |

### IA-181 · T-06: firma del APK verificada, Android 8.0, vertical y nombre de la app — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Sonnet 5.5 (`claude-sonnet-5-5`); subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | `/implement-story T-06`; después, literal: «D1. A D2. A D3. v0.1.0» y «tambien lo que estoy intentando es solo tener el apk para jugar en el telefono y la defensa» |
| Resultado | Issue #15. El workflow de release y el environment ya existían (TEC-04). `release.yml` verifica la firma con `apksigner`, porque `keytool` no lee un APK sin firma v1 y el paso habría fallado en el primer tag; `minSdk` 26 y orientación vertical (RNF-52); la app se llama HexaBlock; `README.md`, `05-TRAZABILIDAD.md` y `ESTRATEGIA-PRUEBAS.md` al día. Sin pruebas nuevas: no cambia código Dart; se comprobó a mano un APK de release local con la clave de depuración (`aapt2`, `apksigner`) |
| Modificaciones del equipo | El usuario eligió el nombre «HexaBlock», dejar el icono para un Issue aparte y `v0.1.0` como primer tag (la IA recomendaba `v0.9.0`), y acotó el objetivo a tener el APK para jugar en el teléfono y para la defensa. Confirmó que tiene el keystore (`.jks`). Con una revisión del PR que pegó el usuario, el workflow busca directamente el binario `apksigner` y se corrigió una coma en `ESTRATEGIA-PRUEBAS.md` |
| Lecciones | El workflow de release, escrito con IA en TEC-04, nunca se había ejecutado y su verificación de firma estaba mal: un paso de CI que no ha corrido no está probado. El cambio se probará completo recién con el primer tag |

### IA-182 · Campos pendientes de `AI_USAGE.md` de @DanielHaro28 (A-03) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | Literal: «A-03 termina esos campos, si son de revision de pruebas yo lo hice»; después, respuestas a las preguntas sobre los campos y «usa la actual y commit y PR y mergea cuando puedas» |
| Resultado | Issue app `#75` (A-03). En los dos repos se completaron los campos ⚠️ de las entradas de @DanielHaro28: revisión de pruebas, modificaciones de planificación, herramientas de IA-01 a IA-06 y la tabla de herramientas. Quedan los de los otros integrantes y la sección 4 |
| Modificaciones del equipo | @DanielHaro28 aportó los datos: revisó las pruebas y las aprobó sin cambios, revisó y aprobó lo de planificación, y confirmó las condiciones de Antigravity y el aviso del cambio de workflow. Pidió no incluir todavía el borrador de la sección 4 |
| Lecciones | Dejar los campos para el final obliga a reconstruir de memoria: las transcripciones de las primeras conversaciones no se registraron. Al completarlos quedó a la vista que dos PR hechos con Antigravity no pasaron los subagentes que pide D-159 |

### IA-183 · Unir los PR de la selección de niveles con `main` (HS-01) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 04-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | Literal: «deja el comentario, resuelve los confictos y mergea» |
| Resultado | PR `#223` y `#224` (Issue `#44`): conflictos con `main` (LVL-01) resueltos en documentos y, en `#224`, en `LevelSelectCubit`, su API de prueba y `FakeLevelRepository`. El presentador une los dos comportamientos: la lista se queda visible al volver de una partida y se vuelve a ofrecer el nivel a jugar, y sigue la descarga de D-206. Análisis, arquitectura y pruebas en verde en local; sin pruebas nuevas |
| Modificaciones del equipo | @DanielHaro28 eligió resolver los conflictos y mergear después de ver que faltaba la nueva revisión de la otra área |
| Lecciones | La IA dijo que los PR se podían mergear porque la regla de `main` pide 0 aprobaciones; GitHub rechazó el merge de `#223`, que tenía cambios solicitados. Además, una unión sin conflictos dejó un campo repetido y un import a una clase renombrada, que detectó el análisis |

### IA-191 · Unir #216 con `main` y aplicar la precisión de D-194: un solo aviso de victoria (#48, HS-05 subtarea 2/2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: «resolver conflictos de #216 y aplicar D-194» |
| Resultado | PR #216: `main` (con #207 a #209, LVL-01 y NAV-03) unido a la rama, con conflictos resueltos en `GamePage`, los ARB, `LevelJsonMother`, `DECISIONES.md`, `PENDIENTES.md`, `05-TRAZABILIDAD.md` y este archivo. **Precisión de D-194 aplicada:** `GamePage` tiene un solo aviso de victoria, el `_VictoryNotice` de #209, que espera a que termine la animación como el de derrota; su título lo da el parámetro opcional `victoryTitleOf(texts, state)` y sin él dice «¡Ganaste!». Sort pasa `levelClearedTitle`. Se quitó `GamePageKeys.levelCleared`: el driver de Sort busca el aviso de victoria y su título. El botón de deshacer sigue oculto con el aviso de victoria en pantalla (RN-HM-83). D-194 dice que la precisión quedó aplicada y que DavidCR20 la aceptó en #209 |
| Modificaciones del equipo | DanielHaro28 revisó la resolución el 05-12 y no pidió cambios. A pedido de `architecture-reviewer`, Claude cambió el parámetro sin uso de Sort por `_`, arregló el salto de línea de un comentario y anotó en D-194 que el botón de deshacer se oculta con el aviso de victoria. Después, por la revisión de DavidCR20 del 04-12, Claude agregó `thenTheBoardIgnoresTaps` a la prueba de tocar después de ganar (falla si se quita `!phase.acceptsMoves` de `GamePage`, comprobado) y corrigió las lecciones de IA-156. DanielHaro28 revisó esa prueba (D-59) y decidió integrar el PR sin esperar la nueva revisión de DavidCR20, con el CI en verde |
| Lecciones | Un aviso que solo existía en una rama apilada y otro en un PR de otra persona terminaron siendo uno: acordar la pieza común antes de que las dos ramas lleguen a `main` dejó el conflicto en una sola función |

### IA-184 · API-02: `LoginUseCase` y el inicio de sesión de `HttpAuthGateway` (#59) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | PR apilado sobre el de registro (#235), con `Refs #59`: la pantalla de inicio de sesión y su presentador siguen con @dicpc (D-78). En la capa 2: `Credentials` (su `toString` no muestra el correo ni la contraseña), `IAuthGateway.login` y `LoginUseCase`, que activa el perfil de la cuenta y guarda la sesión; si el perfil ya estaba en el dispositivo, conserva su fecha y toma el nombre visible de la API. `IProfileRepository.activate` deja escrito lo que ya hacía Drift (un perfil guardado conserva su tipo y su fecha), y `FakeProfileRepository` hace lo mismo. En la capa 3: `HttpAuthGateway.login` (`POST /v1/auth/login` con `ApiClient.postJson`). El *composition root* registra `ICommandService<Credentials, Profile>` con `NetworkRetryPolicy.connectionOnly` (D-184). Pruebas: 9 del caso de uso con `AccountTestApi`, 2 de `Credentials` y `NewAccount` (SEC-WEB-06) y 8 del *gateway* con `AuthGatewayTestApi` (D-210, D-183 y D-184 incluidos; la cifra de 11 y 6 que decía antes estaba mal, la corrigió la revisión de @DanielHaro28). ARQ-03 §3 y §4, trazabilidad de RF-71 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) El doble de perfiles reemplazaba el perfil entero al activarlo, y Drift conserva su fecha: una prueba de «un perfil que ya estaba» habría pasado con el doble y no con el dispositivo. Se ajustó el doble al contrato y se escribió el contrato en el puerto. (2) El inicio de sesión no comprueba la contraseña antes de enviar, a diferencia del registro: la API responde igual a un correo desconocido y a una contraseña equivocada (SEC-API-02), y un aviso local de «contraseña corta» sería un mensaje distinto del único que pide D-210 |

### IA-185 · API-07: `LogoutUseCase` (#11) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal, el mismo de IA-184: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | PR apilado sobre el de inicio de sesión (#240), con `Refs #11`: el botón de la pantalla de cuenta va con NAV-06 (@dicpc). `LogoutUseCase` (capa 2) olvida la sesión y después activa el perfil invitado (RN-COM-89, D-06); el de la cuenta queda en el dispositivo. No llama a la API, que no guarda sesiones. `InMemorySessionStore` puede fallar como el almacenamiento seguro. El *composition root* registra `ICommandService<(), Profile>`. Pruebas: 7 con `AccountTestApi`. ARQ-03 §3 y trazabilidad de RF-71 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El orden importa por seguridad: si se activara primero al invitado y después fallara olvidar la sesión, el dispositivo mostraría al invitado con el token de la cuenta guardado (SEC-MOB-04). Olvidando primero la sesión, un fallo no cambia nada |

### IA-186 · NAV-07: `GetLeaderboardUseCase` y `HttpLeaderboardGateway` (#30) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | PR apilado sobre la base de red (#233), con `Refs #30`: `LeaderboardCubit` y la pantalla siguen con @dicpc (D-78). En la capa 2: `LeaderboardQuery`, `LeaderboardEntry`, `LeaderboardPage`, `LeaderboardKind`, el puerto `ILeaderboardGateway` y `GetLeaderboardUseCase`. En la capa 3: `HttpLeaderboardGateway` (`GET /v1/leaderboard/{gameId}` con `ApiClient.getJson`) y `LeaderboardMapper`, que comprueba el esquema y que la página sea la pedida. El *composition root* lo registra con `NetworkRetryPolicy`. D-212 queda abierta en PENDIENTES (el ranking sin conexión), con la opción A recomendada. Pruebas: 8 de la capa 2 (`LeaderboardTestApi`, `LeaderboardMother` y `LeaderboardQuery` directo) y 13 del *gateway* (`LeaderboardGatewayTestApi`, `LeaderboardJsonMother` sobre los ejemplos E-COM-3). ARQ-03 §4 y §5, trazabilidad de RF-74, ESTRATEGIA §5.1 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). El equipo cerró D-212 el 06-12 con la opción A (autorización de @DavidCR20 y voto de @DanielHaro28) |
| Lecciones | (1) La historia y la arquitectura no decían lo mismo del ranking sin conexión (un criterio de la historia contra una caché *Could* en ARQ-03): no se eligió en silencio, se abrió D-212 y se hizo lo que no depende de ella. (2) El ejemplo de Fit del contrato trae `me`; la primera prueba lo comparaba como si no viniera y falló: los ejemplos del contrato se leen enteros antes de escribir lo que se espera |

### IA-187 · API-03 (1/3): `SyncProgressUseCase` y sus puertos (#10) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | Primer PR apilado de API-03 sobre la base de red (#233), con `Refs #10`. En la capa 2: `ResultKey`, `PendingProgress`, `GameProgress` y `SyncReport`; los puertos `ISyncOutbox` (`pending`, `markSent`) e `IProgressGateway` (`push`), y `SyncProgressUseCase`, que manda una petición por `gameId` con solo lo pendiente y guarda lo consolidado. En `hexa_test_support`: `FakeSyncOutbox` (con revisión por resultado, como Drift), `FakeProgressGateway`, `SyncTestApi` y los juegos de prueba de `ProgressMother`. Pruebas: 11 del caso de uso y 4 de los objetos de valor. ARQ-03 §3 y §4, ESTRATEGIA §5.1, trazabilidad de RF-72 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El puerto de ARQ-03 pedía `markPending`, pero desde D-209 la marca la pone el repositorio al guardar: se dejó fuera y se corrigió la fila en vez de agregar un método que nadie llamaría. Lo consolidado lo calcula el servidor, así que el caso de uso no necesita el criterio de cada variante para guardar la respuesta |

### IA-188 · API-03 (2/3): `HttpProgressGateway` y `ProgressMapper` (#10) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | Segundo PR apilado de API-03, sobre el primero, con `Refs #10`. `ApiClient.putJson`, en `DioApiClient` y en `OfflineApiClient`. `HttpProgressGateway.push` (`PUT /v1/me/progress/{gameId}`) y `ProgressMapper`, que escribe el `progressUpdate` y solo acepta la respuesta que contesta exactamente lo enviado. Pruebas: 3 del `PUT` en `dio_api_client_test` y 17 del *gateway* (`ProgressGatewayTestApi`, `ProgressJsonMother` sobre `sync.progress-update.json`, `lines.progress.json` y E-COM-2). ARQ-03 §4 y §5, ESTRATEGIA §5.1, trazabilidad de RF-72 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Antes de decidir cuán estricta es la lectura de la respuesta se leyó `SyncProgressUseCase` de `hexablock-api`: devuelve las mismas figuras y los mismos niveles que se enviaron, así que exigirlo no rompe nada y deja fuera cualquier respuesta ajena. El ejemplo del contrato escribe las fechas sin milisegundos y `toIso8601String` los agrega: se escriben solo si los hay, para que el cuerpo sea igual al del ejemplo |

### IA-189 · API-03 (3/3): `DriftSyncOutbox` y el registro de `SyncProgress` (#10) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | Tercer PR apilado de API-03, sobre el segundo, con `Refs #10`. `DriftSyncOutbox` lee las filas `pending` de `records` y `level_results` y guarda la respuesta con un `UPDATE … WHERE revision = …`. El *composition root* registra `SyncProgressUseCase` con `NetworkRetryPolicy` y `requiresSession`. Pruebas: 9 de la cola (`SyncOutboxTestApi`, sobre `DriftProgressRepository` para que las marcas sean las reales) y 2 del cableado (`SyncWiringTestApi`, con `FakeServer`). ARQ-03 §4, ARQ-04 §4, ESTRATEGIA §5.1, trazabilidad de RF-72 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Leer la revisión y después escribir habría dejado una ventana entre los dos pasos; un `UPDATE` con la revisión en el `WHERE` cierra esa ventana sin bloquear la tabla. La prueba de D-49 guarda un nivel nuevo entre la lectura y la respuesta, y falla si se quita esa condición |

### IA-190 · API-03 (4/5): `pullAll` del *gateway* de progreso y D-213 (#10) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Aprobamos, bros, y vamos a continuar con lo que queda para terminar. Vamos primero con lo que bloquean para desbloquear el resto de cosas. Sigue avanzando con buenas prácticas hasta terminar lo de la app y todo eso." |
| Resultado | Cuarto PR apilado de API-03, sobre el tercero, con `Refs #10`. `IProgressGateway.pullAll` y su implementación en `HttpProgressGateway` (`GET /v1/me/progress`); `ProgressMapper` lee el `allProgress` con la misma lectura de secciones que la respuesta del envío. D-213 queda abierta en PENDIENTES (cómo elige la app el mejor intento de un nivel al descargar y al importar), con la opción A recomendada. Pruebas: 9 del *gateway* (`ProgressGatewayTestApi`, `ProgressJsonMother` sobre `E-COM-2.server.progress.json` y `lines.progress.json`). ARQ-03 §5, trazabilidad de RF-72 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). El equipo cerró D-213 el 06-12 con la opción A (autorización de @DavidCR20 y voto de @DanielHaro28) |
| Lecciones | El tercer criterio de API-03 (la consolidación local da lo mismo que la del servidor) no se puede cumplir sin el criterio de cada variante en la capa 2, que hoy solo viaja dentro de un resultado. Se abrió D-213 antes de escribir la descarga, y se hizo primero lo que no depende de ella |

### IA-201 · API-08 (1/2): `IConnectivity` y `ConnectivityAdapter` (#62) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "sigue con lo de la conexión API-08" (antes: "Actualiza primero con la ultima version del repo") |
| Resultado | Primer PR apilado de API-08, sobre API-03 3/3 (#245), con `Refs #62`. El puerto `IConnectivity` (`isOnline()`, `changes`) en la capa 2, `FakeConnectivity` en `hexa_test_support` y `ConnectivityAdapter` en `frameworks/platform/` sobre `connectivity_plus` 7.3.2, registrado en el *composition root*. Dependencia nueva verificada en pub.dev (SEC-AGT-04): publicador `fluttercommunity.dev`, Flutter Favorite, 160/160 puntos, unas 4,9 M de descargas en 30 días, código en `fluttercommunity/plus_plugins`; en desarrollo, `connectivity_plus_platform_interface` 2.1.0, del mismo publicador. Pruebas: 6 del adaptador (`ConnectivityTestApi`, con la plataforma falsa). ARQ-01 §4 y §5, ARQ-03 §4, trazabilidad de RF-63. El ID que tuvo al abrirse lo usaba también #247, así que tomó el libre IA-201 (revisión de @DanielHaro28); el anterior nunca llegó a `main`. Por la misma revisión: el puerto dice que `changes` puede dar primero el estado que ya tiene el dispositivo, como lo hace Android al empezar a escucharlo, `FakeConnectivity` lo imita, y el adaptador descarta también los `Error` de la plataforma |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El plugin solo sabe qué conexiones tiene el dispositivo, no si la API responde; por eso el puerto no promete más que eso y una petición que no llega sigue siendo un error de red como cualquier otro |

### IA-202 · API-08 (2/2): `SyncCubit` envía la cola al abrir la app, al volver la red y al terminar una partida (D-223, #62) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "sigue con lo de la conexión API-08" |
| Resultado | Segundo PR de API-08, sobre el primero, con `Refs #62`: falta el aviso en pantalla, que pinta quien hace la pantalla de cuenta. `SyncCubit` (capa 3): escucha `IConnectivity` y ejecuta `SyncProgress` cuando la red vuelve, sin bloquear el juego; sin red no envía; con la sesión vencida pide iniciar sesión y no toca la cola; dos sincronizaciones nunca corren a la vez. Lo registra el *composition root* y lo arranca `main.dart`. Se abrió la decisión de sincronizar también al terminar una partida y al abrir la app con red, que después se cerró como D-223 con la opción A. Pruebas: 10 del presentador (`SyncCubitTestApi`, con un *stub* de `SyncProgress` y `FakeConnectivity`) y 2 de cableado sobre Drift y el cliente real (`SyncWiringTestApi`). ARQ-03 §4, ARQ-04 §4, ESTRATEGIA §5.1, trazabilidad de RF-63 y RF-72 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). El usuario aprobó la opción A el 06-12. Por la revisión de @DanielHaro28: la decisión y esta entrada tomaron los IDs libres D-223 e IA-202, porque #250 y #247 ya usaban los primeros que tuvieron; `start()` lee la red antes de escucharla, y `FakeConnectivity` repite el estado al empezar a escucharla, como Android, para que la prueba lo vea; un `sync()` que llega justo al terminar una corrida ya no se pierde (el bucle se marca como terminado en el mismo paso que ve que no hay más pedidos); y sin nada que enviar el estado vuelve a `SyncIdle`. Con la opción A: `SyncAfterSave` en `GameWiring` y el envío al abrir la app con red, con sus pruebas |
| Lecciones | Se comprobó que las pruebas fallan si se quita la protección contra dos sincronizaciones a la vez o la consulta de la red. RF-72 nombra dos momentos y la historia solo uno; el otro y el arranque de la app se abrieron como decisión en lugar de decidirlos en el código. Un doble que no se comportaba como la plataforma (Android repite el estado de la red al empezar a escucharla) escondía un envío al abrir la app que el PR decía no hacer: lo encontró la revisión, no las pruebas |

### IA-203 · NAV-07: el ranking sin conexión, con `LeaderboardCacheProxy` e `ILeaderboardCache` (#30, D-212) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 06-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal, salvo los IDs de las otras dos decisiones, que se cierran en otros PR: "Apruebo D-212, [la del progreso] y [la de sincronización] con la opción A si tu lo recomiendas. […] Entonces nada, continúa, y continúa con lo que faltó." |
| Resultado | PR apilado sobre el del caso de uso del ranking (#242), con `Refs #30`: la pantalla y su presentador siguen con @dicpc (D-78). Implementa D-212 (opción A). En la capa 2: el puerto `ILeaderboardCache` (`read(query)` y `write(query, page)`, que nunca lanza), `LeaderboardPage.cached` con `asCached()`, y `LeaderboardCacheProxy`, un `Aspect` que envuelve la cadena entera de `GetLeaderboard`: guarda cada página que llega y, si la consulta termina en un `NetworkFailure` que no es un 429, devuelve la última página de esa consulta marcada como `cached`. En la capa 4: `MemoryLeaderboardCache` (hasta 50 páginas, olvida la usada hace más tiempo) y su registro en `registerDependencies`. Pruebas: 8 del Proxy con `LeaderboardCacheTestApi` sobre el caso de uso real, `ExceptionAspect` y los dobles `FakeLeaderboardGateway` y `FakeLeaderboardCache`; 6 de `MemoryLeaderboardCache` con `MemoryLeaderboardCacheTestApi`; 2 del cableado con `LeaderboardWiringTestApi`, con el cliente real y un `FakeServer`. ARQ-03 §4, §5.1, §5.3 y §7; ESTRATEGIA §5.1; trazabilidad de RF-74 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) La primera versión del puerto guardaba la página bajo su propia `query`, y el Proxy la buscaba con la consulta pedida: si el *mapper* armara la página con otra consulta, la caché nunca la encontraría. Se siguió la firma de D-212, `write(query, page)`, que guarda bajo la consulta pedida. (2) Las primeras APIs de prueba tenían `given…` asíncronos y las pruebas quedaban con `await` anidados. Ahora los `given…` anotan pasos que el `when…` ejecuta en orden, y el doble de la caché recibe sus páginas sin esperar. (3) La prueba de «la página leída hace poco se conserva» se comprobó a mano: falla si `read` no la mueve al final |

### IA-204 · NAV-07: el *mapper* del ranking usa `isDisplayName` (#30) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 06-12-2026 |
| Herramienta | Claude Code con Claude Opus 5.5 (`claude-opus-5-5`), con los permisos y hooks de `.claude/` |
| Prompt | Literal: "Te autorizo, integra los PR en ese orden". El cambio quedó anotado en la revisión de #242 para cuando #235 y #242 estuvieran en `main` |
| Resultado | Refactor sin cambio de comportamiento. `LeaderboardMapper` tenía su propia copia de la expresión del `displayName` de `common.schema.json` (RN-COM-109); ahora usa `isDisplayName` de `adapters/mappers/display_name.dart`, la misma que usa `HttpAuthGateway`. Así el contrato del nombre público está escrito en un solo lugar. Sin pruebas nuevas: la de «un nombre demasiado largo» de `http_leaderboard_gateway_test` (SEC-MOB-06) y las de `http_auth_gateway_test` ya lo cubren, y pasan igual |
| Modificaciones del equipo | @DanielHaro28 aprobó el PR #257 el 07-12 (D-62), sin pedir cambios |
| Lecciones | Las dos ramas copiaron la misma expresión porque se escribieron en paralelo. Al llegar las dos a `main` se dejó una sola |

### IA-196 · Descargar los niveles nuevos al abrir la selección de niveles (#63, LVL-01 5/5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de varios mensajes: DanielHaro28 preguntó qué le quedaba de la parte de API de la app; dijo que la 5/5 de LVL-01 no se podía hacer sin HF-01 y preguntó por qué algo depende de una variante si cada variante guarda su propia lógica; ante las dos opciones de Claude (hacer la 5/5 ya con `Refs #63` o esperar a HF-01) eligió la primera, con el literal «1.» |
| Resultado | Issue #63. `app_pages.dart`: la selección de niveles recibe el servicio `DownloadLevels` ya registrado con sus aspectos, así que al abrirla muestra los niveles que tiene y después los nuevos del servidor (D-206); cada nivel lo valida el validador que registró su variante (D-205), y Hexa Fit agrega el suyo en HF-01 sin tocar la descarga. Pruebas de pantalla en `level_select_screen_test` (grupo `LVL-01`, con un `FakeServer`): el nivel nuevo aparece como nivel 11, sin conexión quedan los que había y el nivel roto no aparece; `LevelSelectScreenDriver` suma `givenTheServerPublishes`, `thenTheLevelIsListedAs` y `thenTheLevelIsNotThere`; `LevelJsonMother` suma `sortHex011` y su versión rota. `HomeScreenDriver` corre sin conexión y con `FakeDelay`. Fila RF-80 de `05-TRAZABILIDAD.md`. `architecture-reviewer` y `security-reviewer` sin bloqueantes |
| Modificaciones del equipo | DanielHaro28 decidió no esperar a HF-01: la 5/5 cita #63 sin cerrarla, y #63 se cierra cuando Hexa Fit registre su validador. Revisó las pruebas escritas por la IA (D-59). Las sugerencias opcionales de `architecture-reviewer` (constantes para el `id` del nivel y la URL falsa, un ayudante para contar los niveles incluidos) no se aplicaron |
| Lecciones | La explicación de la IA presentó la espera por HF-01 como una dependencia, cuando la arquitectura ya la evitaba (D-205): la pregunta del usuario mostró que era una cuestión de alcance de la historia, no de acoplamiento. Activar la descarga en una pantalla compartida rompió una prueba de otra pantalla (el inicio) que la abría sin red: los reintentos dejaban un temporizador real pendiente |

### IA-168 · Sonidos del juego e interruptores de audio de Ajustes (NAV-02, subtarea 1/2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 02-12-2026 (búsqueda de sonidos); 03-12-2026 (historia) |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`), con subagentes para leer páginas web y los revisores `architecture-reviewer` y `security-reviewer` |
| Prompt | "busca opciones CC0 para los sonidos"; "Para la musica https://opengameart.org/content/blueberries me gusta esta. Usa los Kenney para los efectos"; "Mantener con crédito"; `/implement-story NAV-02` con contexto extra (pantallas `Ajustes` y `AjustesSilenciado`, mandan el sistema y los DIS, audio detrás de un `AudioFacade` con la librería ya decidida, silencio por separado con el mismo `ISettingsRepository`, efectos de colocar, eliminar y fusionar, detenerse si faltan los audios y no descargar sonidos sin confirmar la licencia); "Sí, empieza el PR 1"; `/ai-usage` |
| Resultado | Issue #25, subtarea 1/2 (D-137). **Código:** `Settings` guarda los efectos y la música, encendidos por defecto, con `SoundEffectsChange` y `MusicChange`; `PrefsSettingsRepository` los escribe en las preferencias; `SettingsCubit` hace los cambios uno tras otro; los dos interruptores de Ajustes funcionan y el icono `sound-off` sale del prototipo. **Pruebas:** casos de uso, repositorio de preferencias, presentador y pantalla (RN-COM-111). **Documentos:** D-192 cerrada y D-199 nueva (qué suena, la música y Hexa Merge), DIS-27, trazabilidad de RF-04 y ARQ-03. Todavía no suena nada: la reproducción es la subtarea 2/2 y espera los archivos de audio |
| Modificaciones del equipo | @dicpc eligió Blueberries para la música, en lugar de la pista CC0 que propuso la IA, y la mantuvo con crédito al saber que el buscador la da como CC BY 3.0; la licencia falta confirmarla en la página. Eligió los paquetes de Kenney para los efectos, no quiso todavía publicar las elecciones en el Issue y aprobó el plan con las recomendaciones de la IA (D-192 y D-199). @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: probar los interruptores en un celular |
| Lecciones | (1) OpenGameArt e itch.io bloquean la lectura automática, así que las licencias de la música quedaron sin comprobar y se dijo. (2) La pista que le gustó al usuario no era CC0: hay que mirar la licencia de cada archivo, no la del sitio. (3) El revisor de arquitectura encontró dos errores que las pruebas en verde no veían (colores fuera de los tokens y un cambio perdido al apagar los dos sonidos a la vez); después se agregó la prueba que lo reproduce |

### IA-194 · Revisión de #225: integrar `main` y aplicar los cambios pedidos (NAV-02, subtarea 1/2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | Literal: "revisa los cambios requeridos"; "Sí, aplica todo"; "Sí, publícalo"; `/ai-usage` |
| Resultado | Issue #25. Revisión de las dos reseñas del PR contra el código antes de tocarlo. *Merge* de `main` (sin *rebase*, D-137) con cuatro conflictos resueltos dejando los dos lados. **Código:** `SettingsCubit` corre la carga y los cambios en una sola cola que un error no atasca, y cada interruptor decide su valor cuando le toca el turno (`toggleSoundEffects`, `toggleMusic`). **Pruebas:** carga tardía, doble toque, cola tras un error, ubicación y limpieza del aviso de fallo, `musicOn` apagado y datos guardados antes de NAV-02. **Documentos:** D-192 y D-199 pasaron a las decisiones del equipo; D-199 pone el sonido de Merge en la segunda parte y anota el origen y la licencia de los audios. Respuesta publicada en el PR y nueva revisión pedida |
| Modificaciones del equipo | @DanielHaro28 y @DavidCR20 pidieron los cambios en sus reseñas, hechas con IA según dicen. @dicpc aceptó la recomendación de aplicar los obligatorios y los menores y de que Merge suene en la segunda parte, y autorizó publicar la respuesta. No se agregó la lista de subtareas al Issue. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: probar los interruptores en un celular |
| Lecciones | (1) La cola que Claude hizo para los cambios no cubría la carga ni dos toques sobre el mismo interruptor: lo vieron las reseñas. (2) Claude agregó las decisiones al final de `DECISIONES.md`, que cae en la sección del profesor, y el chequeo de IDs no lo detecta. (3) La prueba de la carga tardía se comprobó quitando el arreglo para ver que fallaba |

### IA-192 · Reproducción del audio: música, efectos y licencias (NAV-02, subtarea 2/2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`); subagentes `architecture-reviewer`, `security-reviewer` y de lectura web |
| Prompt | Literal, además del pedido de NAV-02 de la entrada de la primera parte: la lista de audios con su uso ("Week 29: music; OmhLab: merge y clear; drop: place; click: ui click; jingles PIZZI02: victoria; jingles PIZZI03: perdida"); "Licencias", con los archivos de licencia; "Usa este", con `pop_4.wav` y el enlace de CC0; "Puedo correr la app fon flutter run y probar?"; "Ya la probe y todo suena muy bieb. Haz el commit y abre el PR"; la página del paquete de `pop_4.wav`; "Dice CC0"; `/ai-usage` |
| Resultado | Issue #25. `audioplayers` 6.8.1 (D-150), `AudioFacade` sobre `AudioDevice`, `AudioScope` (ajustes y segundo plano), `EventSounds` por variante y `CommonEventSounds` (D-166), sonido al animar cada paso del movimiento, clic en los controles y los audios con `app/assets/audio/LICENSES.md`; la música se recodificó para caber en 1 MB (D-73). **Pruebas:** la fachada con un dispositivo falso, qué suena en cada evento, que cada archivo exista, el momento del sonido en la animación, el ciclo de vida y una pantalla de Merge. **Documentos:** D-199 precisada, `EXTENSIBILITY.md` y trazabilidad |
| Modificaciones del equipo | @dicpc eligió los audios y sus usos, cambió Blueberries por una pista de Abstraction y sumó clic, victoria y derrota. Cambió «Combine Pop», de Envato, por `pop_4.wav` después de que la IA avisó que no se podía subir a un repo público, y confirmó en la página del paquete que es CC0. Probó la app y dio por buenos los sonidos antes de abrir el PR. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) El revisor de arquitectura encontró dos errores de la IA: con dos eventos iguales, el segundo sonaba antes de tiempo, y un fallo del audio quedaba guardado hasta reiniciar. (2) `AudioPool` en baja latencia no recupera sus reproductores solo: se vio leyendo el código del paquete. (3) El APK no compiló en el entorno de la IA ("Unable to establish loopback connection"), y la IA no puede escuchar: el sonido lo comprobó una persona. (4) La licencia de `pop_4.wav` no se pudo verificar desde la IA |

### IA-207 · Revisión de #247: integrar `main` y no repetir sonidos (NAV-02, subtarea 2/2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 07-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | Literal: "Listo, pero hay conflictos"; "Listo" (después de integrar #225, para actualizar #247 y atender la revisión) |
| Resultado | Issue #25. *Merge* de `main` en la rama (sin *rebase*, D-137), con los conflictos resueltos dejando los dos lados; en `game_page.dart` los sonidos pasaron a la estructura nueva, con `MoveAnimation` alrededor de toda la columna. **Código:** `MoveAnimation` ya no reporta los eventos con los que se construye, así que un sonido no se repite si la pantalla se reconstruye después de una jugada; `check_architecture.dart` prohíbe importar `audioplayers` fuera de su adaptador (D-150). **Pruebas:** una nueva, vista fallar antes del arreglo, y la regla comprobada con un archivo que la rompe |
| Modificaciones del equipo | @DanielHaro28 pidió los puntos en su reseña, hecha con IA según dice. No se aplicó detener la voz más vieja sin `await`: la librería pone `stop` y `start` en el mismo candado, así que no adelanta el sonido. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) Al escribir la regla nueva desde un *script*, un `` quedó como carácter de control y la regla no detectaba nada, con todo en verde: se vio al probarla con un archivo que debía fallar |

### IA-195 · Casos de uso y presentador de la pausa (NAV-04, 1/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) y el subagente `architecture-reviewer` |
| Prompt | Paráfrasis: «/implement-story NAV-04», con este contexto: confirmar antes que la pantalla de partida de Hexa Lines y `GameCubit` estén en `main`; comparar las pantallas de pausa, salida e inicio (PNG y prototipo) con el sistema de diseño y avisar de las diferencias; usar `PauseGameUseCase` y `ResumeGameUseCase`, el observador de segundo plano, Continuar y Nueva partida en Inicio, y salir de Lines o Merge guardando el récord. Después: «Sí, apruebo todo» al plan |
| Resultado | Issue app `#27`, parte 1 de 4: `PauseGameUseCase`, `ResumeGameUseCase` y `LeaveGameUseCase`; pausar, reanudar, reiniciar y salir en `GameCubit`; pruebas con las Testing API; D-214 a D-218, ARQ-03 §3, `clases-aplicacion.puml` y la trazabilidad. La lista de subtareas quedó en el Issue |
| Modificaciones del equipo | @dicpc aprobó el plan en 4 PR apilados y las cinco recomendaciones (D-214, D-215, D-217, D-218 y la parte de las variantes por niveles de D-216), y eligió qué hacer cuando el récord no se puede guardar al salir (avisar, y salir al segundo toque). @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La primera versión de `leave()` borraba la partida pero no soltaba la sesión: una pausa posterior la volvía a guardar. Las pruebas de la IA no lo cubrían; lo encontró `architecture-reviewer` y se corrigió con una prueba que primero falló |

### IA-197 · Códecs y partida guardada en Drift (NAV-04, 2/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) y los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal: «Sí, sigue con la 2», sobre el plan en 4 PR de «/implement-story NAV-04» aprobado antes (IA-195). Después, la respuesta a dónde registrar cómo se escribe una celda: «En TopologyEntry» |
| Resultado | Issue app `#27`, parte 2 de 4: el puerto `IGameStateCodec`; los códecs de Lines, Merge y Sort; `SavedGameStore` (la cola única) y `DriftSavedGameRepository`, que reemplazan al repositorio en memoria; `CellOf` en `TopologyEntry`; pruebas de ida y vuelta y de contrato con una base que falla; D-219, ARQ-02, ARQ-03, ARQ-04, EXTENSIBILITY, ESTRATEGIA-PRUEBAS, los diagramas y la trazabilidad |
| Modificaciones del equipo | @dicpc eligió registrar la inversa de `coordOf` en `TopologyEntry` (D-219) entre tres opciones, para no cambiar el motor. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La cola partía de un `Future` creado al armar la app, y las pruebas de pantalla se colgaban porque corría en otra zona; se vio al correr toda la suite. Las pruebas de los códecs no seguían D-176 y descartar una partida dañada podía borrar una recién guardada: lo encontraron los dos revisores |

### IA-199 · Hoja de pausa, salida de la partida y pausa automática (NAV-04, 3/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) y el subagente `architecture-reviewer` |
| Prompt | Literal: «Sí, sigue con la 3», sobre el plan en 4 PR de «/implement-story NAV-04» aprobado antes (IA-195). Después, la respuesta sobre Atrás en la pantalla de victoria: «Sí, opción A» |
| Resultado | Issue app `#27`, parte 3 de 4: `HexaSheetDialog`, `PauseOnBackground`, la hoja de pausa y la confirmación de salida en la pantalla de partida, el botón de pausa y el botón Atrás; ajustes en `GameCubit`; textos en es y en; pruebas de pantalla y del cubit con `GamePauseDriver`; D-220, ARQ-03, ESTRATEGIA-PRUEBAS y la trazabilidad |
| Modificaciones del equipo | @dicpc eligió dejar que Atrás en la victoria conserve la partida guardada (D-220) entre tres opciones. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: revisar el texto que la IA escribió para el récord que no se pudo guardar, que no está en el diseño |
| Lecciones | Las primeras pruebas de pantalla se escribieron antes del código, pero no se corrieron para verlas fallar. La IA dejó que continuar, reiniciar o salir se cruzaran mientras otra acción seguía en curso, y una prueba de reinicio que pasaba aunque el tablero no cambiara: lo encontró `architecture-reviewer` |

### IA-200 · Continuar y Nueva partida desde Inicio (NAV-04, 4/4) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) y los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal: «Sí, sigue con la 4», sobre el plan en 4 PR de «/implement-story NAV-04» aprobado antes (IA-195). Después, las respuestas sobre dónde guardar el récord de la partida reemplazada («En GameCubit») y qué hacer con una partida dañada («Volver a Inicio»), y sobre el récord tras una victoria: «Sí, dejarlo así» |
| Resultado | Issue app `#27`, parte 4 de 4: `ISavedGameIndex` y `HasSavedGameUseCase`; «Continuar» y «Nueva partida» en las tarjetas de Inicio; el récord de la partida reemplazada; la vuelta a Inicio con aviso; textos en es y en; pruebas del caso de uso, del almacenamiento, de los cubits y de la pantalla; D-221, D-222, ARQ-03, el diagrama de aplicación y la trazabilidad |
| Modificaciones del equipo | @dicpc eligió guardar el récord en `GameCubit` (D-221) y volver a Inicio con aviso (D-222), y confirmó que el récord de una victoria reemplazada no incluya la jugada ganadora (D-220). @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Tocar una tarjeta antes de que Inicio terminara de leer borraba la partida guardada, y cerrar su menú tocándola la abría: lo primero lo encontró `architecture-reviewer`, y las pruebas confirmaron ambos. La IA había dicho al proponer D-220 que el récord de la victoria se guardaría, y no era del todo así; lo corrigió al ver la revisión |

### IA-209 · Integrar `main` en la pila de NAV-04, atender las revisiones y sumar Sonido y Música a la pausa — solo app

| Campo | Contenido |
|---|---|
| Fecha | 07-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | Literal: «Ya se puede hacer merge?»; «Sí, hazlo» (resolver los conflictos y atender las revisiones, incluida la regla en `.claude/`); «Sí, agrégalos» (los interruptores de la hoja de pausa); «Sí, créalo» (el Issue de los fallos conocidos); `/ai-usage` |
| Resultado | Issue app `#27`. *Merge* de `main` (sin *rebase*, D-137) en las cuatro ramas apiladas, con los conflictos resueltos dejando los dos lados; la pantalla de partida conserva los sonidos de NAV-02 junto a la pausa. De las revisiones: quién eligió cada decisión de D-214 a D-222, la regla de la capa 2 en `.claude/`, el aviso de partida dañada después de leer las tarjetas, una prueba de salir con un guardado en espera y comentarios. **Nuevo (parte 3):** `PauseSoundSwitches` en la hoja de pausa, el icono `music-off` del prototipo, el texto «Sonido» y siete pruebas de pantalla; D-215, DIS-27 y la trazabilidad. Issue app `#263` con tres fallos conocidos |
| Modificaciones del equipo | @dicpc pidió resolver los conflictos y atender las revisiones, autorizó el cambio en `.claude/`, pidió sumar los dos interruptores y crear el Issue. @DanielHaro28 pidió los puntos en sus reseñas, hechas con IA según dicen. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | (1) D-215 dejaba los interruptores fuera «hasta que NAV-02 esté en `main`»: una decisión con condición hay que volver a mirarla al integrar. (2) No todo lo que pide una reseña aplica: la carrera señalada en la pantalla de partida no puede ocurrir, porque la pantalla se suscribe en la misma construcción que crea el *cubit*, y no se cambió. Cambiar solo Inicio al perfil activo habría perdido las partidas guardadas como invitado |

### IA-198 · Guardar el nivel completado al ganar y el criterio del mejor intento por criterios en orden (#222, PRG-04) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 05-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story PRG-04`; después, en la discusión de diseño: «decidir eso de quien es reponsabilidad, no es del dominio?», «empezemos de 0, yo termino una partida del nivel x, ahora que pasa», «por que firt y sort model por separado si en una sola clase generica podemos ir al dominio a verificar cual es el mejor», «lenguaje ubicuo, que es T», «vamos con E» y «vamos» |
| Resultado | Issue `#222` (PRG-04). `CriteriaProgressModel<TAttempt>` y `Criterion` (`fewer`, `more`) en `hexa_engine`; `sortBestAttempt<TAttempt>` en `hexa_variants` (RN-HS-71); `LevelProgressUseCases` en `GameCubit`, que guarda el nivel con `SaveProgressUseCase` al ganar con una victoria que termina la partida y muestra el fallo si no puede (RNF-35); `GameWiring.cubitFor(levelResultOf:)` y su uso en `HexaSortModule`. Pruebas: 7 del modelo (group D-230), 4 de Sort (RN-HS-71), 8 de `GameCubit` (RN-COM-73 y RNF-35 (level)) con pasos nuevos en `GameCubitTestApi`, y una de punta a punta: ganar `sort-hex-902` lo deja completado y `sort-hex-008` disponible (comprobado que falla sin la conexión del módulo). D-230 en `DECISIONES.md`, ARQ-02 §9.7, ARQ-03, EXTENSIBILITY (paso 2 y módulo), trazabilidad (RF-44, RF-61) y una línea en `/new-variant`. El mejor intento en la selección de niveles (DIS-09) queda para PRG-01 |
| Modificaciones del equipo | @DanielHaro28 corrigió el diseño dos veces: rechazó la primera recomendación de la IA (el criterio de Sort en `app/lib/config/`) porque decidir el mejor intento es una regla de juego y es del dominio; y, en vez de una clase por variante, pidió una sola clase genérica que compare, de donde salió la opción E. Pidió nombres del lenguaje ubicuo (`TAttempt`, `CriteriaProgressModel`, del glosario). Eligió dejar DIS-09 para PRG-01. Revisó las pruebas escritas por la IA (D-59) |
| Lecciones | La IA leyó D-156 («el intento es de la capa 2») como si decidiera también dónde vive el criterio, y por eso recomendó sacarlo del dominio; la pregunta del usuario sobre la responsabilidad lo corrigió. Repasar el flujo completo de una partida ganada antes de elegir dejó claro qué faltaba (dos piezas) y qué ya funcionaba (la selección vuelve a leer el progreso). Los revisores detectaron que guardar en cualquier victoria podía guardar dos intentos de una partida que deja seguir: se limitó a la victoria que la termina, con su prueba |

### IA-205 · Descargar el progreso de la cuenta al iniciar sesión y la consolidación única (#10, API-03 5/5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 07-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story API-03 5/5 recuerda de leer los anteriores PR y issue para saber que hacer aqui`; después, sobre la decisión de cuándo descargar: «Ok, me gusta A, pero tengo otra pregunta cuando mas se hace sincronizacion, por que si falla en el login donde mas se hace?», luego «sigue con A» y, al final, «A+ por favor» |
| Resultado | Issue #10 (API-03 5/5, cierra la historia en la app). `fitBestAttempt` en `hexa_variants` (RN-HF-71); `ProgressConsolidation` en `hexa_application`, la única consolidación (unión, máximo, mejor intento entero y, en un empate, el más antiguo, RN-COM-83, 84, 105), que ahora usa también `SaveProgressUseCase`; el puerto `IProgressModels`; `ISyncOutbox.keepConfirmed`; `PullProgressUseCase`. En la app: `DriftSyncOutbox.keepConfirmed`, `ProgressModelRegistry` con las reglas de Sort y Fit, `PullAfterLogin`, `SyncCubit.pullAfterSignIn` con el reintento al volver la red, y su conexión en `dependencies.dart`. Pruebas con las Testing API (`SyncTestApi`, `SyncCubitTestApi`, `SyncOutboxTestApi`, `SyncWiringTestApi`, `PullAfterLoginTestApi` nueva) y E-COM-2 de punta a punta sobre los JSON del contrato (sale de `examples_pending.txt`). D-224 en `DECISIONES.md`; ARQ-03, ARQ-04 §4, EXTENSIBILITY y la trazabilidad de RF-72. Antes, la IA unió `main` en la rama del PR de PRG-04 (base de este trabajo) y resolvió sus conflictos |
| Modificaciones del equipo | DanielHaro28 eligió la opción A de D-224 y, tras preguntar dónde más se sincroniza si la descarga falla en el inicio de sesión, la cambió por A+ (reintentar al volver la red con la app abierta) antes de que la IA escribiera código. Eligió actualizar su PR de PRG-04 con `main` y apilar este encima, en lugar de esperar a que se integrara. Revisó las pruebas escritas por la IA (D-59) |
| Lecciones | La IA planificó apilar sobre el PR de PRG-04 sin comprobar que su rama estaba 14 commits detrás de `main`; lo notó al no encontrar las Testing API de la sincronización y tuvo que detenerse a preguntar. Comprobar la base de una rama apilada antes del plan ahorra ese paso. Los dos revisores encontraron casos que las pruebas de la IA no cubrían (otra cuenta que inicia sesión mientras viaja la descarga y un intento de Fit sin tiempo) |

### IA-206 · Importar el progreso de invitado a la cuenta (#61, API-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 07-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story API-06`; sobre las decisiones: «1A,2A pero al pasar los datos del invitado a la cuenta no deberia hacer como un comparacion a ver si tiene algo mejor para incorporar a su record de cuenta, ya que pongamos el caso de alguien un avion se desconecta esta en modo invitado y pasa un nivel cuando tiene conexion de nuevo le tenemos que poner ese nuevo ranking, 3A»; sobre DavidCR20, que había tomado el caso de uso en #61: «2, déjale un comentario en #61 y sigue» |
| Resultado | Issue #61 (API-06; el PR lo cita sin cerrarlo, porque la pregunta al jugador va en la pantalla de inicio de sesión de API-02). `ImportGuestProgressUseCase` y `HasGuestProgressUseCase` en `hexa_application`; `all` y `remove` en el puerto `IProgressRepository`, en `DriftProgressRepository` y en los *fakes*; `SyncAfterImport` y su registro en `dependencies.dart`, con `requiresSession`. Pruebas con las Testing API (`GuestImportTestApi` nueva, `PersistenceTestApi`, `SyncAfterImportTestApi` nueva, `SyncWiringTestApi`) y E-COM-2 de punta a punta, del invitado a la API, sobre los JSON del contrato. D-225 y D-226 en `DECISIONES.md`; ARQ-03, ARQ-04 §4 y la trazabilidad de RF-73. Un comentario en #61 avisa a DavidCR20 |
| Modificaciones del equipo | DanielHaro28 eligió leer el progreso con un método nuevo del puerto (D-225), borrar del invitado lo importado (D-226) y dejar el diálogo para la pantalla de API-02. Preguntó si el import compara para quedarse con lo mejor de cada uno; la IA confirmó que sí (la consolidación de RN-COM-83) y explicó que una cuenta con sesión que se queda sin red no pasa a invitado (RN-COM-85). Pidió avisar a DavidCR20 en #61 antes de seguir. Revisó las pruebas escritas por la IA (D-59) |
| Lecciones | La IA guardaba en la cuenta solo los niveles que mejoraban; con Drift funcionaba, porque `save` mezcla los niveles, pero el *fake* reemplazaba el progreso entero, y las pruebas, con un solo nivel, no veían la diferencia. Lo detectó `architecture-reviewer`. El comando `node -e` dentro de Bash perdió el texto entre comillas invertidas de los comentarios de Dart: los cambios con comillas invertidas van mejor con el editor o con un script en archivo |

### IA-208 · PRG-01: la hoja de victoria con las secciones de cada variante y «Siguiente nivel» (#54) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 07-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`), con los revisores `architecture-reviewer` y `security-reviewer` |
| Prompt | `/implement-story PRG-01`. Ante el aviso de que #54 era de @dicpc y de que Fit no tiene pantalla todavía: "No entiendo por que tenemos que esperar a fit, si esto deberia poder usarse para las 4 variantes sin que tengan que tocar esto". Eligió comentar en #54 y seguir, con base en `main`. Sobre las opciones de Claude: "a la 1 anterior, quiero evitar tener que agregar nuevos campos eso es justamente con los patrones de diseño y todo lo demas que queremos evitar, la 2 siguiente nivel instantaneo al siguiente y ver todos los niveles al menu de niveles de esa variante" |
| Resultado | Issue #54. **Componentes:** `HexaSheetDialog`, `HexaStarRow`, `HexaQuietLink` y las secciones `SheetSection` (`SheetStats`, `SheetStars`, `SheetChip`, `SheetNote`). **Partida:** `GamePage` muestra la hoja sobre la partida en lugar del aviso, con `victorySectionsOf` (por omisión, puntaje y récord). Sort da metas, movimientos y puntaje (RN-HS-61). **Navegación:** `GameExits` desde `config/game_exits_wiring.dart`; «Siguiente nivel» reemplaza la ruta (`AppNavigator.replace`), «Ver todos los niveles» en el último nivel, «Repetir nivel» y «Volver al menú». `load_levels.dart` lee los niveles en un solo lugar. **Pruebas:** `hexa_sheet_dialog_test` (estrellas de Fit con la hoja sola, una sección propia de una variante), grupo `PRG-01` de `hexa_sort_game_test` (9 pruebas, abriendo el nivel desde la selección como el jugador) y una de Merge; textos en es y en. **Documentos:** D-227 y D-228, fila RF-06 de `05-TRAZABILIDAD.md`. Comentario en #54 para @dicpc |
| Modificaciones del equipo | DanielHaro28 rechazó la primera propuesta de Claude (un objeto `VictorySummary` con campos fijos y esperar a HF-06 para Fit) y pidió que la hoja sirviera para las cuatro variantes sin tocarla y sin agregar campos: de ahí la lista de secciones polimórficas (D-227). Rechazó volver a la selección para abrir el siguiente nivel y pidió que fuera al instante (D-228). Decidió tomar #54 avisando a @dicpc. El récord del nivel de Sort (DIS-09) quedó fuera, para después de PRG-04 (#253). @DanielHaro28 revisó las pruebas el 08-12 (D-59, IA-210). ⚠️ completar: falta la revisión del PR por otra área (D-62) |
| Lecciones | (1) La primera propuesta repetía el patrón de parámetros de `GamePage` (`victoryTitleOf`, `movesOf`), que crece con cada variante; el usuario lo vio como contrario al principio abierto/cerrado. (2) `architecture-reviewer` encontró un error que las pruebas en verde no veían: `pushReplacement` terminaba el `push` de la selección de niveles al abrir el siguiente nivel, y la selección ya no se recargaba al volver. Las pruebas abrían la partida con `push` directo, sin pasar por la pantalla que recarga. Se agregó la prueba que lo reproduce, abriendo el nivel desde la selección; falla sin el arreglo. (3) Al volver al menú, la recarga de la selección dejaba un temporizador de reintento pendiente en la prueba: se usó `FakeDelay`, como en el driver de la selección |

### IA-210 · Revisión de #262: integrar `main`, una sola hoja para la victoria y la pausa (PRG-01) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`); subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | Literal: "tengo esas observaciones de mis PR abiertos" (con una reseña de #253, #259, #260 y #262 adjunta); "sí, empieza con los conflictos de #262"; "sí, súbelo y sigue con los arreglos de #262"; "sí, sigue con la opción A"; `/ai-usage` "yo revise todo" |
| Resultado | Issue #54. Claude contrastó la reseña con el código antes de proponer y separó lo que se arregla de lo que requiere una decisión del equipo. **Dos *merge* de `main`** (sin *rebase*, D-137): el audio de NAV-02 y la pausa de NAV-04. En la segunda, los dos `HexaSheetDialog` se unieron en uno con secciones (D-229): `SheetBody` y `SheetControls` nuevas; el *scrim*, `BlockSemantics` y `onDismiss` opcional quedan en el componente; `pause_overlay.dart` usa secciones; `AppNavigator.push` conserva el `RouteResult` de `main` con rutas que aceptan cualquier resultado. **Arreglos de la reseña:** la hoja llena el `Stack` (`Positioned.fill`, `StackFit.expand`) y todo su borde recibe toques; el lector de pantalla solo lee la hoja; «Nueva partida» es la acción principal si la victoria no deja seguir (D-180); un segundo toque en una salida no hace nada, y volver a los niveles se puede repetir si la pantalla no se fue; `push` sin el bucle que nunca iteraba. **Pruebas:** la acción principal de Merge sin deslizamientos (`MergeStateMother.aboutToWinWithNoSlideLeft`), el lector de pantalla, «Ver todos los niveles» cuando los niveles no se leen, el *scrim* con y sin `onDismiss` (grupo D-229); la prueba de D-197 vuelve por «Ver todos los niveles», porque Atrás ahora pausa (D-217). Cada prueba nueva se comprobó quitando su arreglo. Trazabilidad de RF-06 al día. Comentario en #264 para @dicpc con el cambio en su pausa |
| Modificaciones del equipo | @DanielHaro28 pidió revisar la reseña, aplicar los arreglos de #262 y subirlos. Eligió la opción A de D-229 (una sola hoja con secciones) frente a dos componentes con nombres distintos. Revisó todas las pruebas (D-59). Los hallazgos de diseño de la reseña (registro de variantes, decorador genérico, tipo sellado en `GameWiring`) quedaron fuera, para decidirlos en equipo, y los de la pausa de @dicpc quedaron en un comentario, sin tocar su código más allá de D-229 |
| Lecciones | (1) La reseña acertó en el toque fuera del `Stack` y en el botón principal ausente, pero el margen inferior ya lo daba el `SafeArea`: revisar cada punto contra el código evitó un cambio innecesario. (2) Varias pruebas de Claude pasaban o fallaban por la razón equivocada y solo se vio corriéndolas con y sin el arreglo: el tablero de Merge suponía la ficha nueva, `find.bySemanticsLabel` encuentra un nodo bloqueado y hace falta `find.semantics`, y un `AbsorbPointer` sobraba porque el *scrim* ya absorbe los toques. (3) Claude reescribió la prueba de D-197 con una victoria real sin notar que ganar todavía no guarda el nivel (eso llega con PRG-04, en otro PR): la prueba lo mostró. (4) `main` ya usa un ID de decisión que también usa la rama de PRG-04: se anotó para renumerarlo allí |

### IA-211 · Aplicar la revisión del 07-12 a PRG-04: un juego guarda su récord o sus niveles, guardados tardíos y la selección en pantalla (#222) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de la lista del usuario sobre la reseña del 07-12: integrar `main` con merge; renumerar la decisión de PRG-04 que chocaba con la inversa de `coordOf`; que `cubitFor` no acepte a la vez `keepsRecord` y `levelResultOf`; las pruebas de un intento que supera al anterior y de `_keepLevel` que termina después de cerrar el cubit o cambiar de partida; verificar si la hoja de victoria permite salir y recargar los niveles antes del guardado, «explícame qué encontraste antes de cambiar nada»; que la prueba de Sort mire la pantalla de selección y no GetIt; opcionales: un helper para reemitir `GameReady` con un fallo y no construir `saveProgress` si no se usa. «Cada prueba nueva tiene que fallar sin su arreglo». Después: «Sí, sigue con el plan, assert en GameCubit» |
| Resultado | Issue `#222` (PRG-04). `GameCubit` comprueba con un `assert` que un juego no reciba a la vez sus casos de uso de récord y de niveles; `_showAgain` reúne la reemisión de `_keepRecord` y `_keepLevel`; `GameWiring.cubitFor` construye el guardado del progreso solo si el juego lo usa. Pruebas: una del `assert`, una de un intento que supera al anterior, tres de un guardado del nivel retenido (`givenSavingTheLevelWaits`) que termina después de una nueva partida o de cerrar la pantalla; la de punta a punta de Sort (RN-COM-73) ahora abre el nivel desde la selección, gana, vuelve con Atrás y comprueba las burbujas. Cada una se comprobó rompiendo el código a propósito (salvo la del nivel guardado al cerrar, que protege que cerrar no cancele el guardado). ARQ-03 explica por qué la selección lee el nivel guardado aunque el jugador salga antes: la transacción se pide antes de que la pantalla atienda un toque y Drift atiende la lectura después. La integración de `main` y la renumeración ya estaban hechas de la sesión anterior |
| Modificaciones del equipo | @DanielHaro28 eligió el `assert` y descartó por ahora el tipo sellado que proponía la reseña; entre ponerlo en `GameWiring` (con una Testing API nueva) o en `GameCubit`, eligió `GameCubit`. Pidió el análisis de la carrera entre la victoria y el guardado antes de cualquier cambio, y con él se decidió documentarla en vez de cambiar el orden. Dejó la generalización de `Criterion` a `num` para otro PR. Revisó las pruebas escritas por la IA (D-59) |
| Lecciones | La reseña suponía una guarda faltante en `_keepLevel` «como hace `_keepRecord` con `_heldSave`»: contrastarla con el código mostró que la guarda ya existía y que `_heldSave` es un ayudante de prueba, así que solo faltaban las pruebas. Para la carrera hubo que leer el bloqueo de Drift (`_waitForTurn` del servidor del isolate) en vez de suponerlo. La prueba de pantalla tuvo que completar antes los siete primeros niveles, porque el nivel 902 comparte el orden del 007 y en la selección estaría bloqueado |

### IA-212 · Aplicar la revisión del 07-12 a la descarga del progreso: descargas una tras otra, igualdad de valor y la regla de prueba sin tiempo (#10, API-03 5/5) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de la lista del usuario sobre la reseña del 07-12: integrar la rama de PRG-04 con merge (o `main` si ya estaba integrado); renumerar la decisión de PRG-04 en todas sus citas; que dos descargas de `SyncCubit` no corran a la vez, con pruebas de llamadas solapadas que fallen sin el arreglo; cambiar `!identical(...)` por igualdad de valor en `SaveProgressUseCase` con una prueba; alinear `ProgressMother.byStarsTimeMoves` con el peor tiempo de producción; y, si eran baratos, la sección de niveles vacía y el empate de `bestAttempt`, «dime si es real antes de tocarlo». Después: «sí a las tres, haz el 1 y el 6 vacío aquí» |
| Resultado | Issue #10 (API-03 5/5). Merge de la rama de PRG-04 con los conflictos resueltos y las citas del mejor intento cambiadas a D-230. `SyncCubit`: las descargas van una tras otra, como los envíos; cada inicio de sesión cuenta como un pedido, así que el fallo tardío de una cuenta no deja pendiente la de otra, y una descarga que falla mientras volvió la red se reintenta una vez. `SaveProgressUseCase` compara lo que gana con lo guardado por valor. `ProgressMother.byStarsTimeMoves` toma un intento sin tiempo como el más lento, y `ProgressTestApi` usa esa regla en vez de su copia. `PullProgressUseCase` no pasa a `keepConfirmed` una sección de niveles vacía, y el puerto lo dice. Pruebas: cuatro de `SyncCubit`, dos de que un empate igual no vuelve a la cola, una del Mother y una de la sección vacía; los dobles `FakeProgressRepository` (la cola de sincronización) y `FakeSyncOutbox` (la precondición) cambian. ARQ-03 al día |
| Modificaciones del equipo | @DanielHaro28 pidió contrastar cada punto con el código y que cada prueba nueva fallara sin su arreglo. Ante el análisis de los hallazgos bajos, eligió arreglar la sección vacía y dejar el empate de `bestAttempt`, porque cambiarlo tocaría RN-COM-105, que comparte la API. Aceptó también el reintento de una descarga que falla mientras vuelve la red, que salió de la revisión de arquitectura, y llevar a `PENDIENTES.md`, en otro PR, la ventana del inicio de sesión que encontró la revisión de seguridad. Revisó las pruebas escritas por la IA (D-59) |
| Lecciones | La primera prueba de la carrera pasaba sin el arreglo: el doble de la red entrega sus cambios varias microtareas después, así que el hueco nunca se abría. Correrla antes del arreglo lo mostró, y hubo que simular una red que tarda en responder. En `SaveProgressUseCase` ninguna prueba podía fallar antes, porque la consolidación devuelve siempre una de sus dos instancias: el cambio es un refactor, y la prueba fija el motivo (un empate igual no se reescribe ni vuelve a la cola) y detecta la comparación ingenua con el resultado nuevo |

### IA-213 · Aplicar la revisión del 07-12 a la importación del progreso de invitado: comandos con tipo propio, sincronizar solo lo que cambió y leer todo en dos consultas (#61, API-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de la lista del usuario sobre la reseña del 07-12: integrar la rama de API-03 5/5 con merge (o `main` si ya estaba integrada); aplicar el cambio de número de la decisión de PRG-04 en todas sus citas; registrar en get_it los dos casos de uso con comandos de tipo propio, con una prueba de registro; alinear el `switch` de `ImportGuestProgressUseCase._consolidated` con el de la descarga, con su prueba; que `SyncAfterImport` no pida sincronizar si nada quedó pendiente; quitar las consultas N+1 de `DriftProgressRepository.all` reutilizando los *mappers* de `load`, con una prueba sobre `NativeDatabase.memory()`; que el *fake* no marque pendiente un récord sin cambios; y decir si convenía resolver aquí la pregunta repetida de `HasGuestProgress`. «Igual que en #259»: contrastar antes de tocar y que cada prueba falle sin su arreglo |
| Resultado | Issue #61 (API-06). Merge de la rama de API-03 5/5, con la cabecera de `DECISIONES.md` ya citando D-230 (la rama no citaba la antigua decisión en ningún otro lugar). `CheckGuestProgress`, `ImportGuestProgress` y `GuestImport` (`taken`, `saved`) en `hexa_application`; `SyncAfterImport` pide sincronizar solo si `saved > 0`. El import deja con el invitado los niveles de un juego sin regla aunque la cuenta no tenga nada. `DriftProgressRepository.all` arma el mapa con sus dos lecturas y los *mappers* de `load`; guardar el mismo récord ya no lo marca pendiente ni sube su revisión, en Drift y en `FakeSyncOutbox`, como dice el puerto. `HasGuestProgressUseCase` y ARQ-03 anotan el caso de la pregunta repetida. Pruebas: el import con cuenta vacía y sin regla, y con la cuenta mejor (`saved: 0`); `SyncAfterImport` sin nada guardado; el registro junto a otros casos de uso sin parámetros y la pregunta como la registra la app; `all` con dos lecturas (un `QueryInterceptor` las cuenta) y el récord sin cambios en Drift; el *fake* con récords iguales y nuevos |
| Modificaciones del equipo | @DanielHaro28 pidió contrastar cada punto y que cada prueba fallara sin su arreglo. Para saber si quedó algo pendiente eligió un resultado `GuestImport` con lo tomado y lo guardado, entre eso y cambiar el significado del `int`. Pidió que le explicara a fondo la pregunta repetida de `HasGuestProgress` y eligió dejarla como está y anotarla, porque ninguna variante llega a ese caso. Revisó las pruebas escritas por la IA (D-59) |
| Lecciones | Contrastar con el código corrigió dos supuestos de la reseña: el choque en get_it era latente (`PullProgressUseCase` también es `<(), int>`, pero no se registra), y Drift tampoco conservaba un récord sin cambios, así que el arreglo fue en Drift y en el *fake*, no solo en el *fake*. Como un `sync()` sin nada que enviar termina igual que antes y no hace peticiones, la prueba de `SyncAfterImport` no podía fallar en el cableado: fue a la unidad, y se comprobó que fallaba al mirar `taken` en vez de `saved`. La prueba de registro se comprobó registrando de nuevo, a propósito, un `ICommandService<(), bool>`: falla con el error de get_it. Un comando de la IA con un `cat` sin entrada dejó colgada una corrida de pruebas varios minutos |

### IA-214 · Revisar si la API sigue los patrones de la app y registrar la decisión de las pruebas de la API (api #83 a #86) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: «quisiera saber si en la repo API estamos siguiendo el mismo patron de pruebas aspecto, capas y todo eso». Después: «abre el issue de Aspecto, Pruebas A, pasa la desicion y pon los issue» |
| Resultado | **Revisión de `hexablock-api`:** las 4 capas por módulo se cumplen y ESLint las controla con `no-restricted-imports`. También se cumplen las convenciones de prueba (`should_…_when_…`, AAA, ID en el `describe`, *fakes* a mano). **Faltan** `LoggingAspect` y `MetricsAspect`, que exigen D-42 y ARQ-03-API §4: en el código solo hay `CacheAspect`. La arquitectura de pruebas del curso (D-176), que solo se aplicó en la app, no está en la API. La tabla de dobles de ESTRATEGIA-PRUEBAS §4 usa nombres que no existen en el código. **Issues en la API:** #83 (T-18, los aspectos que faltan) y #84, #85 y #86 (T-19 a T-21, migrar las pruebas unitarias, de integración y e2e, un PR cada uno). **Documentos:** la decisión nueva quedó en el `DECISIONES.md` de los dos repos, con una nota en `PENDIENTES.md` y las filas de T-18 a T-21 en `PLAN-ENTREGA.md`. El cambio de documentos cita el Issue #84 |
| Modificaciones del equipo | La IA recomendó la opción B: migrar solo las pruebas unitarias de los casos de uso, por el plazo del 14-12. @DanielHaro28 eligió la **A**, migrarlas todas, para no dejar dos estilos de prueba, y pidió además el Issue de los aspectos. La IA separó la migración en tres Issues para no hacer un PR de unas 10 000 líneas. Los detalles que la IA adaptó de D-176 a la API todavía no los revisa el equipo: las carpetas `test/support/api/` y `test/support/mothers/` y una regla de ESLint por nivel de prueba. @DanielHaro28 revisó el texto de la decisión y de los Issues y lo aprobó sin cambios. Los dos PR se integraron sin otra revisión, por decisión suya (08-12) |
| Lecciones | La revisión encontró que el código no cumplía una decisión cerrada (D-42) que la documentación daba por hecha. Leer solo los documentos no alcanza: hay que comparar con el código. La IA no inventó lo que ARQ-03-API no fija, que es el presupuesto de las métricas y cómo llega el *correlation id* a la capa 2: lo dejó en #83 para proponerlo en `PENDIENTES.md`. Hubo dos límites del entorno: `gh` no tiene permiso para el tablero del proyecto (`read:project`), así que los Issues quedaron fuera de él, y la máquina no tiene identidad de Git configurada ni `lefthook` en el repo de la API |

### IA-215 · Decidir los pendientes de la revisión del 07-12: variantes por niveles, hoja de fin de partida, récord y ventana del login (#266) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: «tengo esos pendiente dime que podemos hacer y tambien recuerda las reglas del proyecto la extensibilidad y limpieza del codigo», con el documento de pendientes del 08-12 adjunto. Después: «como estamos haciendo diseño se pueden abrir decisiones cerradas si se tomo mal. y explicame cada una por aparte su solucion, ventajas y desventajas y confianza en la solucion en %». Al final: «F para D-232 y B para D-236, corrige y abre el PR, luego muchos issue para cosas tan pequeñas, ponlo en uno solo y listo» |
| Resultado | **Documentos:** cinco decisiones nuevas en `DECISIONES.md`, abiertas y cerradas el mismo día. Son el módulo de una variante por niveles que declara su regla de mejor intento y su validador, `Criterion` que sigue con `int`, `SheetData` y `GameEndings` para la hoja de fin de partida, el chip «¡Nuevo récord!», y el login y el registro que borran la sesión anterior antes de activar el perfil. También una nota en `PENDIENTES.md` y T-22 y T-23 en `PLAN-ENTREGA.md`. **Issues:** #266 (T-22, este registro) y #267 (T-23: toda la implementación y las tres correcciones pequeñas de la revisión). **Comentario** en #59 (API-02): la pantalla de cuenta ofrece «Iniciar sesión» solo al invitado y avisa a las pantallas abiertas cuando termina la descarga. Sin código |
| Modificaciones del equipo | @DanielHaro28 eligió la opción C en las decisiones del número, de la hoja y del récord. Pidió dejar como están los tres decoradores «después de un éxito» (`SyncAfterSave`, `PullAfterLogin`, `SyncAfterImport`), sin ID. Corrigió a la IA en dos puntos. Primero, la regla de las variantes por niveles no depende de Fit (HF-01): vale para cualquier variante por niveles. Segundo, prefirió una interfaz con una implementación por variante a la clase de datos que recomendaba la IA. Habilitó reabrir decisiones cerradas «si se tomó mal», porque el proyecto sigue en diseño. Pidió un solo Issue para toda la implementación en vez de uno por cambio pequeño. Tras la revisión, eligió la opción F para las variantes por niveles y la B para el login, las que recomendó la IA. Revisó el texto del comentario de #59 antes de publicarlo |
| Lecciones | La IA escribió tres premisas falsas que los revisores detectaron antes del PR: un ciclo de construcción en `dependencies.dart` que no existe, que «Iniciar sesión» solo se ofrece al invitado y que Merge no puede mostrar su récord en la hoja. La primera había llevado a descartar la opción que después se eligió. La IA comprobó los hechos que sostenían la recomendación, pero no los que sostenían el descarte de las demás opciones. En el documento de pendientes, dos supuestos tampoco se sostenían al compararlos con el código: el ID D-231, ya usado al escribir, y que mostrar `max(puntaje, récord)` era «lo que hacen los marcadores», cuando RN-HL-70 dice lo contrario. Hubo un límite del entorno: `/ai-usage` no se puede invocar desde la IA y la persona tiene que escribirlo |

### IA-216 · Aplicar las decisiones de la revisión del 07-12: módulo por niveles, hoja de fin de partida, chip de récord, login y correcciones pequeñas (#267, T-23) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story T-23`. Después: «ok, adelante, no importa que tantas lineas tienen, deja en PRG02 la nota de la modificacion de aqui». Tras la revisión de seguridad: «completalo en este PR lo de la cola, dime las opciones con lo ya discutido para cerrar desiciones» |
| Resultado | **Código (#267):** `LoginUseCase` y `RegisterUseCase` borran la sesión anterior después del *gateway* y antes de activar el perfil (D-236). `LevelVariantModule` en `variant_module.dart`, implementada por `HexaSortModule`, y `dependencies.dart` arma los registros de validadores y de mejor intento desde los módulos; Fit queda aparte con un comentario (D-232). `SheetData` y `GameEndings` en `game_endings.dart`, con `GamePage` y Hexa Sort migrados (D-234). El chip «¡Nuevo récord!» / «New best!» bajo las tarjetas de `SheetStats` cuando el puntaje supera el récord guardado (D-235). `HexaQuietLink` sobre `HexaTappable`: se hunde al tocarlo, muestra el anillo de foco y responde a Enter. **Pruebas:** grupo D-236 en las de login y registro (con `givenAnotherAccountIsSignedIn` y `givenTheProfileCannotBeActivated`); D-235 en Merge y en la hoja; la hoja con texto al doble en un teléfono de 360 dp; `QuietLinkDriver` con tres pruebas; la prueba de D-197 con una victoria real en lugar de guardar el progreso a mano. **Documentos:** `EXTENSIBILITY.md` (§0, pasos 2 y 5), DIS-28 en `REVISION-DISENO.md`, `SheetDialog.md` y la trazabilidad de RF-06, RF-70, RF-71 y RF-72. **Decisión D-237** (envío de la cola con el token de otra cuenta): `SignInRule` y el rechazo `signed-in` en `LoginUseCase` y `RegisterUseCase`, `SyncProgressUseCase` que comprueba el perfil antes de cada petición y de guardar su respuesta, grupos D-237 en las pruebas de login, registro y envío (`givenAnotherAccountSignsInWhileItIsSent`), las pruebas de D-236 sobre una sesión que quedó en el dispositivo, y la prueba de cableado del login que parte del invitado |
| Modificaciones del equipo | @DanielHaro28 eligió, entre las opciones de la IA, reutilizar StatChip bajo las tarjetas para el chip (el diseño no lo tenía) y apilar la rama sobre el PR de las decisiones (#268). Aceptó un solo PR para todo el Issue sin importar el tamaño, y pidió dejar en PRG-02 (#55) la nota del cambio de `GamePage`. Revisó las pruebas que escribió la IA (D-59), también las de D-237 (login, registro y envío de la cola, con la sesión caducada y sin sesión). Para el riesgo que encontró la revisión de seguridad pidió cerrarlo en este mismo PR y eligió la opción recomendada entre cinco (C con A), descartando el candado (el login esperaría minutos) y el cambio de contrato (plazo) |
| Lecciones | Las pruebas de orden de D-236 se escribieron primero y fallaron por la razón esperada; las de D-235 y la del enlace se comprobaron rompiendo el código a propósito. La prueba de texto grande pasaba sin probar nada en la ventana de 800 px, y la IA la llevó a un teléfono angosto. `architecture-reviewer` señaló una variable que ocultaba un parámetro y pidió explicar por qué el chip compara puntaje y récord en el widget, como ya hace la pausa. `security-reviewer` encontró un riesgo anterior en el envío de la cola, que se cerró con D-237 en este PR. La segunda revisión de seguridad detectó que la primera versión dejaba fuera a una cuenta con la sesión caducada, y propuso desactivar el botón de login mientras corre (anotado para #59); las pruebas de cableado del login partían de la cuenta ya activa y hubo que llevarlas al invitado. `/ai-usage` lo tiene que escribir la persona |

### IA-217 · Pantalla de crear cuenta y su presentador (#58, API-01) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story API-01`. Ante la pregunta de la IA sobre quién la hace (estaba asignada a @dicpc) y el alcance (el diseño junta iniciar sesión y crear cuenta): «Hacerla yo ya» y «Solo Crear cuenta». Después: «ok, empieza, deja el comentario» |
| Resultado | **Código (#58):** `AccountCubit` y `AccountState` en la capa 3. No contiene reglas: la contraseña corta la rechaza `RegisterUseCase`. Pone los códigos de `/displayName`, `/email`, `/password` y los 409 junto a su campo y lo demás en un aviso, y sigue `IConnectivity` para desactivar el botón sin red. En la capa 4, `AccountScreen` y `AccountKeys` según `cuenta-crear`, `cuenta-en-uso`, `cuenta-contrasena-corta` y `cuenta-sin-conexion`, con la pestaña «Iniciar sesión» visible y desactivada hasta API-02. Además, el componente `HexaTextField` (TextField.md), los iconos `close`, `eye`, `eyeOff` y `offline` dibujados con el mismo trazo, `AccountRoute`, el cableado en `app_pages.dart`, el botón «Iniciar sesión» de Ajustes que abre la pantalla y 24 textos en es y en. **Pruebas:** 14 del presentador con `AccountCubitTestApi`, en los grupos RF-70, SEC-MOB-01, SEC-API-02, RN-COM-109, RF-75 y D-183, escritas antes del código y que fallaron por la razón esperada. 12 de la pantalla con `AccountScreenDriver`, en los grupos RF-70, SEC-API-02, RN-COM-109, RF-75, D-211 y D-183, escritas después de la pantalla. **Documentos:** ARQ-03 §4 (`AccountCubit`) y la trazabilidad de RF-70 y RF-75. **Otro:** un comentario en #58 que le avisa a @dicpc que la pantalla se tomó en esta rama |
| Modificaciones del equipo | @DanielHaro28 decidió hacer la pantalla él mismo, aunque estaba asignada a @dicpc, y dejarle un aviso en el Issue. Entre las tres opciones de alcance eligió la recomendada: solo la pestaña de crear cuenta, con la de iniciar sesión desactivada para API-02, respetando un Issue por PR. Revisó las 26 pruebas que escribió la IA (D-59) |
| Lecciones | La IA primero llamó al presentador `RegisterCubit`. Al actualizar ARQ-03 vio que el documento ya preveía un `AccountCubit` para esa pantalla y lo renombró, para que API-02 sume el inicio de sesión al mismo presentador. Al agregar los textos, el script que reescribía los ARB como JSON borró en silencio la clave `backToMenuAction`, que `main` tiene repetida. Se detectó en el `git diff`, se restauraron los archivos y los textos se agregaron al final sin reescribir nada. `architecture-reviewer` encontró que un fallo de red con el teléfono en línea decía «Sin conexión», y se corrigió con el texto general y una prueba. También dejó menores: el aviso usa la píldora `HexaStatChip` y no la tarjeta del diseño, y los `autofillHints` son fijos. `security-reviewer` no encontró bloqueantes y dejó para el equipo dos menores: el gestor de contraseñas puede ofrecer guardarla aunque el registro falle, y la contraseña revelada se puede copiar. `/ai-usage` lo tiene que ejecutar la persona |

### IA-218 · Quitar la clave `backToMenuAction` repetida en los ARB — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Tras la pregunta «main tiene la clave backToMenuAction repetida en app_es.arb y app_en.arb. No la toqué. es problema?» y la explicación de la IA: «si, haz el PR del arreglo de backToMenuAction» |
| Resultado | **Sin Issue:** es un arreglo chico encontrado al trabajar en API-01 (#58). `app_es.arb` y `app_en.arb` quedan con una sola clave `backToMenuAction`. PRG-01 (#262) y NAV-04 (#264) la habían agregado cada uno por su lado, y al integrarlos quedó dos veces. La descripción en español junta los dos usos: la hoja de victoria (PRG-01, D-149) y la pausa (D-216). Los textos no cambian. **Verificación:** los dos ARB se leen sin claves repetidas y pasan las 349 pruebas de UI |
| Modificaciones del equipo | @DanielHaro28 preguntó si la clave repetida era un problema. La IA explicó que la app no fallaba, porque los dos textos eran iguales, pero que se perdía una descripción y que editar una sola copia no tendría efecto. Con eso, él pidió el arreglo en un PR aparte, para no mezclarlo con el Issue de API-01 |
| Lecciones | La repetición no la detectaba ninguna herramienta: `flutter gen-l10n` se queda con la última copia sin avisar. Salió porque un script de la IA reescribió los ARB como JSON y borró la clave en silencio en otra rama. Para que no vuelva a pasar, se podría agregar a `tool/check_architecture.dart` una regla que rechace claves repetidas en los ARB. Queda como propuesta para el equipo |

### IA-219 · Iniciar sesión desde la pantalla de cuenta (#59, API-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story API-02`. Ante las preguntas de la IA eligió: tomar el Issue (asignado a @dicpc) con un aviso, «Solo API-02» (el diálogo de importar el progreso de invitado, #61, y cerrar sesión, API-07, quedan fuera), cubrir el 401 con pruebas y el texto que ya existía, y mostrar el nombre en Ajustes sin cerrar sesión («Fila en Ajustes, sin logout»). Después: «ok, sigue» |
| Resultado | **Código (#59):** en la capa 3, `AccountCubit` gana `signIn` sobre el servicio de `Login` ya registrado (que descarga el progreso después de entrar, D-224), las pestañas (`AccountMode`, abre en «Iniciar sesión») y `choose`, que borra los errores de la otra pestaña. `AccountState.credentialsRefused` reconoce el 401 `invalid-credentials` (D-210). En la capa 4, `AccountScreen` según `cuenta-iniciar-sesion` y `cuenta-credenciales`: pestañas que se pueden tocar, sin nombre visible ni ayuda de la contraseña al iniciar sesión, «El correo o la contraseña no coinciden.» bajo la contraseña y el texto de `signed-in` (D-237). `HexaTextField` acepta `autofillHints`. `SignedInAccount`, un `ValueNotifier` en memoria en `config/`, lleva el perfil a Ajustes, que muestra «Sesión iniciada como» y ya no ofrece «Iniciar sesión». También el cableado en `app_pages.dart` y `dependencies.dart`, y 5 textos nuevos en es y en. **Pruebas:** 10 del presentador con `AccountCubitTestApi` (grupos RF-71, SEC-MOB-01, D-210, D-237, SEC-MOB-04, RN-COM-87), 5 de la pantalla con `AccountScreenDriver` (RF-71, D-210, D-237) más la de API-01 adaptada a la pestaña «Crear cuenta», y 2 de Ajustes con `SettingsScreenDriver` (RF-71). Se escribieron antes del código y fallaron por la razón esperada. **Documentos:** ARQ-03 §4 (`AccountCubit`) y la trazabilidad de RF-71 y RF-75 |
| Modificaciones del equipo | @DanielHaro28 decidió tomar el Issue de @dicpc con un aviso y limitar el PR a API-02, respetando un Issue por PR. Para «veo mi nombre visible», que el diseño pone en Ajustes, eligió la fila «Sesión iniciada como» sin «Cerrar sesión» entre tres opciones. Revisó las pruebas que escribió la IA (D-59) |
| Lecciones | La IA notó que el diseño pone el nombre visible en Ajustes, una sección de NAV-06, y no inventó una pantalla de bienvenida: lo preguntó. Como `SignInRule` no tiene una constante para `invalid-credentials`, la forma del fallo quedó repetida en `AccountState` para no tocar la capa 2. `architecture-reviewer` lo marcó como menor y sugirió llevarla a `hexa_application`. `architecture-reviewer` y `security-reviewer` no encontraron bloqueantes. Quedaron para el equipo: el aviso «Cierra sesión primero» sale antes de que exista el botón (API-07), y `SignedInAccount` vive solo en memoria hasta NAV-06. `/ai-usage` lo tiene que ejecutar la persona |

### IA-220 · Cerrar sesión desde Ajustes (#11, API-07) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | `/implement-story API-07`. Ante las dos preguntas de la IA eligió: un presentador propio para «Cerrar sesión» («SignOutCubit nuevo») y resolver en este PR la cuenta después de reiniciar («Incluirlo aquí»). Después: «ok» al plan |
| Resultado | **Código (#11):** `LogoutUseCase` ya estaba en `main` (#241); faltaba la interfaz. En la capa 2, `GetSignedInAccountUseCase` (`()` → `Profile?`) devuelve la cuenta activa solo si tiene una sesión válida (`SignInRule.blocks`). En la capa 3, `SignOutCubit` y `SignOutState`. En la capa 4, el enlace «Cerrar sesión» en la fila de la cuenta de Ajustes según `ajustes.png`, con el fallo debajo (`failureText`, anunciado); `SignedInAccount` se carga en `main` antes del primer cuadro; `ForgetAccountAfterLogout` (como `PullAfterLogin`) lo limpia al terminar `Logout`; el cableado en `dependencies.dart` y `app_pages.dart`, y el texto nuevo en es y en. `InMemorySessionStore` gana `readFailure`. **Pruebas:** 6 del caso de uso con `AccountTestApi` (cuenta con sesión válida; nada para el invitado, con la sesión caducada, sin sesión, con una sesión que quedó o después de cerrar sesión), 6 del presentador con `SignOutCubitTestApi` (RN-COM-89, SEC-MOB-04), 3 de `SignedInAccount` y 2 de `ForgetAccountAfterLogout` en `config`, y 6 de Ajustes con `SettingsScreenDriver` (RF-71, RN-COM-89, SEC-MOB-04). Se escribieron antes del código y fallaron por la razón esperada. **Documentos:** la decisión nueva de esta rama en `DECISIONES.md`, ARQ-03 (caso de uso, presentador y matriz de aspectos) y la trazabilidad de RF-71 |
| Modificaciones del equipo | @DanielHaro28 eligió, entre tres opciones, un presentador propio en lugar de sumar el cierre a `SettingsCubit` o llamar al caso de uso desde `config`. También eligió leer la cuenta al abrir la app en este PR, aunque adelanta parte de NAV-06 (#29), porque sin eso API-07 no se cumplía después de reiniciar. Revisó las pruebas que escribió la IA (D-59) |
| Lecciones | La IA detectó, al leer D-237 y `SignedInAccount`, que después de reiniciar la app el jugador quedaba sin salida: el login se rechazaba con «Cierra sesión primero» y no había dónde cerrarla. Lo planteó como decisión en vez de resolverlo sola. `architecture-reviewer` encontró que limpiar la cuenta mostrada desde el widget fallaba si el jugador salía de Ajustes antes de que terminara el cierre; se movió a un decorador. `security-reviewer` no encontró bloqueantes; señaló que el comentario de `LogoutUseCase` (#241) dice «no cambia nada» aunque, si falla activar al invitado después de borrar la sesión, el token ya se borró. Queda anotado en el PR para su autor. `/ai-usage` lo tiene que ejecutar la persona |

### IA-221 · Ver la pantalla de derrota: hoja común con puntaje, récord, reintentar y menú (#55, PRG-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (app de escritorio) con Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | `/implement-story PRG-02`, con este contexto (paráfrasis): usar como referencia las capturas y el prototipo `FinLines`, `FinLinesRecord`, `FinSort`, `FinMerge` y `FinMergeDeshacer`; si el prototipo no coincide con el sistema o los DIS, mandan estos y hay que avisar la diferencia. La pantalla es un `SheetDialog` con Abi y su taza que reacciona a la derrota del `GameCubit` y no calcula nada: puntuación, récord, «Reintentar» y «Menú», sin culpar al jugador. «Reintentar» usa `StartGameUseCase` con el mismo juego o nivel. Genérica para las cuatro variantes, con los marcadores de «Marcadores por juego». Ante el plan y sus dos decisiones: «Sí, A y A» |
| Resultado | **Código (#55):** `DefeatSheet` y `GamePage` muestran la hoja de derrota en lugar del aviso de HL-05; `GameEndings` suma `defeatTitleOf` y `defeatSectionsOf`; `GameReady.newRecord` y `GameCubit` marcan el récord nuevo; títulos y mensajes de Hexa Lines, Merge y Sort en es y en; `MergeState.highestTile`. «Nueva partida» o «Reintentar» llaman a `GameCubit.restart()`. **Pruebas:** `lines_game_over_test`, `merge_game_over_test`, `hexa_sort_game_test`, `game_cubit_test` y `merge_state_test`, con `DefeatSheetSteps`. **Documentos:** D-239, DIS-29 y trazabilidad |
| Modificaciones del equipo | @dicpc fijó antes de empezar las referencias de diseño, qué manda ante una diferencia y que la pantalla no calcule. Eligió, entre las opciones de la IA, que el *cubit* marque el récord nuevo y que el botón diga «Nueva partida» sin niveles y «Reintentar» en un nivel, aunque la historia dice «Reintentar». Aceptó dejar fuera «Ver clasificación», deshacer tras la derrota y el espacio de miles. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Antes de escribir, al leer el código, la IA vio que el chip de D-235 desaparecería en la derrota: al guardarse, el récord pasa a ser igual al puntaje. Tres pruebas suyas fallaron por errores propios (8 metas y no 5, dos `when…` en una prueba y un *widget* equivocado en el ayudante) y se corrigieron al correrlas. Las pruebas de la pantalla no ven el diseño: la IA renderizó la hoja de Hexa Lines en una prueba temporal para compararla con las capturas. El pedido llegó primero como texto pegado y la skill no se ejecutó hasta escribirla a mano |

### IA-222 · Arreglos de la revisión del 08-12 en la pantalla de cuenta (#58, API-01) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | «Hola tengo esas obsevaciones, revisalas y dime que se puede arreglar», con la revisión consolidada de #270 a #273 adjunta. Después: «sí, empieza con #270». Después: «2. y 3. hay que dejarlos anotados en algun sitio por si queda tiempo hacerlo, haz push y sigue» |
| Resultado | **Revisión:** la IA comprobó los 11 hallazgos contra el código y los separó en tres grupos: los que se arreglan en cada PR, los reales que van en otro Issue (H-01, H-04, H-09 y el chequeo de claves ARB) y los que decide el equipo. **Código (#58):** `HexaTextField` no deja que el teclado aprenda la contraseña (`enableIMEPersonalizedLearning`), y su altura mínima de 56 pasa a `InputDecoration.constraints`, con margen vertical, para que el texto grande no se recorte (H-08, H-06). `AccountScreen` no ofrece guardar las credenciales al salir sin cuenta (`AutofillContextAction.cancel`) y solo lo hace cuando la cuenta se creó (`finishAutofillContext`). Las pestañas usan altura mínima y el icono de 18 pasa a `HexaSizes.chipIcon` (H-06). El botón «Iniciar sesión» de Ajustes queda desactivado cuando `onSignIn` es `null`, como dice su comentario (H-11.1). **Pruebas:** una de la pantalla en el grupo SEC-MOB-01 (el teclado no aprende la contraseña, pero sí el correo) y una de Ajustes en NAV-03 (botón desactivado sin acción) |
| Modificaciones del equipo | @DanielHaro28 eligió empezar por #270 y seguir el orden #270, #272, #273. Revisó las 2 pruebas que escribió la IA (D-59) |
| Lecciones | `architecture-reviewer` no encontró bloqueantes. Advirtió que, sin margen vertical, el texto grande tocaría el borde del campo, y se agregó. `security-reviewer` tampoco encontró bloqueantes. Aclaró que SEC-MOB-01 trata del JWT, así que esto es un endurecimiento y no el cumplimiento literal del control, y se quitó la cita del comentario del código. También señaló que la pista `newPassword` no sirve para iniciar sesión (lo resuelve #272). Ofrecer guardar la contraseña en el gestor de la plataforma después de crear la cuenta no está en `DECISIONES.md`, y antes se ofrecía incluso al cancelar: queda abierta como D-240, con la recomendación A. No se probaron `finishAutofillContext` ni la cancelación, porque piden interceptar el canal `flutter/textinput`: queda en #275, por si sobra tiempo |

### IA-223 · Arreglos de la revisión del 08-12 en el inicio de sesión (#59, API-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Continuación de IA-222: «2. y 3. hay que dejarlos anotados en algun sitio por si queda tiempo hacerlo, haz push y sigue». Ante la pregunta de la IA por H-07 eligió «A. Caso de uso (Recommended)» |
| Resultado | **Merge** de #270 con los arreglos de IA-222 (conflictos en la pantalla, el campo de texto, Ajustes, las pruebas y este archivo). **Código (#59):** H-03: el decorador `RememberSignedInAccount` (capa 4) sobre `Register` y `Login` le pasa la cuenta a `SignedInAccount` cuando el caso de uso responde, como `PullAfterLogin` (D-224), y la pantalla ya no lo hace. La pantalla no se puede cerrar mientras envía («Cerrar», «Seguir sin cuenta» y el botón atrás del sistema con `PopScope`), así que no se pierde la respuesta ni se abre una segunda pantalla con otro envío. «Iniciar sesión» de Ajustes no abre otra pantalla si ya hay una encima. H-07 (D-241): `LoginUseCase` rechaza un correo o una contraseña vacíos sin enviar nada, y en modo «Iniciar sesión» la pantalla muestra el texto general bajo la contraseña, nunca el de 15 caracteres. H-06: `_Tab` usa `HexaTappable` (foco, clic D-199, aspecto desactivado) con altura mínima y `HexaSizes.chipIcon`, y la contraseña vuelve a ocultarse al cambiar de pestaña. H-11: `AccountState.signedInAlready`, y `SignedInAccount` importa `flutter/foundation.dart`. `HexaQuietLink` acepta `onTap` nulo. **Pruebas:** 3 de `LoginUseCase` (D-241), 3 de la pantalla (no sale mientras envía, contraseña vacía, contraseña oculta al cambiar de pestaña) y 2 del decorador con `RememberSignedInAccountTestApi`. `FakeAuthGateway` puede retener su respuesta (`hold`). **Documentos:** D-241 en `DECISIONES.md`, ARQ-03 (`LoginUseCase`, `AccountCubit`) y la trazabilidad de RF-71 |
| Modificaciones del equipo | @DanielHaro28 eligió la opción A de D-241 entre las tres que propuso la IA. Revisó las 8 pruebas que escribió la IA (D-59) |
| Lecciones | Al resolver los conflictos del rebase, un reemplazo con `perl` no reconoció los finales CRLF y dejó marcadores de conflicto en un commit de pruebas. Se vio al revisar el commit, se canceló el rebase y se repitió con un script que respeta CRLF. La IA escribió `failure case RuleFailure(...)` como expresión booleana, que Dart no acepta, y lo cambió por un `switch`. La prueba del botón atrás buscaba `PopScope<Object?>` por su tipo exacto y no lo encontraba, porque el widget es `PopScope<dynamic>`; se buscó con un predicado. La rama rebasada no se pudo subir: el *hook* de git bloquea el *force push* (SEC-AGT-02) y el modo automático, `reset --hard`. Se rehízo en una rama nueva desde la del PR, con un merge de #270 y el mismo árbol, y se subió sin forzar |

### IA-224 · Arreglos de la revisión del 08-12 en el cierre de sesión (#11, API-07) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Continuación de IA-223: «sigue». Después: «las pruebas las revise yo» |
| Resultado | **Merge** de #272 con sus arreglos (conflictos en el cableado, `SignedInAccount`, los documentos y este archivo): una sola instancia de `SignedInAccount`, que se carga con `GetSignedInAccount`, la comparten `RememberSignedInAccount` (Register y Login), `ForgetAccountAfterLogout` (Logout) y Ajustes. **Código (#11):** H-02: Ajustes vuelve a leer la cuenta cada vez que se abre, así una sesión que caducó (RN-COM-87) o que borró un 401 (SEC-MOB-04) con la app abierta muestra «Iniciar sesión», como promete D-238. Si mientras lee llega un inicio o un cierre de sesión, descarta lo que leyó (un contador de cambios en `SignedInAccount`), y si no puede leer muestra al invitado; los dos revisores encontraron esa carrera. H-05: el doble `InMemorySessionStore` vuelve a no lanzar nunca en `read()`, como el puerto (D-174), y el fallo al leer la cuenta se prueba con `FakeProfileRepository.activeFailure`. H-10: «Cerrar sesión» queda desactivado mientras cierra. H-11: la fila de `RegisterUseCase` y `LoginUseCase` de ARQ-03 recoge D-236 y D-237. **Pruebas:** una del presentador (dos toques cierran sesión una vez, con un contador sobre `Logout` en `SignOutCubitTestApi`), una de `SignedInAccount` (cerrar sesión mientras se lee) y la que ahora falla en el perfil. **Documentos:** ARQ-03 y la trazabilidad de RF-71. **Sin hacer, a propósito:** volver `SyncCubit` a reposo al cerrar sesión (va con el aviso global de #62), quitar `SignOutState.guest` (lo leen las pruebas) y cambiar `is Right<…>` por `case Right()` (es el estilo de `PullAfterLogin` y `SyncAfterSave`) |
| Modificaciones del equipo | @DanielHaro28 revisó las pruebas de IA-222 e IA-223 y las 3 nuevas de este PR, que escribió la IA (D-59) |
| Lecciones | La Testing API del decorador nuevo de #272 construía `SignedInAccount` sin argumentos y dejó de compilar con el de #273, que necesita quién lea la cuenta; se le pasó un *stub* que responde «nadie». En IA-223 se corrigió «Rebase» por «Merge», que es lo que se subió |

### IA-225 · Claves repetidas en los ARB en el CI (#284) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | «vamos a hacer todos esos Issues» (captura con #284, #283, #282, #281, #275, #263 y #261); este es el primero, un PR por Issue |
| Resultado | `tool/arb_duplicate_keys.dart`: una función pura que lee el texto del ARB (no `jsonDecode`, que se queda con la última clave sin avisar) y da cada clave de primer nivel repetida con su línea y la de la primera aparición. `check_architecture.dart` la corre sobre cada ARB de `app/` y falla con `archivo:línea`; también falla con un mensaje, y no con una excepción, si un ARB no es JSON válido. Se comprobó con una clave repetida a propósito en `app_en.arb` (se deshizo). Cuatro pruebas en `app/test/tool/`, porque el CI solo corre las pruebas de los paquetes y de la app. ARQ-01 §8 y EXTENSIBILITY dicen que el chequeo también busca claves repetidas |
| Modificaciones del equipo | @DanielHaro28 eligió el orden de los siete Issues y las decisiones de los demás (un PR por Issue). @DanielHaro28 revisó las 4 pruebas que escribió la IA (D-59) |
| Lecciones | El revisor de seguridad notó que un ARB mal formado cortaba el chequeo con una excepción, y el de arquitectura pidió probar llaves, corchetes y `\\` dentro de los valores, que es donde un contador de profundidad se equivoca; las dos cosas se agregaron |

### IA-226 · El token solo va a las operaciones que lo piden (#283) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | «sigue con #283» (segundo de los siete Issues del 09-12, un PR por Issue) |
| Resultado | `ApiClient` recibe `authenticated` (por defecto `false`) en `getJson`, `postJson` y `putJson`, y `DioApiClient` solo lee la sesión y manda `Authorization` cuando es `true`. Lo pasan los gateways cuyas operaciones llevan `bearerAuth` en el contrato: el progreso (`/v1/me/*`) y el ranking, donde el token es opcional y trae `me`. El inicio de sesión, el registro y los niveles quedan públicos, así el token vencido de una cuenta que vuelve a iniciar sesión no sale del teléfono. Se eligió que cada gateway lo declare, y no una lista de rutas en `DioApiClient`, para que el contrato no se repita en la capa 4 y una operación nueva sin la marca no envíe el token. **Pruebas:** del cliente (operación pública con sesión, inicio de sesión con sesión, el 401 que olvida la sesión enviada) y de los gateways de cuenta, ranking y niveles, con una sesión guardada en sus Testing API. **Documentos:** ARQ-03 §2 y la trazabilidad de RF-71 y RF-74 |
| Modificaciones del equipo | @DanielHaro28 revisó las pruebas nuevas, que escribió la IA (D-59) |
| Lecciones | El script que aplicaba los cambios corrió dos veces sobre un archivo con LF y dejó un párrafo duplicado en `api_client.dart`, que encontró el revisor de arquitectura. El revisor de seguridad pidió probar también que el gateway de niveles no manda el token. Los dos notaron que un token vencido en el ranking puede dar un 401 que borra la sesión, como ya pasaba antes de este cambio |

### IA-227 · El ranking sin conexión ya no muestra la posición de otra cuenta (#282) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | «sigue con 282» (tercero de los siete Issues del 09-12, un PR por Issue) |
| Resultado | `ForgetRankingAfterProfileChange` (`config`) envuelve `Register`, `Login` y `Logout` y vacía `MemoryLeaderboardCache` al terminar, salgan bien o mal. `ILeaderboardCache` gana `generation`: `LeaderboardCacheProxy` la lee antes de pedir la página y `write` no guarda la página si la caché se vació mientras tanto (D-246). **Pruebas:** del decorador con la caché y el proxy reales (sin red después del cambio, aunque el cambio falle o la página llegue tarde), de la caché en memoria y del proxy (group D-246). **Documentos:** D-246, ARQ-03 y la trazabilidad de RF-74 |
| Modificaciones del equipo | @DanielHaro28 eligió la época en la caché (opción A de D-246) y vaciar también cuando el cambio falla. @DanielHaro28 revisó las pruebas nuevas, que escribió la IA (D-59) |
| Lecciones | El primer arreglo, el que proponía el Issue, solo vaciaba la caché. Los dos revisores, el de arquitectura y el de seguridad, notaron que una petición del ranking en curso al cerrar sesión volvía a guardar la página después del vaciado. Por eso se agregó la época, y se comprobó que la prueba de la carrera falla sin la guarda. Al escribir el *stub* que retiene la respuesta, se perdía la referencia que hacía falta para liberarlo, y la prueba se quedaba colgada |

### IA-228 · Las partidas guardadas son del perfil activo (#281) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code (extensión de VS Code) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | «sigue con 281» (cuarto de los siete Issues del 09-12, un PR por Issue) |
| Resultado | `GameOwner` (capa 2): `StartGame` lee el perfil activo de `IProfileRepository` al empezar cada partida, y `ApplyMove`, `Undo`, `Pause`, `ContinuePlaying` y `LeaveGame` guardan con su clave sin volver a leerlo. `HasSavedGame` recibe el `GameKey` y lee el perfil en cada llamada. `GameWiring` crea un `GameOwner` por pantalla de juego, y ni `HomeCubit` ni los módulos de Lines, Merge y Sort arman ya `SavedGameKey(ProfileId.guest, …)` (D-243). **Pruebas:** group D-243 en las pruebas de `HasSavedGame`, `StartGame`, `ApplyMove` y `LeaveGame`: en los dos sentidos, el invitado no ve ni borra la partida de la cuenta, ni la cuenta la del invitado, y la partida queda con el perfil que la empezó. Además, Inicio no ofrece a una cuenta la partida del invitado. **Documentos:** D-243, ARQ-03 y la trazabilidad de RF-64 |
| Modificaciones del equipo | @DanielHaro28 eligió la opción A de D-243 y, después de la revisión, leer el perfil al empezar la partida en lugar de en cada llamada. @DanielHaro28 revisó las pruebas nuevas, que escribió la IA (D-59) |
| Lecciones | La primera versión leía `active()` en cada caso de uso, como decía el Issue. Los dos revisores notaron que eso agregaba una consulta a la base en cada jugada y un `await` entre la jugada y el guardado: el orden guardar → borrar de D-110 pasaba a depender de que la base respondiera en orden. Se cambió a `GameOwner`, y los casos de uso de la partida volvieron a su forma síncrona. Los *drivers* de pantalla que empiezan con un `StubStartGame` resuelven el dueño antes de abrir la pantalla |

### IA-229 · Aspectos de registro y métricas en la API (api #83, T-18) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code (CLI) con Claude Opus 5.5 (`claude-opus-5-5`) |
| Prompt | Literal: «@Dave• faltan la arquitectura buena de pruebas + aspectos en el lado de la API». La IA preguntó el alcance y los dos puntos abiertos de #83; @DavidCR20 eligió hacer los cuatro Issues (#83 a #86) en orden, el presupuesto de 500 ms configurable (D-247), el *correlation id* agregado por el adaptador (D-248) y abrir los PR para revisión, sin integrarlos |
| Resultado | **Capa 2:** puertos `ILogger` e `IMetrics`, `Redactor` (mismas reglas que el de la app), `LoggingAspect` y `MetricsAspect`. **Capa 3:** `NestLogger` y `LoggerMetrics`, `RequestContext` sobre `AsyncLocalStorage` y `RequestContextInterceptor`. **Capa 4:** `AspectsModule` global con `UseCaseAspects`, que envuelve los diez casos de uso en el orden de ARQ-03-API §4 (Cache → Metrics → Logging); `METRICS_BUDGET_MS`; producción sin nivel `debug` (`logLevelsFor`). `RegisterUser` y `Login` no registran su entrada (SEC-WEB-06). **Pruebas (D-231):** `AspectsTestApi`, `LogAdaptersTestApi`, `AspectWiringTestApi`, `UseCaseLogHttpTestApi`, `RecordingLogger` y `RecordingMetrics`. **Documentos:** ARQ-03-API §4, D-247 y D-248, `DEPLOY.md`, `.env.example`, el diagrama de clases y la trazabilidad de SEC-WEB-06. **En la app**, un PR de documentos copia D-247 y D-248 a su `DECISIONES.md`, anota el cierre en `PENDIENTES.md` y pasa T-18 a T-21 a @DavidCR20 en `PLAN-ENTREGA.md` |
| Modificaciones del equipo | @DanielHaro28 revisó el PR y pidió tres cambios, que se hicieron: `MetricsAspect` protege sus medidas como `LoggingAspect` protege sus líneas (una métrica que falla no cambia la respuesta ni el error; dos pruebas nuevas), el comentario de `LeaderboardModule` dice qué queda bajo caché y qué se mide, y `AspectsModule` exporta el único `CLOCK` de la API. Las pruebas las escribió la IA y falta la revisión de una persona (D-59) |
| Lecciones | Una revisión con los subagentes de arquitectura y seguridad, antes de abrir el PR, encontró que las expresiones regulares del `Redactor` tardaban segundos con un texto de 50 kB y que la redacción corría aunque producción no escribiera la línea: un solo `PUT /v1/me/progress` podía bloquear la API (SEC-API-04). Se corrigió con repeticiones acotadas, un tope de 512 caracteres por texto, redacción solo si la línea se escribe y una prueba de tiempo. También pidió una prueba de que cada caso de uso quede envuelto: sin ella, quitar un aspecto de un módulo no rompía nada |

### IA-230 · Elegir un nivel de Hexa Fit: base de la variante, estrellas en la selección y pantalla inicial (#38, HF-01) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 08-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | `/implement-story HF-01` con contexto extra (paráfrasis): es la primera historia de Hexa Fit y crea la base de la variante; tomar Hexa Sort como modelo y proponer la división en PR apilados; el nivel en el dominio, genérico en `C`; `HexaFitModule` con su mapper y su validador, siguiendo los comentarios de D-232; reutilizar la selección de niveles con las estrellas; al abrir un nivel, la figura vacía y la bandeja, sin interacción hasta HF-02; avisar si las pantallas de referencia no coinciden con el sistema de diseño o los DIS. Después: «Ok, opción A» |
| Resultado | Issue #38 en cinco PR apilados: nivel y `FitLevelBuilder`; `FitState`, el movimiento de colocar y `HexaFitFactory`; estrellas en `LevelSummary`, bajo cada nivel y en el chip de la selección; `FitLevelMapper`, `FitStateCodec` y `FitLevelValidator`, probados con E-HF-NIVEL y los 15 niveles; `HexaFitModule` y la pantalla inicial. D-240, DIS-30, trazabilidad y estrategia de pruebas |
| Modificaciones del equipo | dicpc eligió la opción A (la fábrica y el movimiento de colocar entran en HF-01, D-240) frente a una pantalla estática. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La variación de la línea recta de E-HF-NIVEL en `02-RN-NIVELES.md`, como está escrita, falla por solaparse y no por la forma: la prueba sigue `check_contracts.py` y el documento compartido queda por corregir. Los errores de la IA que se detectaron están en §4.2 |

### IA-233 · Colocar una pieza dentro de la figura de Hexa Fit arrastrándola (#39, HF-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story HF-02` con contexto extra (paráfrasis): dividir la historia en dos PR apilados (dominio y pantalla); dominio con estado, movimiento de colocar, reglas y fábrica con `ILevelBased`, `ITimed` e `IUndoable`; pantalla con bandeja desplazable, arrastre con vista previa reutilizando el de Hexa Lines y `CheckMoveUseCase` (D-138), pieza que vuelve a la bandeja si se suelta fuera o en un lugar inválido, y codec del estado. Después: «Un solo PR» |
| Resultado | Issue #39 en un solo PR de pantalla: `FitTray` con piezas arrastrables, `FitBoardTarget`, `fitPreviewOf`, `FitDragged`, `FitGameScreen` con vista previa, y `BoardDragContext` en `board/`, generalizado desde el de Hexa Lines. Siete pruebas nuevas de pantalla (RN-HF-30, RN-HF-34, RN-HF-61, E-HF-2) con el `HexaFitScreenDriver` ampliado; D-249 en `docs/DECISIONES.md` y la trazabilidad de RF-31 |
| Modificaciones del equipo | La IA vio que el dominio y el codec de HF-02 ya estaban en `main` por D-240 y que el PR de dominio quedaría casi vacío; propuso un solo PR (recomendado) o dos PR adelantando `ITimed` e `IUndoable`, que son de HF-06 y HF-05. dicpc eligió un solo PR. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El destino del arrastre del tamaño de la figura no recibía el dedo: la pieza va debajo del dedo y con celdas grandes el dedo queda fuera de la figura mientras la pieza está encima. Se vio porque las pruebas de vista previa fallaron y se midió dónde caía el dedo; el destino pasó a cubrir la pantalla. Lo mismo puede pasar en Hexa Lines con celdas grandes, y no se tocó aquí. Un reemplazo de texto de la IA no se aplicó por el formato del archivo y el fallo apareció solo al medir el destino |

### IA-234 · Rotar una pieza de la bandeja de Hexa Fit (#40, HF-03) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story HF-03` con contexto extra (paráfrasis): la historia dice que tocar una pieza la rota, pero el sistema de diseño dice doble toque o el botón «Rotar» de 48 dp, así que proponer opciones con una recomendación y esperar; en el dominio, rotar es un giro básico solo sobre una pieza de la bandeja, una rotación que deja la pieza igual es inválida y no entra al historial, rotar no suma movimientos pero sí entra al historial de deshacer; pruebas del paso 3 de E-HF-1 y de E-HEX-1; la animación respeta «Movimiento» y «Reducir movimiento». Después: «La última pieza tocada, puede haber un estado de selección visible» y «barra inferior», «Vamos con la Opción C como primera versión y después, si hay tiempo, agregamos el doble toque» y «Sí, adelante» |
| Resultado | Issue #40 en un solo PR. Dominio: `RotateFitPiece`, `FitPieceRotated` y su regla en `HexaFitRules`, con seis pruebas (`hexa_fit_rotate_test`). Pantalla: pieza seleccionada con borde, botón «Rotar» en la barra inferior (es y en), `FitTurn` con giro de 200 ms o fundido de 180 ms con «Reducir movimiento», y diez pruebas nuevas con el `HexaFitScreenDriver` ampliado. Documentos: una decisión nueva, un pendiente nuevo, el criterio de la historia corregido y la trazabilidad de RF-32 |
| Modificaciones del equipo | La IA propuso tres opciones (doble toque y botón; un toque; solo botón) y recomendó doble toque y botón. dicpc eligió solo el botón como primera versión y dejó el doble toque para después, y precisó que la selección es la última pieza tocada con un estado visible y que el botón va en la barra inferior. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La IA escribió en la decisión un detalle que el equipo no había elegido (qué rotación usa el botón); la revisión de arquitectura lo detectó y quedó como pendiente. Un reemplazo de varias líneas no se aplicó y solo se vio al contar las líneas cambiadas. El diseño no da una duración para rotar: se usó la de deslizar, y conviene confirmarla. La animación gira 60° fijos, correcto solo en hexágonos |

### IA-235 · Retirar o mover una pieza colocada en Hexa Fit (#41, HF-04) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story HF-04` con contexto extra (paráfrasis): dos movimientos nuevos en el dominio, retirar (devuelve la pieza a la bandeja con su orientación) y mover (misma orientación, sin contar como ocupadas las celdas de la propia pieza), los dos suman 1 movimiento y si mover es inválido la pieza se queda; en la pantalla, arrastrar una pieza colocada fuera de la figura la retira y dentro la mueve, con la vista previa de HF-02; una pieza colocada no se rota; una prueba por regla y por los casos borde de §12, con el ID de la regla en el `group`. Después: «Sí, opción A» |
| Resultado | Issue #41 en un solo PR. Dominio: `RemoveFitPiece`, `MoveFitPiece`, `FitPieceRemoved`, `FitPieceMoved` y sus reglas en `HexaFitRules`, con dos archivos de pruebas (`hexa_fit_remove_test`, `hexa_fit_move_test`) y la `HexaFitTestApi` ampliada. Pantalla: `FitPlacedPieces` (un destino de arrastre por celda cubierta, recortado a la forma de la celda), `FitDraggedPiece` compartido con la bandeja, `FitBoardTarget` que decide mover, retirar o colocar, y vista previa del movimiento; ocho pruebas nuevas con el `HexaFitScreenDriver` ampliado. Documentos: una decisión nueva (D-252) y la trazabilidad de RF-31 |
| Modificaciones del equipo | La IA planteó una decisión que no estaba en `DECISIONES.md`, de qué celda se agarra una pieza colocada, con dos opciones (el mismo agarre que la bandeja; la celda tocada bajo el dedo) y recomendó la primera. dicpc eligió «opción A». @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La IA tomó cuatro decisiones menores por su cuenta y las dejó escritas en D-252 para que el equipo las vea: mover a las mismas celdas se rechaza, `validMoves` solo lista colocaciones, mover suena como colocar y retirar no suena, y la pieza arrastrada no se atenúa en su sitio. Los `switch` sobre las clases selladas obligaron a cubrir los movimientos nuevos en la pantalla, el sonido y la vista previa. En esta máquina no hay Python: `check_ids.py` y `check_tables.py` quedan para el CI |

### IA-236 · Diálogo para importar progreso de invitado al iniciar sesión o registrarse (#61, API-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity, Gemini 4 Neon (High), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | `implementar la issue API-06 con el skill de /implement-story`; luego al consultar qué ocurre al tocar fuera de la hoja o pulsar Atrás: «opcion a y sigue» |
| Resultado | Issue #61: ampliación de `AccountState` (`GuestImportStep`, `guestImportFailure`, `askingGuestImport`, `importingGuestProgress`, `done`) y `AccountCubit` (`CheckGuestProgress` tras `Login`/`Register`, `importGuestProgress()`, `skipGuestImport()`). En la interfaz: `HexaSheetDialog` (`_GuestImportSheet`) en `AccountScreen` con claves en `AccountKeys`, cuatro textos en `app_es.arb` y `app_en.arb`, y cableado en `app_pages.dart` usando los casos de uso ya registrados en `get_it`. Pruebas nuevas escritas primero: 9 en `account_cubit_test.dart` (`AccountCubitTestApi`) y 8 en `account_screen_test.dart` (`AccountScreenDriver`) bajo `RF-73`, `RN-COM-83` y `RN-COM-88`. Actualización de `ARQ-03-APP-DETALLE.md` y `05-TRAZABILIDAD.md` |
| Modificaciones del equipo | El usuario eligió la opción A propuesta: tocar fuera de la hoja o pulsar Atrás del sistema mientras se pregunta equivale a «Ahora no» (deja intacto el progreso de invitado y cierra), mientras que durante la importación ambos botones, el fondo y Atrás quedan bloqueados. DanielHaro28 revisó las pruebas escritas por la IA sin cambios (D-59) |
| Lecciones | `architecture-reviewer` detectó una rama `Right` muerta en el antiguo `_after` de `AccountCubit` porque `_run` ya manejaba `Right` antes; se reemplazó por `_afterFailure(AppFailure)` |

### IA-237 · Aviso en pantalla de sesión vencida al sincronizar (#62, API-08) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity, Gemini 4 Neon (Medium) |
| Prompt | `implementar la issue API-08 con el skill de /implement-story` y aprobación del plan (`Dale`) |
| Resultado | Issue #62 (parte pendiente tras #248 y #249): `HexaSessionExpiredNotice` y `ComponentKeys.sessionExpiredNotice` en `app/lib/frameworks/ui/components/`, `sessionExpiredSyncNotice` en `app_es.arb` y `app_en.arb`, provisión de `SyncCubit` en `HexaBlockApp` y `main.dart`, `GameExits.toSignIn` y su cableado en `game_exits_wiring.dart`, y ubicación del aviso sin pausar la partida en `GamePage`, `HomeScreen` y `LevelSelectScreen`. Pruebas nuevas de componente y pantalla (`session_expired_notice_test.dart`, `session_expired_notice_driver.dart` y ampliación de `home_screen_driver.dart` y `home_screen_test.dart`, grupos `RN-COM-87` y `API-08`) y actualización de `docs/requirements/05-TRAZABILIDAD.md` (RF-63) |
| Modificaciones del equipo | El usuario revisó y aprobó el plan antes de implementar, y revisó las pruebas nuevas (D-59, `@DanielHaro28`) |
| Lecciones | En la primera prueba de semántica, `HexaTappable` expone también la acción `focus` además de `tap` y el *matcher* `matchesSemantics` falló hasta añadir `hasFocusAction: true`. En `SessionExpiredNoticeDriver` se usó inicialmente `SyncReport(sent: 1)` omitiendo `confirmed`, lo que falló al compilar y se corrigió con `SyncReport.nothingToSend` y `confirmed: 1` |

### IA-238 · Deshacer y rehacer sin límite en Hexa Fit (#42, HF-05) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story HF-05` con contexto extra (paráfrasis): el motor ya tiene deshacer y rehacer (`UndoHistory`, `IUndoable`); falta `RedoMoveUseCase` como pide ARQ-03 §3 (guarda después de restaurar, D-113) y envuelto por los aspectos; deshacer y rehacer no suman ni restan movimientos (RN-HF-61, `carryOver`, D-109); un movimiento nuevo tras deshacer descarta el rehacer (RN-HF-82); tras la victoria no se deshace (RN-COM-63); en la pantalla, los botones Deshacer y Rehacer en la bandeja de Fit, con la insignia que cuenta los pasos y no es un límite (DIS-16), cada uno desactivado sin pasos; pruebas de E-HF-3 y de los pasos 1 y 2 de E-HF-1 |
| Resultado | Issue #42 en un solo PR. Motor: `IUndoable.undoSteps` y su implementación en `UndoHistory`. Caso de uso: `RedoMoveUseCase` con `nothingToRedo`. Variante: `HexaFitFactory` con `UndoHistory` sin límite, con rehacer, con `carryOver` de `moves` y con el historial guardado al continuar. App: `GameCubit.redo()`, `canRedo` y `undoSteps` en `GameReady`, aspecto `Redo` en `GameWiring`, botones Deshacer, Rehacer y Rotar en la barra inferior de Fit, ícono `redo`, textos en es y en. Pruebas: `hexa_fit_undo_test`, `redo_move_use_case_test`, ampliaciones de `undo_history_test`, `game_cubit_test` y `fit_game_screen_test`, con los dobles y Mothers ampliados (`twoSinglesAndADomino`). D-253 y la trazabilidad de RF-33 |
| Modificaciones del equipo | La IA planteó una decisión que no estaba en `DECISIONES.md`, de dónde sale el número de la insignia (agregar `undoSteps` al contrato, o leer el tamaño del `snapshot()`), con el ícono de Rehacer como segundo punto, y recomendó la primera opción. dicpc aprobó el plan con «Sí, adelante». @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: confirmar con quien diseñó el ícono de Rehacer (espejo del de Deshacer) |
| Lecciones | E-HF-3 no se puede probar con el nivel E-HF-NIVEL (colocar B gana el nivel y la victoria bloquea el deshacer) ni con `threeSingles` (girar una pieza de una celda se rechaza, D-114), así que la IA agregó un nivel de prueba, `twoSinglesAndADomino`. El `architecture-reviewer` no encontró bloqueantes; se aplicaron dos sugerencias (el comentario de `RedoMoveUseCase` y una regla de fase compartida en el `GameCubit`). Quedan para el equipo: una función de fábrica para los `emit(GameReady(...))` repetidos del cubit, y si `GamePage` debe ofrecer un botón de rehacer genérico. En esta máquina `python3` no existe: se usó `python` |

### IA-239 · Completar el nivel y ganar estrellas en Hexa Fit (#43, HF-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story HF-06` con contexto extra (paráfrasis): la figura cubierta es la victoria y no hay derrota; tres estrellas independientes (completar, movimientos ≤ `m`, tiempo activo ≤ `t`); el tiempo corre desde que carga el nivel y se detiene en la pausa; al ganar, guardar estrellas, tiempo y movimientos con `SaveProgressUseCase`; agregar a la hoja de victoria la parte de Fit según `victoria-fit` y `victoria-fit-ultimo`; comprobar la pausa de Fit y decir si falta algo; al terminar, jugar los 15 niveles en el emulador. Después: «Sí, apruebo» y «Sí, redondéalo» |
| Resultado | Issue #43 en dos PR apilados (D-137). Variante: `FitStars` y `ActiveTimer` en `HexaFitFactory`, con `hexa_fit_stars_test` y el grupo E-HF-4 en `fit_best_attempt_test`. App: `LevelProgressUseCases.resultOf` recibe el tiempo activo, `GameReady.bestAttempt`, el cronómetro en pantalla (`FitClock`), la hoja de victoria (`fit_endings.dart`) con textos en es y en, y pruebas de pantalla con el `HexaFitScreenDriver` ampliado. Documentos: D-254, D-255 y la trazabilidad de RF-34. Con un script temporal, que no se sube, se ganaron los 15 niveles en un emulador de Android usando la solución de referencia de cada uno |
| Modificaciones del equipo | La IA propuso el plan en dos PR y dos textos que el diseño no define (faltó la estrella de movimientos; faltaron las dos), y dicpc los aprobó. La IA mostró que con 40,5 s y un límite de 40 s la victoria decía «0:40» sin dar la estrella, y recomendó redondear hacia arriba sin cambiar la regla; dicpc lo aceptó (D-255). @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: jugar los niveles a mano para R-05 (#78): el script comprueba que se pueden ganar, no si convencen |
| Lecciones | Avisar a la pantalla después de guardar, sin los eventos del movimiento, podía saltarse la animación de la cascada de Hexa Sort: lo detectó una prueba de Sort que ya existía. El `architecture-reviewer` no encontró bloqueantes. Queda para el equipo: si falla el guardado, la hoja de victoria no lo dice, y ya pasaba con todas las variantes. En esta máquina Gradle solo compiló al cambiar la carpeta temporal de Java (`jdk.net.unixdomain.tmpdir`) |

### IA-240 · Motor de animaciones continuas, Hexa Merge, Hexa Lines, Hexa Fit y pulido de `GamePage` (#295) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity con Gemini 4 Neon (Medium) y subagente `architecture-reviewer` |
| Prompt | Literal: «implementar la issue #295 (animaciones continuas) con el skill de /implement-story». Tras el plan y la propuesta de PRs apilados (D-137) frente a PR único: «B, ok» |
| Resultado | Issue #295 (rama `feat/t-26-continuous-animations`, un solo PR, íntegramente en capa 4). Infraestructura genérica (`app/lib/frameworks/theme/`, `ui/board/`, `ui/game/`, sin mencionar variantes — RNF-03): tokens en `AppMotion` y `AppSizes` (D-66); `BoardGeometry` con `polygonOf`, `verticalScale` sincronizado con `cellAt` y `sortedByDepth` (Z-order ascendente por `dy`, agnóstico a la figura — RNF-04); `BoardView` y `CellsPainter` con `hiddenCells`, Z-order y capa `overlayPainter`; `MoveTimeline`, `TimelineCue`, `MoveOverlay` y evolución de `MoveAnimation` (líneas de tiempo continuas con `previousBoard`, bloqueo `playing: true` D-190, hitos `onShown` D-166 y `MediaQuery.disableAnimations` → `AppMotion.reducedFade`) manteniendo `framesOf` intacto para Hexa Sort; conteo animado con bump de escala en marcadores y entrada suave de sheets de victoria/derrota en `GamePage`. Variantes: `MergeMoveTimeline` + `MergeAnimationPainter` (fases deslizamiento, pop `1.0 -> 1.18 -> 1.0` + destello, spawn) y micro-empuje en swipe bloqueado (`MergeGameScreen`); `LinesMoveTimeline` + `LinesAnimationPainter` (pop de colocación, ola escalonada con brillo y racha `streak > 1`) y entrada escalonada al rellenar `LinesTray`; `FitMoveTimeline` + `FitAnimationPainter` (snap con rebote y onda de brillo al completar la figura antes del sheet de victoria). Pruebas: unitarias puras con Object Mothers (`merge_move_timeline_test`, `lines_move_timeline_test`, `fit_move_timeline_test`, `board_geometry_test`) y widget tests con Testing APIs (`board_view_test`, `move_animation_timeline_test`). `check_architecture.dart`, `dart analyze` y las 1182 pruebas de `app/` en verde |
| Modificaciones del equipo | El usuario eligió la opción B (un solo PR en lugar de PRs apilados) y aprobó el plan. @DanielHaro28 revisó las pruebas escritas por la IA y las aprobó sin cambios (D-59) |
| Lecciones | (1) El `architecture-reviewer` marcó como bloqueante que separar `timelineOf` y `overlayPainterOf` en `GamePage` obligaba a cada variante a hacer un `switch` por tipo concreto sobre `MoveTimeline` (no `sealed`); se sustituyó por `MoveOverlay` capturando el subtipo en el closure, sin castings. (2) También señaló operadores `!` evitables (`lerpDouble(...)!`, `builtChild!`, `projections[cell]!`), instanciación de `CellPainter` en cada frame y `shouldRepaint` incompleto; todo se corrigió en la misma rama. (3) Al actualizar `main`, `app_en.arb`/`app_es.arb` trajeron claves nuevas que requirieron correr `flutter gen-l10n` antes de las pruebas |

### IA-242 · El presentador de la clasificación (#30, NAV-07, parte 1 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story NAV-07` con contexto extra (paráfrasis): la lógica y la caché sin conexión ya están en `main` y se usan sin rehacerlas; faltan la pantalla, el `LeaderboardCubit` y cómo se llega; proponer cómo cerrar D-154 antes de tocar la pantalla de inicio; seguir las pantallas `clasificacion*`; una prueba de widget por cada estado y por cada tipo de fila. Después: «Sí, adelante» |
| Resultado | Primer PR de dos apilados (D-137): `LeaderboardCubit` y `LeaderboardState`, con `leaderboard_cubit_test` y `LeaderboardCubitTestApi`, y la trazabilidad de RF-74 |
| Modificaciones del equipo | La IA propuso el plan en dos PR y cerrar D-154 agregando en Inicio solo el botón de Clasificación, y dicpc lo aprobó. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El primer estado guardaba solo los identificadores de los niveles, y el selector necesita el número de cada uno: lo señaló el `architecture-reviewer`, junto con una respuesta atrasada sin prueba. Se corrigieron las dos cosas. No encontró bloqueantes |

### IA-243 · Corrección de hallazgos de revisión técnica del aviso de sesión vencida (API-08) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity (Google) con Gemini 4 Neon (Medium) |
| Prompt | «Tengo esas observaciones, ve si son reales y corrigue» (sobre la revisión técnica del PR #297) |
| Resultado | Issue #62 (PR #297): `RegisterUseCase` envuelto con `PullAfterLogin` para limpiar `SyncNeedsSignIn` al crear cuenta, `SyncCubit` preserva `SyncNeedsSignIn` ante `SessionFailure(expired: false)` tras un 401, `GamePage` pausa la partida al tocar el aviso, `_LevelGameExitsState.toSignIn` verifica `_leaving`, `AppNavigator.pushIfCurrent` centraliza la guarda, `LevelSelectScreen` recarga niveles al volver, separado el banner puro `HexaNoticeBanner` (48 dp, superficie única) en `components/` del conector `SessionExpiredNotice` en `ui/sync/` con `buildWhen` y `switch` exhaustivo, más la prueba `SEC-MOB-04` (`should_clear_token_and_navigate_to_login_when_api_returns_401`) y pruebas de `SyncCubit` y `SessionExpiredNotice` |
| Modificaciones del equipo | Revisión de las observaciones con verificación previa en código y pruebas antes de corregir. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Cuando un `401` limpia la sesión en `ISessionStore`, el siguiente `sync()` lee `session == null` (`expired: false`): si `SyncCubit` no preserva `SyncNeedsSignIn`, oculta el aviso prematuramente |

### IA-244 · Corrección de hallazgos de revisión técnica de animaciones continuas (#295) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity (Google) con Gemini 4 Neon (Medium) |
| Prompt | «Tengo esas observaciones, ve si son reales y corrigue» (sobre la revisión técnica del PR #302) |
| Resultado | Issue #295 (PR #302): eliminada la fuga de `CurvedAnimation` en `_AnimatedSheetEntranceState`, bloqueada la entrada del jugador durante `playing` (`IgnorePointer` en tablero, bandeja y acciones + `!playing && canUndo` en Deshacer), agregado flush de `_pending` al interrumpirse por un nuevo movimiento y cancelación al cambiar `board` con `events` idénticos (`const []`), ordenamiento defensivo de `cues` por `at`, `_TrackedMoveAnimation` en `GamePage` para recuperar el color de la pieza colocada desde `previousState` en `LinesMoveTimeline` cuando se borra entera en el mismo turno, `==`/`hashCode`, validación `isFinite` y caché de `sortedByDepth` en `BoardGeometry`, reemplazo de `Color.fromRGBO` literales por color de tema y caché de proyecciones en `FitAnimationPainter`, guardas `t >= 1`, soporte de `FitPieceMoved` y pruebas nuevas |
| Modificaciones del equipo | Revisión de las observaciones con verificación previa en código y pruebas antes de corregir. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | `identical(oldWidget.events, widget.events)` con `const []` canonizado en Dart ocultaba cambios posteriores de `board` (como `undo`/`restart`), y crear `CurvedAnimation` dentro de `build()` acumula listeners en el `AnimationController` |

### IA-241 · Hexa Sort: pilas 3D en tablero inclinado y transferencia con volteo Flip 3D (#296) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity con Gemini 4 Neon (Medium) y subagente `architecture-reviewer` |
| Prompt | Literal: «implementar la issue #296 con el skill de /implement-story». Tras el plan: «Ok dale» |
| Resultado | Issue #296 (rama apilada `feat/t-27-sort-3d-flip` sobre la rama de animaciones continuas, capa 4, agnóstico a la figura — RNF-04). Tema y tablero genérico: tokens 3D/animación en `AppSizes` y `AppMotion` (D-66), interfaz opcional `PolygonCellPainter` en `cell_painter.dart` y `cells_painter.dart`, y `verticalScale` en `ShapeView`. Hexa Sort: `SortDiscPainter` (disco 3D extruido sobre N vértices de `BoardGeometry.polygonOf`, cara lateral ~18 % más oscura, highlight, sombra y compresión suave de pilas altas), `SortCellPainter` (renderizado completo de `ColorStack.tiles` y lectura de `HexaColors.of(context)` eliminando el `TODO` de `crema`), `SortMoveTimeline` (reemplaza `SortTransferFrames`, lógica pura sin `Canvas` ni reglas con `StackPlaced`, `StackTransferred` escalonado con alturas Z reales y volteo 180°, `GoalCompleted` con elevación/destello/encogimiento y `cues` D-166) y `SortAnimationPainter`, activados en `SortGameScreen` y `SortTray`. Pruebas: unitarias puras (`sort_move_timeline_test`, `sort_disc_painter_test`), actualización de `HexaSortScreenDriver` (`_tapAt` con `verticalScale`) y widget tests en `hexa_sort_game_test` (cascada continua y `MediaQuery.disableAnimations` → `AppMotion.reducedFade`). Registro de la decisión visual en `docs/DECISIONES.md` |
| Modificaciones del equipo | El usuario aprobó el plan sin cambios. @DanielHaro28 revisó y aprobó las pruebas escritas por la IA (D-59) |
| Lecciones | (1) `HexaSortScreenDriver._tapAt` necesitó recibir `verticalScale` en `BoardGeometry.fit` para que el hit-testing de los widget tests coincidiera con el tablero inclinado. (2) En la cascada continua (`SortMoveTimeline`), cada ficha sale de su celda de origen al despegar y aparece en el destino al aterrizar, por lo que las aserciones de secuencia en `RN-HS-45` y `RN-HS-50` se ajustaron para reflejar ese orden real. (3) El `architecture-reviewer` no encontró bloqueantes y señaló tres mejoras menores (eliminar `!` en `boardsAfter` y `Offset.lerp`, extraer `AppSizes.sortShadowOpacity` y quitar un `if` muerto), todas aplicadas antes del commit |

### IA-245 · Corrección de hallazgos de revisión técnica de Hexa Sort 3D y Flip 3D (#296) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Antigravity (Google) con Gemini 4 Neon (Medium) |
| Prompt | «Tengo esas observaciones, ve si son reales y corrigue» (sobre la revisión técnica del PR #304) |
| Resultado | Issue #296 (PR #304): unificado `CellPainter` como clase abstracta con `paintPolygon` por defecto eliminando `PolygonCellPainter` y el downcast en `CellsPainter`, inyectado `CellPainter<ColorStack>` en `SortAnimationPainter`, corregido el eje del Flip 3D proyectando vértices en Dart antes de extruir en pantalla y usando `toPolygon` tras el punto medio, separadas las pasadas de sombras y discos ordenados por profundidad en `_paintFlying`, envuelto `_paintClearingGoal` en un único `saveLayer`, optimizados `SortDiscPainter` (caché de `darken`, culling de aristas traseras en un único `Path`, reutilización de `Paint`) y `SortCellPainter` (`canvas.translate`, caché de `TextPainter`, centrado por centroide), memoizado `_TransferPhase.boardAt`, agregadas guardas `t >= 1.0`, validación de `previousBoard` y `switch` exhaustivo en `SortMoveTimeline`, eliminado token muerto `AppMotion.sortLandingBounce`, añadido margen superior en `SortTray` y verificación real de píxeles en `sort_disc_painter_test.dart` |
| Modificaciones del equipo | Revisión de las observaciones con verificación previa en código y pruebas antes de corregir. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Escalar `Canvas` no uniformemente (`scale(1, flipScaleY)`) alrededor de `SortDiscPainter.paintDisc` cizallaba la extrusión vertical `(0, +thickness)`; proyectar los vértices en Dart mantiene la extrusión ortogonal |

### IA-246 · La pantalla de la clasificación y cómo se llega a ella (#30, NAV-07, parte 2 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | El de IA-242 (`/implement-story NAV-07`): pantallas `clasificacion*`, filas con LeaderboardRow, selector de nivel con ChoiceChips, la figura en el título, «Todos los niveles» primero, el puesto propio, sin conexión, sin sesión y una prueba de widget por cada estado y tipo de fila. Después: «Sí, adelante» |
| Resultado | Segundo PR apilado: `LeaderboardScreen` con podio, `HexaLeaderboardRow`, `LeaderboardRoute`, el botón «Clasificación» en Inicio con un icono `trophy` nuevo, textos en es y en, `leaderboard_screen_test` con `LeaderboardScreenDriver`, D-154 en `DECISIONES.md` y la trazabilidad de RF-74. La IA comparó capturas de la pantalla con el diseño |
| Modificaciones del equipo | dicpc eligió cerrar D-154 solo con el botón de Clasificación, como recomendó la IA, sin el icono de cuenta del prototipo. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: probar la pantalla en un teléfono contra la API |
| Lecciones | Las filas con resultados largos se salían por la derecha: lo detectaron las pruebas de widget, y ahora el resultado se encoge. El `architecture-reviewer` no encontró bloqueantes; se corrigieron el formato del tiempo, que vivía en la carpeta de Hexa Fit, dos casos sin prueba y dos documentos. Queda pendiente que el driver reutilice los dobles compartidos del ranking |

### IA-247 · Corrección de hallazgos de revisión técnica del diálogo de importación de invitado (API-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |

| Herramienta | Antigravity (Google) con Gemini 4 Neon (Medium) |
| Prompt | «Tengo esas observaciones, ve si son reales y corrigue» (sobre la revisión técnica del PR #294) |
| Resultado | Issue #61 (PR #294): unificado `PopScope` en `AccountScreen` para enrutar Atrás en `asking` por `skipGuestImport()` y evitar el doble `finishAutofillContext()`, bloqueado el foco por teclado detrás de `_GuestImportSheet` con `ExcludeFocus`, desacoplado `_GuestImportSheet` de `AccountCubit`, limpiados 3 helpers sin uso y envuelto `_progress.save` en `unawaited`, agregado `succeedSaves()` en `FakeProgressRepository` y 5 pruebas nuevas en `account_cubit_test.dart` y `account_screen_test.dart` (67/67 pasando) |
| Modificaciones del equipo | Revisión de las observaciones con verificación previa en código y pruebas antes de corregir. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | `BlockSemantics` y el scrim bloquean lectores de pantalla y toques, pero no la navegación por teclado (`Focus`), por lo que hace falta `ExcludeFocus` detrás de las hojas modales |

### IA-248 · Consultar cómo se juega: pantalla «Cómo jugar» desde la partida y la pausa (#28, NAV-05) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 09-12-2026 |

| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | `/implement-story NAV-05` con contexto extra (paráfrasis): el «?» no hace nada y el prototipo no tiene la pantalla; proponer 2 opciones con los componentes del sistema y esperar respuesta; el resumen de reglas, victoria y derrota sale de `02-RN-*.md` y va en los ARB es y en, corto y sin inventar reglas; se abre desde el «?» de cada partida y desde la pausa; cada módulo de variante aporta su texto, sin un `switch` por variante; prueba de widget para abrir y cerrar desde la partida y la pausa en es y en. Después: «Mejor opción B» |
| Resultado | `HowToPlayScreen`, `HowToPlay` en cada `VariantModule`, el «?» en la barra de la partida y en la pausa, textos en es y en, `how_to_play_test` con `HowToPlayDriver`, D-257 y los documentos de la historia, la trazabilidad, el diseño y la extensibilidad |
| Modificaciones del equipo | La IA propuso una hoja inferior (recomendada) o una pantalla completa, y dicpc eligió la pantalla completa. La IA recomendó además no abrirla desde la tarjeta del inicio, que el diseño no incluye; dicpc no lo objetó y quedó fuera (D-257). @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: probar la pantalla en un teléfono |
| Lecciones | El contexto daba por puesto el «?» en la barra, pero las partidas usan su propia barra y no lo tenían: la IA lo comprobó en el código antes de proponer. Una prueba buscaba «star» y también encontraba «Restart»: falló al correrla. El `architecture-reviewer` no encontró bloqueantes; señaló que el «?» de la barra, estando en pausa, habría reanudado la partida al volver, y que las cantidades de las reglas estaban escritas a mano en los textos. Se corrigieron las dos cosas |

### IA-250 · Huecos de la pantalla de juego: reinicio que no empieza, récord ilegible y miles (#263) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Toma los issues sin asignar» (#263 entre ellos), con las dos decisiones elegidas por @DavidCR20: texto propio para el reinicio fallido (D-259) y récord neutro con el marcador oculto (D-258) |
| Resultado | `GameCubit.restart` responde si la partida nueva empezó y la hoja de pausa muestra «No pudimos empezar de nuevo. Sigues en esta partida.» (D-259). `GameReady.recordKnown`: con el récord ilegible el marcador se oculta, salir dice solo el puntaje, no sale «¡Nuevo récord!» y la derrota de Lines y Merge no nombra el récord (D-258). Puntajes y récords con separador de miles (`scoreText`) en marcadores, hojas y textos. 4 textos nuevos en es y en, `FakeProgressRepository.failLoads()`, 6 pruebas nuevas y 14 actualizadas al formato con miles (1287/1287 pasando). D-259 y D-258 en `DECISIONES.md`, RN-HL-71, RN-HM-70 y la trazabilidad |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Un récord que no se pudo leer no es un récord de 0: tratarlo así hacía prometer récords falsos. Los IDs `IA-*` son comunes a los dos repos: hay que buscar el siguiente libre en los dos `main` y en los PR abiertos |

### IA-251 · El récord del nivel en la victoria de Hexa Sort (#261, DIS-09) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Toma los issues sin asignar» (#261 entre ellos) |
| Resultado | La hoja de victoria de Hexa Sort agrega la nota «Récord del nivel: N mov. · puntaje» / «Level best: N moves · score» con el `bestAttempt` que `GameCubit` ya lee al guardar el nivel (HF-06), sin tocar el presentador ni `GamePage` (D-227). La primera vez muestra el intento recién guardado; si no se pudo guardar, no hay nota. Texto nuevo en es y en, `SortKeys.victoryBest`, paso `givenTheLevelWasCompletedIn` del driver y 2 pruebas (group RN-HS-71) |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Lo que el Issue esperaba del presentador ya había llegado con HF-06: leer el código antes de planear evitó cambiar `GameCubit` |

### IA-252 · Login, registro y ranking con un token vencido (api #88, H-09) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Toma los issues sin asignar» (api #88 entre ellos) |
| Resultado | 4 pruebas e2e: con un token vencido o con la firma alterada, `POST /v1/auth/login` responde 200 y `POST /v1/auth/register` 201, como sin cabecera (las versiones de la app anteriores a hexablock-app#287 lo mandan, D-237). `AccountHttpTestApi` manda en sus `POST` la cabecera `Authorization` de la prueba. El contrato dice en `getLeaderboard` que un token inválido o vencido se ignora, sin `me` y sin 401 (SEC-MOB-04), copiado a la app (`/paired-change`). La API no cambia |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Lo que un cliente viejo manda también es parte del contrato: una ruta pública debe ignorar un token que ya no sirve |

### IA-259 · Módulos de poderes, miel, tienda y modificadores — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`), con dos subagentes para la arquitectura y los requisitos |
| Prompt | Paráfrasis fiel de @DavidCR20: «Monta el prototipo en el repo y crea los módulos de todo esto (economía, tienda, poderes, modificadores, el quinto juego), súper detallados, guiándote por cómo están escritas las reglas, la arquitectura y las capas, para que sirvan de instrucción a los agentes y al equipo. Completa los documentos que ya existen. Todo está aprobado menos el quinto juego, que queda abierto para que Daniel y Diana opinen. Haz un README con el plan y divide los issues entre los tres» |
| Resultado | Reglas nuevas `02-RN-ECONOMIA`, `02-RN-TIENDA` (compartidas), `02-RN-PODERES`, `02-RN-MODIFICADORES` y el §14/§15 de cada variante, con ejemplos verificados con `tools/reference-sim/`; D-262 a D-271 cerradas y D-272, D-273 abiertas; ARQ-00 a ARQ-04, `EXTENSIBILITY.md` §5 a §8, requisitos, historias y trazabilidad; plan, quinto juego y prototipo en `docs/plan/poderes-y-miel/`; `.claude/rules/powers-economy.md`. En la API, ECO-03, ECO-04 y pruebas pendientes (`it.todo`) para los ejemplos compartidos |
| Modificaciones del equipo | @DavidCR20 decidió en la sesión: la cartera vive en el servidor (no solo en el teléfono, para no perderla al cambiar de teléfono), el servidor calcula la miel ganada, una partida con poderes no cuenta para el ranking, todo antes del 14-12, y Derretir en vez de la Pista de Fit, porque la Pista mostraba la solución (RN-HF-13). Falta la revisión de @DanielHaro28 y @dicpc |
| Lecciones | Los poderes «sin efecto en el tablero» (Ojo, Reloj) chocaban con «un poder es un movimiento con historial»: se resolvió con RN-POD-03 y `PowerSpec.changesBoard`. El CI de la API exige una prueba por ejemplo compartido, así que los ejemplos nuevos necesitan `it.todo` hasta su Issue |

### IA-260 · ECO-01 (1/2): tipos y puertos de la miel en la capa 2 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`), con un subagente (Sonnet) como revisor de arquitectura |
| Prompt | Paráfrasis fiel de @DavidCR20: «Arranca con el primer PR de ECO-01 (tipos y puertos de la miel). Procede con lo recomendado siempre que no rompa nada, no afecte el funcionamiento de la app, respete las reglas del repo y no deje deuda técnica: respeta la arquitectura y construye capa por capa» |
| Resultado | ECO-01 (#316), PR 1 de 2, solo capa 2: `EconomyConfig` (`LevelReward`, `RecordReward`, logros), `RewardPolicy` → `Earnings`, `ShopCatalog` y `ShopItem`, `SpendEntry`, `Wallet` y `WalletSnapshot`; puertos `ISpendLedgerRepository`, `IWalletSnapshotRepository`, `IEconomyConfig` e `IShopCatalog`. Mothers `EconomyMother`, `ShopMother` y `SpendEntryMother`, y `LevelMother` con su sección `variant`. Pruebas de E-ECO-1, 2, 4 y 5 y de las reglas que no cubren (RN-ECO-11, 14, 20 a 22, 31, 32, RN-TND-02, 03, RN-POD-10, 11, D-274). Decisión D-274 en los dos repos; ARQ-03, ESTRATEGIA-PRUEBAS §5.1 y trazabilidad al día |
| Modificaciones del equipo | @DavidCR20 eligió la opción A de D-274 (la configuración nombra el campo del nivel, `goals` en Sort) frente a una función por variante o cambiar la tabla de D-262. @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El plan no había visto que el progreso guardado no sabe cuántas metas tiene un nivel de Sort: apareció al leer `LevelAttempt` antes de programar, y se decidió (D-274) en vez de improvisar. La IA escribió el código antes que las pruebas, al revés de `/implement-story`: se compensó rompiendo el código a propósito (tres mutaciones) para comprobar que las pruebas fallan por la razón esperada. El revisor de arquitectura pidió renombrar el resultado a `Earnings` (se confundía con la configuración), sacar un nombre de variante de un comentario de la capa 2 y probar `WalletSnapshot` |

### IA-261 · Elegir la figura de las celdas en Ajustes (#31, NAV-08) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | `/implement-story NAV-08` con contexto extra (paráfrasis): usar como referencia las pantallas Ajustes y AjustesFigura (bloqueada) y su prototipo, avisando si no coincide con el sistema de diseño o los DIS; el selector usa ChoiceChips; mientras solo exista la topología hexagonal la sección queda oculta (DIS-07, D-26); implementar y probar el bloqueo con partida en curso (RN-TOP-31) y la tarjeta «No disponible con esta figura» (RN-TOP-34), y que la sección aparezca solo con más de una figura en el registro. Después: «Sí, con la A» |
| Resultado | Issue #31: la figura en `Settings` y en las preferencias, `GetCellShapeUseCase`, el bloqueo en `UpdateSettingsUseCase`, `savedShapeOf` en las partidas guardadas, `ActiveCellShape` en lugar de la figura fija en Inicio, partidas, niveles y clasificación, la sección de Ajustes, la tarjeta no disponible, textos en es y en, pruebas, D-275 y los documentos de reglas, arquitectura, extensibilidad y trazabilidad |
| Modificaciones del equipo | La IA encontró que la figura se guarda por dispositivo y las partidas por perfil, así que una partida podía quedar escondida con Ajustes bloqueado, y propuso tres opciones. dicpc eligió la A, la recomendada: mientras haya una partida guardada, la app juega con su figura (D-275). @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La IA nombró los triángulos `triangle` cuando el id del contrato es `tri`, y las pruebas no lo vieron porque solo probaban cuadrados: lo encontró el `architecture-reviewer`. La sección no se puede probar a mano todavía, porque la app solo registra hexágonos: se comprueba con una segunda figura simulada en las pruebas |

### IA-262 · ECO-01 (2/3): archivos de economía y tienda, y la miel en Drift — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | ECO-01 (#316), PR 2 de 3: `app/assets/economy/economy.json` y `app/assets/shop/catalog.json` con las tablas de RN-ECO-11, 14, RN-POD-10, RN-PODERES §5 y el catálogo inicial de RN-TND; `EconomyConfigMapper`, `ShopCatalogMapper`, `AssetEconomyConfig` y `AssetShopCatalog`; Drift versión 3 con `spend_entries` y `wallet_snapshot`, su migración y `DriftSpendLedgerRepository` y `DriftWalletSnapshotRepository`. Pruebas con `EconomyFilesTestApi` (los archivos reales, E-ECO-1 con el `economy.json` que viaja) y `WalletStorageTestApi` (Drift en memoria), y la migración desde la versión 2. Corrige el ejemplo compartido E-ECO-2 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). ⚠️ completar: revisión de la corrección de E-ECO-2 |
| Lecciones | Probar E-ECO-1 con la configuración real mostró que el récord de 12 850 en Lines también regala una Bomba (RN-ECO-14), y que E-ECO-2 usaba con ese perfil una Bomba «pagando su precio», cuando RN-POD-11 gasta primero el inventario. Se corrigió el ejemplo sin cambiar sus números (dos Bombas: la del regalo y una pagada). La historia pasó de 2 a 3 PR para que cada uno se pueda revisar (D-137) |

### IA-263 · ECO-01 (3/3): `GetWalletUseCase` y el contador de tarros

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | ECO-01 (#316), PR 3 de 3: `GetWalletUseCase` (capa 2: la miel ganada mayor entre la del servidor y la del dispositivo, RN-ECO-31), `WalletCubit` (capa 3) y el contador de tarros en Inicio (`HexaJarCounter`, ícono `jar`, textos en es y en, aviso de saldo negativo de RN-ECO-41), registrados en la raíz de composición. Dobles `FakeSpendLedgerRepository`, `FakeWalletSnapshotRepository`, `FakeEconomyConfig` y `FakeShopCatalog`, con `WalletTestApi` y `WalletCubitTestApi`. `groupedNumber` ahora agrupa los negativos |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El revisor de arquitectura no encontró bloqueos; se aplicaron sus sugerencias (la regla del saldo negativo en un solo lugar, la primera lectura del contador en la pantalla y no al armar la página, una Mother para la cartera del servidor). Queda para ECO-02 decidir si el inventario que manda el servidor sirve de piso, porque hoy el inventario sale del historial unido y de los regalos del progreso del dispositivo |

### IA-264 · HM-07 (1/2): los modificadores de Hexa Merge en las reglas

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | HM-07 (#326), PR 1 de 2: la piedra, la ficha dormida y la flor ×2 en el estado y en las reglas de Hexa Merge (RN-HM-100 a 103), con sus eventos; `SlideMergeResolver` parte las líneas en las celdas fijas; `MergeModifiers` en la configuración y en `MergeConfigMapper`; `MergeStateCodec` versión 2. Pruebas de E-HM-9, E-HM-10, RN-HM-101 a 103, RN-MOD-03 y 04. D-276 (dónde aparecen la piedra y la flor) |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). El equipo cerró D-276 el 10-12 |
| Lecciones | La regla decía «celda vacía» y una piedra podía tapar la flor para siempre: se precisó con D-276, con la opción recomendada. El umbral de la piedra dice «desde que aparece por primera vez una ficha ≥ 256»: el estado guarda la ficha más grande que tuvo la partida, porque un poder (el Martillo) podrá romper esa ficha. Los modificadores no se encienden en `hexa-merge.json` hasta el PR 2, que los dibuja: así la app nunca tiene una piedra invisible |

### IA-265 · ECO-03 (1/2): el dominio de la cartera en la API y su contrato — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`, con un subagente para el port a TypeScript) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | hexablock-api #103, PR 1 de 2: módulo `wallet` (dominio): `rewardOf` (port de `RewardPolicy`), `Wallet.of`, `validateSpends` (RN-ECO-33, RN-TND-03, 04, 12, 13) y los lectores de `economy.json` y `catalog.json`, copiados en `prisma/seed/`. Pruebas de E-ECO-1 a 5 y E-TND-1 a 3 (se borró `pending-examples.spec.ts`). Contrato: `GET /v1/me/wallet` y `POST /v1/me/wallet/spends` con `wallet.schema.json` y sus ejemplos. En la app, la copia del contrato y `check_shared.py` compara también las copias de la economía y del catálogo. D-277 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). El equipo cerró D-277 el 10-12. ⚠️ completar: la revisión del contrato de la cartera por otra área (D-62), porque hexablock-api#108 se integró sin una revisión registrada |
| Lecciones | El port se comparó línea a línea con el `RewardPolicy` de Dart: los mismos casos, el mismo orden de logros y el mismo error si la configuración no coincide con el progreso. Al validar los gastos se encontró que 02-RN-TIENDA decía que la compra de un artículo desconocido «queda pendiente» y RN-ECO-33 que se rechaza: D-277 deja una sola respuesta. El requisito de validación de gastos decía que el servidor valida con el saldo, y RN-ECO-32 dice que no: se corrigió la frase |

### IA-267 · HM-07 (2/2): los modificadores de Hexa Merge en la pantalla

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | HM-07 (#326), PR 2 de 2: `MergeModifiersLayer` dibuja sobre el tablero la piedra, la marca de la ficha dormida y la flor con los íconos del prototipo (`app/assets/modifiers/`), sin tomar toques ni leerse en voz alta; `MergeModifiersStatus` es la línea bajo los marcadores que los nombra (aviso y lectura accesible, RN-MOD-04), con plurales en es y en; `hexa-merge.json` enciende los modificadores con los valores de RN-HM-100 a 103 y «Cómo jugar» los explica. Pruebas de pantalla con `HexaMergeScreenDriver` (E-HM-9, E-HM-10, RN-HM-100, 102, RN-MOD-04) |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). ⚠️ completar: revisión del diseño de los íconos |
| Lecciones | Dos mutaciones (no dibujar las piedras, no nombrar la flor) hicieron fallar una prueba cada una. Los modificadores se encendieron recién con la pantalla, para que la app nunca tuviera piedras invisibles entre un PR y otro |

### IA-268 · T-29: los modificadores de los niveles en el validador de la API — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`), en un subagente |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | hexablock-api #102: el dominio del módulo `levels` valida los modificadores. Hexa Sort (RN-HS-13): `wasps`, `honeyCells` y `covered` dentro del tablero y sin repetir celda, la avispa sobre una pila inicial, la celda de miel y el panal sin pila, y una celda vacía sin contar los panales (`rn-hs-13-*`). Hexa Fit (RN-HF-14): (a) y (d) sin las piezas de sobra, una pieza de sobra sin celdas en la solución (`rn-hf-14-d`), una pieza `noRotate` en su orientación inicial (`rn-hf-14-h`, con `isTranslationOf`), (i) y `anchored` con `spare` (`rn-hf-14-anchored-spare`). Contrato: `level.schema.json` gana los campos opcionales (n de 1 a 3, nada con la topología `any`) y `check_contracts.py` prueba copias de los ejemplos con modificadores; en la app, solo la copia del contrato. Pruebas con `describe` RN-HS-13, RN-HF-14 y E-HF-7 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Los documentos no fijaban la forma JSON de cada modificador: se eligió `{ cell, goals }` para avispas y panales (como `initialStacks`), una lista de celdas para las de miel y booleanos en cada pieza; HS-07 y HF-08 deben leer esos nombres. La regla (h) no necesita girar formas, solo trasladarlas, así que la valida también la API; en triángulos un desplazamiento impar cambia ▲ por ▼ y es un giro (RN-TRI-07), y sin una prueba para eso se habría aceptado |

### IA-269 · ECO-02 (1/2): sincronizar la cartera (casos de uso)

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | ECO-02 (#317), PR 1 de 2 (capa 2): puerto `IWalletGateway` con `RemoteWallet`, `SpendOutcome` y `SpendsResult` (lotes de hasta 100, el límite del contrato). `SyncProgressUseCase` envía después del progreso los gastos pendientes de la cuenta, marca los aceptados, quita los rechazados (RN-ECO-33, D-277), junta por id el historial del servidor y guarda su cartera en una `IUnitOfWork`; `PullProgressUseCase` descarga la cartera al iniciar sesión (RN-ECO-34); `ImportGuestProgressUseCase` pasa los gastos del invitado a la cuenta (RN-ECO-35). Cerrar sesión ya devolvía el saldo del invitado (RN-ECO-36): se agregó la prueba. `FakeWalletGateway` y `WalletSyncTestApi` en `hexa_test_support`; pruebas de E-ECO-3 y E-TND-3, que salen de `tool/examples_pending.txt`. En la app, solo el *composition root*: `DeviceOnlyWalletGateway` hasta que llegue `HttpWalletGateway` (PR 2) |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | E-ECO-3 mostró que guardar solo el saldo que devuelve el servidor no basta: si el teléfono A no junta el historial que viene en la respuesta, sigue viendo 20 tarros cuando la cuenta tiene −15 y puede gastarlos. Por eso la sincronización también junta el historial por id. Al conectar el *composition root* se vio que el puerto nuevo necesita un adaptador aunque el *gateway* HTTP sea del PR siguiente |

### IA-270 · ECO-02 (2/2): el gateway de la cartera y el contador

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | ECO-02 (#317), PR 2 de 2 (capas 3 y 4): `HttpWalletGateway` y `WalletMapper`, probados con `E-ECO-2.wallet.json` y `E-TND-3.*` y con los errores de `ApiClient` (401, 400, 413, 429, 500, sin conexión), igual que el progreso; la lectura y escritura de instantes del contrato pasó a `contract_values.dart` para compartirla con `ProgressMapper`. En el *composition root* reemplaza a `DeviceOnlyWalletGateway`, que se borró; sin `API_BASE_URL` usa `OfflineApiClient`, como el progreso. `ReloadWalletAfterChange` (`config`) vuelve a leer el contador al terminar `Register`, `Login`, `Logout`, `ImportGuestProgress`, `PullProgress` y `SyncProgress` (RN-ECO-34 a 36, 40), y `WalletCubit` solo muestra la última lectura. Con saldo negativo, el contador explica a un lector de pantalla por qué no se puede gastar (`walletJarsNegative` en es y en, región viva) y el aviso de Inicio no se oye dos veces (RN-ECO-41). `WalletGatewayTestApi`, `WalletJsonMother`, `WalletCubitTestApi` y los *drivers* de Inicio ampliados; las pruebas de *wiring* que respondían una sola cosa ahora responden también la cartera |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Con el *gateway* real, la cartera viaja en la misma unidad que el progreso al iniciar sesión: un servidor que todavía no tenga `/v1/me/wallet` hace fallar toda la descarga, así que la API de ECO-03 tiene que estar desplegada antes que esta versión de la app. Dos lecturas del contador al mismo tiempo (una sincronización y un cierre de sesión) podían dejar el saldo de la cuenta en pantalla del invitado: por eso gana la última |

### IA-271 · ECO-04: el ranking solo cuenta partidas sin poderes — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5, `claude-opus-5-5`) |
| Prompt | Paráfrasis fiel de @DavidCR20: «Continúa con mis tareas, respetando todo lo que te dije antes (arquitectura, capas, calidad, reglas del repo, sin deuda técnica), sin esperar mi revisión, hasta ir terminando; después dime cómo probarlo en el teléfono» |
| Resultado | hexablock-api #104: el progreso guarda aparte el resultado sin poderes (RN-COM-116) y los rankings leen solo ese (RN-COM-100). Contrato: cada sección de `progress.schema.json` puede traer `ranked` (`{ best? }` en un récord, `{ levels }` en una sección por niveles); si no lo trae, sus resultados son también los sin poderes, así que una app sin poderes sigue funcionando y contando para el ranking, y el servidor lo deja fuera cuando es igual a los resultados. Ejemplos `ranked.progress-update.json` y `lines-ranked.progress.json`; `check_contracts.py` consolida también `ranked`. Dominio: `RankedResults` y `ProgressConsolidator` (E-COM-2 y E-COM-3 siguen pasando). Prisma: columnas `ranked_*` en `best_attempts` y la migración `20261210224146_ranked_results`, que copia los récords y mejores intentos guardados como resultados sin poderes. 30 pruebas nuevas (14 unitarias, 8 de integración y 8 e2e). En la app, solo la copia del contrato; leer `ranked` es ECO-05 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La app actual rechaza una sección con una clave de más (`ProgressMapper` exige dos claves), así que agregar `ranked` siempre en la respuesta la habría roto: por eso el servidor lo deja fuera cuando es igual a los resultados, y una sección sin `ranked` quiere decir «todo sin poderes», que es justo lo que pasaba antes de los poderes. Con esa misma lectura la migración no necesita tocar el JSON de `progress` |

### IA-272 · Contrato de poderes (POD-01, PR 1) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Codex, GPT-6, con revisión de arquitectura por subagente |
| Prompt | «Hola, /implement-story POD-01». El usuario aprobó dos PR apilados y se reservó las decisiones de diseño. |
| Resultado | Issue #313. Contrato genérico de poderes y acceso opcional desde el motor y la sesión. |
| Modificaciones del equipo | El usuario aprobó el plan en dos partes. La revisión humana del contrato está pendiente. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La sesión puede exponer la capacidad del motor directamente, manteniendo una única referencia a las reglas. |

### IA-273 · Rescate, historial y guardado (POD-01, PR 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Codex, GPT-6, con subagentes de pruebas, persistencia y revisión |
| Prompt | Continuar con la implementación de POD-01 en dos PR. El usuario autorizó subagentes y comunicó 2 h reales para la historia completa. |
| Resultado | Issue #313. Fase de rescate, clasificación de poderes en el turno, historial, guardado y restauración. Pruebas con reglas falsas, incluidas las del límite de tres usos, y regresiones de persistencia y pausa. |
| Modificaciones del equipo | El usuario confirmó el alcance. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La prueba inicial mostró que la derrota terminaba la partida aun con un rescate disponible. La prueba de segundo plano detectó que el filtro de pausa del cubit impedía guardar el rescate pausado. |

### IA-274 · Cobro y rescate de poderes (POD-02) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | Codex, GPT-6, con subagentes de revisión de arquitectura y seguridad |
| Prompt | `/implement-story POD-02` |
| Resultado | Issue #314. Caso de uso genérico, inventario antes que miel, fin directo sin rescate pagable, integración con el cubit y guardado transaccional del turno. Pruebas de E-POD-1 y E-POD-3 con una variante de prueba, y de reversión de la transacción con Drift en memoria. |
| Modificaciones del equipo | El usuario aprobó el plan, avisó que estaba integrando POD-01 e indicó 1 h real. @DanielHaro28 revisó las pruebas escritas por la IA (D-59) y en la revisión se añadieron `shouldCommit` en `GameEngine.submitWith`, retorno explícito `(jars, units)` en `Wallet.powerCost` y pruebas de descarte por `shouldCommit`, poder sin cambio de tablero en Drift y fallo `cannot-pay` en `GameCubit`. |
| Lecciones | Las revisiones detectaron que escribir el gasto antes del guardado podía restaurar un tablero anterior al cobro. Se guardó el turno preparado junto con el gasto y se verificó la reversión mediante un fallo de guardado en SQLite. |

### IA-280 · Poderes de rescate de Hexa Lines (HL-07) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | Codex, GPT-6, con GPT-6.1 Terra para ejecutar las pruebas y subagentes de revisión de arquitectura y seguridad |
| Prompt | `/Implement-story HL-07, cuando ejecutes las pruebas hazlo con un sub agente modelo 6.1 terra para gastar menos tokens` |
| Resultado | Issue #323. Bomba, Bandeja nueva y Gota en el ciclo de turno, conexión con POD-02, textos en español e inglés y códec v2 con lectura de v1. Pruebas de E-HL-5, E-HL-6, regeneración de bandeja, límite y guardado. |
| Modificaciones del equipo | El usuario aprobó usar POD-02 como base y pidió delegar la ejecución de las pruebas a GPT-6.1 Terra. @DanielHaro28 confirmó que revisó las pruebas (D-59) y registró 1 h real. En la revisión de PR #351 (D-59) se añadieron `==`/`hashCode`/`toString` en `LinesBomb`/`LinesNewTray`/`LinesDrop`/`LinesPowerApplied`, descripciones `@clave` en `app_es.arb`, rutas completas en `05-TRAZABILIDAD.md` y pruebas de casos borde para Bomba, Bandeja nueva, Gota en triángulos, `linesPowerMoveOf` y validaciones del códec v2. Durante la integración con HS-06, CI detectó 89,7 % de cobertura de dominio y Codex añadió casos de igualdad de poderes, límite de rescate y rechazo de bandejas con dos gotas. |
| Lecciones | La revisión detectó que activar el límite de poderes antes de POD-03 dejaría al jugador en rescate sin controles. El registro de módulos conserva los poderes desactivados hasta que esté disponible el diálogo. La revisión también detectó que era necesario subir la versión del códec del juego y conservar la lectura de partidas anteriores. |

### IA-277 · Poderes de Hexa Sort (HS-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | Codex, GPT-6, con GPT-6.1 Terra para ejecutar las pruebas y subagentes de revisión de arquitectura y seguridad |
| Prompt | «/Implement-story HS-06, cuando ejecutes las pruebas hazlo con un sub agente modelo 6.1 terra para gastar menos tokens». Luego aprobó el plan con «Ok». |
| Resultado | Issue #321. Martillo, Intercambio y Otra pila como movimientos de Sort, con el límite de la configuración de economía, textos en español e inglés y guardado del contador. Pruebas de E-HS-10, E-HS-11, avance del generador, límite compartido y lectura de guardados anteriores. |
| Modificaciones del equipo | El usuario confirmó que revisó las pruebas e indicó 1 h real. En la revisión de PR #349 (D-59) se añadieron `==`/`hashCode`/`toString` en `SortHammer`/`SortSwap`/`SortReroll`, descripciones `@clave` en `app_es.arb`, rutas completas en `05-TRAZABILIDAD.md` y pruebas de rechazo en rescate, casos borde de `SortSwap`, `sortPowerMoveOf`, `maxPowers < 0`, versiones no soportadas del códec y `SortMoveTimeline` con poderes. |
| Lecciones | Las pruebas iniciales detectaron que Sort no entraba en rescate y que el códec aceptaba usos negativos. Las pruebas de pantalla del primer pase detectaron que faltaba el diálogo para salir del rescate: la app seguirá mostrando la derrota de Sort hasta que POD-03 aporte el diálogo. El códec escribe la versión 2 y conserva la lectura de la versión 1. |

### IA-275 · ECO-05: progreso sin poderes — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | Codex, GPT-6, con subagentes de revisión de arquitectura y seguridad |
| Prompt | «/implement-story ECO-05». |
| Resultado | Issue #318. Guardado y consolidación del progreso general y del resultado sin poderes, migración de Drift de la versión 3 a la 4, sincronización con `ranked` y pruebas de E-POD-4, persistencia y contrato. |
| Modificaciones del equipo | El usuario aprobó el plan e indicó 1 h para el PR. @DanielHaro28 revisó las pruebas escritas por la IA (D-59) y en la revisión se añadieron validación de `ranked.best.score <= best.score`, `powersUsed` en `HighScoreResult.toString()` y pruebas de descarga mixta de récords, rechazo de récord `ranked` mayor al general y victoria de nivel con poderes en `GameCubit`. |
| Lecciones | La prueba inicial reprodujo el récord con poderes sobrescribiendo el de ranking. En la descarga, una fila que reúne un resultado mejor de cada lado debe mantenerse pendiente hasta sincronizar ambos. |

### IA-279 · HF-08: modificadores de Hexa Fit y niveles 16 a 18 — compartido

| Campo | Contenido |
|---|---|
| Fecha | 10-12-2026 |
| Herramienta | Claude Code (Claude Sonnet 5.5, `claude-sonnet-5-5`) |
| Prompt | Paráfrasis fiel de @dicpc: «/implement-story HF-08», con este contexto: leer el plan de poderes y miel y las reglas de los modificadores; en el dominio, pieza anclada, piezas de sobra y pieza sin giro, sin sobrescribir `playTurn` y guardadas en el códec; el nivel las declara y uno sin solución se rechaza; niveles 16 a 18, uno por modificador, verificados con `levelcheck.py` y agregados al catálogo, sin fusionarlos antes de T-29; en pantalla, los íconos de la maqueta y textos en es y en; pruebas de E-HF-7 y una por regla. Después aprobó el plan y la instalación de `jsonschema` |
| Resultado | HF-08 (#328). Dominio: `FitModifier` en `FitPiece`, validaciones de RN-HF-14 en `FitLevelBuilder`, las ancladas puestas al empezar y las reglas que rechazan lo que cada modificador prohíbe. Mapper y códec con `anchored`, `spare` y `noRotate` opcionales; las partidas guardadas de antes se leen igual. `levelkit.py` y `levelcheck.py` entienden los modificadores y `levelgen.py --modifiers` genera `fit-hex-016` a `018`; catálogo y `tools/variants.json` a 18. Pantalla: íconos de ancla, candado y pieza de sobra en `app/assets/modifiers/`, un aviso por modificador y textos en es y en. Pruebas de E-HF-7, que sale de `tool/examples_pending.txt`, y de RN-HF-100 a 102, RN-HF-14 y RN-MOD-04. Revisión con los subagentes `architecture-reviewer` y `security-reviewer`: sin bloqueantes en el código; el único era el esquema del contrato, resuelto al fusionarse T-29. Se abrió un pendiente sobre el umbral de movimientos en niveles con pieza anclada o de sobra. En `hexablock-api` (PR pareado): copia de los niveles 16 a 18 en `prisma/seed/levels/hexa-fit/` y pruebas que ahora cuentan 28 niveles en vez de 25, más los dos documentos que citaban el número; el CI de la app lo exigía porque compara las dos copias |
| Modificaciones del equipo | @dicpc aprobó el plan antes de escribir código. @dicpc revisó las pruebas escritas por la IA (D-59). El umbral de movimientos quedó cerrado en D-279 (14-12). ⚠️ completar: confirmar que la curva de dificultad vuelva a empezar en el nivel 16 |
| Lecciones | La IA decidió sola que, en `levelcheck.py`, el esfuerzo de búsqueda deje de tener que crecer en el nivel 16: son niveles que enseñan algo nuevo, pero la curva la tiene que confirmar el equipo. Hasta que se fusionó T-29, los niveles solo se pudieron verificar con una copia temporal del esquema con los campos nuevos, que se restauró sin commit. El CI también falló dos veces por una carrera de ramas: el ID IA-273 lo tomó otra persona en `main` mientras tanto y hubo que renumerar, y la rama de la API quedó atrás de su `main`; se resolvió trayendo `main` a las dos ramas |

### IA-281 · Modificadores de Hexa Lines (HL-08) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | OpenAI Codex (GPT-6), con GPT-6.1 Terra para ejecutar las pruebas. |
| Prompt | `/Implement-story HL-08, cuando ejecutes las pruebas hazlo con un sub agente modelo 6.1 terra para gastar menos tokens` |
| Resultado | Implementó flores, cera e hielo al reponer la bandeja, sus efectos al eliminar líneas, los avisos en es y en, y el guardado compatible con las dos versiones anteriores. Agregó pruebas de dominio, códec y pantalla para el Issue #324. |
| Modificaciones del equipo | @DanielHaro28 confirmó que revisó las pruebas escritas por IA (D-59) y registró 1 h real. En la revisión de PR #352 (D-59) se excluyeron celdas con flor del spawn de cera y se validó `!wax.any(flowers.contains)` en `LinesState`, se comprobó `candidates.isEmpty` antes de consumir RNG en `afterResolve`, se condicionó el bono de flor a `LinesCleared` en `LinesScoring`, y se añadieron pruebas de cruce de líneas con hielo, segundo vaciado, poderes sin spawn, exclusión cera/flor, topología alternativa y validaciones del códec v3. |
| Lecciones | La reseña detectó que animar todas las celdas de una línea habría hecho desaparecer también la ficha que conserva el hielo. Se limitó la animación a las celdas vaciadas y se agregó una regresión. El bono de flor quedó en la política de puntaje, fuera del multiplicador de racha. |

### IA-278 · Modificadores de Hexa Sort y niveles 11 a 15 (HS-07) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | Codex, GPT-6.2, con GPT-6.1 Terra para ejecutar las pruebas y subagentes para la revisión de arquitectura y seguridad |
| Prompt | «/Implement-story HS-07, cuando ejecutes las pruebas hazlo con un sub agente modelo 6.1 terra para gastar menos tokens». Después aprobó el plan con «Ok». |
| Resultado | Issue #322. Huecos, avispas, celdas de miel y panales tapados en Hexa Sort, validados al cargar el nivel. El códec guarda los contadores y lee las versiones 1 y 2. La pantalla muestra los avisos en es y en, incluidos con movimiento reducido. El simulador comprobó los niveles 11 a 15. Se añadieron pruebas del dominio, de la pantalla, del validador y del códec. Se copiaron los niveles al seed de la API y se actualizaron las pruebas de publicación del catálogo. |
| Modificaciones del equipo | El usuario aprobó el plan sobre la rama de los poderes de Sort, confirmó que revisó las pruebas e indicó 1 hora real. En la revisión de PR #350 (D-59) se hizo fluida la API de `SortLevelBuilder` (`withWasp`, `withHoneyCell`, `withCoveredComb`) y se añadieron pruebas de segunda meta en celda de miel, decremento `2 -> 1` de avispa, validaciones de `RN-HS-13`, contadores corruptos en el códec y avisos de avispa/panal en widget tests. |
| Lecciones | Las revisiones detectaron que el modo de movimiento reducido podía comprimir avisos hasta volverlos ilegibles y que un guardado dañado podía omitir del tablero una celda de miel. Se mantuvo el tiempo de lectura por aviso y se verificó la forma del tablero al decodificar. |

### IA-282 · Poderes de Hexa Fit: Ojo de abeja, Reloj de arena y Derretir (HF-07) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` para la revisión de arquitectura |
| Prompt | «Cuales son los siguientes issues a trabajar»; después «Sí, empieza HF-07» (que lanzó `/implement-story HF-07`), «Sí, opción A» (Reloj de arena), «Sí, opción B» (los 20 s en un archivo de configuración de Fit) y «Sí, abre el PR». Cuando el CI falló, «ci fallo». |
| Resultado | Issue #327. Los tres poderes de Hexa Fit como movimientos (`FitEye`, `FitHourglass`, `FitMelt`), con las reglas como `IPowerCapable` y sin rescate. Un solucionador de cobertura exacta para el Ojo de abeja, que mide 3 ms en los 18 niveles incluidos y 172 ms en el peor caso probado (RNF-37). El Reloj de arena guarda en el estado el tiempo activo en que se usó y `FitState.playedTime` lo descuenta; Derretir agrega piezas de una celda sin tocar el nivel. Códec de la partida guardada en versión 2 (lee la 1), bandeja que muestra las piezas derretidas, tiempo y estrellas con el Reloj descontado, textos en es y en, y los 20 s en `assets/config/hexa-fit.json` con su mapper. Pruebas de dominio (E-HF-5, E-HF-6 y las reglas de poderes), de valores, del códec y del mapper; E-HF-5 y E-HF-6 salieron de `tool/examples_pending.txt`. PR #353. |
| Modificaciones del equipo | @dicpc aprobó el plan y eligió, entre dos opciones, que el movimiento del Reloj de arena lleve el tiempo activo y el estado lo guarde (en lugar de que el cronómetro del motor aprenda a congelarse), y después eligió el archivo de configuración propio de Fit para los 20 s (en lugar de un campo nuevo en `economy.json`, que se comparte con la API). @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: revisión por una persona de otra área (D-62) y los cambios que pida. |
| Lecciones | El subagente detectó tres fallos antes del PR: los 20 s eran una constante del módulo (RN-COM-04), un deshacer traía una lectura vieja del Ojo y, sin cronómetro, el Reloj usaba el tiempo 0 y acreditaba segundos que no se detuvieron. El CI detectó que la IA no corrió `tool/coverage_gate.dart` antes del PR y el dominio quedó en 89,8 % (mínimo 90 %, D-58). La IA dejó fuera dos sugerencias del revisor (la validación del códec contra guardados manipulados y el `default:` del `switch` de `apply`). |

### IA-283 · README, diagramas por capa y capturas de las cuatro variantes — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 |
| Herramienta | OpenAI Codex (GPT-6) |
| Prompt | Separar el diagrama de clases en cuatro capas, crear una vista de arquitectura y redactar el README siguiendo el enunciado y la estructura de referencia de [Nodus Backend](https://github.com/arjperez-dev/backend-poc-arrow). Enlazar los SVG y sus fuentes D2. |
| Resultado | README en inglés, seis vistas D2/SVG, script de renderizado y cuatro capturas de widgets. Se contrastaron los tipos y ejemplos con el código de hexablock-app en c780cf5d. Las capturas proceden de cuatro pruebas temporales de Flutter con los controladores de prueba del proyecto. |
| Modificaciones del equipo | El autor pidió sustituir el diagrama único por vistas separadas y enlazar los archivos desde el README. La revisión final del equipo queda pendiente. |
| Lecciones | Las líneas compartidas del diagrama global dificultaban el seguimiento. Las vistas por responsabilidad acortan los recorridos. El enunciado pide imágenes embebidas y el README usa enlaces por decisión del autor. |

### IA-276 · Los poderes de Hexa Merge (HM-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 11-12-2026 y 12-12-2026 |
| Herramienta | Claude Code (Opus 5.5), con un subagente de revisión de arquitectura |
| Prompt | «Sí, empieza HM-06. Avanza hasta terminar», con la indicación permanente de respetar las capas, construir dominio → aplicación → infraestructura, seguir las reglas del repo y no dejar deuda técnica. Al día siguiente: «Continua con las issues pendientes, actualiza a la ultima version de main». |
| Resultado | Issue #325. Capa 1: la familia *sealed* `MergeMove<C>` (`Slide` y los poderes Martillo, Intercambio y Escoba), su validación en `rejectionOf` (sin efecto o sin usos → inválido) y su efecto en `apply`; `HexaMergeRules` implementa `IPowerCapable` (los tres son de rescate) y el estado guarda los usos, que deshacer no devuelve (`carryOver`). D-280: la ficha nueva solo aparece después de deslizar. `MergePowers.moveOf` arma el movimiento desde el objetivo tocado. Capas 3 y 4: el códec v3 guarda los usos, la animación y el sonido de cada poder, y su nombre, instrucción y efecto en es y en. El módulo conecta el límite de `economy.json` y `moveOf` con POD-02, sin ofrecer el rescate hasta POD-03 (como Sort). Pruebas de E-HM-8, RN-HM-90 a 94, RN-POD-10, 16, 20, 41 y 42 |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | `afterResolve` no recibe el movimiento, así que la regla «un poder no trae ficha nueva» obligó a una decisión (D-280). Un poder también tiene que marcar la victoria ya anunciada (RN-HM-51): sin eso, usar el Martillo después de ganar habría anunciado la victoria otra vez. Una revisión de arquitectura con un subagente encontró que deshacer después de un rescate deja la partida en juego con el tablero perdido (D-281, abierta) y que activar los poderes antes del diálogo de rescate dejaría una partida perdida sin salida; por eso el módulo no ofrece el rescate hasta POD-03. Al actualizar con `main`, D-279 ya estaba tomada (umbral de Fit): las decisiones de este PR pasaron a D-280 y D-281, y el límite se llamó `maxPowers` y los textos `powerMerge…`, como en los otros juegos. También pidió pasar las pruebas de `moveOf` por la Testing API y nombrar como regla el valor 2 de la Escoba. |

### IA-284 · Diagramas UML completos por capa y arquitectura concéntrica

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | OpenAI Codex (GPT-6) |
| Prompt | Separar el D2 original en cuatro capas y mostrar en arquitectura las clases que cruzan límites y los servicios externos. |
| Resultado | Cuatro fuentes D2 y sus SVG, extractor Dart de referencias entre capas, generador Python de la arquitectura, índice de dependencias, script de renderizado y enlaces del README. |
| Modificaciones del equipo | Pendientes de revisión. |
| Lecciones | Al separar las capas hay que retirar las uniones sin destino. La vista principal agrupa los 31 casos de uso por responsabilidad en ocho sectores. Al integrar los cambios de juego y tienda, Codex añadió una comprobación de omisiones y duplicados. El índice conserva las referencias detalladas. Las referencias directas se verifican con el analizador de Dart para distinguir herencia directa e indirecta. La vista concéntrica sigue la referencia de [Nodus](https://github.com/arjperez-dev/backend-poc-arrow/blob/main/docs/backend_clean_architecture.svg). |

### IA-285 · Trazabilidad de ejemplos ya probados (E-HM-9, E-HM-10, E-ECO-3) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Continua con las issues pendientes, actualiza a la ultima version de main». |
| Resultado | En `05-TRAZABILIDAD.md`, E-HM-9 y E-HM-10 (HM-07) y E-ECO-3 (ECO-02) seguían como «⏳ Pendiente» aunque sus pruebas ya están en `main`; ahora citan el archivo de cada prueba. Solo documentación. |
| Modificaciones del equipo | Ninguna por ahora. |
| Lecciones | `tool/check_examples_covered.dart` comprueba que cada ejemplo tenga prueba, pero no que la tabla de estado de la trazabilidad esté al día: los PR de HM-07 y ECO-02 la dejaron atrás. |

### IA-286 · Propietario de la partida al cambiar de cuenta — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | OpenAI Codex (GPT-6), GPT-6.1 Terra para pruebas y GPT-6.2 Sol para arquitectura y seguridad |
| Prompt | Empezar por la incidencia más crítica de la auditoría con implement-story, usar Terra para las pruebas y elegir revisores de arquitectura y seguridad con consumo moderado. |
| Resultado | #357. Al integrar #386, Codex reprodujo con dos pruebas de Drift el cobro aplazado tras un cambio de perfil y añadió la verificación dentro de la transacción. Revisión humana de estas dos pruebas pendiente. Se fijó el perfil en GameOwner, se vinculó el progreso al propietario y se protegieron el gasto, el reemplazo y el regreso desde Cuenta. Pruebas con dobles, Drift en memoria, presentador y widgets. Actualización de D-243, arquitectura y trazabilidad. |
| Modificaciones del equipo | El autor aprobó conservar la partida de A y bloquear el acceso de B. Confirmó la revisión de las pruebas iniciales. Queda por revisar la cobertura añadida después para gasto y navegación. |
| Lecciones | Los dos revisores detectaron que comprobar el perfil tras cerrar Cuenta dejaba el tablero visible durante la lectura. Se cubrió la partida desde antes de abrir Cuenta hasta confirmar el propietario, también frente al botón Atrás. |

### IA-287 · Acciones de victoria al continuar Fit y Sort desde Inicio (#358) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | OpenAI Codex (GPT-6.3 Astra), GPT-6.1 Terra para ejecutar pruebas y GPT-6.2 Sol para revisión de arquitectura y seguridad |
| Prompt | Implementar la historia #358. Ejecutar las pruebas con 6.1 Terra para ahorrar tokens y usar 6.2 Sol para las revisiones de arquitectura y seguridad. |
| Resultado | La pantalla obtiene el nivel de la sesión activa mediante `ILevelBased`. La ruta conserva si hay una selección debajo al repetir o avanzar. Se añadieron siete pruebas de widget en `resumed_level_test.dart` y se ampliaron los controladores de Fit y Sort. Las seis iniciales reprodujeron el fallo antes de la corrección. La séptima comprueba que Atrás vuelve a Inicio desde la selección, a sugerencia de la revisión de arquitectura. |
| Modificaciones del equipo | El autor aprobó el plan, eligió los modelos para las pruebas y revisiones y confirmó que revisó las pruebas generadas por IA. |
| Lecciones | Al continuar desde Inicio se desconocía el nivel hasta restaurar la sesión. La prueba que avanza hasta el último nivel también comprueba que reemplazar la partida conserva el origen de la navegación. |

### IA-288 · Comprar en la tienda: caso de uso, validaciones y presentador (TND-01, PR 1 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` para la revisión de arquitectura |
| Prompt | `/implement-story TND-01`, y después «Sí, adelante» al plan de 5 a 10 líneas que propuso la IA. |
| Resultado | Issue #319 (PR 1 de 2; el PR 2 es la pantalla). `PurchaseItemUseCase`, que rechaza artículos desconocidos o retirados, temas y avatares ya comprados y saldo insuficiente, y escribe el gasto en una `IUnitOfWork`. `ShopItem.isUnique`. Las validaciones de RN-TND-04 en `ShopCatalogMapper` (paquete de 2 a 10 unidades de un poder que se vende, nombres en es y en, y temas y avatares que la app tiene, cuando se le dicen). `ShopCubit` y `ShopState`. Cableado en `dependencies.dart` (recarga del contador y sincronización después de comprar). Pruebas con `PurchaseTestApi` y `ShopCubitTestApi`; E-TND-1 y E-TND-2 salieron de `tool/examples_pending.txt` y la trazabilidad de RF-98 quedó al día. |
| Modificaciones del equipo | @dicpc aprobó el plan tal como se propuso. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: revisión por una persona de otra área (D-62) y los cambios que pida. |
| Lecciones | El subagente no encontró bloqueantes y sugirió quitar la regla «solo una vez» duplicada entre el caso de uso y el presentador, y mover un campo de la Testing API; la IA lo aplicó. La IA dejó fuera dos sugerencias: el manejo de errores al leer el catálogo en el presentador (es un archivo empaquetado) y la relectura de la cartera tras un rechazo. Límite: los temas y avatares que la app tiene no existen hasta TND-02, así que esa validación queda opcional; y la IA reutilizó `SyncAfterSave` en lugar de crear el `SyncAfterPurchase` que nombra ARQ-03. |

### IA-289 · Pantalla de la tienda y su botón en Inicio (TND-01, PR 2 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` para la revisión de arquitectura |
| Prompt | «Sí, empieza el PR 2» (después de que la IA cerrara el PR 1 de TND-01), y dos respuestas a las preguntas de diseño que planteó la IA (dónde se abre la tienda y cómo dejar RN-ECO-37). |
| Resultado | Issue #319 (PR 2 de 2, cierra el Issue). `ShopScreen` y `ShopView` (artículos en su `order`, precio, contador de tarros, «Comprar» o «Usar», aviso con el motivo del rechazo, reintento), `ShopRoute(canSpend)` y su página, el botón «Tienda» con el ícono nuevo `bag.svg` en la barra superior de Inicio, los textos `shop*` y `homeShop` en es y en, y `ShopEntry.affordable` en el presentador. Pruebas con `ShopViewDriver` y una del botón de Inicio; la trazabilidad de RF-98 quedó al día. |
| Modificaciones del equipo | @dicpc eligió, entre tres opciones, que la tienda se abra con un botón nuevo «Tienda» en la barra superior de Inicio (en lugar de tocar el contador de tarros o entrar por Ajustes), aunque cambia el diseño de Inicio; y eligió dejar RN-ECO-37 como un parámetro `canSpend` de la ruta, siempre verdadero hasta que exista «Jugar sin guardar» (en lugar de dejar el criterio fuera del PR). @dicpc revisó las pruebas escritas por la IA (D-59). La decisión del botón «Tienda» quedó registrada en `docs/DECISIONES.md` (D-299, 14-12). ⚠️ completar: revisión por una persona de otra área (D-62) y el ajuste del diseño de Inicio con el botón nuevo (D-66). |
| Lecciones | El subagente no encontró bloqueantes y señaló que la pantalla decidía si el saldo alcanza (una regla en la capa 4); la IA lo movió al presentador. La IA dejó fuera tres sugerencias menores: un indicador de carga accesible, la constante del idioma de respaldo y el punto final de un aviso. Límite: no hay diseño de la tienda en `docs/design`, así que la maqueta es la de los componentes existentes. «Usar» queda inactivo hasta TND-02. |

### IA-290 · Lector de billetera por perfil para los casos de uso de partida (#370) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Daniel montó unos issues nuevos a arreglar. Vamos a agarrar algunos», y el equipo eligió #370, #372 y #373. Con la indicación permanente de respetar las capas, seguir las reglas del repo y no dejar deuda técnica. |
| Resultado | Issue #370. Capa 2: la interfaz `IWalletReader` (`forProfile`), que implementa `GetWalletUseCase`; `ApplyMoveUseCase` y `UsePowerUseCase` dependen solo de ella (DIP, ISP), y también `PurchaseItemUseCase` (TND-01) y los de tema y avatar (`GetThemeUseCase`, `SelectThemeUseCase`, `GetAvatarUseCase`, `SelectAvatarUseCase`, TND-02), que entraron a `main` mientras el PR estaba abierto y leían la billetera con el caso de uso concreto. `GameWiring` la recibe; `dependencies.dart` sigue pasando el mismo `GetWalletUseCase` del contador, así que el saldo de la consulta, del rescate y del cobro es uno solo, y esa lectura interna no pasa otra vez por los aspectos. Pruebas: `FakeWalletReader` (la miel ganada por perfil más el historial de gastos, con `Wallet.of`) reemplaza al `GetWalletUseCase` y sus siete puertos en `GameUseCasesTestApi`, `GameCubitTestApi` y `PowerStorageTestApi` (con el historial de Drift); una prueba nueva (D-243) comprueba que el rescate se ofrece con la billetera del perfil que empezó la partida. ARQ-01, ARQ-03 (§3.1 y §8) y la regla de agentes de poderes al día. |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Una revisión de arquitectura con un subagente encontró dos Testing API de la app que seguían armando `GetWalletUseCase` para los casos de partida, el nombre de la prueba nueva sin `_when_` y la fila de ARQ-01 sin `IClock`; se corrigieron. El PR #377 (#357) hace que un poder se rechace si otro perfil tomó la partida, así que la prueba del cobro con otro perfil activo se quitó: ese caso es de #357. Las tareas de la auditoría del 12-12 solo existen como Issues, sin ID en los documentos, así que estos citan el número del Issue. |

### IA-291 · Las familias de niveles las declara cada módulo (#372) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Daniel montó unos issues nuevos a arreglar. Vamos a agarrar algunos», y el equipo eligió #370, #372 y #373. Con la indicación permanente de respetar las capas, seguir las reglas del repo y no dejar deuda técnica. |
| Resultado | Issue #372. `LevelMapper` (capa 3) ya no tiene `_games` ni `_noAnyTopology`: recibe un `LevelFamilyOf` y cada juego por niveles declara su `LevelFamily` (prefijo de los ids y si admite `any`) en su `LevelVariantModule` (`HexaFitModule.levels`, `HexaSortModule.levels`). `LevelFamilyRegistry` (capa 4, junto a los otros registros) se llena en el mismo bucle de los módulos, y un solo `LevelMapper` lee los niveles incluidos, los guardados y los descargados. La capa 3 no importa `config/`. Rechaza un `gameId` sin familia, un prefijo repetido o que no sea de letras. Pruebas: una quinta familia ficticia se lee al registrarla, sin tocar el *mapper*; ids que solo empiezan como su juego, juego ausente o sin registrar; las del registro. `EXTENSIBILITY.md` al día. |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Los módulos necesitan los niveles para construirse y los niveles necesitan las familias de los módulos: el registro se arma antes, se llena con los módulos, como el de los validadores (D-205), y se sella; leerlo antes falla. Una revisión de arquitectura con un subagente pidió registrar la elección (D-282, abierta y cerrada el mismo día con la opción recomendada, por autorización de @DavidCR20, que precisa D-232), sellar el registro, renombrar `levels` a `family` en los módulos y hacer obligatorio `anyTopology`; se hizo. El contrato sigue enumerando los `gameId` por niveles (SEC-API-06): eso no cambia sin `/paired-change`. |

### IA-292 · Tarjetas de Inicio y módulos registrados, comprobados al arrancar (#373) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Daniel montó unos issues nuevos a arreglar. Vamos a agarrar algunos», y el equipo eligió #370, #372 y #373. Con la indicación permanente de respetar las capas, seguir las reglas del repo y no dejar deuda técnica. |
| Resultado | Issue #373, apilado sobre #372. `game_catalog.dart` usa `HexaMergeModule.id` y ya no tiene comentarios provisionales. `checkGameCatalog` (capa 4) compara las tarjetas de Inicio con el `VariantRegistry` y los registros de niveles: tarjeta sin módulo, módulo sin tarjeta, `gameId` repetido, tarjeta por niveles cuyo módulo no es `LevelVariantModule` o le falta su familia, su validador o su mejor intento. `registerDependencies` la llama después del bucle de los módulos, así que un descuido detiene la app al arrancar y cada prueba que registra las dependencias. `LevelValidatorRegistry.contains`. Pruebas con `GameCatalogTestApi` y `FakeVariantModule`/`FakeLevelVariantModule`: cada desacuerdo y una quinta variante, con o sin niveles, que aparece como última tarjeta y se abre por su módulo sin tocar el motor, el Cubit ni la navegación. `EXTENSIBILITY.md` al día. |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El Issue proponía comprobar la correspondencia, no mover la tarjeta al módulo: se siguió esa propuesta, que no cambia `HomeGame` ni las pantallas. Las pruebas de Inicio que ya existían cubren el orden, los nombres y los recursos de los cuatro juegos. Una revisión de arquitectura con un subagente señaló que, con la comprobación al arrancar, la pantalla provisional (`PlaceholderScreen`, la rama `_Placeholder` de `pageFor` y el texto `placeholderComingSoon`) ya no se alcanzaba: se quitó. También pidió que la prueba del quinto juego usara el `openGame` real en lugar de copiarlo, una prueba de la vista de Inicio que muestre y abra la quinta tarjeta (RNF-03), la prueba del desacuerdo inverso (módulo por niveles con tarjeta que no lo es) y la fila del control en ARQ-01 §8; se hizo. |

### IA-293 · «Crear cuenta» en Ajustes (NAV-06) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` para la revisión de arquitectura |
| Prompt | «/implement-story NAV-06», y «Sí, opción A» como respuesta a la contradicción entre la historia y el diseño que planteó la IA. |
| Resultado | Issue #29. La IA encontró que casi todo NAV-06 ya estaba en `main` (pantalla de cuenta, `AccountCubit`, errores, nombre visible y cierre de sesión). Agregó el enlace «Crear cuenta» bajo «Iniciar sesión» en Ajustes, `AccountRoute(mode:)` para abrir la pestaña que corresponde, el texto `settingsCreateAccount` en es y en, pruebas del grupo `NAV-06` (incluida la vuelta a la partida en pausa al iniciar sesión de nuevo desde el aviso de sesión vencida), D-284, DIS-31 y la trazabilidad de RF-75. |
| Modificaciones del equipo | @dicpc eligió la opción A (agregar «Crear cuenta») en lugar de dejar el diseño y corregir la historia. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El subagente no encontró bloqueantes; señaló dos comentarios, que la IA corrigió. La IA propuso un «botón secundario» y al implementar usó un enlace discreto, porque el botón secundario del sistema tiene el mismo color que «Iniciar sesión». El caso de entrar con otra cuenta a mitad de partida no se cubre aquí: es el defecto #357, que se arregla en su propio PR. |

### IA-294 · Temas de la tienda (TND-02, parte 1) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | «/implement-story TND-02», y «Ok, 1A y 2A» como respuesta al plan: la IA propone las paletas de Lavanda, Menta y Noche (1A) y el avatar se elige en Ajustes y se guarda en el teléfono (2A, parte 2). Después, «/ai-usage». |
| Resultado | Issue #320, rama `feat/tnd-02-themes`. `GetThemeUseCase`, `SelectThemeUseCase`, el puerto `IThemeRepository` y `ShopCatalog.ofKind`; `ThemeCubit`, `PrefsThemeRepository` (una clave por perfil), las paletas en `hexa_colors.dart`, la sección «Tema» de Ajustes, «Usar» / «En uso» en la tienda y los dibujos y la barra de estado siguiendo el tema. Pruebas de los grupos RN-TND-13 y RN-TND-20, D-285, DIS-32, ARQ-01, ARQ-03 y la trazabilidad de RF-99. |
| Modificaciones del equipo | @dicpc eligió que la IA propusiera las paletas en lugar de diseñarlas primero, y el avatar local sin cambiar el contrato con la API. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: la aprobación de las paletas en pantalla. |
| Lecciones | La revisión de arquitectura encontró que una elección de tema en cola podía guardarse en el perfil que entraba después; una prueba lo reprodujo y se corrigió (ver §4.2). La IA había dicho que en Noche las fichas seguirían en pastel: con tinta clara no se leían, así que las dejó en tonos profundos y lo avisó al mostrar las capturas. |

### IA-295 · Cierre recuperable de partidas (#360) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | OpenAI Codex (GPT-6), GPT-6.1 Terra para las pruebas y GPT-6.2 Sol para las revisiones de arquitectura y seguridad |
| Prompt | Implementar el issue #360, asignarlo al autor, enlazarlo al PR y delegar las pruebas en Terra y las revisiones en Sol. |
| Resultado | Cierre transaccional del turno, cobro condicionado a la elección de seguir, confirmación de salida y pruebas de reapertura de Drift. Se actualizaron la arquitectura y la trazabilidad. |
| Modificaciones del equipo | El autor aprobó el plan y eligió los modelos de prueba y revisión para reducir el consumo de tokens. Queda pendiente la revisión humana de las pruebas (D-59). |
| Lecciones | La prueba en disco reprodujo la pérdida del intento tras fallar la escritura del récord. Las revisiones detectaron que la primera versión cobraba antes de la elección de seguir y que una espera podía alterar el tiempo de un nivel. |

### IA-296 · Avatar de la tienda (TND-02, parte 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | La segunda parte del pedido de IA-294 («/implement-story TND-02» y «Ok, 1A y 2A»: el avatar se elige en Ajustes y se guarda en el teléfono) y «/ai-usage». |
| Resultado | Issue #320, rama `feat/tnd-02-avatar`. `GetAvatarUseCase` y `SelectAvatarUseCase`; `Profile.avatarId` y la versión 5 de la base con su migración; `CosmeticChoice` y `CosmeticCubit`, comunes al tema y al avatar; la elección en la sección «Cuenta» de Ajustes y «Usar» en la tienda. Pruebas del grupo RN-TND-21 y RN-TND-04, D-273 cerrada con la opción B, ARQ-03, ARQ-04, la historia y la trazabilidad. |
| Modificaciones del equipo | @dicpc eligió guardar el avatar en el teléfono sin cambiar el contrato con la API, en lugar de mostrarlo en el ranking como recomendaba el pendiente. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Las revisiones no encontraron bloqueantes. La de arquitectura señaló que el repositorio falso no se comportaba como el de Drift (ver §4.2). Queda marcar D-273 en `02-RN-TIENDA.md`, que es un documento compartido. |

### IA-297 · Barra de poderes y diálogo de rescate (POD-03, parte 1) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (claude-sonnet-5-5) |
| Prompt | `/implement-story POD-03` y, tras leer el plan, «Sí, empieza el PR 1» |
| Resultado | Los íconos de los 12 poderes en `app/assets/powers/`, exportados del prototipo; `HexaPowerBar`, `RescueSheet` y el aviso de ranking, con sus textos en es y en y sus pruebas de widget (Issue #315, PR 1 de 2) |
| Modificaciones del equipo | @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La primera versión dibujaba los botones ovalados y las pruebas pasaban igual; se detectó al renderizar la barra a una imagen y se corrigió. La revisión de arquitectura señaló que el lector de pantalla quizá no anunciaba el poder marcado; se corrigió y se agregó la prueba |

### IA-298 · Barra de poderes y rescate dentro de los juegos (POD-03, parte 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (claude-sonnet-5-5) |
| Prompt | «Sí, empieza el PR 2» |
| Resultado | La barra, sus objetivos y el rescate en las cuatro variantes; poderes encendidos en Lines, Sort y Merge; enlace a la tienda, aviso de ranking, sonido y animación de cada poder y las marcas del Ojo de abeja, con sus pruebas (Issue #315, PR 2 de 2) |
| Modificaciones del equipo | @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La revisión de arquitectura encontró que arrastrar una pieza con Derretir marcado gastaba el poder; las pruebas no lo cubrían. Las pruebas de app se quedaban colgadas sin fallar: la billetera leía la base y los assets fuera del reloj de la prueba. Sort ofrece ahora el rescate antes de la derrota y cuatro pruebas antiguas se actualizaron |

### IA-299 · La última fila de Hexa Lines no aceptaba piezas (POD-03) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code (claude-sonnet-5-5) |
| Prompt | «Hay un problema en hexa lines, la ultima linea del panel no deja poner piezas.» |
| Resultado | El tablero busca la celda ancla de la pieza arrastrada y no el dedo, con su prueba (Issue #315) |
| Modificaciones del equipo | @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La pieza se dibuja sobre el dedo, así que en las últimas filas el dedo ya estaba fuera del tablero. Las pruebas de arrastre solo soltaban en las filas de arriba y del centro |

### IA-302 · La tienda separada por categorías — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | «Podemos separar la tienda por categorias? Poderes, temas y avatars», y «Sí, con botones» como respuesta a la propuesta. |
| Resultado | Sin Issue propio: es un cambio sobre TND-01 (#319). Botones «Poderes», «Temas» y «Avatares» en `ShopView`, con el contador de tarros fijo, textos en es y en, pruebas del grupo D-286, D-286, la historia TND-01 y la trazabilidad de RF-98. |
| Modificaciones del equipo | @dicpc pidió las categorías y eligió los botones sobre una sola lista con títulos. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: probar la tienda en un teléfono. |
| Lecciones | Una prueba comparaba un tema con un poder en la misma lista y dejó de tener sentido al separarlos; se cambió por el paquete frente al poder suelto, que prueba la misma regla (RN-ECO-22). |

### IA-303 · Quitar el aviso de sesión vencida de las partidas — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code con Claude Sonnet 5.5 |
| Prompt | «El mensaje "tu sesion vencio. inicia sesion para sincronizar" quitemoslo de los juegos, ocupa mucho espacio en la pantalla.» |
| Resultado | Las pantallas de juego ya no muestran el aviso; el inicio y la selección de niveles sí. Pruebas de `home_screen_test` actualizadas, D-287, diseño y trazabilidad al día. Sin Issue. |
| Modificaciones del equipo | @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El cambio deja `GameAccountGate` sin ningún camino que lo abra; se dejó para no chocar más con los refactors abiertos de `GamePage`. |

### IA-304 · Encapsular la sesión y el ciclo de vida del motor en aplicación (#361) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | «Implementar story (issue #361), como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen.» y «asigname esa issue, y ok esto cumple que DRY, SOLID y reglas de negocio y el documento?» (con el informe de auditoría adjunto). |
| Resultado | Issue #361, rama `refactor/t-32-encapsulate-game-session`. En `hexa_application`: `ActiveGameSession`, `GameSnapshot`, `GameTurnOutcome`, `EndRescueOutcome`, `EndRescueUseCase`, `CloseGameUseCase`, y actualización de los casos de uso de partida y `MoveDescriber`. En `app`: `GameScreenState.canPause`, `GameCubit` desacoplado de `GameSession`/`engine.close`/`phase.onPause`/`AcceptedMove`, `GameWiring`, `LevelCatalogStartGame`, módulos de las cuatro variantes y `GamePage`. Pruebas en `packages/hexa_application/test/` y `app/test/` mediante `GameUseCasesTestApi` y `GameCubitTestApi`, más actualización de `ARQ-03-APP-DETALLE.md`. |
| Modificaciones del equipo | El usuario asignó el Issue #361 y aprobó el diseño tras confirmar su alineación con DRY, SOLID, reglas de negocio y la auditoría (H05 y §8). @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Seguimiento | Codex (GPT-6), 12-12-2026. El usuario pidió terminar la revisión y actualizar las ramas. Integración de #395 y conciliación de los identificadores de IA. |
| Lecciones | Las revisiones detectaron `!` tras `await` en `PauseGameUseCase` y `ContinuePlayingUseCase` (riesgo si `dispose()` ocurre en paralelo), además de una colisión de nombre con `TurnResult` de `hexa_engine` (renombrado a `GameTurnOutcome`); se corrigieron todos los `!` en casos de uso devolviendo `Left(RuleFailure(ActiveGameSession.noActiveSession))`. |

### IA-305 · Definir entradas y respuestas de partida independientes del motor (#362) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con los subagentes `architecture-reviewer`, `security-reviewer` y `test-reviewer` |
| Prompt | «Implementar story #362, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» y «Apila y Acepto esa recomendacion, deja los comentarios en #363 y #364 para que se sepa que usar.» |
| Resultado | Issue #362, rama `refactor/t-33-game-projections` (apilada sobre `refactor/t-32-encapsulate-game-session`, #361). En `hexa_application`: `game_projections.dart` (`GameStateProjection`, `BoardProjection`, `BoardCellProjection`, `GamePhaseProjection`, `GameActionsProjection`, `RejectionProjection`, `GameEventProjection`, `GameOutcomeProjection`, `MovePreviewProjection`, `TurnOutcomeProjection`, `EndRescueOutcomeProjection`) y `game_projector.dart` (`IVariantProjectionMapper`, `GameProjector`). En `app/lib/adapters/presentation/game/`: `game_presentation_models.dart` (`GameViewState`, `BoardViewModel`, `GamePhaseViewModel`, `GameActionsViewModel`, `RejectionViewModel`, `MovePreviewViewModel`, `GameEventViewModel`) y `game_presentation_adapter.dart` (`IVariantPresentationMapper`, `GamePresentationAdapter`). Pruebas en `hexa_application/test/game_projector_test.dart` (`GameProjectionTestApi` y `FakeVariantFamily` con reloj en `hexa_test_support`) y `app/test/adapters/presentation/game_presentation_adapter_test.dart` (`GamePresentationTestApi`). Actualización de `ARQ-03-APP-DETALLE.md` y `EXTENSIBILITY.md`, y comentarios guía en #363 y #364. |
| Modificaciones del equipo | El usuario asignó #362, aprobó apilar la rama sobre la de #361 y mantener `GameCubit`/widgets intactos hasta #363 y #364. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Seguimiento | Codex (GPT-6), 12-12-2026. El usuario pidió terminar la revisión y actualizar las ramas. Verificación de cobertura y actualización de la base de #362. |
| Lecciones | Las revisiones detectaron doble iteración de `Iterable` en constructores de tablero y tres bloqueantes en pruebas iniciales (múltiples Act/Assert por prueba, uso de `when…` en `// Arrange` y falta de cableado de `FakeClock` a `ActiveTimer` para verificar `activeTime`), todos corregidos antes de abrir el PR. |

### IA-306 · Desacoplar GamePage y el tablero común del dominio (#363) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con los subagentes de revisión de arquitectura, seguridad y pruebas |
| Prompt | «Implementar story #363, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» |
| Resultado | Issue #363, rama `refactor/t-34-decouple-game-page-board` (apilada sobre `refactor/t-33-game-projections`, #362). En Capa 3 (`app/lib/adapters/presentation/game/`): `IGamePresenter` (`game_presenter.dart`), `GameCubitPresenter` (`game_cubit_presenter.dart`), `acceptsMoves` y `eventBatchId` en `game_presentation_models.dart`. En Capa 4: `BoardSurface` (`board_surface.dart`), desacoplamiento completo de `app/lib/frameworks/ui/board/` y `app/lib/frameworks/ui/game/` (0 imports de `hexa_engine`, `hexa_topologies` o `hexa_variants`), reubicación de `hex_layout.dart` a `app/lib/frameworks/ui/topologies/hex_layout.dart`, puente transitorio `app/lib/frameworks/ui/game_cubit_bridge.dart` (hasta #364), coordinación de las 4 pantallas (`hexa_lines`, `hexa_fit`, `hexa_sort`, `hexa_merge`), guarda en `tool/check_architecture.dart` y actualización de `docs/EXTENSIBILITY.md`. Pruebas nuevas en `app/test/frameworks/ui/board/board_view_decoupled_test.dart` (`DecoupledBoardDriver`), `app/test/frameworks/ui/game/game_page_refresh_test.dart` (`GamePageDriver`) y `move_animation_timeline_test.dart`. |
| Modificaciones del equipo | El usuario asignó #363 y aprobó el plan de implementación y la rama apilada. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Seguimiento | Codex (GPT-6), 12-12-2026. El usuario pidió terminar la revisión y actualizar las ramas. Integración de poderes, rescate y animaciones con el presentador común. |
| Lecciones | `StreamBuilder(initialData: presenter.viewState)` en `GamePage` perdía la actualización a `PausedViewModel` al remontarse tras cerrar `GameAccountGate`; se reemplazó por `_PresenterBuilder` que lee `presenter.viewState` en `initState`. La revisión de pruebas detectó uso de `when…` en `// Arrange` y construcción directa de modelos de presentación en `game_page_refresh_test.dart`, corregido moviendo los constructores a `GamePageDriver` y `MoveAnimationDriver`. |

### IA-307 · Migrar las cuatro pantallas de juego a modelos de presentación (#364) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con los subagentes de revisión de arquitectura, seguridad y pruebas |
| Prompt | «Implementar la historia de migración de las cuatro pantallas de juego a modelos de presentación (#364), como el skill, los subagentes de seguridad y arquitectura, también el de las pruebas, me asignas el issue. Recuerda DRY, SOLID.» |
| Resultado | Issue #364, rama `refactor/t-35-migrate-variant-screens` (apilada sobre `refactor/t-34-decouple-game-page-board`, #363). Base común: `CoordKeyCodec` (`coord_key_codec.dart`), `KeyedTopologyLayout` (`keyed_topology_layout.dart`), `ProjectedGamePresenter` (`projected_game_presenter.dart`), `OwnedPresenterScope` (`owned_presenter_scope.dart`), `IGamePresenter.redo()`, `SoundBundle`/`EventSounds<TEventVisual>` (`event_sounds.dart`). Por variante en Capa 3 (`app/lib/adapters/presentation/hexa_{lines,fit,sort,merge}/`): modelos visuales, `IVariantProjectionMapper`, `IVariantPresentationMapper` y presentadores (`ILinesGamePresenter`, `IFitGamePresenter`, `ISortGamePresenter`, `IMergeGamePresenter`). Migración completa de las cuatro carpetas de UI en `app/lib/frameworks/ui/hexa_*` y sus módulos en `app/lib/config/hexa_*_module.dart` con cero imports de Capa 1, eliminación de los puentes transitorios (`game_cubit_bridge.dart`, `game_cubit_presenter.dart`), extensión de `tool/check_architecture.dart` a las carpetas de UI de variantes y pruebas nuevas/actualizadas (`variant_presenters_test.dart`, `VariantPresentersTestApi`, drivers y timelines). |
| Modificaciones del equipo | El usuario asignó #364, eligió Opción B (un solo PR sobre la rama de #363) y aprobó el plan. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Seguimiento | Codex (GPT-6), 12-12-2026. El usuario pidió terminar la revisión y actualizar las ramas. Migración de poderes, estado de partida y animaciones en las cuatro variantes. |
| Lecciones | `BoardDragContext<String>` toma `cells.first` como ancla, por lo que `LinesProjectionMapper` y `FitProjectionMapper` deben proyectar las celdas de cada pieza en `topology.inReadingOrder(...)` para que coincida el arrastre y la detección de victoria en Fit. La revisión de pruebas detectó nombres sin `_when_` y múltiples `// Act`/`// Assert` en `variant_presenters_test.dart`, corregidos antes de abrir el PR. |

### IA-308 · PRG-05 1/2: pantalla de carga y error de lectura — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | «/implement-story PRG-05», y la aprobación del plan propuesto («Sí, apruebo») |
| Resultado | Issue #157, PR 1 de 2: `ReadDeviceDataUseCase` y su Testing API; `BootCubit`, `openApp`, pantalla de carga y de error con «Reintentar», barra de progreso, textos es y en, splash con el color de fondo, D-288, ARQ-03 y trazabilidad |
| Modificaciones del equipo | @dicpc aprobó las tres recomendaciones: error si la lectura falla o tarda más de 4 s; al jugar sin guardar, la cuenta responde como sin conexión; aviso «No tocamos tu progreso». @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | `FakeProgressRepository.failLoads` no hacía fallar `all`, y la prueba nueva lo detectó. La revisión de seguridad mostró que el límite de 4 s no dejaba rastro en el log, aunque un comentario decía que sí |

### IA-309 · PRG-05 2/2: jugar sin guardar — solo app

| Campo | Contenido |
|---|---|
| Fecha | 12-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | «/implement-story PRG-05», y la aprobación del plan propuesto («Sí, apruebo») |
| Resultado | Issue #157, PR 2 de 2: `DeviceStorage`, adaptadores en memoria, botón «Jugar sin guardar», tienda y barra de poderes deshabilitadas, pruebas, D-283 cerrada, ARQ-03 y trazabilidad |
| Modificaciones del equipo | @dicpc aprobó el plan y las recomendaciones (D-288) y D-283 en TND-01. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La revisión encontró que un intento de arranque abandonado a los 4 s seguía corriendo y podía escribir en el dispositivo, y que dos adaptadores en memoria no cumplían el contrato de su puerto |

### IA-316 · PRG-05: Abi toma su té en la carga e ícono de la app — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`), con el subagente `architecture-reviewer` |
| Prompt | «/implement-story PRG-05» con contexto extra: seguir la versión nueva de la pantalla S01 del sistema de diseño, proponer 2 o 3 formas de animar a Abi y esperar la respuesta, y pruebas de widget. Después: «Apruebo A» (con la carpeta `Splash` del sistema), «Aun veo el icono de flutter al inciar la app», «Sí, pon a Abi» y «Sí, ábrelo» |
| Resultado | Issue #404, PR #405: Abi en capas SVG con el sorbo de seis cuadros, entradas, fundido a Inicio, «Reducir movimiento», Abi quieta en el error, ícono de la app con Abi en lugar del de Flutter, pruebas, D-289, D-290, `pantalla-carga.md`, `componentes/Splash.md`, `REVISION-DISENO.md` y trazabilidad |
| Modificaciones del equipo | @dicpc eligió la opción A (capas movidas con Flutter) frente a seis SVG o `CustomPainter`; entregó la carpeta del diseño nuevo cuando la IA avisó que la ruta indicada tenía la versión anterior; vio que el arranque seguía mostrando el ícono de Flutter y eligió a Abi como ícono. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La historia ya estaba integrada (app#396): la IA lo comprobó antes de escribir e hizo solo lo que faltaba. Las pruebas y las capturas de widget no muestran el arranque nativo: el ícono de Flutter lo vio una persona en el emulador |

### IA-317 · Siete avatares más y miniaturas en la tienda — compartido

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code, Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Prompt | «Agregue los svg de los avatars y nuevos avatars. Los avatars deberian mostrarse en miniatura al lado izquierdo de cada tarjeta en la tienda, Al igual que los iconos de los poderes», con la carpeta de los diez SVG. Después, «40 y 60» y «Sí, los dos repos» como respuesta a las preguntas. |
| Resultado | Sin Issue propio: es un cambio sobre TND-01 y TND-02. En la app, los diez dibujos en `app/assets/avatars/`, siete artículos nuevos en el catálogo, la miniatura de avatares, poderes y paquetes en la tienda y sus pruebas. En la API, la copia del catálogo. D-291 y RN-TND-02 en los dos repos. |
| Modificaciones del equipo | @dicpc entregó los dibujos, pidió las miniaturas y eligió los precios. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: verlo en un teléfono. |
| Lecciones | Con la miniatura, el precio se salía de la tarjeta en un ancho angosto; las pruebas de la pantalla lo detectaron y se corrigió. El avatar de Ajustes se recoloreaba con el tema Noche y el diseño pide no hacerlo: se quitó. |

### IA-312 · Separar responsabilidades de GameCubit y unificar emisión de estados (#367) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con subagentes de pruebas, revisión de arquitectura y revisión de seguridad |
| Prompt | «Implementar story #367, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» |
| Resultado | Issue #367, rama `refactor/t-38-split-game-cubit`. En Capa 2 (`packages/hexa_application`): `GameProgressConsolidator`, `GameProgressState`, `RecordUseCases` y `LevelProgressUseCases` (`game_progress_consolidator.dart`), `GameLifecycleCoordinator` y resultados sellados (`game_lifecycle_coordinator.dart`), más Testing APIs (`GameProgressConsolidatorTestApi`, `GameLifecycleCoordinatorTestApi` en `testing/hexa_test_support`) y sus pruebas (`game_progress_consolidator_test.dart`, `game_lifecycle_coordinator_test.dart`). En Capa 3 (`app/lib/adapters/presentation/game/`): `GameTurnNotice` y `GameReady.projected` (`game_screen_state.dart`), refactorización de `GameCubit` (`game_cubit.dart`) con punto único de emisión `_emitReady`, serialización de `usePower` y corrección de refresco de nivel/récord sin reemitir `events`. Pruebas conductuales nuevas en `app/test/adapters/presentation/game_cubit_test.dart` y `app/test/support/game_cubit_test_api.dart`. |
| Modificaciones del equipo | El usuario asignó #367 y aprobó el plan de implementación. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La prueba escrita primero en `game_cubit_test.dart` detectó que `GameCubit._keepLevel` reenviaba `events: screen.events` al refrescar `bestAttempt`. La revisión de arquitectura señaló dos parámetros de tipo sin usar en `GameLifecycleCoordinator` y casts `as` con `_sentinel` en `GameProgressState.copyWith`, corregidos simplificando los genéricos a `<C, TState>` y usando callbacks tipados sin `as`. |

### IA-311 · Sacar del Composition Root la lectura del catálogo y las decisiones de navegación (#366) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con subagentes de revisión de arquitectura, seguridad y pruebas |
| Prompt | «Implementar la historia #366, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» y «Ok pues deja en comentario en 359 lo que hay que hacer.» |
| Resultado | Issue #366 asignado, comentario de coordinación en #359, rama `refactor/t-37-catalog-and-navigation-out-of-config`. Capa 2: `LevelCatalog` (`packages/hexa_application/lib/src/level_catalog.dart`), `ResolveNextLevelUseCase` (`resolve_next_level_use_case.dart`), `StartGameUseCase.forLevels` (`start_game_use_case.dart`) con `_FamilySource` sellado, y reutilización de `LevelCatalog` en `LoadLevelsUseCase` y `GetWalletUseCase`. Capa 3: `LevelExitsCubit`/`LevelExitsState` (`app/lib/adapters/presentation/game/`) y traslado de `ActiveCellShape` a `app/lib/adapters/presentation/settings/active_cell_shape.dart` con guarda de generación en `refresh()`. Capa 4: `LevelExitsScope` (`app/lib/frameworks/ui/game/level_exits_scope.dart`), `GameExits.isLastLevel`, actualización de `fit_endings.dart`, simplificación de `game_exits_wiring.dart`, registro de `ResolveNextLevelUseCase` en `dependencies.dart`, uso de `StartGameUseCase.forLevels` en `hexa_fit_module.dart` y `hexa_sort_module.dart`, y eliminación de `level_catalog_start_game.dart`. Pruebas y Testing APIs nuevas: `NextLevelTestApi`, `LevelStartGameTestApi`, `LevelExitsTestApi`, `LevelExitsScopeDriver`, `resolve_next_level_use_case_test.dart`, `level_exits_cubit_test.dart`, `level_exits_scope_test.dart`, `start_game_use_case_test.dart` y `active_cell_shape_test.dart`. |
| Modificaciones del equipo | El usuario pidió asignar #366, dejar comentario de coordinación en #359 y aprobó el plan. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | `HexaSortScreenDriver.givenTheLevelsCannotBeRead()` tiraba la tabla de progreso (`level_results`) porque antes el cableado llamaba a `LoadLevelsUseCase`; al mover la resolución a `ResolveNextLevelUseCase` (que solo lee `ILevelRepository`), el driver se actualizó para hacer fallar `ILevelRepository` tras el inicio de partida. Las revisiones de arquitectura y pruebas detectaron operadores `!` evitables en `StartGameUseCase`, comprobaciones `is` sobre `LevelExitsState` en lugar de `switch` exhaustivo en `LevelExitsScope`, y un caso de prueba donde `order` e `id` coincidían, todo corregido antes de abrir el PR. |

### IA-310 · Separar los repositorios de los drivers locales y revisar D-156 (#365) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con los subagentes de revisión de arquitectura, seguridad y pruebas |
| Prompt | «Implementar story #365, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» |
| Resultado | Issue #365, rama `refactor/t-36-separate-local-repositories`, decisión `D-292` (reemplaza el punto 4 de `D-156`). En Capa 3 (`app/lib/adapters/repositories/`): interfaces de almacenamiento (`stores/key_value_store.dart`, `secure_key_value_store.dart`, `progress_storage.dart`, `saved_game_storage.dart`, `level_storage.dart`, `profile_storage.dart`, `spend_ledger_storage.dart`, `wallet_snapshot_storage.dart`), `progress_record_mapper.dart` compartido (DRY), `LocalProgressRepository`, `LocalSyncOutbox`, `LocalSavedGameRepository`, `LocalLevelRepository`, `LocalProfileRepository`, `LocalSpendLedgerRepository`, `LocalWalletSnapshotRepository`, `LocalSettingsRepository`, `LocalThemeRepository`, `LocalSessionStore` y `MemoryLeaderboardCache`. En Capa 4 (`app/lib/frameworks/`): drivers delgados `Drift*Storage`, `PrefsKeyValueStore`, `FlutterSecureKeyValueStore`, `AssetLevelSource` y `SavedGameStore` implementando `SavedGameStorage` (manteniendo transacciones de `DriftUnitOfWork` y cola/log `D-172`). Actualización de `dependencies.dart`, `game_wiring.dart`, `tool/check_architecture.dart` (prohíbe `frameworks/`, `drift`, `shared_preferences`, `flutter_secure_storage` y `flutter/` en Capa 3), Testing APIs (`app/test/support/`), pruebas de contrato en memoria + Drift y reapertura real de SQLite (`local_repositories_contract_test.dart`, `repository_contracts_test_api.dart`), `ARQ-01/03/04`, `.claude/rules/` y diagramas (`capas.mmd`, `clases.puml`, `clases-aplicacion.puml`). |
| Modificaciones del equipo | El usuario eligió Opción A (mover todos los repositorios locales a Capa 3 sobre drivers en Capa 4) en un solo PR tras validar el cumplimiento de la arquitectura de capas, y aprobó el plan. @DanielHaro28 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Al ampliar `_checkAdapterImports` en `tool/check_architecture.dart` para bloquear Flutter en Capa 3 se detectó que `package:flutter` sin barra final habría bloqueado `package:flutter_bloc` en los Cubits; usar `package:flutter/` evita el falso positivo. La revisión de arquitectura detectó que `LocalWalletSnapshotRepository` dejaba pasar `FormatException` de `jsonDecode` en lugar de `PersistenceException`, y la de pruebas detectó un stub duplicado en `BundledLevelsTestApi` y la ausencia de la guarda `_acted` en `RepositoryContractsTestApi`; los tres puntos se corrigieron antes de cerrar. |

### IA-318 · Soporte de Flutter Web para jugar y reanudar las cuatro variantes (#409) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con subagentes de revisión de arquitectura, seguridad y pruebas |
| Prompt | «Implementar story WEB-01, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» |
| Resultado | Issue #409 (`WEB-01`), rama `feat/web-01-flutter-web`. Sin cambios en Capas 1, 2 ni 3 (`packages/`, `app/lib/adapters/`). En Capa 4: soporte web mínimo en `app/web/` (`index.html`, `manifest.json`, iconos y `sqlite3.wasm` 3.9.2 + `drift_worker.js` 2.35.4 coincidentes con `pubspec.lock`); aislamiento de `dart:io` en `app/lib/frameworks/network/dio_api_client.dart` mediante exportación condicional (`http_connection_error*.dart`) y rechazo de redirecciones transparentes en Web; guardia `web_database_guard.dart` y `DriftWebOptions` en `app_database.dart` con URIs relativas y rechazo de `inMemory` vía `PersistenceException` para reutilizar `openApp` / `BootScreen`; captura de `UnsupportedError` en `flutter_secure_key_value_store.dart`; desbloqueo de música tras la primera interacción en `audio_facade.dart` y `audio_scope.dart` con guardas `kIsWeb` en `audioplayers_device.dart`; shell responsivo centrado (`desktopShellBreakpoint`, `maxAppWidth` en `app_sizes.dart`) y `_HexaScrollBehavior` ratón/tacto en `hexablock_app.dart`; aviso visible `HomeKeys.withoutSavingNotice` en `home_screen.dart`. Pruebas nuevas/actualizadas en `web_database_guard_test.dart`, `open_app_test.dart`, `audio_facade_test.dart`, `audio_scope_test.dart`, `hexablock_app_test.dart`, `home_screen_test.dart` y `board_view_test.dart` con sus drivers en `app/test/support/` (`mouse_gestures.dart`, `web_database_guard_test_api.dart`). Documentación web en `README.md`. |
| Modificaciones del equipo | El usuario aprobó el plan respetando estrictamente las 4 capas de Clean Architecture y avisó de que `flutter test` en Windows debía ejecutarse fuera del sandbox. `@DanielHaro28` revisó las pruebas escritas por la IA (D-59). ⚠️ completar verificación manual en Chrome real de las 4 variantes con recarga de página. |
| Lecciones | El shell responsivo inicialmente acotaba también el viewport por defecto de `flutter test` (`800×600`), lo que rompió 7 pruebas preexistentes de `game_pause_test.dart` y `how_to_play_test.dart`; se añadió `desktopShellBreakpoint` (`840` dp) para mantener ancho completo en móvil/tablet y centrar en escritorio. La revisión de pruebas detectó un bucle `for` dentro de `test(...)`, aserciones `lessThanOrEqualTo` tautológicas y `when…`/`then…` dentro de `// Arrange`, todo corregido antes del PR. |

### IA-319 · CORS configurable para Flutter Web (WEB-02) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con subagentes de pruebas, revisión de arquitectura y revisión de seguridad |
| Prompt | «Implementar story WEB-02 en API, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» y «Ok vamos» |
| Resultado | Issue `hexablock-api#116` asignado, ramas `feat/web-02-cors-origins` en ambos repos. En `hexablock-api`: módulo puro `src/common/config/cors-config.ts` (`parseCorsAllowedOrigins`, `buildCorsOptions`), integración en `src/common/config/app-config.ts` (`corsAllowedOrigins`) y `src/app.setup.ts` (`app.enableCors` solo si hay orígenes configurados, métodos `GET, POST, PUT`, cabeceras `Authorization, Content-Type`, `exposedHeaders: ['Retry-After']`, `credentials: false`, `OPTIONS` sin token), documentación en `.env.example`, `ops/docker-compose.yml` (`CORS_ALLOWED_ORIGINS`), `docs/ops/DEPLOY.md`, `docs/requirements/05-TRAZABILIDAD.md` (`RF-91`) y `docs/security/SECURITY-BASELINE.md` (`SEC-API-08`). Pruebas TDD: `test/unit/common/config/app-config.spec.ts`, `test/unit/ops/deploy-config.spec.ts`, `test/support/api/cors-http.test-api.ts` y `test/e2e/cors.spec.ts` (19 pruebas E2E cubriendo preflight, 200, 401, 429 con `Retry-After`, orígenes rechazados, lista vacía, sin `Origin` y `ConfigError`). En `hexablock-app`: actualización pareada de `docs/security/SECURITY-BASELINE.md` (`SEC-API-08`). |
| Modificaciones del equipo | El usuario aprobó el plan (incluido el PR pareado en `hexablock-app` para `SECURITY-BASELINE.md`). @DanielHaro28 revisó las pruebas escritas por la IA (D-59). Queda verificar el preflight en vivo tras desplegar en EC2. |
| Lecciones | Las pruebas unitarias detectaron que el mensaje de error de `CORS_ALLOWED_ORIGINS` contenía el ejemplo literal `http://localhost`, haciendo fallar la aserción de no reflejar el valor inválido (CWE-209); se reescribió en términos genéricos. La revisión de arquitectura señaló el alias duplicado `RuntimeEnv` / `NodeEnv`, que se unificó en `app-config.ts`. |

### IA-323 · Pruebas del título de victoria de Hexa Fit (#359) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Claude Sonnet 5.5, `claude-sonnet-5-5`) |
| Prompt | «Arreglemos el issue 359», «El 399 ya se integro puedes revisar» y «Sí, abre el PR» |
| Resultado | Issue #359, PR #415, rama `test/fit-collection-title-main`. La IA encontró que la corrección ya venía en el PR #399 junto con las pruebas del título ante error de catálogo, carga en curso e ID ausente, así que solo agregó las que faltaban en es y en: el título de colección completa con el último nivel confirmado y el título normal con un nivel siguiente (`level_exits_scope_test.dart` y `givenLevelOrder` en `level_exits_scope_driver.dart`). Sin cambios en código de producción. |
| Modificaciones del equipo | @dicpc decidió abrir el PR contra `main` una vez integrado #399. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Antes de la integración de #399, la IA vio que una prueba de Sort fallaba en ese PR porque provocaba el fallo en una segunda lectura del catálogo que ya no ocurría; no tocó la rama de otro integrante y avisó. La prueba pasaba al integrarse. |

### IA-324 · Conectar app web a la API y publicar en GitHub Pages (WEB-03) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Hydrogen Medium), con subagentes de pruebas, revisión de arquitectura y revisión de seguridad |
| Prompt | «Implementar story WEB-03, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» y «Ok» |
| Resultado | Issue `#410` asignado, rama `feat/web-03-connect-and-deploy-pages`. Reutilización de `API_BASE_URL`, `DioApiClient`, `OfflineApiClient`, `LocalSessionStore` (WebCrypto AES-GCM en `localStorage` bajo HTTPS/`localhost` vía `FlutterSecureStorage`), `DriftProgressStorage` y `SavedGameStore` aislados por `profileId`. En CI/CD (`.github/workflows/ci.yml`): job `web` (`needs: flutter`) que compila `app/build/web/` con `--base-href /hexablock-app/` y `--dart-define=API_BASE_URL`, más `deploy-pages` solo en `push` a `main` (`environment: github-pages`, `permissions: pages: write, id-token: write`, validación HTTPS estricta de `vars.API_BASE_URL` y `concurrency: pages`), manteniendo intacto `release.yml`. Script sin dependencias `tool/verify_web_bundle.mjs` para servir y comprobar el bundle bajo `/hexablock-app/` (y recarga en navegador headless en CI). Pruebas en `app/test/config/open_app_test.dart` y `app/test/support/open_app_test_api.dart` (`WEB-03 · API wiring`). Documentación en `README.md` (enlace de juego, ejecución local, configuración de Pages y rollback). |
| Modificaciones del equipo | El usuario aprobó el plan tras revisar el análisis de almacenamiento de sesión y CI/CD, y `@DanielHaro28` revisó las pruebas escritas por la IA (D-59). ⚠️ completar comprobación E2E en vivo en Chrome/Firefox tras el despliegue en GitHub Pages. |
| Lecciones | Las revisiones de seguridad y arquitectura detectaron una validación de prefijo sin separador en `tool/verify_web_bundle.mjs` (`startsWith(BUNDLE_DIR)`), un nombre de prueba acoplado a `DioApiClient` en `open_app_test.dart` y un resumen de CI desactualizado en `README.md`; todo se corrigió antes de abrir el PR. En el entorno local sin Chrome instalado, `verify_web_bundle.mjs` valida el servido HTTP bajo `/hexablock-app/` y deja la comprobación con `--require-browser` para CI. |

### IA-325 · Símbolos por color en las fichas de Sort, Fit y Lines (#158) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Claude Sonnet 5.5, `claude-sonnet-5-5`) |
| Prompt | «/implement-story D-147», «Los simbolos no serian en todos los juegos?» y «Sí, en los tres» |
| Resultado | Issue #158 (`Refs`, sigue abierto), rama `feat/d-147-tile-symbols`. Al revisar el código, la IA encontró que D-147 daba por hecho unos símbolos que nunca se habían dibujado. Agregó `TileSymbolPainter` y lo usó en las celdas de Lines y Fit y en las pilas de Sort, en reposo, en la bandeja y en las animaciones, con pruebas de píxeles (`tile_symbol_painter_test.dart`, `TileSymbolTestApi`), la trazabilidad de RNF-51 y dos notas en `EXTENSIBILITY.md` y `ESTRATEGIA-PRUEBAS.md`. |
| Modificaciones del equipo | @dicpc extendió el alcance de Sort a Sort, Fit y Lines, y dejó fuera el ajuste para ocultarlos (#158) y Merge, cuyas fichas muestran un número. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | Un documento puede afirmar que algo existe sin que exista: hay que comprobarlo en el código antes de construir encima. La revisión de arquitectura encontró que las animaciones de Lines y Fit centraban el símbolo distinto que la celda en reposo (solo se notaría con celdas que no sean hexágonos); se corrigió. |

### IA-326 · Ajuste para ocultar los símbolos de las fichas (#158) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Claude Sonnet 5.5, `claude-sonnet-5-5`), con los subagentes `architecture-reviewer` y `security-reviewer` |
| Prompt | «#418 merged, continua con el issue 158» |
| Resultado | Issue #158, rama `feat/158-hide-tile-symbols`. Ajuste «Símbolos en las fichas» (Mostrar u Ocultar) en Ajustes › Accesibilidad, visible por defecto y guardado en las preferencias; `TileSymbolScope` lo lleva desde la raíz de la app a los tableros y las bandejas. Regla RN-COM-117, requisito RF-113, historia NAV-09 y decisión D-295. Pruebas en el caso de uso, el Cubit, el repositorio, Ajustes, los pintores y las tres pantallas de juego, escritas antes que el código, salvo las de las pantallas de juego, que salieron de la revisión. |
| Modificaciones del equipo | @dicpc pidió hacer la mejora que D-147 había dejado en el *backlog*. @dicpc revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La revisión de arquitectura encontró que `EXTENSIBILITY.md` seguía indicando usar el pintor sin pasar por el ajuste, y que un pintor visible por defecto dejaba que una variante nueva lo ignorara sin ningún aviso: ahora hay que decir si los símbolos se ven. |

### IA-328 · El avatar del jugador en la pantalla de inicio — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Claude Sonnet 5.5, `claude-sonnet-5-5`) |
| Prompt | «2 Mejoras: cambiar el nombre de la app a Honeycomb Buzzle; para la pantalla de inicio, mostrar el avatar elegido por el jugador. El avatar a la izquierda y el nombre a la derecha como aparece en la imagen» (con una captura del inicio), y después «Continua» |
| Resultado | Rama `feat/home-player-avatar`, sin Issue. El inicio muestra el avatar elegido (o Abi si no hay ninguno) a la izquierda del nombre y el lema; el nombre se reduce si una palabra no cabe. Decisión D-296 y ajuste de diseño DIS-35. Cuatro pruebas nuevas de la pantalla de inicio, escritas después del código. El cambio de nombre no se repitió: ya estaba en un PR abierto de otro integrante |
| Modificaciones del equipo | El equipo pidió la disposición (avatar a la izquierda, nombre a la derecha). La IA interpretó «el nombre» como el de la app y dejó la barra superior como estaba. @dicpc revisó las pruebas escritas por la IA (D-59). ⚠️ completar: revisión del resultado. |
| Lecciones | Con el nombre nuevo, un teléfono de 360 de ancho partía «Honeycom / b»: se vio en una captura generada desde una prueba, no en las pruebas existentes. La IA tomó D-295, que ya existía, sin correr `next_id.py` antes; se corrigió a D-296 al preparar esta entrada |

### IA-315 · Estado del catálogo de niveles según P-14 (#376, parte 1 de 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Agarra las issues [#368 a #376] que están libres. Actualiza a la última versión y empieza a trabajar en esos issues; recuerda respetar las reglas del repo, no dejar deuda técnica y trabajar con calidad» |
| Resultado | Issue #376, parte 1 de 2. La plantilla de `levelcheck.py` ya no dice que los niveles esperan la respuesta del profesor: cita la respuesta a P-14 y remite la revisión del equipo a R-05 (#78), sin afirmar que se jugaron. El catálogo se regeneró y una segunda corrida no lo cambia. El README ya incrusta la arquitectura, los cuatro paneles de clases y la extensibilidad (#355), así que no cambió |
| Modificaciones del equipo | ⚠️ completar: el equipo tiene que dejar en #78 qué niveles jugó, ajustó y aprobó (R-05); la IA no encontró ese registro |
| Lecciones | R-05 se cerró el 10-12 como completada, sin comentarios. El texto del catálogo no puede afirmar una revisión humana que no tiene evidencia, así que solo dice lo que el script comprueba y dónde se registra lo demás |

### IA-313 · Pruebas de E-COM-3 y trazabilidad de los ejemplos (#375) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Agarra las issues [#368 a #376] que están libres. Actualiza a la última versión y empieza a trabajar en esos issues; recuerda respetar las reglas del repo, no dejar deuda técnica y trabajar con calidad» |
| Resultado | Issue #375. E-COM-3 con dos pruebas: en el dominio, `fitBestAttempt` y `sortBestAttempt` ordenan los intentos del ejemplo como el ranking; en el cliente, `HttpLeaderboardGateway` conserva el orden y las posiciones que da el servidor para los ejemplos publicados y para un empate que solo el servidor puede resolver (RN-COM-105, `LeaderboardJsonMother.sortLevelTiedByTime`, `thenTheRanksAre`). La matriz de trazabilidad (§3) ahora tiene la prueba de cada ejemplo, sacada de los `group` reales, y una tabla con las pruebas de las regresiones de #357, #358 y #360 (la de #359 entra con su corrección). D-294: E-CUB-1 queda fuera del alcance con TEC-08; E-SQR-1, E-TRI-1 y E-TRI-2 siguen pendientes de TEC-07 (#68) |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La auditoría pedía «identificar la prueba de dominio de E-CUB-1», pero TEC-08 se cerró como *not planned* y no hay topología de cubos: escribir solo las orientaciones habría sido una prueba sin código que probar, así que se propuso sacar el ejemplo del alcance (D-294). La columna de pruebas de la matriz tenía 22 ejemplos vacíos aunque 18 ya tenían prueba: se llenó desde los `group` reales para no depender de la memoria |

### IA-321 · Matriz de roles en el control de arquitectura (#374) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Continuemos con los issues que estábamos tratando antes, ya Daniel terminó lo que nos bloqueaba, actualiza a la última versión» (#368, #369, #374 y #376, tomados el 13-12 con «recuerda respetar las reglas del repo, no dejar deuda técnica y trabajar con calidad») |
| Resultado | Issue #374, rama `test/t-45-role-matrix-check`. En `tool/check_architecture.dart`, `_appRoles` da un rol a cada carpeta de `app/lib/` y los paquetes de dominio que no puede importar; reemplaza el control de la UI común de #363 y lo extiende a toda la UI, los *drivers*, los repositorios, los *gateways* y los presentadores. Sigue alias, rutas relativas, URIs `package:hexablock_app` y reexportaciones, y da archivo, línea, rol y paquete. Un archivo sin rol falla. `_checkRoleFixtures` corre la matriz sobre un `app/lib/` de prueba antes de mirar la app. Prueba nueva `game_wiring_aspects_test.dart` con `GameWiringTestApi`: una jugada pasa una vez por la cadena de aspectos (D-40) y la vista previa se mide sin registrarse (D-138). ARQ-01 §8 al día |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | La app ya cumplía la matriz después del refactor de #363 y #364, así que no hizo falta una lista de excepciones. Se comprobó que el control no pasa en vacío: con la matriz ciega fallan los *fixtures*, con una importación real de `hexa_variants` en un *widget* falla con su archivo y su línea, y con la vista previa registrada falla la prueba de D-138. La UI todavía importa `hexa_application` en 16 archivos (tipos como `GameKey` o `LevelAttempt`): la matriz decide sobre el dominio y deja ver la capa 2, como permite la regla de dependencias |

### IA-314 · Activación de cuenta compartida y rechazo tardío de una sesión (#371) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Agarra las issues [#368 a #376] que están libres. Actualiza a la última versión y empieza a trabajar en esos issues; recuerda respetar las reglas del repo, no dejar deuda técnica y trabajar con calidad» |
| Resultado | Issue #371. Capa 2: `AccountActivation`, que usan `LoginUseCase` y `RegisterUseCase` para el bloqueo de `SignInRule` y la secuencia borrar, activar y guardar (D-236, D-237); cada comando conserva su validación y su pedido. `GuardedSessionStore` envuelve el almacén de la sesión, hace una operación a la vez y `forgetRejected` borra la sesión solo si sigue siendo la rechazada; `DioApiClient` lo usa ante un 401 y el *composition root* registra uno solo. Pruebas: la misma secuencia para los dos comandos, con fallos al borrar, al activar y al guardar y un perfil ya existente (`account_activation_test`); el almacén con una lectura lenta (`GuardedSessionStoreTestApi`); y en el cliente, una respuesta retenida de la sesión A que llega después de que B inició sesión (`FakeServer.answersJsonLate`) |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El riesgo era real: la prueba del cliente falló antes de la corrección, porque la sesión de B quedaba en `null`. Unificar la secuencia mostró una diferencia: `RegisterUseCase` devolvía el perfil que armaba y no el que guarda el dispositivo, así que con un perfil ya existente devolvía otra fecha. Para no romper los PR abiertos que implementan `ISessionStore` (#396, #398), el puerto no cambió: la comparación vive en un decorador de capa 2. Se comprobó que la prueba de orden falla si se quita la serialización |

### IA-329 · Las estrellas de Fit se calculan una sola vez (#368) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Continuemos con los issues que estábamos tratando antes, ya Daniel terminó lo que nos bloqueaba, actualiza a la última versión» (#368, #369, #374 y #376, tomados el 13-12 con «recuerda respetar las reglas del repo, no dejar deuda técnica y trabajar con calidad») |
| Resultado | Issue #368, rama `fix/t-39-fit-stars-once`. En el dominio, `FitAttempt` (`hexa_variants/lib/src/hexa_fit/fit_attempt.dart`) calcula una vez los movimientos, el tiempo con el reloj de arena descontado (RN-HF-92) y las estrellas (RN-HF-62); `FitStars.of` recibe un tiempo opcional y sin tiempo medido no da la estrella de tiempo. La hoja de victoria (`FitProjectionMapper`) y el registro (`HexaFitModule.levelResultOf`) leen el mismo `FitAttempt`: antes la vista usaba cero sin reloj y el guardado lanzaba un `StateError`. La hoja no muestra un tiempo que no se midió. Pruebas: en el dominio, el reloj de arena en el límite y un milisegundo por encima y el intento sin tiempo; en la app, la hoja y el progreso guardado con 40 s y 40,001 s |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El refactor de #361 y #367 ya había dejado el permiso de deshacer y rehacer en la aplicación, calculado por `UndoHistory` con `allowsUndo` y con `null` para la capacidad ausente, así que esa parte del Issue no necesitó código: el PR cita las pruebas que la cubren. Las pruebas de la app en el límite pasaban también antes del cambio, porque con reloj las dos rutas daban lo mismo; la diferencia real estaba en la falta de reloj, que se prueba en el dominio |

### IA-320 · Separar la lectura de niveles de la descarga (#369) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Continuemos con los issues que estábamos tratando antes, ya Daniel terminó lo que nos bloqueaba, actualiza a la última versión» (#368, #369, #374 y #376, tomados el 13-12 con «recuerda respetar las reglas del repo, no dejar deuda técnica y trabajar con calidad») |
| Resultado | Issue #369, rama `refactor/t-40-level-source`. En la capa 2, el puerto `ILevelSource` (`bundled`, `downloaded`) y `ILevelRepository implements ILevelSource`, que suma `cursor` y `store` solo para `DownloadLevelsUseCase`. `LevelCatalog`, `StartGameUseCase`, `LoadLevelsUseCase`, `ResolveNextLevelUseCase` y `GetWalletUseCase` dependen de `ILevelSource`; en la capa 4, los módulos de Fit y Sort lo reciben y el *composition root* registra la misma instancia como `ILevelSource`. Los dobles del inicio y del siguiente nivel ya no simulan `cursor` ni `store` y leen por clave como dice el puerto. Prueba nueva: el inicio con niveles de otra figura y de otro juego en el dispositivo arma la partida solo con los suyos y los de `any`. ARQ-01 y ARQ-03 al día |
| Modificaciones del equipo | @DavidCR20 revisó las pruebas escritas por la IA (D-59). |
| Lecciones | El `_ReadLevels` que señalaba la auditoría ya lo había quitado #366; lo que quedaba era que todo el que leía niveles dependía también de los comandos de descarga, y por eso los dobles del inicio tenían que fingir `cursor` y `store` e ignoraban la clave. La prueba nueva falló con ese doble antes del cambio. Los diagramas D2 todavía nombran `ILevelRepository`; se alinean en #376 junto con el resto de los diagramas |

### IA-327 · Arquitectura y diagramas de clases al día con el código integrado (#376, parte 2) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5), con cuatro subagentes, uno por diagrama de capa |
| Prompt | «Continuemos con los issues que estabamos tratando antes, ya daniel termino lo que nos bloqueaba, actuaiza a la ultima version» y, ante la pregunta de instalar D2 0.11.0 para regenerar los diagramas, «Si» |
| Resultado | Se descargó D2 0.11.0 de los releases oficiales y se verificó con su `SHA256SUMS`; el render de las fuentes de `main` dio SVG idénticos a los del repo, así que los cambios de imagen son solo de contenido. Un script comparó los tipos declarados en cada capa con los nodos de su diagrama: faltaban 19 tipos en la capa 1, 71 en la 2, 146 en la 3 y los repositorios en memoria y los drivers nuevos en la 4 (después de #398, #399, #400, HF-07 y TND-02). Los cuatro diagramas (`docs/diagrams/d2/01..04`) se completaron y se corrigieron los miembros que ya no existen; ahora cada clase o enum público tiene su nodo (la capa 4 sigue sin los componentes del sistema de diseño, las clases de claves de prueba ni las tablas generadas de Drift), y la implementación de un puerto de otra capa se marca con `«implementa X»`. El README explica esa marca y describe lo nuevo de cada capa. `boundaries.dart` falla en Windows porque mezcla separadores en las rutas; ahora le pasa al analizador rutas de la plataforma y compara con `/`, y `dependencies.md` se regeneró (tres filas del guard web de #411). ARQ-01 distingue dependencia de llamada, explica la excepción de composición y agrega la partida activa, los presentadores, los repositorios locales y los puertos que faltaban; ARQ-03 documenta `ResolveNextLevelUseCase`, `LevelCatalog`, `GameLifecycleCoordinator`, `GameProgressConsolidator`, `LevelExitsCubit`, `ThemeCubit`, `AvatarCubit` y `LevelFamily`; ARQ-02 y ARQ-03 dejan de nombrar `WeightedRandomPieceSource` y `SecureSessionStore` |
| Modificaciones del equipo | Los diagramas escritos a mano se reemplazaron el 14-12 por los generados desde el código (#428, D-297, IA-333), así que ya no hay que revisarlos a mano. ⚠️ pendiente: revisar que las filas nuevas de ARQ-01 y ARQ-03 describen bien el refactor de `@DanielHaro28` |
| Lecciones | Los diagramas de clases se escriben a mano y nada en el CI los compara con el código, así que cada refactor los deja atrás; el chequeo de `dependencies.md` tampoco corre en el CI. Comparar los nombres declarados con los nodos encuentra lo que falta en segundos, pero los miembros solo se pueden revisar leyendo cada clase |

### IA-322 · Nombre de la app: Honeycomb Buzzle — solo app

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Claude Code (Opus 5.5) |
| Prompt | «Queremos buscar un nombre que tenga más identidad con nosotros… abejas, panales, hexágonos, pero no es solo hexágonos… dame opciones»; después, «Lo llamaremos Honeycomb Buzzle», «Se llamará así en español y en inglés» y «Sí, abre el PR» |
| Resultado | La IA propuso nombres agrupados por concepto (apicultura, comportamiento de las abejas, panal y miel) y el equipo eligió «Honeycomb Buzzle» (D-293). Cambian `appTitle` en los ARB de español e inglés, la etiqueta de Android, el título y el manifiesto de la versión web (#411), el README, la descripción del `pubspec`, dos textos del sistema de diseño y la prueba de la pantalla de carga que buscaba el nombre; DIS-34 lo registra en la revisión del diseño |
| Modificaciones del equipo | El nombre lo eligió el equipo, combinando dos de las opciones propuestas. ⚠️ completar: verlo en un teléfono angosto (la cabecera de Inicio y la pantalla de carga) |
| Lecciones | Solo cambia el nombre visible: renombrar los paquetes, las clases o el id de Android no se ve en la app, obliga a reinstalarla y habría chocado con los PR abiertos justo antes de la entrega |

### IA-331 · Sincronizar esquemas compartidos con hexablock-api (#120) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium) |
| Prompt | «lanza el PR de app con el cambio» |
| Resultado | Rama `fix/120-progress-ranking-wallet-limits` (PR pareado con `DanielHaro28/hexablock-api#124`): sincronización de `docs/contracts/schemas/level.schema.json` (cotas `int32` `2147483647` en `version` y `starThresholds`) y `docs/contracts/schemas/progress.schema.json` (cotas `int32` y separación de `batchLevelsLimit` de 1 000 niveles por sección respecto de `gameProgress`/`allProgress`). En el cliente: `ProgressMapper.readAll` acepta historiales con > 1 000 niveles por sección (manteniendo `maxBatchLevels = 1000` en `readAnswer`), `SyncProgressUseCase` divide secciones en lotes que respetan tanto `maxBatchLevels = 1000` como `maxBatchBytes = 102400` bytes UTF-8 (sumando topologías y `ranked`, manteniendo cada nivel con su resultado sin poderes y revisión), y pruebas de regresión en `http_progress_gateway_test.dart` y `sync_progress_use_case_test.dart`. |
| Modificaciones del equipo | Revisado por @DanielHaro28. |
| Lecciones | `docs-check` compara los documentos y esquemas compartidos contra la rama homónima de `hexablock-app`; sincronizar ambos repositorios en la misma rama evita el fallo de `check_shared.py`. |

### IA-332 · Panel web de solo lectura para logs y datos del juego (#125) — compartido

| Campo | Contenido |
|---|---|
| Fecha | 13-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium), con subagentes de pruebas, revisión de arquitectura y revisión de seguridad |
| Prompt | «Implementar story #125, como el skill, los sub agentes de seguridad y arquitectura de modelo hydrogen medium, tambien el de las pruebas hydrogen, me asignas el issue. recuerda DRY, SOLID.» y «A,A,A, Ok» |
| Resultado | Issue `hexablock-api#125` asignado, rama `feat/125-admin-panel` en ambos repos. En `hexablock-api`: 7 endpoints `/v1/admin/*` en `docs/contracts/openapi.yaml`, `InMemoryLogBuffer` conectado al pipeline de logs, CSP estricta para `/admin` y módulo `admin` de 4 capas con SPA vanilla. En `hexablock-app`: copia pareada de `docs/contracts/openapi.yaml`. |
| Modificaciones del equipo | @DanielHaro28 eligió las opciones A, A, A (documentar `/v1/admin/*` en `openapi.yaml`, enmascarar correos en búsquedas y servir SPA vanilla + buffer en memoria), aprobó el plan y revisó las pruebas escritas por la IA (D-59). En revisión de los PR `#127` y `#423`, se alineó `kind` (`purchase`/`power`) y los mínimos de `jars`/`units` en `docs/contracts/openapi.yaml` de ambos repositorios. Queda verificar tras el despliegue en EC2. |
| Lecciones | El subagente de arquitectura detectó que `admin-query.dto.ts` y `admin-panel.html.ts` usaban `hexa-match` y `triangle` en lugar de `hexa-merge`, `tri`, `cube` y `any` del contrato; se alinearon contra `common.schema.json`. El subagente de pruebas detectó nombres sin `_when_` y acceso directo al doble `logBuffer` desde la prueba, corregido con `givenLogs(...)` en `AdminTestApi`. |

### IA-333 · Diagramas de la app en D2, generados desde el código (#425) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 14-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5) |
| Prompt | «Vamos a afinar los diagramas de la app… los diagramas completos con todo lo que está hecho… que estén ordenados, bien organizados»; ante las preguntas, «Vista + detalle (Recomendado)» y «Unificar en D2 (Recomendado)»; después, «Daniel está tratando todos los diagramas con respecto a la API… quiero que te adaptes a lo que él hizo», con su contexto para los diagramas de la app y el visor de hexablock-api#128 |
| Resultado | `model.dart` extrae con el analizador de Dart 1114 declaraciones de las cuatro capas, con sus miembros y 5371 relaciones clasificadas (asociación con multiplicidad, dependencia, herencia, implementación); `render.py` escribe la arquitectura en anillos (`rings.py`, con la paleta y las integraciones externas del visor de la API), una vista general por capa, 58 detalles UML por parte con recuadros grises enlazados para las clases de otras partes, el modelo de datos desde las tablas de Drift, `dependencies.md` y un visor `index.html` sin red adaptado del de la API. Reemplazan a `boundaries.dart`, `architecture.py`, los cuatro diagramas escritos a mano y los `.puml` y `.mmd` con sus `.png` (D-297). `extensibility.d2` suma la configuración, la 5ª variante y las figuras de celda que tenía `extensibilidad.mmd`. Se actualizaron el README, ARQ-03 §9, ARQ-04, EXTENSIBILITY, la trazabilidad, el índice de `docs/` y el skill `new-variant` |
| Modificaciones del equipo | El equipo eligió vista general más detalle y unificar en D2; @DanielHaro28 aportó el contexto y el visor de la API. @DavidCR20 aprobó la integración el 14-12. ⚠️ pendiente: revisar los pares de composición y agregación de `render.py` |
| Lecciones | Un solo SVG con todas las clases, como el de la API, no cabe en 1 MB en la app (unos 3,7 KB por clase), así que el detalle se partió por módulo y el visor lleva los miembros como datos. La composición no se puede deducir del código: los rombos salen de pares revisados que el generador comprueba contra los campos, y tres pares de los diagramas viejos ya no existían. D2 no acepta palabras reservadas como `Direction` ni claves de más de 518 caracteres, por eso los nodos llevan prefijo y las firmas largas se acortan. `render.sh --check` detecta diagramas desactualizados, pero todavía no corre en el CI |

### IA-334 · Cierre de decisiones pendientes y evaluación crítica de `AI_USAGE.md` — solo app

| Campo | Contenido |
|---|---|
| Fecha | 14-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium) |
| Prompt | «que le falta al proyecto ahora.»; «que decisiones quedan abiertas ya deberian estar todas cerradas»; «pasalas a deciones, y agrega todo lo demas que se puede agregar a este PR para terminar» |
| Resultado | Auditoría final contra el enunciado; traslado y cierre de las 9 decisiones restantes de `docs/PENDIENTES.md` a `docs/DECISIONES.md` (`D-20`, `D-155`, `D-179`, `D-251`, `D-272`, `D-279`, `D-281`, más las renumeradas `D-298` y `D-299` por colisión de ID con `D-240` y `D-282`); reparación de la tabla rota en `AI_USAGE.md` §4.2 y redacción de las secciones §4.1 y §4.3 basadas en el historial de 334 entradas del repositorio |
| Modificaciones del equipo | Revisado por @DanielHaro28. |
| Lecciones | Revisar `docs/PENDIENTES.md` contra `docs/DECISIONES.md` antes de la entrega detectó dos colisiones de ID (`D-240` y `D-282`) que `check_ids.py` no marcaba, y 3 filas de §4.2 pegadas por error bajo el encabezado de §4.3 |

### IA-335 · La comprobación web del CI ya no falla al azar al lanzar o cerrar Chrome (#430) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 14-12-2026 |
| Herramienta | Claude Code (Claude Opus 5.5) |
| Prompt | Ante el CI de `main` que falló después de #428, «Vamos a resolverlo nosotros lo que haga falta» |
| Resultado | El trabajo `web` falló dos veces sin que la app fallara: en `main` con `ENOTEMPTY` al borrar el perfil de Chrome justo después de `SIGKILL`, y en #424 con `Timed out waiting for Chrome DevTools port` a los 15 s. `tool/verify_web_bundle.mjs` ahora espera a que Chrome termine y borra su perfil con reintentos, lee el puerto de todo `stderr` o del archivo `DevToolsActivePort` con 30 s de margen, y la comprobación de la falla simulada de Drift ya no toma un navegador que no arrancó como el rechazo esperado (`BrowserSetupError`). En local con Chrome, una corrida pasó completa y ninguna dejó perfiles; en Windows el script original además fallaba siempre con `EPERM` al borrar el perfil |
| Modificaciones del equipo | @DavidCR20 pidió resolverlo dentro del equipo en vez de esperar al autor del script |
| Lecciones | En Windows, la app a veces se queda en la pantalla de recuperación dentro de Chrome sin interfaz: con el script original, dos de tres corridas no llegaron a Inicio, aunque el error quedaba tapado por el `EPERM` del borrado. Esa comprobación solo es confiable en el CI de Linux. Un `finally` que falla puede tapar el resultado de lo que se comprobó: la limpieza también necesita sus reintentos y su tipo de error |

### IA-336 · Vaciar historial de deshacer al iniciar un turno en rescate (D-281) — solo app

| Campo | Contenido |
|---|---|
| Fecha | 14-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium) |
| Prompt | Implementación de D-281 en `hexa_engine`; «Revisa mis PR abiertos, y corrigue si hay algo mal»; «agrega IA usage, las pruebas las revise yo 1 h» |
| Resultado | Rama `fix/d-281-rescue-clears-undo` (sin Issue propio; implementa `D-281`, extendiendo `RN-POD-24` y `RN-COM-63`). Se añadió `fromRescue` a `MoveCommand`, se registró `_phase.acceptsOnlyRescuePowers` en `GameEngine._commit`, se vació el historial en `UndoHistory._record` y `UndoHistory.snapshotAfterTurn` cuando `fromRescue` es `true`, y se reenvió `engine.phase.acceptsOnlyRescuePowers` en `GameSession.snapshotAfter`. Se agregaron 3 pruebas unitarias bajo `RN-POD-24` en `packages/hexa_engine/test/session/game_session_test.dart` y helpers en `testing/hexa_test_support/lib/src/api/session_test_api.dart` |
| Modificaciones del equipo | @DanielHaro28 eligió la opción A de `D-281` (rescate como punto sin vuelta en el motor) y revisó las pruebas escritas por la IA (D-59; 1 h) |
| Lecciones | Reutilizar `_phase.acceptsOnlyRescuePowers` resuelve `D-281` de forma genérica en `hexa_engine` sin comprobar fases concretas ni conocer variantes; cubrir también `GameSession.snapshotAfter` asegura que una partida guardada al preparar un poder de rescate tampoco conserve pasos previos al tablero perdido |

### IA-337 · Sincronización final de documentos y diagramas D2 en `hexablock-app` — solo app

| Campo | Contenido |
|---|---|
| Fecha | 14-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium) |
| Prompt | «Ve que todos los documentos en APP esten acutalizados.»; «corrigue todo, y monta PR» |
| Resultado | Rama `docs/sync-delivery-docs`. Actualización de reglas por `D-281` (`RN-POD-24`, `RN-COM-63`, `RN-HM-94`), cierre de referencias a decisiones ya cerradas el 14-12 (`D-20`, `D-179`, `D-272`, `D-279`, `D-299`) en `docs/README.md`, `QUINTO-JUEGO.md`, `docs/plan/poderes-y-miel/README.md`, `02-RN-TOPOLOGIAS.md`, `EXTENSIBILITY.md`, `ARQ-02-MOTOR.md`, `PLAN-ENTREGA.md`, `ESTRATEGIA-PRUEBAS.md`, `05-TRAZABILIDAD.md`, `tool/examples_pending.txt` y `AI_USAGE.md`; corrección del nombre de tabla `wallet_snapshot` en `README.md`; y regeneración de los diagramas D2 (`docs/diagrams/d2/`) tras los cambios de `D-281` en `hexa_engine` |
| Modificaciones del equipo | Solicitado y aprobado por @DanielHaro28. El cambio del documento compartido `02-RN-TIENDA.md` (`RN-TND-21` / `D-273`, `D-296`) se agregó en el mismo PR pareado (`IA-338`) junto a `hexablock-api` |
| Lecciones | Comparar los commits posteriores a la generación de diagramas (`#428`) detectó que `fromRescue` en `MoveCommand` y `UndoHistory` (`#431`) había dejado desfasados los diagramas D2; sincronizar el documento compartido en una rama con el mismo nombre en ambos repos mantiene `check_shared.py` en verde |

### IA-338 · Actualizar `RN-TND-21` (`D-273`, `D-296`) en `02-RN-TIENDA.md` — compartido

| Campo | Contenido |
|---|---|
| Fecha | 14-12-2026 |
| Herramienta | Antigravity (Gemini 4 Neon Medium) |
| Prompt | «abrelos en API tambien y los mergeas los 2» |
| Resultado | Rama pareada `docs/sync-delivery-docs` en `hexablock-app` y `hexablock-api`: actualización idéntica de `docs/requirements/02-RN-TIENDA.md` (`RN-TND-21`) para reflejar el cierre de `D-273` (12-12, avatar local en Ajustes › Cuenta sin cambios al contrato) y `D-296` (13-12, visible en la cabecera de Inicio) |
| Modificaciones del equipo | Solicitado y aprobado por @DanielHaro28 |
| Lecciones | Mantener el mismo nombre de rama en ambos repos permite que `docs-check.yml` valide `check_shared.py` contra la rama pareada antes de integrar |

## 4. Evaluación crítica


### 4.1 Porcentaje aproximado de asistencia

| Parte | Asistencia de IA |
|---|---|
| Código de la app (`packages/` y `app/`) | ~85–90 % redactado con asistencia de IA (Claude Code y Antigravity), siempre a partir del diseño arquitectónico, las reglas de negocio y las 299 decisiones (`D-01` a `D-299`) tomadas y revisadas por el equipo |
| Pruebas automatizadas (`test/`, `testing/`) | ~85 % generadas con asistencia de IA siguiendo AAA, Object Mother y Testing API (D-176), con revisión humana por entrada (D-59) y pruebas manuales en dispositivo real |
| Documentación de planificación y arquitectura (`docs/`, `README.md`) | ~85 % redactada con asistencia de IA (Claude, Claude Code, Codex y Antigravity); todas las decisiones de diseño, alcance, nombre visual, paletas y priorización las tomó el equipo |
| Herramientas de verificación y diagramas (`tools/reference-sim/`, `tools/docs-check/`, `docs/diagrams/d2/`) | ~95 % escritas con asistencia de IA bajo especificación y validación del equipo |

### 4.2 Resultados incorrectos o mejorables y cómo se detectaron

| Problema | Cómo se detectó | Corrección |
|---|---|---|
| Una respuesta de sincronización podía omitir un récord sin poderes ya enviado (IA-275) | Revisión de seguridad del mapper | El gateway rechaza la confirmación incompleta y el resultado sigue en la cola. |
| Una interrupción entre el final de la migración y la escritura de la versión podía provocar que SQLite intentara agregar las columnas de nuevo (IA-275) | Revisión de arquitectura del ciclo de apertura de Drift | La transacción que agrega y rellena las columnas también escribe la versión. |
| Una prueba esperaba «1.234» en el contador de la tienda, pero el separador de miles en español es un espacio fino no separable (IA-289) | La prueba falló al correrla | Se espera «1\u00a0234», que es lo que escribe `homeNumberGroupSeparator` |
| Mermaid para todos los diagramas, aunque no dibuja la notación de plantilla de §4.1 | Contraste con el enunciado | Diagrama de clases en PlantUML (ADR rev. 1.4) |
| Estrellas válidas "0–3" en SEC-API-06, mientras RN-COM-108 decía 1–3 | Revisión cruzada (IA-07) | 1–3 (D-10: completar da al menos 1★) |
| E-COM-3 con un puntaje de Hexa Sort imposible (100; el mínimo es 101) | Revisión cruzada contra RN-HS-60 (IA-07) | 112 |
| Chequeo de CI que buscaba `sort`, `tri` o `hex` y daría falsos positivos con `List.sort()`, `String` o `hexa_engine` | Revisión cruzada (IA-07) | Búsqueda por identificadores completos (ARQ-01-APP §8) |
| TEC-08 decía que 2 variantes resuelven cubos; la regla cerrada RN-TOP-04 dice las 4 | Revisión cruzada (IA-07) | TEC-08 alineada con RN-TOP-04 |
| ADR admitía "argon2 (o bcrypt)"; SECURITY exige argon2id | Revisión cruzada (IA-07) | ADR rev. 1.7 |
| Tablas de Markdown rotas (SEC-AGT-05 y 07; barras `\|q\|` en RN-HEX-05 y 07) | Script que cuenta columnas (IA-07) | Separadores agregados y barras escapadas |
| La propuesta D-27 (figura en la clave del progreso) se apartaba del enunciado §5.2 | Lectura completa del enunciado (IA-07) | Dos opciones registradas en D-27 para que decida el equipo |
| G-09 figuraba como hecha, pero la plantilla de PR no estaba en los repos | Al clonar los repos (IA-08) | Se agrega con el PR #1 |
| PR sin la plantilla del repo y título sin ámbito | Pregunta del usuario (IA-08) | Título `docs(planning): …` y descripción con la plantilla |
| "Python no está instalado", cuando sí lo estaba (solo se probaron los accesos de Microsoft Store) | El usuario lo corrigió (IA-43) | Se usa `py`; los scripts de `tools/docs-check/` se corrieron antes del PR |
| `Board.==` comparaba la topología por identidad: dos tableros iguales con dos instancias de la topología eran distintos | Subagente `architecture-reviewer` (IA-43) | Las topologías se comparan por clase e `id`, con una prueba |
| Un `§` mal codificado (`Â§`) en un comentario de `board.dart` (IA-43) | Lectura del código al empezar IA-44 | Corregido en IA-44 |
| La prueba de contrato no relacionaba las vecinas con `step`, y el doble a cuadros no probaba un giro que cambia el tipo de celda | Subagente `architecture-reviewer` (IA-44) | El contrato exige que las vecinas sean las celdas a un paso; el doble gira cambiando el tipo y tiene un segundo giro básico |
| `FakeTopology.step` reconocía la dirección solo por su `id`, así que aceptaba la de otra topología | Subagente `architecture-reviewer` (IA-44) | Compara la dirección entera, y el contrato prueba que una dirección ajena lanza un error |
| `GameEngine.close()` no estaba protegido: un oyente síncrono podía cerrar el motor a mitad de un turno ya aplicado | Subagente `architecture-reviewer` (IA-45) | `close()` lanza `StateError` desde un oyente síncrono, con una prueba |
| Primera recomendación de D-95 (`enum` de motivos), cerrada para una 5.ª variante | El usuario la cuestionó (IA-45) | Jerarquía abierta `RejectionReason` (D-95) |
| El esbozo del decorador de reglas (D-96) daba derrota aunque el último movimiento permitido ganara, contra RN-COM-23 | Se compiló y corrió el esbozo con `FakeRules` (IA-46) | `evaluate` respeta primero la victoria de las reglas envueltas |
| El esbozo de `IPieceSource` en `clases-motor.puml` (la fuente guarda su generador) no permitía que Hexa Merge sacara la celda y el valor del mismo generador (RN-HM-21) | Al recorrer cómo usaría la firma cada variante (IA-47) | La fuente recibe el generador del estado y devuelve el siguiente (D-97) |
| El comentario de `Xorshift32` decía que ninguna otra semilla llegaba al estado de la semilla 0 | Relectura antes del commit (IA-47) | El comentario dice que las semillas 0 y `0x9E3779B9` dan la misma secuencia |
| El comentario de `IMonotonicClock` nombraba una variante dentro del motor | Subagente `architecture-reviewer` (IA-47) | Comentario genérico |
| El esbozo de ARQ-02 §9.7 aplicaba la racha dentro de `LinesScoring`, contra el decorador de §9.2, que envuelve solo el bono de líneas | Subagente `architecture-reviewer` (IA-47) | El esbozo y `clases-variantes.puml` envuelven `LineBonus` con `StreakMultiplier` |
| Pruebas de los dobles agrupadas por reglas (RN-COM-40, 51, 52, 83) que no comprobaban | Subagente `architecture-reviewer` (IA-47) | Agrupadas por decisión (D-56, D-97 a D-99); la trazabilidad deja esas reglas para las variantes |
| `UndoHistory` sacaba el turno del historial antes de restaurar y lo perdía si `restore` lanzaba un error | Subagente `architecture-reviewer` (IA-48) | El turno sale del historial solo después de restaurar; dos pruebas en `group('D-32')` |
| El comentario de `ILevelBased` usaba un `levelId` de ejemplo con el nombre de una variante dentro del motor | Subagente `architecture-reviewer` (IA-48) | El comentario cita el contrato de niveles |
| Dos pruebas agrupadas por una regla o decisión que no comprobaban (RN-COM-60 en la sesión, D-102 en la reentrada) | Subagente `architecture-reviewer` (IA-48) | Agrupadas por D-33 y D-32 |
| La primera recomendación de D-107 (guardar los comandos con su movimiento) obligaba a cada variante con deshacer a escribir un codec de movimientos, contra RNF-03 | Claude, al explicar las opciones a fondo para el usuario (IA-48) | Recomendación cambiada a B (solo estados), elegida por el usuario |
| Deshacer restauraba el estado entero, también la cuenta de movimientos de Fit, contra RN-HF-61 (D-10) | Pregunta del usuario sobre cómo se cuentan los movimientos para el ranking (IA-48) | `UndoHistory` conserva lo que pide la variante con `carryOver` (D-109); RN-COM-61 precisado |
| Dos pruebas de D-109 (rehacer y *snapshot*) pasaban aunque el código no hiciera lo que comprobaban | Segunda revisión del subagente `architecture-reviewer` (IA-48) | Reescritas; la de rehacer se verificó con una mutación del código |
| El plan del setup de AWS suponía la consola clásica (elegir `us-east-1`, usuario root e IAM), pero la cuenta usa la experiencia nueva, que asigna la región | Captura de la consola enviada por el usuario y documentación de AWS (IA-49) | D-108: región `us-east-2`; plan ajustado a AWS Builder ID y MFA en AWS Settings |
| Claude anticipó que `sshd -T` mostraría el `AuthorizedKeysCommand` de EC2 Instance Connect, pero mostró `none` | Salida que envió el usuario, y una segunda sesión de Instance Connect abierta antes de cerrar la primera (IA-52) | Se explicó que Instance Connect pasa la opción al arrancar el servicio; el acceso se comprobó con la segunda sesión |
| La primera versión de D-124 decía que el nivel de Fit y Sort se agregaría a `NewGameOptions`, un tipo del motor que no puede llevar el nivel propio de cada variante; el comentario del código además nombraba variantes dentro del motor | Subagente `architecture-reviewer` (IA-55) | El comentario es genérico y la pregunta quedó abierta como D-125, con una recomendación |
| Los `.puml` de clases seguían con `createSession(o: StartOptions)`, y el esbozo de ARQ-02 §3.1 llamaba a `createSession` sin pasar por `StartGameUseCase` ni por los aspectos | Subagente `architecture-reviewer` (IA-55) | `createSession(o: NewGameOptions)` en los tres diagramas; el esbozo arma `StartGameUseCase` con `AspectChain` |
| Llamó `P-xx` a una decisión nueva (D-126); en el proyecto `P-*` son las preguntas al profesor, y además la dejó abierta en `PENDIENTES.md` aunque el usuario ya la había decidido | El usuario (IA-56) | Se registró como D-126 y se cerró en `DECISIONES.md` |
| `/ai-usage` nueva editó `shuffle.dart` y dejó pendiente el número de PR | Evaluación con `skill-creator`, primera iteración (IA-57) | Solo cambia `AI_USAGE.md` y usa el Issue; la segunda iteración lo confirmó |
| `next_id.py` contaba como usados los IDs de ejemplo de su comentario y de una skill | Corriendo el script sobre los repos reales (IA-57) | Solo cuenta Markdown fuera de `.claude/`, con una prueba por caso |
| El `architecture-reviewer` sugirió escribir `const HexaLinesRules()` en `createRules()`. Dentro de una clase genérica una constante no puede usar `C`, así que Dart infiere `HexaLinesRules<Never>`, que la covarianza deja pasar al compilar | `checkVariantFamilyContract` falló al ejecutarse ("`LinesState<HexCoord>` is not a subtype of `LinesState<Never>`") (IA-60) | `HexaLinesRules<C>()` sin `const`, con un comentario que explica por qué |
| La primera versión de `checkVariantFamilyContract` guardaba la partida un turno después y sin tiempo, así que no detectaba una fábrica que olvide `saved.activeTime` o el historial de rehacer; dos pruebas de la fábrica repetían el bucle del código que probaban | Subagente `architecture-reviewer` (IA-60) | El contrato juega dos turnos, deshace uno si puede, guarda un tiempo distinto de cero y comprueba que la partida continuada vuelve a jugar; las pruebas usan valores calculados aparte y otra configuración de tablero |
| Claude integró los PR con `gh pr merge --delete-branch` y borró las ramas, que el equipo conserva | El usuario lo pidió a mitad del trabajo (IA-61) | Las 5 ramas se volvieron a crear desde el último commit de cada PR; los merges siguientes no borran ramas |
| Dentro de un mapa de entradas `TopologyEntry<Coord>`, la entrada hexagonal se infería como `TopologyEntry<Coord>` y la partida se abría con `C = Coord` (IA-62) | Prueba de widget de la partida, que falló en ejecución | Registro con `add<C>()`, que toma `C` del argumento, y una prueba que comprueba el tipo visitado |
| `StartGameUseCase` borraba la partida guardada antes de crear la nueva: si la creación fallaba, se perdía (IA-62) | Revisión con el subagente `architecture-reviewer` | Crea la sesión y después borra; prueba de RN-COM-35 para ese caso |
| La comprobación de paridad de ARB contaba las claves internas de los metadatos `@clave` (`description`) como mensajes (IA-62) | Falló `tool/check_architecture.dart` en local al agregar el primer ARB con metadatos | Lee el JSON y compara solo las claves de primer nivel |
| Al editar en lote los cuerpos de 26 Issues, un corte de conexión dejó vacío el de #52 (HM-04): el script escribía aunque la lectura hubiera fallado (IA-65) | Verificación posterior del largo y del responsable de cada Issue | Texto restaurado desde el historial de ediciones de GitHub (GraphQL `userContentEdits`); los reintentos se negaban a escribir un cuerpo sin la forma esperada |
| D-138 citaba "ARQ-02 §3.3", una sección que no existe, y `GameEngine.check` respondía aunque el motor estuviera cerrado (IA-66) | `architecture-reviewer` antes del PR | Cita corregida a §2 y §9.6; `check` lanza `StateError` con el motor cerrado, con su prueba |
| La pantalla de TEC-11 mostraba su contenido con `WidgetsApp.builder`, sin `Navigator` ni `Overlay`, así que arrastrar una pieza fallaba también en la app (IA-62, IA-67) | La primera prueba de widget del arrastre de HL-02 | `HexaBlockApp` muestra la primera pantalla como ruta, con `home` y `pageRouteBuilder` |
| D-137 pedía rebasar la rama del siguiente PR apilado, lo que exige un *force push* que SEC-AGT-02 prohíbe (IA-63, IA-68) | El *hook* de git bloqueó el *force push* al integrar la primera parte de HL-02 | Precisión de D-137 en los dos repos: merge de `main` en vez de rebase |
| El plan de HL-03 dejaba los valores del puntaje (5 puntos por celda, tope ×3) como constantes en el código, aunque RNF-11 pide leerlos de la configuración (IA-69, IA-70) | `architecture-reviewer` antes del PR | D-139: los valores pasan a `hexa-lines.json` y la fábrica se los da a las políticas |
| Una prueba de HL-04 (misma semilla, mismas bandejas) pasaba sin la implementación, porque las dos bandejas quedaban vacías y eran iguales (IA-71) | Al correr las pruebas antes de implementar, para ver que fallaran por la razón esperada | La prueba exige además que la bandeja final esté llena |
| La prueba `RN-HL §11` de HL-04 parecía cubrir todo el orden de notificaciones, pero solo ve los eventos de las reglas; el motor publica `ScoreChanged` después de todos ellos (D-94), y §11 pide el puntaje antes de la bandeja nueva (IA-71) | `architecture-reviewer` antes del PR | La prueba dice su alcance y el desajuste quedó abierto como D-140 para el equipo |
| La primera versión de HL-06 emitía el récord nuevo sobre el último estado sin copiar su vista previa, así que un arrastre durante el guardado la perdía; además, `SaveProgressUseCase` comprobaba la forma del progreso con un `if case` que no avisaría al llegar la forma por niveles (IA-74) | `architecture-reviewer` antes del PR | Se copia la vista previa (con una prueba que falla sin la corrección) y el caso de uso usa un `switch` exhaustivo; la duda sobre `IProgressModel` quedó como D-143, cerrada por el equipo con la opción A |
| La rama de IA-72 cerró D-140 en los §11 y en `DECISIONES.md` cuando el PR de HL-06 (IA-74) ya lo había hecho en `main`; dos sesiones trabajaban en paralelo | Conflicto del PR en GitHub al integrar `main` | Se dejaron los documentos de `main` y el PR quedó solo con la prueba del orden completo |
| El hook `commit-msg` de `lefthook.yml` pasaba la ruta del mensaje sin comillas, así que en un *worktree* con espacios en la ruta todo commit fallaba (IA-76) | Un commit de merge en un *worktree* falló con la ayuda de `commitlint` | `"{1}"` entre comillas, probado con un mensaje inválido y uno válido |
| Los repositorios Drift en `adapters/repositories/` (capa 3) importaban `AppDatabase` (capa 4) y `package:drift`, contra `ARQ-01-APP` §2 y `capas.mmd` (IA-92) | Subagente `architecture-reviewer` antes del PR | Movidos a `app/lib/frameworks/persistence/` (capa 4) implementando los puertos de capa 2 (D-156); la segunda revisión dio 0 bloqueantes |
| La entrada de IA del #142 usaba IA-88, que `main` ya tenía por #143, y `activate` de Drift pisaba la fecha de creación de un perfil existente (IA-94) | Revisión de los PR de PRG-03 con Claude Code | Pasó a IA-93; `activate` actualiza solo el nombre y la marca de activo, con una prueba que falla sin el arreglo |
| El plan de TEC-03 se propuso sobre una copia local de `main` atrasada 34 commits: daba por vacío `hexa_application`, que ya tenía casos de uso y `ErrorHandlingAspect`, y proponía IDs D-117 a D-120 ya usados (IA-97) | Al hacer `git pull` para crear la rama | Plan rehecho en dos PR apilados que migran lo existente; IDs desde `next_id.py` (D-160 en adelante) |
| La base `Aspect` comparaba el `runtimeType`, que incluye los argumentos genéricos: con la covarianza de Dart, un `ExceptionAspect<int, num>` podía envolver un `ExceptionAspect<int, int>` sin que lo rechazara (IA-97) | Subagente `architecture-reviewer` antes del PR | Cada aspecto da su clase sin argumentos (`kind`), con una prueba que fallaba antes del arreglo |
| D-161 ponía las excepciones como el aspecto más interno sin decir que eso cambiaba el orden de D-41, y `.claude/rules/application.md` seguía con el orden viejo (IA-97) | Subagente `architecture-reviewer` antes del PR | D-161 dice que precisa D-41 y da el orden nuevo; la regla de la capa 2 lo copia |
| `installErrorHandlers` llamaba siempre al manejador anterior de Flutter, que en *release* imprime el texto completo del error (`debugPrintStack(label: exception.toString())`), contra D-163 y SEC-MOB-05 (IA-98) | Subagentes `security-reviewer` y `architecture-reviewer`; Claude lo verificó en `flutter/lib/src/foundation/assertions.dart` | Solo se llama en desarrollo (`verbose`), con una prueba para cada caso |
| El `Redactor` no tapaba una contraseña dentro del texto de un objeto (un *record* se imprime `(email: …, password: …)`), ni un token que no fuera JWT después de `Bearer`, ni un correo usado como clave de un mapa; faltaban claves como `pwd`, `jwt`, `cookie` o `api_key` (IA-98) | Subagente `security-reviewer` | Patrones para campos secretos y `Bearer` en cualquier texto, claves redactadas, lista de claves ampliada y comparada sin `_` ni `-`, con una prueba por caso; `PlatformLogger` redacta otra vez los datos y el texto del error (IA-98) |
| El primer corte del PR 2 de TEC-03 (capa 2 en un PR y la app en otro) dejaba la app sin compilar en el primero, porque `ExceptionAspect` pasó a recibir un *logger* (IA-98) | Al armar la rama del primer PR | Corte por tema: el destino del registro primero, los aspectos de la historia después |
| Las pruebas de `AspectChain` solo miraban qué aspectos armaba, así que pasaban aunque `wrap` dejara de pasar `budget`, `describe` o `verbose`; la conversión de `ValidationFailure` a `pointer: code` no tenía prueba, y un `describe` que lanzara salía de la cadena sin pasar por `ExceptionAspect` (IA-99) | Subagente `architecture-reviewer` | Pruebas del aviso de presupuesto, del detalle con y sin `verbose`, de `ConflictFailure` y `ValidationFailure`; un `describe` que lanza se registra como su tipo de error |
| La opción A de D-125, recomendada en `PENDIENTES.md`, no resolvía Continuar: con una sola partida guardada por variante y figura (RN-COM-33), el módulo tendría que conocer el nivel guardado antes de crear la fábrica (IA-100) | Al explicar la opción a fondo, contra `StartGameUseCase` y la clave de `saved_games` | Se recomendó y eligió B con el catálogo de la figura (D-125) |
| D-122 decía que sin verificar la huella "el CI le entrega la clave a un servidor falso", y D-164 que un SDK de errores necesitaba aprobarse en APPROVED-TOOLS (IA-100) | Al revisarlas: en SSH la clave privada nunca viaja (RFC 4252 §7), y APPROVED-TOOLS es para herramientas de IA y servidores MCP | El riesgo y el control correctos quedaron en D-122 y D-164 |
| La propuesta corregida de cuadrados de D-20 decía 23 piezas; con giros de 90° son 18 (IA-100) | La IA lo notó al escribirla en RN-TOP-21 | 18 en RN-TOP-21; se avisó al usuario |
| El workflow `pr-body.yml` tenía un nombre de paso con `: ` sin comillas, inválido en YAML, así que GitHub no lo corría (IA-102) | El check `real-hours` no apareció en el PR, y `gh run list` mostró una ejecución fallida por el archivo | Nombre entre comillas, validado con el paquete `yaml` de Dart |
| `fold`, `map` y `flatMap` como métodos de `Either`: por la covarianza de Dart, `flatMap` sobre un `Left<NetworkFailure, int>` visto como `Either<AppFailure, int>` lanzaba un `TypeError` (IA-106) | `architecture-reviewer`, antes del PR; una prueba lo reprodujo | Los tres en la extensión `EitherOperations`, con la prueba que lo reproducía |
| D-172 prometía que un borrado fallido al terminar la partida no dejaba una partida para «Continuar», pero `load` y `exists` leían el disco y no lo pendiente (IA-107) | `architecture-reviewer`, antes del PR | `load` y `exists` cuentan primero lo pendiente, por clave (elegido por el usuario), y queda escrito el riesgo de cerrar la app con un borrado pendiente |
| La opción A de T-10 borraba la sesión ante cualquier fallo de lectura del almacén seguro, también uno pasajero como el llavero de iOS bloqueado, que cerraría la sesión sin motivo (IA-112) | Al explicarle la decisión a fondo al usuario | Solo se borra un valor que no se puede decodificar; un fallo de la plataforma devuelve `null` sin borrar (D-174) |
| El fragmento de `AspectChain.wrap` en ARQ-03 usaba `_sessions!`, que sin store daría un error de nulo y no el `ArgumentError` del código (IA-112) | `architecture-reviewer`, antes del PR | El fragmento valida el store igual que el código |
| El primer diagnóstico de las pruebas, hecho solo con Khorikov, dio por buenas las funciones fábrica locales de cada archivo (p. 52-53) (IA-113) | El usuario compartió las clases del profesor, que piden una Testing API y un Object Mother | Se rehízo el diagnóstico con los tres niveles del curso: D-176 y #174 |
| La primera versión de D-176 no decía dónde vive cada pieza y redactaba la excepción de los objetos de valor con dos lecturas posibles. El plan tampoco pedía que el CI vigilara `hexa_test_support` ni que el código de producción no importara ayudantes de prueba (IA-113) | `architecture-reviewer` y `security-reviewer`, antes del PR | La decisión y la subtarea 1 de #174 se corrigieron con lo que sugirieron |
| La regla nueva del CI tenía cinco problemas (IA-114): (1) solo revisaba los `*_test.dart`, así que un ayudante en `test/` podía construir un `GameEngine`; (2) excluía `hexa_test_support/lib/src/api/`, que el script nunca recorre; (3) daba un falso positivo con genéricos anidados (`isA<GameEngine<A, B>>()`); (4) `tests.md` decía que el CI prohibía tocar los dobles, y no lo hace; (5) un `!` solo estaba comprobado por un `expect` | `architecture-reviewer`, antes del PR | Se revisan todos los `.dart` de `test/` salvo `test/support/`, el patrón acepta un nivel de anidación, §5.1 y `tests.md` dicen qué comprueba el script y qué revisa una persona, y el `!` pasó a una variable local |
| La comprobación de imports de prueba en `lib/` no cubría `bloc_test`, `test_api`, `matcher` ni `fake_async`, ni los imports condicionales. Pub no los frena: en el *workspace* cada `dev_dependency` está en el `package_config` (IA-114) | `security-reviewer`, antes del PR | Se agregaron esos paquetes y el patrón revisa toda la directiva. Se probó con imports inyectados |
| La primera versión de las Testing API de los casos de uso tenía comprobaciones débiles (IA-115): (1) la prueba de D-158 seguía pasando sin la unidad de trabajo; (2) el empate con la misma fecha usaba la identidad del objeto guardado, que es una comprobación de llamadas disfrazada; (3) las pruebas de inicio pasaban aunque el caso de uso devolviera un `Left`, porque leían la partida anterior; (4) `thenStartingFails` aceptaba cualquier error; (5) un `given…` después del primer `when…` se perdía sin aviso | `architecture-reviewer`, antes del PR | (1) y (2) los decidió el usuario: otro caso de concurrencia y comparar por valor. Las pruebas de inicio exigen un `Right` y usan la partida devuelta, el fallo tiene que ser el `ArgumentError` de un tablero vacío y un `given…` tardío lanza un `StateError` |
| La primera versión de la Testing API de Hexa Lines tenía cinco puntos débiles (IA-116): (1) los `given…` de configuración no hacían nada si llegaban después de armar la partida; (2) usaba `!` sobre la partida dada sin un mensaje claro; (3) los Mothers se importaban uno al otro; (4) las pruebas de validación de `LinesState` usaban el Mother para armar estados inválidos; (5) el tamaño del tablero estaba escrito a mano (`61`) donde se quería decir "tablero vacío" | `architecture-reviewer`, antes del PR | Esos `given…` lanzan un `StateError` si llegan tarde y hay un solo getter con mensaje. Las topologías y el catálogo de dos tipos de celda pasaron a `LinesPieceMother`. La validación llama al constructor, y las pruebas usan `thenTheBoardIsEmpty` y `LinesStateMother.boardCells` |
| La primera regla del CI de D-177 dejaba pasar un import relativo o `file:` desde un `lib/` de producción hacia `testing/`, porque el patrón solo buscaba `test/`. Además, ARQ-01 §3 contradecía D-177, el driver de pantalla ignoraba en silencio un `given…` del otro modo, y E-HL-4 seguía repetido en dos archivos (IA-117) | `architecture-reviewer` y `security-reviewer`, antes del PR. Los dos encontraron el hueco del import | El patrón acepta `test/` y `testing/` por ruta relativa y por `file:`. La regla de construcción revisa también el `lib/` de `testing/`. Falla un paquete sin registrar en `packages/`. El driver lanza un `StateError` si se mezclan sus dos modos. ARQ-01 se alineó con D-177. Se probó con 9 infracciones inyectadas |
| La primera versión de D-177 dejaba `hexa_test_support` en `packages/` hasta la subtarea 10/10. Tres textos seguían diciendo "el código de prueba que no es un doble", y el CI no impedía que un paquete de pruebas volviera a `packages/` (IA-118) | El pedido del usuario de revisar los PR anteriores, y `architecture-reviewer` y `security-reviewer` antes del PR | Se movió el paquete en un PR propio. Se corrigieron el título de D-177, ESTRATEGIA §6 y §9 y un comentario del script. El patrón de imports sale de los paquetes registrados, y falla un paquete de pruebas en `packages/` |
| La primera versión de la Testing API del presentador (IA-119): (1) la prueba de una vista previa alcanzada por una jugada pasaba aunque `submit` no la invalidara, igual que la vieja; (2) `givenMovesCannotBeSaved` nombraba un fallo que no puede pasar, porque el guardado no hace fallar la jugada (D-37, D-172); (3) el 40 de las pruebas salía de una constante escondida en la API; (4) el comentario de un `then…` prometía una comprobación que no hacía, y un nombre no tenía `_when_` | Mutaciones de `GameCubit` inyectadas a mano y `architecture-reviewer`, antes del PR | `thenNoPreviewWasShown`, que lee lo emitido; `givenPlayingAMoveFails`; `givenEveryTurnScores(40)` en cada prueba que lee un puntaje; el comentario y el nombre corregidos |
| La primera versión de los Mothers del tablero (IA-120): (1) el comentario de `board_test` decía que el tablero de `BoardMother` era de 3 × 2, y el tamaño por defecto es 3 × 1; (2) la lista nueva de la excepción en ESTRATEGIA §5.1 decía que las reglas de cada variante se prueban con `FakeRules` y `FakeState`, que son dobles del motor; (3) el comentario de la librería quedó con líneas cortadas a mitad y decía que solo las Testing API arman un `GameEngine`, aunque `StubStartGame` y `FakeVariantFamily` también lo hacen | `architecture-reviewer`, antes del PR | El comentario dice el tamaño que se usa; §5.1 distingue las reglas del motor (con sus dobles) de las de cada variante (con su estado real); el comentario de la librería se rehízo a mano y nombra esos dos dobles |
| La primera versión de la Testing API del motor (IA-121): (1) las pruebas escribían `CellOccupied(FakeCoord(0, 0))`, así que conocían cómo la API traduce una celda a coordenada; (2) dos `given…` fijaban por dentro la celda 1 que después la prueba comprobaba; (3) la prueba de D-94 aceptaba cualquier `StateError`, también uno lanzado por el motor en lugar del de las reglas; (4) combinaciones de `given…` incompatibles se ignoraban sin avisar | `architecture-reviewer` antes del PR, y una mutación que lo confirmó (3) | `thenTheMoveIsRejectedBecauseTheCellIsTaken(0)` y `thenTheCheckFindsTheCellIsTaken(0)`; las celdas se pasan al `given…`; las reglas rotas lanzan un error propio que se compara por identidad; una combinación incompatible lanza un error |
| La primera versión de la Testing API de deshacer (IA-122): (1) la partida privada, guardada como una partida de cualquier estado, dejaba ver el motor y el historial, que reciben un estado: llamarlos con un estado de otro tipo compilaba y fallaba recién en ejecución; (2) para leer el generador y las jugadas preguntaba por el tipo concreto del estado; (3) combinaciones de `given…` incompatibles (una partida guardada con otra, o con el tamaño de la fila) se ignoraban sin avisar; (4) `SnapshotMother` podía devolver una partida guardada que su última jugada ya había terminado, y las reglas con azar estaban escritas dos veces; (5) el comentario de cómo se numeran los estados no explicaba los de rehacer de una partida guardada. Además, al editar con `perl` se perdieron dos interpolaciones de Dart en mensajes de error | `architecture-reviewer` antes del PR (1 a 5); las interpolaciones, al releer el cambio y por un aviso del analizador | La partida privada solo muestra lo que no recibe un estado; el generador y las jugadas se leen con funciones del tipo de estado de cada partida; una combinación incompatible lanza un error; `SnapshotMother` rechaza una partida terminada y define una sola vez las reglas con azar; el comentario se reescribió; las interpolaciones se repusieron y una prueba descartable comprobó los cuatro errores nuevos |
| La primera versión de las Testing API del tiempo activo y de la sesión (IA-123): (1) `thenTheSessionUndoesWithTheHistoryOfTheGame` y `thenTheSessionTimesWithTheTimerOfTheGame` comparaban por identidad y pasaban sin la capacidad, porque los dos lados eran `null`; (2) los `given…` de jugar descartaban el resultado, así que una jugada rechazada armaba otro escenario sin aviso, también en `UndoTestApi`; (3) una partida guardada con historial o tiempo que el juego no tiene perdía lo guardado sin avisar; (4) la prueba de seguir después de ganar no distinguía un cronómetro que vuelve a cero; (5) ninguna prueba pausaba dos veces | `architecture-reviewer` antes del PR (1 a 4) y las mutaciones a mano (5) | Los `then…` fallan si falta la capacidad; un `given…` con la jugada rechazada hace fallar la prueba en las tres API; esa partida guardada lanza un error; la prueba deja pasar tiempo antes de ganar; se agregó `should_add_up_every_stretch_when_paused_twice` |
| La primera versión de las pruebas de las topologías (IA-124): (1) varias pruebas usaban el radio por defecto de `HexMother` y esperaban resultados que solo valen en radio 2; (2) dos pruebas llamaban al Mother en el Act, que escondía `cellsOf`; (3) una prueba seguía recorriendo cinco radios dentro de una sola prueba; (4) el Mother nombraba variantes (`sortAndMergeRadius`, `linesRadius`); (5) Claude encadenó mal en §5.1 la frase nueva con la que había agregado la 7b | `architecture-reviewer` antes del PR (1 a 4); Claude al releer el párrafo (5) | Cada prueba nombra su radio; el Act llama a la topología; una prueba por radio; el Mother solo tiene `defaultRadius`; las dos frases quedaron separadas |
| La primera versión de la Testing API de los aspectos (IA-125): (1) pasaba el describidor con un *cast* a los tipos genéricos de `wrap`, que solo no fallaba porque otros métodos impedían combinarlo con el caso de uso de partida; (2) dos pruebas estaban repetidas, una en `aspect_test` y otra en `aspect_chain_test`; (3) el grupo de D-161 tenía pruebas de medir y de registrar, que son de RNF-31 y RNF-10; (4) ninguna prueba de la cadena miraba la línea `finished`, así que no se comprobaba que el resultado se redacta en desarrollo y se omite en *release* | Subagentes `architecture-reviewer` (1 a 4) y `security-reviewer` (4), y una mutación a mano de `LoggingAspect` que las pruebas viejas no mataban (4) | El describidor pasa como parámetro, sin *cast*; las pruebas duplicadas se borraron; cada prueba va en el grupo de su regla; SEC-MOB-05 comprueba también el fin del registro |
| La primera versión de las pruebas de cada aspecto (IA-126): (1) al borrar dos pruebas del registro repetidas con las de la cadena, una mutación que registraba los detalles en *release* dejó de morir en ese archivo; (2) ninguna prueba distinguía dos fallos del mismo tipo con valores distintos, ni tapaba un JWT sin `Bearer` delante; (3) tres pruebas de la cadena repetían las de cada aspecto, y dos pruebas estaban en el `group` de otra regla; (4) el puntaje de una jugada y la duración de la sesión vivían en la API, así que la prueba no veía la causa de lo que afirmaba; (5) la comprobación del tablero anterior a una jugada repetía la expresión de `MoveDescriber`; (6) la API recuperaba la jugada con un patrón de tipo sobre `Object?` y aceptaba una partida que pide sesión, contra D-40 | Mutaciones a mano contra las pruebas viejas y las nuevas (1, 2) y subagentes `architecture-reviewer` (3 a 6) y `security-reviewer`, que pidió probar el *token* con la cadena en modo detallado | Una prueba nueva de los campos de validación en *release*, una por tipo de fallo que distingue valores y una de JWT en `redactor_test`; los duplicados se borraron y las pruebas van en el `group` de su regla; `givenEachMoveScores` y `validFor` en la prueba; el tablero anterior se comprueba con las celdas jugadas; un resultado tipado y un guarda para la partida con sesión |
| La primera versión de las pruebas de la persistencia (IA-127): (1) `addTearDown` corre en orden inverso, así que la API borraba el archivo de la base antes de cerrarla y una prueba dejó una carpeta en el temporal del sistema; (2) los `then…` del estado exigían que el `when…` no hubiera fallado, así que no podían comprobar lo que queda después de un rechazo esperado; (3) cuatro mutaciones sobrevivían a las pruebas viejas y a las nuevas: la revisión de un nivel, `exists` sin mirar el perfil, `load` sin mirar la clave y una `AppException` convertida en `PersistenceException`; (4) la API silenciaba el aviso de Drift sin necesidad, escribía a mano los nombres de las tablas y leía los niveles de cualquier perfil; (5) tres pruebas comprobaban dos cosas | La primera corrida de las pruebas (1, 2), mutaciones a mano contra las dos suites (3) y subagentes `architecture-reviewer` (4, 5) y `security-reviewer`, que pidió borrar la carpeta en un `finally` | La base se cierra antes de borrar el archivo, en un `finally`; los `then…` del estado no exigen un `when…` sin error, porque un error que nadie esperaba igual hace fallar la prueba; cuatro pruebas nuevas; los nombres salen del esquema y las consultas filtran por perfil; las pruebas dobles se partieron |
| La primera versión de las pruebas de la plataforma y del resto de la app (IA-128): (1) la prueba de la familia mal formada, como la vieja, usaba una configuración sin puntuación, así que el *mapper* fallaba antes de mirar la familia; (2) una celda con un valor que no es número se aceptaba sin que ninguna prueba lo notara; (3) nada comprobaba que un *release* siga registrando el error de Flutter ni que los datos se redacten en desarrollo; (4) las líneas exactas del registro dependían del texto de `StateError`, del SDK, y el Mother repetía la ruta del archivo y navegaba el JSON con castings; (5) el API comparaba con un *record* que tenía un mapa adentro | Subagentes `architecture-reviewer` (1, 3, 4) y `security-reviewer` (3), mutaciones a mano contra las dos suites (1, 2) y la primera corrida de las pruebas (5) | Cada configuración rota cambia una sola cosa del archivo publicado, con una prueba por defecto; pruebas nuevas para la celda, el registro en *release* y la redacción en desarrollo; un error propio en las pruebas del registro; el Mother usa la ruta del módulo y un patrón; `expect` separados para el nivel, el mensaje y los datos |
| La revisión de la pila de T-15 (IA-130): (1) tres pruebas de tabla de `game_phase_test` y `game_event_test` filtraban varios casos con un `for` y un `if` en el Act, y ninguna subtarea las había separado; (2) ESTRATEGIA-PRUEBAS citaba una prueba de arquitectura de D-36 que nunca existió; (3) la skill `new-variant` y EXTENSIBILITY no pedían la Testing API, y EXTENSIBILITY armaba la fábrica a mano en la prueba del contrato; (4) `variants.md` nombraba 4 de los 6 pasos del turno; (5) Claude escribió que `registries_test` cumplía la excepción de D-176, aunque los registros no están en esa lista, y pegó una frase nueva a la de D-59 sin punto en tres entradas | Revisión de la pila a pedido del usuario; buscar cada archivo citado en los documentos; `architecture-reviewer` y `security-reviewer`, antes del PR de documentos | Una prueba por caso; la comprobación de D-36 descrita donde está (`_checkPlayTurn`); las skills, EXTENSIBILITY y `variants.md` corregidos; "no construye nada que prohíba D-176"; el punto agregado |
| El aspecto de reintentos (IA-138): (1) `Login` reintentaba un tiempo agotado, que gasta intentos del límite de login del servidor (SEC-API-04); (2) faltaban pruebas de un 429 que se repite hasta el final y de uno sin `Retry-After`; (3) `NetworkRetryPolicy` usaba `is!` en lugar del `switch` con patrones de los otros aspectos, y faltaba nombrar `IDelay` y `FakeDelay` en ESTRATEGIA-PRUEBAS y en `capas.mmd`; (4) una edición con `sed` dejó una línea repetida en un comentario | Subagentes `security-reviewer` (1) y `architecture-reviewer` (2, 3), y el control de formato antes del push (4) | El equipo eligió `connectionOnly` también para `Login`; dos pruebas nuevas; el `switch` con patrones y los documentos al día; la línea borrada |
| Una prueba de RN-HS-21 («dos bloques seguidos nunca tienen el mismo color») que no podía fallar, porque calculaba los bloques como tramos del mismo color (IA-139) | Claude, al releer la prueba antes del commit | Se borró; E-HS-GEN prueba la regla con un valor exacto, y una mutación lo confirmó |
| `SortLevelBuilder` atrapaba `ArgumentError` y convertía un error de configuración en un nivel inválido (IA-139) | `architecture-reviewer` | El tablero vacío se comprueba sin atrapar nada y la forma desconocida lanza su error |
| Las pruebas de los niveles leían las celdas con un lector más permisivo que el de la app, así que aceptaban `[1, 0, 5]` en hexágonos (IA-143) | `architecture-reviewer`, segunda pasada | Las pruebas usan la copia estricta del lector de las pruebas, y una prueba nueva lo comprueba |
| El comentario de `Xorshift32` decía que el artículo de Marsaglia "lista" la terna (13, 17, 5); su tabla trae la inversa, (5, 17, 13), y (13, 17, 5) aparece en el texto como una de las favoritas del autor (IA-158) | `architecture-reviewer`, confirmado con el texto del PDF | El comentario dice que es una de las opciones favoritas del artículo |
| Las pruebas de widget de Hexa Sort esperaban en tiempo real a que se leyeran los niveles, contra la regla de pruebas (IA-159) | `architecture-reviewer` | El *driver* lee los niveles incluidos antes de abrir la pantalla y los sirve desde memoria |
| Dos decisiones de Hexa Sort (en #215 y #216) y dos entradas de `AI_USAGE.md` (en #210) tenían IDs que `main` ya usaba con otro significado (IA-161) | El informe de revisión que trajo el usuario, comprobado contra `main` | Renumeradas con los IDs libres siguientes en las ramas de la pila |
| La descarga de niveles quedaba atascada para siempre si `hexablock-api` rechazaba el cursor guardado (400 en `/cursor`), dos cargas a la vez de la selección podían guardar un cursor viejo sobre uno nuevo, y un `hexa-sort.json` roto se tomaba por niveles inválidos (IA-171, IA-172) | El informe de revisión técnica que trajo el usuario, comprobado contra el código de `hexablock-api` | Arreglado en las ramas de #228 y #229, cada uno con su prueba (IA-175) |
| La pantalla de Hexa Sort decía «¡Nivel superado!» antes de que la cascada terminara de moverse (IA-161) | Claude lo había leído en el código al explicar la animación y el informe de revisión lo repitió | El aviso espera al final de la animación, con una prueba que antes fallaba (#216) |
| La prueba de los movimientos válidos de Hexa Sort repetía la implementación: comparaba `validMoves` con las celdas vacías (IA-151) | `architecture-reviewer` | Comprueba 18 movimientos y que la celda ocupada no está |
| La cascada de Hexa Sort usaba cuatro `!` que dependían de una invariante y no del tipo (IA-152) | `architecture-reviewer` | La cascada trabaja con las pilas del grupo, sin `!` |
| `MoveAnimation` cortaba la animación cuando la pantalla se redibujaba sin un movimiento, al revés de lo que decía su comentario (IA-153) | `architecture-reviewer` | Un estado sin eventos ya no corta la animación, salvo que cambie el tablero |
| Dos filas de la trazabilidad con una celda de más (IA-154) | `check_tables.py`: en el *job* `docs` del CI de #214 y al hacer HS-05 1/2 | Las dos filas corregidas en HS-05 1/2 (#215) y después en #214 |
| Dos pruebas de que no se puede jugar después de perder en Hexa Sort no podían fallar por esa razón, porque la celda ya estaba ocupada: una del dominio (IA-155) y otra de la pantalla (#216) | `architecture-reviewer` | La del dominio comprueba el motivo `NotAcceptingMoves`; la de la pantalla se quitó |
| D-194 daba a la pantalla común un aviso de victoria distinto del que agrega el PR abierto #209 (IA-156) | Revisión de las decisiones de los PR abiertos, a pedido del usuario, que pidió un aviso genérico | D-194 precisada con un solo aviso y `victoryTitleOf`; el código está pendiente |
| El aviso de un nivel bloqueado se dibujaba sobre el camino y recibía los toques: el nivel que tapaba no se podía elegir durante 3 s (IA-165) | La prueba de «elegir otro nivel quita el aviso» falló | El aviso deja pasar los toques (`IgnorePointer`) |
| La IA afirmó en la descripción de un PR que una entrada de `AI_USAGE.md` faltaba en `main`; ya estaba y el PR la duplicaba (IA-163) | La revisión del PR pedida por el usuario | Se quitó la copia y se corrigió la descripción |
| Un fallo al leer los ajustes mostraba «No pudimos guardar el cambio», aunque el jugador no había cambiado nada, y una prueba escrita por la IA daba ese comportamiento por bueno (IA-162) | La revisión del PR (IA-163) | `load` no deja el fallo visible; se corrigió la prueba y se agregó otra de la pantalla |
| La IA guardó los niveles descargados de forma que una sola fila rota hacía fallar la lista de niveles de toda la variante, incluidos los de la app (IA-170) | `security-reviewer` y `architecture-reviewer` antes del PR | La fila rota se omite al leer (SEC-MOB-06) y se corrigió D-202 |
| La IA cambió el comentario de `receiveTimeout` para decir que en dio 5 solo cubre hasta que empieza la respuesta, tras revisar solo el adaptador, cuando `handleResponseStream` lo reinicia con cada parte; además, un tope de 2 MiB sin margen real sobre el peor caso de una página de Hexa Sort (unos 1,46 MiB), un `Retry-After` repetido que hacía lanzar y uno enorme que desbordaba la `Duration` (IA-171) | `security-reviewer` antes del PR (el desborde) y una revisión independiente del PR (lo demás), comprobado en el código de dio 5.11.1 | El comentario dice "15 s sin recibir datos" y hay prueba del cuerpo detenido; tope de 4 MiB; `Retry-After` repetido o enorme da `Duration.zero` o un día, con pruebas |
| La IA cerró el cliente HTTP en el `dispose` de `get_it` preguntando por su tipo concreto (`if (api case final DioApiClient client)`), y escribió en las pruebas del validador JSON que ya tenía un método en `LevelJsonMother` (IA-172) | `architecture-reviewer` antes del PR | `ApiClient.close()` (vacío en `OfflineApiClient`) y la prueba usa `LevelJsonMother.sortHex008WithAStackOutsideTheBoard` |
| La primera versión de la regla de partes genéricas en `check_architecture.dart` omitía en silencio carpetas o archivos inexistentes (IA-173) | Subagente de revisión de arquitectura siguiendo `.claude/agents/architecture-reviewer.md` | Falla explícitamente con el aviso `RNF-03` si falta alguna de las rutas genéricas esperadas |
| La IA escribió en `release.yml` (TEC-04) una verificación de la firma con `keytool -printcert -jarfile`, que responde «Not a signed jar file» a un APK firmado sin v1: ningún release habría pasado (IA-181) | Build de release local antes de subir el primer tag | `apksigner verify --print-certs` de las *build-tools* |
| `appExceptionOf` daba un 500 o 503 y los cortes de conexión después de enviar como un error de red sin `timeout` (o sin traducir), y `NetworkRetryPolicy.connectionOnly` los habría reintentado en `Register` (IA-179) | Claude, al releer el aviso de T-09 en #58 antes de escribir `RegisterUseCase` | `NetworkException(timeout: true)` para todo error después de enviar, con pruebas en `group('D-184')` (D-184, D-211) |
| Al conectar la descarga de LVL-01 5/5, la IA editó `app_pages.dart` con un reemplazo de texto que no coincidió por los finales de línea CRLF y siguió sin notarlo; además, su primera prueba publicaba `sort-hex-007` y `sort-hex-008`, que la app ya trae, y no probaba un nivel nuevo (IA-196) | El registro de los aspectos en la prueba mostraba que `DownloadLevels` nunca empezaba, y `git diff` estaba vacío; después, la burbuja del nivel descargado decía 7 y no 11 | Edición con la herramienta de edición, comprobada con `git diff`, y `LevelJsonMother.sortHex011`, un nivel que la app no trae |
| Al apagar los efectos y la música casi a la vez, un cambio se perdía: cada uno leía y escribía todos los ajustes (IA-168) | El revisor `architecture-reviewer` | `SettingsCubit` hace los cambios uno tras otro; prueba que apaga los dos sin esperar |
| La IA escribió colores con opacidad en el widget cuando ya había tokens del tema para eso, y uno no coincidía con el del sistema (IA-168) | El revisor `architecture-reviewer` | Se usan `track`, `cellEmpty` y `tileStroke` |
| La IA puso las decisiones nuevas al final de `DECISIONES.md`, dentro de las respuestas del profesor (IA-168) | Las reseñas del PR | Pasaron a las decisiones del equipo (IA-194) |
| La cola de cambios de los ajustes dejaba fuera la carga, así que una respuesta tardía podía pisar un cambio, y dos toques rápidos en un interruptor pedían lo mismo (IA-168) | Las reseñas del PR | La carga y los cambios van en una sola cola y el valor se decide al ejecutar; pruebas nuevas (IA-194) |
| Dos eventos iguales de una cascada hacían sonar el segundo antes de su cuadro, que quedaba mudo (IA-192) | El revisor `architecture-reviewer` | Cada cuadro avisa una sola vez; prueba con dos eventos iguales, comprobada quitando el arreglo |
| El adaptador de audio guardaba también un fallo, así que un error al configurar o cargar dejaba sin sonido hasta reiniciar (IA-192) | El revisor `architecture-reviewer` | Un fallo no se guarda y la siguiente llamada reintenta |
| `MoveAnimation` reportaba los eventos con los que se construía, así que una pantalla reconstruida habría repetido el sonido de la última jugada (IA-192) | La reseña de #247 | No reporta al construirse; prueba comprobada antes del arreglo (IA-207) |
| La IA dejó en `GameCubit.leave()` la sesión viva después de borrar la partida, así que una pausa al pasar a segundo plano la volvía a guardar; además se perdía una pausa pedida mientras la partida arrancaba y un guardado lento podía borrar de la pantalla el aviso del récord (IA-195) | `architecture-reviewer` antes del PR | `leave()` suelta y cierra la sesión, la pausa pedida se aplica al mostrarse la partida y una pausa ya mostrada no se vuelve a emitir; con pruebas en `game_cubit_test` |
| La IA creó la cola de las partidas guardadas a partir de un `Future` completado en el constructor: 36 pruebas de pantalla quedaban colgadas, porque las escrituras corrían en la zona de quien armó la app (IA-197) | Toda la suite de la app, que no terminaba | La cola no crea ningún `Future` hasta la primera escritura |
| La IA descartaba una partida ilegible borrando su clave aunque entretanto se hubiera pedido guardar otra, que se perdía (IA-197) | `architecture-reviewer` y `security-reviewer` antes del PR | Solo se borra si la clave no tuvo otra operación desde que se empezó a leer, con una prueba que primero falló |
| La IA dejó que continuar o reiniciar actuaran mientras la partida se estaba cerrando, y que una pausa al pasar a segundo plano durante un reinicio se perdiera (IA-199) | `architecture-reviewer` antes del PR | El cubit ignora esas acciones mientras sale o reinicia y aplica la pausa a la partida nueva, con pruebas (tres fallaban antes; la de salir durante un reinicio ya pasaba por casualidad) |
| La IA escribió una prueba de reinicio que no hacía ninguna jugada antes, así que pasaba aunque reiniciar no cambiara nada (IA-199) | `architecture-reviewer` antes del PR | La prueba desliza el tablero antes de reiniciar y comprueba que vuelve a quedar como al principio |
| La IA dejó que una tarjeta de Inicio respondiera antes de saber si había partida guardada: un toque empezaba una nueva y la borraba (IA-200) | `architecture-reviewer` antes del PR | La tarjeta no abre nada mientras carga, con una prueba que primero falló |
| La IA usó el menú de la tarjeta sin consumir el toque que lo cierra, así que tocar la tarjeta para cerrarlo abría la partida (IA-200) | `architecture-reviewer` antes del PR | `HexaMenu` consume ese toque, con una prueba que primero falló |
| La IA recomendó dejar Atrás en la victoria diciendo que «Nueva partida» guardaría ese récord, sin notar que la partida guardada es la del turno anterior (IA-199, IA-200) | La revisión de la parte 4 | Se le explicó a la persona, que mantuvo la opción, y D-220 lo dice |
| El aviso de partida dañada se mostraba un instante junto a una tarjeta que todavía ofrecía «Continuar» (IA-200) | La reseña del PR de la parte 4 | El aviso aparece después de volver a leer las tarjetas (IA-209) |
| El criterio del mejor intento de Sort recomendado en la configuración (capa 4), fuera del dominio, por leer D-156 como si decidiera dónde vive la regla (IA-198) | Pregunta de @DanielHaro28: decidir el mejor intento es responsabilidad del dominio | La regla de cada variante en su carpeta de `hexa_variants`, genérica en el intento, sobre una sola clase del motor que compara por criterios en orden (D-230) |
| «Siguiente nivel» con `pushReplacement` dejaba la selección de niveles sin recargar al volver del nivel nuevo (PRG-01) | `architecture-reviewer` antes del PR; las pruebas abrían la partida sin pasar por la selección | `AppNavigator.replace` pasa la espera a la ruta nueva (`Route.popped`) y `push` espera la cadena; prueba que abre el nivel desde la selección (IA-208) |
| El tablero de Merge que gana sin deslizamientos suponía la ficha nueva que da la semilla, y con un 2 la victoria aún dejaba seguir (IA-210) | La prueba, al correrla | Se cambiaron los valores para que la casilla vacía quede entre un 8 y dos 4 |
| La guarda contra el doble toque nunca se soltaba si «Ver todos los niveles» no lograba salir de la pantalla (IA-210) | El revisor `architecture-reviewer` | `back` devuelve si salió y la guarda se suelta si no |
| La prueba de D-197 reescrita esperaba que ganar guardara el nivel, algo que todavía no hace la rama (IA-210) | La prueba falló también con el arreglo | Vuelve a simular el guardado mientras el nivel está abierto |
| ARQ-03 decía que `GameCubit` «rechaza» recibir récord y niveles a la vez, pero es un `assert` que no corre en release; y el paso `whenTheScreenTriesToBeCreated` de la Testing API esquivaba la regla de un solo `when` (IA-211) | `architecture-reviewer` antes del push | El documento y `cubitFor` dicen que se comprueba en depuración y en las pruebas; el paso deja registrado el rechazo y la Testing API no admite otro `when` después |
| La IA apiló la descarga de API-03 5/5 sobre la rama del PR de PRG-04 sin ver que estaba 14 commits detrás de `main`, sin la base de la sincronización (IA-205) | La IA, al no encontrar `SyncTestApi` ni `DriftSyncOutbox` en la rama | DanielHaro28 eligió unir `main` en esa rama; la IA resolvió los conflictos y corrió todas las pruebas antes de subirla |
| `PullProgressUseCase` guardaba lo descargado en el perfil leído antes de la petición, aunque otra cuenta iniciara sesión mientras viajaba, y la regla de Fit tomaba un intento sin tiempo como el más rápido (IA-205) | `security-reviewer` y `architecture-reviewer` antes del PR | Vuelve a leer el perfil activo dentro de la transacción y no guarda nada si cambió, con su prueba; un intento sin tiempo cuenta como el más lento |
| `ImportGuestProgressUseCase` guardaba en la cuenta solo los niveles que mejoraban: con Drift se mezclaban, pero el *fake* de prueba reemplazaba todo el progreso y las pruebas, con un nivel, no lo veían (IA-206) | `architecture-reviewer` antes del PR | Guarda el progreso consolidado completo; el *fake* deja como estaba un nivel que no cambió, como Drift, y una prueba con dos niveles en la cuenta lo fija |
| La IA cerró el merge de la rama de PRG-04 con marcadores de conflicto en `dependencies.dart` (IA-212) | La IA, al buscar marcadores después del commit | Los quitó y rehízo el commit del merge, sin subir; el analizador quedó limpio |
| La primera prueba de dos descargas a la vez en `SyncCubit` pasaba sin el arreglo (IA-212) | Correr la prueba antes del arreglo | El escenario simula una red que tarda en responder `isOnline()`, como describe la reseña, y la prueba falla sin el arreglo |
| `LoginUseCase` activa la cuenta nueva antes de guardar su sesión: una descarga pendiente de la cuenta anterior relanzada en ese momento podría guardar su progreso en la nueva (IA-212) | `security-reviewer` | D-236: el login y el registro borran la sesión anterior antes de activar el perfil (IA-215); la implementación, en #267 |
| `ImportGuestProgressUseCase` tomaba entera una sección de niveles de un juego sin regla cuando la cuenta no tenía nada, contra su propio comentario y D-226 (IA-206) | La reseña del 07-12 | Se queda con el invitado, como en la descarga; prueba que fallaba antes (IA-213) |
| La IA registró los casos de uso del import como `ICommandService<(), bool>` y `<(), int>`, que chocarían en get_it con cualquier otro sin parámetros, y `SyncAfterImport` pedía sincronizar aunque la cuenta ya superara al invitado en todo (IA-206) | La reseña del 07-12 | Comandos con tipo propio y `GuestImport(taken, saved)`; pruebas de registro y sin nada guardado (IA-213) |
| `DriftProgressRepository.all` leía las dos tablas y volvía a cargar cada juego (N+1), y guardar el mismo récord lo marcaba pendiente, contra lo que dice el puerto (IA-206) | La reseña del 07-12 y el contraste con Drift | Dos lecturas con los *mappers* de `load`; el récord sin cambios queda como estaba, en Drift y en el *fake* (IA-213) |
| La IA descartó poner la regla de mejor intento en el módulo de la variante por un ciclo de construcción que no existe: `GameWiring` no usa los registros (IA-215) | `architecture-reviewer` antes del PR | D-232 pasó de la opción A a la F, la que había descartado |
| La IA dio por cerrada la ventana del login porque «Iniciar sesión» solo se ofrecería al invitado, pero Ajustes lo ofrece con una cuenta activa (IA-215) | `security-reviewer` antes del PR | D-236 pasó a la opción B: el login borra la sesión anterior primero |
| El documento de pendientes recomendaba mostrar `max(puntaje, récord)` «como los marcadores», pero los marcadores muestran el récord guardado y RN-HL-70 lo exige (IA-215) | Contraste con el código y con `02-RN` | D-235: el récord guardado y un chip «¡Nuevo récord!» |
| La prueba de la hoja con texto grande pasaba en la ventana de prueba de 800 px, donde las tarjetas sobran de espacio, así que no probaba nada (IA-216) | La IA lo notó al ver que pasaba a la primera | La prueba usa un teléfono de 360 dp (`givenANarrowPhone`) |
| La revisión de seguridad marcó que el envío de la cola (`SyncProgressUseCase`) lee el perfil activo y después envía con el token del momento: un inicio de sesión en medio enviaría los resultados de la cuenta anterior con el token de la nueva. Es anterior a T-23, y D-236 lo reduce sin cerrarlo (IA-216) | `security-reviewer` antes del PR | D-237 (opción C con A): login y registro solo sin otra cuenta con sesión válida, y el envío se detiene si cambia el perfil activo |
| La primera versión de D-237 rechazaba el login con cualquier cuenta activa, así que una cuenta con la sesión caducada (RN-COM-87) o sin sesión (D-174) no podía volver a entrar sin cerrar sesión (IA-216) | Segunda pasada de `security-reviewer` sobre el cambio | La regla mira si la sesión es válida, como `SessionAspect` (`SignInRule.blocks`), con dos pruebas por caso de uso |
| Al agregar textos, un script que reescribía los ARB como JSON borró la clave `backToMenuAction`, que está repetida en `main` (IA-217) | `git diff` de los ARB antes del commit | Se restauraron los archivos y los textos se agregaron al final, sin reescribir lo que ya había |
| La primera versión limpiaba la cuenta que muestra Ajustes desde el widget, al oír el estado del presentador; si el jugador salía de Ajustes antes de que terminara el cierre, Ajustes seguía mostrando una cuenta que ya había cerrado sesión (IA-220) | `architecture-reviewer` antes del PR | `ForgetAccountAfterLogout` la limpia al terminar `Logout`, como `PullAfterLogin` |
| La IA escribió una prueba de «dos toques a la vez» que pasaba también sin la guarda, porque cerrar sesión dos veces da el mismo resultado (IA-220) | La IA lo notó al revisar qué comprobaba cada prueba | Se borró la prueba; la guarda queda documentada en el presentador |
| La primera versión de la marca de récord nuevo se perdía si, con la partida ya terminada, llegaba un movimiento rechazado o con fallo: esas dos ramas de `GameCubit.submit` no la pasaban (IA-221) | `architecture-reviewer` antes del PR | Las dos ramas pasan `newRecord`, como las demás |
| La partida guardada de Hexa Fit aceptaba una pieza colocada en celdas que no eran las de su forma, y el máximo de 3 estrellas quedó repetido en varios sitios (IA-230) | `architecture-reviewer` antes del PR | El codec compara las celdas de cada pieza con su forma, con una prueba; `LevelSummary.maxStars` es el único valor de la pantalla |
| La carpeta de niveles de Hexa Fit no estaba declarada en `pubspec.yaml`: la selección no tenía niveles (IA-230) | Las pruebas de la pantalla fallaron | Se declaró `assets/levels/hexa-fit/` |
| La IA encadenó un `git commit` después de las pruebas sin que un fallo lo detuviera, y confirmó en local un merge con marcas de conflicto (IA-230) | La salida del análisis y de las pruebas del mismo comando | Conflicto resuelto y commit reescrito antes de subir; después, cada rama de la pila se verificó por separado |
| La IA daba por anotadas las subtareas en el Issue #38, y no estaban (IA-230) | Al leer el Issue después de abrir los PR | Se agregaron en un comentario con el enlace de cada PR |
| El plan de HF-02 pedía un PR de dominio, pero el estado, colocar, las reglas y la fábrica ya estaban en `main` por HF-01 (IA-233) | La IA leyó el código y D-240 antes de proponer el plan | Se propuso un solo PR de pantalla y dicpc lo aceptó |
| El destino del arrastre del tamaño de la figura no veía el dedo, y la vista previa nunca aparecía (IA-233) | Las pruebas de vista previa fallaron y una medición mostró el dedo fuera de la figura | `FitBoardTarget` cubre la pantalla y la figura solo calcula el ancla (D-249) |
| La IA decidió sola, al escribir la decisión de HF-03, que el botón «Rotar» usa la primera rotación básica de la topología y que el eje en 3D queda para después; el equipo no había elegido eso (IA-234) | `architecture-reviewer` lo marcó como bloqueante: una regla de juego elegida en el widget | Se citó la decisión en el código y se abrió un pendiente con opciones y recomendación para el eje en 3D y el ángulo de la animación; el equipo debe confirmarlo |
| Un reemplazo de varias líneas con `perl` no se aplicó a `fit_tray.dart` y solo cambió el `import`, sin avisar (IA-234) | `git diff --stat` mostraba una sola línea cambiada en el archivo | Los cambios se rehicieron con ediciones exactas y las pruebas de pantalla pasaron |
| El CI obligó a quitar E-HF-1 de los ejemplos pendientes al existir una prueba con su ID, aunque solo cubre el paso 3 (IA-234) | `check_examples_covered.dart` falló | Se quitó del archivo y se dejó escrito en la trazabilidad que los pasos 2 y 5 se prueban con HF-05 y HF-06 |
| Un `then` de la `HexaFitTestApi` exigía que el movimiento fuera aceptado, y la prueba de mover a una celda ocupada, que debe ser rechazada, fallaba por eso y no por la regla (IA-235) | La prueba falló con «is not an instance of AcceptedMove» en una ejecución del dominio | Se agregó `thenThePieceIsOn`, que solo mira el tablero |
| Los casos de vista previa de colocar y de mover repetían el mismo cálculo, y el arrastre de una pieza colocada no limpiaba la vista previa al terminar, a diferencia del de la bandeja (IA-235) | `architecture-reviewer` antes del PR (sugerencias, sin bloqueantes) | Un ayudante `_previewOn` y un `onDragEnd` que limpia la vista previa |
| Al guardar el nivel ganado, el `GameCubit` volvía a emitir el estado sin los eventos del movimiento; con un guardado rápido, la pantalla nunca animaba la cascada de Hexa Sort (IA-239) | La prueba `should_wait_for_the_cascade_when_it_wins_the_level` falló al correr todas las pruebas | Esa emisión conserva los eventos, que la pantalla anima una sola vez |
| El tiempo de la victoria se cortaba a segundos mientras las estrellas comparan milisegundos: 40,5 s se leía «0:40» sin la estrella de «≤ 0:40» (IA-239) | `architecture-reviewer` antes del PR | El equipo eligió redondear hacia arriba en la victoria (D-255), con una prueba |
| El mejor intento desaparecía de la hoja si llegaba una vista previa tardía: `preview` y `clearPreview` no lo copiaban (IA-239) | `architecture-reviewer` antes del PR | Las dos emisiones pasan `bestAttempt` |
| Separar `timelineOf` y `overlayPainterOf` en `GamePage` obligaba a las tres variantes a hacer un `switch` por tipo concreto sobre `MoveTimeline` (no `sealed`); además había operadores `!` evitables (`lerpDouble(...)!`), `CellPainter` instanciado en cada `paint()` y `shouldRepaint` sin comparar `geometry` ni colores (IA-240) | Subagente `architecture-reviewer` antes del PR (1 bloqueante y 3 sugerencias) | `MoveOverlay` empareja `MoveTimeline` con su builder tipado (cero downcasts), interpolación lineal directa sin `dart:ui` ni `!`, inyección de `CellPainter` por constructor y `shouldRepaint` completo |
| `_AnimatedSheetEntranceState.build()` fugaba instancias de `CurvedAnimation`, la entrada (swipe/drag/Deshacer) no se bloqueaba durante `playing`, `MoveAnimation` descartaba `_pending` al interrumpirse y no cancelaba con `const []` consecutivos, `LinesMoveTimeline` perdía el color al borrarse la pieza entera y los painters usaban `Color.fromRGBO` literales (IA-240) | Revisión técnica y auditoría de arquitectura posteriores al PR (#302) | `CurvedAnimation` en `initState`/`dispose`, `IgnorePointer(ignoring: playing)` + `!playing && canUndo`, flush de `_pending`, guarda `oldWidget.board != widget.board`, respaldo con `previousState`, colores de tema y pruebas nuevas (IA-244) |
| Flip 3D tenía el eje de volteo invertido (giro lateral) y extrusión cizallada, `_paintFlying` dibujaba sombras sobre discos voladores sin ordenar por profundidad, `paint()` creaba `TextPainter`/`Path`/`Paint` por frame, `CellsPainter` hacía downcast a `PolygonCellPainter`, `SortAnimationPainter` instanciaba `SortCellPainter` en `paint()`, `AppMotion.sortLandingBounce` no se usaba y `SortTray` recortaba pilas de 4 discos (IA-241) | Revisión técnica y auditoría de arquitectura posteriores al PR (#304) | `CellPainter` unificado sin downcast, DI en `SortAnimationPainter`, proyección de Flip 3D en Dart con dos pasadas ordenadas en `_paintFlying`, culling de aristas traseras y caché de `TextPainter`/`darken`, memoización en `_TransferPhase`, padding en `SortTray` y verificación real de píxeles en tests (IA-245) |
| El aviso de sesión vencida quedaba atascado al crear cuenta nueva, se ocultaba en el siguiente `sync()` tras un 401, no pausaba partidas cronometradas al tocarlo, medía 40 dp con doble borde, importaba `flutter_bloc` desde `components/` y faltaba la prueba `SEC-MOB-04` de 401 (IA-237) | Revisión técnica y auditoría de seguridad posteriores al PR (#297) | `RegisterUseCase` dispara `sync()`, `SyncCubit` preserva `SyncNeedsSignIn`, `GamePage` pausa al tocar, `HexaNoticeBanner` (48 dp, superficie única) queda puro en `components/`, `SessionExpiredNotice` pasa a `ui/sync/` y se añadió la prueba `SEC-MOB-04` (IA-243) |
| `AccountScreen` llamaba dos veces a `TextInput.finishAutofillContext()`, dejaba el foco de teclado activo detrás de `_GuestImportSheet` y permitía que Atrás en `asking` hiciera pop directo sin pasar por `skipGuestImport()` (IA-236) | Revisión técnica posterior al PR (#294) | `PopScope` bloquea el pop directo en `asking` y llama a `skipGuestImport()`, `ExcludeFocus` bloquea el foco detrás de la hoja, `_GuestImportSheet` recibe props mínimas y se añadieron pruebas de borde (IA-247) |
| El «?» de la barra, tocado con la partida en pausa, la habría reanudado al cerrar la ayuda, y las cantidades de las reglas (piezas de la bandeja, fichas de una meta) estaban escritas a mano en los textos (IA-248) | `architecture-reviewer` antes del PR (sugerencias, sin bloqueantes) | En pausa solo abre la ayuda y vuelve a la pausa; las cantidades salen de las constantes de las variantes |
| El nombre de la figura se buscaba con el id `triangle`, pero el del contrato es `tri`: al registrar triángulos, Ajustes y la clasificación habrían mostrado el texto sin traducir (IA-261) | Subagente `architecture-reviewer` antes del PR | Se corrigió el id, con una prueba que falló antes del cambio |
| La figura activa solo se volvía a leer en Inicio: al iniciar sesión desde una partida, «Siguiente nivel» usaba la figura de la cuenta anterior (IA-261) | Subagente `architecture-reviewer` antes del PR (sugerencia) | Se vuelve a leer cada vez que cambia la cuenta con la sesión iniciada |
| La IA escribió el código de ECO-01 antes que sus pruebas, al revés de `/implement-story` §3 | La IA lo advirtió al correr las pruebas (IA-260) | Tres mutaciones del código para confirmar que las pruebas fallan por la razón esperada; las siguientes historias empiezan por las pruebas |
| E-ECO-2 usaba, con el perfil de E-ECO-1, una Bomba pagando su precio, aunque ese perfil tiene la Bomba del logro de Lines y RN-POD-11 gasta primero el inventario | La prueba de E-ECO-1 con el `economy.json` real (IA-262) | E-ECO-2 usa dos Bombas, la del regalo y una pagada: los números no cambian |
| El filtro de pausa del cubit ignoraba el rescate | Prueba de segundo plano en POD-01 (IA-273) | Se consulta la transición de pausa de la fase y se comprueba la reanudación |
| El cobro se confirmaba antes de guardar el turno de poder (IA-274) | Revisiones de arquitectura y seguridad | Se guarda el turno junto con el gasto y se comprueba la reversión con un fallo de escritura en SQLite. |
| HL-07: la primera implementación activaba el rescate antes del diálogo y mantenía v1 al cambiar los datos guardados | Revisiones de arquitectura y seguridad | Se difirió la activación a POD-03 y se agregó lectura de v1 al publicar el códec v2 |
| Los avisos de los modificadores hablaban de una sola pieza («La pieza con candado no gira»), aunque las reglas permiten varias: un nivel descargado con dos mostraría un texto falso (IA-279) | Subagente `architecture-reviewer` antes del PR (sugerencia) | Textos en plural en es y en, con las pruebas de pantalla actualizadas |
| Un archivo de apoyo de las pruebas quedó sin formatear después de editarlo con un script, y el CI lo habría rechazado (IA-279) | `dart format --set-exit-if-changed` sobre los archivos cambiados, después de traer `main` | Se formateó en un commit aparte |
| HL-08: la animación inicial incluía la ficha cuyo hielo se rompió y el bono de flor se calculaba fuera de la política de puntaje | Revisión de arquitectura de IA-281 | La animación usa las celdas realmente vaciadas y la política agrega el bono a partir del evento de la flor |
| Los avisos de Sort se comprimían junto con la animación con movimiento reducido y el códec admitía tableros que omitían una celda de miel | Revisiones de arquitectura y seguridad (IA-278) | Mantener la duración de los avisos con movimiento reducido y descartar guardados cuya forma no coincida con su nivel |
| HF-07: los 20 s del Reloj de arena eran una constante del módulo; un deshacer conservaba la lectura del Ojo de abeja; sin cronómetro el Reloj acreditaba tiempo que no se detuvo (IA-282) | Subagente `architecture-reviewer` antes del PR | Los 20 s salen de `assets/config/hexa-fit.json`; el deshacer borra la lectura; sin cronómetro no se arma el movimiento del Reloj |
| HF-07: el dominio quedó en 89,8 % de cobertura (mínimo 90 %) porque no se corrió `tool/coverage_gate.dart` antes del PR (IA-282) | El CI falló en la puerta de cobertura (D-58) | Pruebas de valor de los tipos nuevos y tres del Ojo de abeja; el dominio sube a 92,7 % en la medición local |
| La elección de tema de una cuenta, en cola tras una lectura, se guardaba en el invitado si cambiaba el perfil antes de ejecutarse (IA-294) | Revisión de arquitectura, reproducida con una prueba de `theme_cubit_test` | `ThemeCubit.choose` comprueba el perfil antes de llamar al caso de uso |
| Una victoria que permitía seguir podía dejar un cobro sin el turno correspondiente (IA-295) | Revisión de seguridad y prueba de reapertura antes de elegir | Aplazar el cobro hasta confirmar la elección en la misma transacción que el tablero o el resultado. |
| El repositorio de perfiles falso conservaba el `avatarId` que llegaba en `activate` de un perfil nuevo y el de Drift lo descarta, así que una prueba con el falso podía pasar y fallar en el teléfono (IA-296) | Revisión de arquitectura | El falso descarta el avatar en `activate` y hay una prueba de Drift que comprueba que el avatar de una cuenta no llega al invitado |
| La prueba de Fit esperaba «Nivel 18 de 18» al completar todos los niveles (IA-287) | La selección ya mostraba las 54 estrellas y el mensaje de finalización | Se verifican «¡Todo completado!» y «Estrellas 54/54». |
| Al volver de Cuenta se podía ver y reanudar la partida durante la consulta del perfil (IA-286) | Revisiones de arquitectura y seguridad | Se oculta el tablero y se bloquea Atrás hasta validar el perfil. Dos pruebas de widget demoran la respuesta. |
| La IA propuso dibujar los símbolos solo en Sort, porque RNF-51 solo lo nombra, aunque el sistema de diseño dice que cada color de ficha lleva uno (IA-325) | @dicpc preguntó si no eran en todos los juegos | Se extendió a Sort, Fit y Lines antes de escribir código. |
| La IA anotó la decisión del avatar del inicio como D-295, un ID que `main` ya usaba para los símbolos de las fichas (IA-328) | La IA vio el ID en la entrada IA-326 al preparar el registro; `check_ids.py` no detecta definiciones repetidas | Se renumeró a D-296 con `next_id.py` antes del commit |
| `admin-query.dto.ts` y `admin-panel.html.ts` listaban `hexa-match` y `triangle` en lugar de `hexa-merge`, `tri`, `cube` y `any` del contrato (IA-332) | Revisión de arquitectura contra `docs/contracts/schemas/common.schema.json` | Se alinearon `GAME_IDS`, `TOPOLOGIES`, `LEVEL_TOPOLOGIES` y los `<select>` del panel con el contrato |
| Una prueba del `GameCubit` esperaba que Hexa Merge no tuviera botón de rehacer (`canRedo` nulo), pero el cubit no puede saber si una variante admite rehacer: `IUndoable` no lo dice | La prueba falló al correrla (IA-238) | Se quitó la prueba y se documentó que `canRedo` es `false` en Merge, cuya pantalla no dibuja el botón |
| La primera versión del fundido a Inicio dejaba que un toque llegara a la pantalla que todavía no se veía, y «Reintentar» repetía las animaciones de entrada (IA-316) | Revisión del subagente `architecture-reviewer` | La carga que se va absorbe los toques y la pantalla recuerda que ya hubo un error; dos pruebas cubren las entradas. |
| La IA dio por resuelto el arranque sin revisar el ícono de la app, que Android 12 o posterior muestra antes de la primera pantalla y seguía siendo el de Flutter (IA-316) | Lo vio @dicpc al abrir la app | Ícono adaptable con Abi (D-290), comprobado con capturas en un emulador con Android 16. |

### 4.3 Reflexión del equipo

* **Impacto en productividad:** El uso estructurado de agentes de IA permitió a un equipo de tres personas diseñar e implementar en un semestre una suite de cuatro variantes sobre un motor genérico compartido, con persistencia local (Drift), API NestJS sincronizada, modo invitado/offline, economía y poderes, despliegue web y Android, y cientos de pruebas automatizadas. La mayor ganancia estuvo en el código repetitivo de infraestructura, adaptadores, pruebas parametrizadas, scripts de verificación y generación automática de diagramas.
* **Impacto en calidad:** La calidad no mejoró por generar código más rápido, sino por rodear a la IA de barreras verificables: `tool/check_architecture.dart` para blindar Clean Architecture y evitar fugas de variantes al motor, `tools/reference-sim/` para validar reglas antes de implementarlas, `coverage_gate.dart` para sostener la cobertura, y revisiones obligatorias con los subagentes `architecture-reviewer` y `security-reviewer` antes de cada PR.
* **Qué funcionó bien:** Documentar primero las decisiones (`D-*`) y los contratos compartidos (`docs/contracts/`) redujo drásticamente las alucinaciones; exigir revisión humana de las pruebas (D-59) y probar en dispositivos reales permitió atrapar defectos visuales y de UX que las pruebas de widgets no detectan (como el ícono adaptable de Android 12+, tamaños en pantallas angostas de 360 dp o gestos de arrastre).
* **Limitaciones y lecciones aprendidas:** Sin restricciones explícitas, la IA tiende a acoplar variantes en código compartido, proponer pruebas frágiles o redundantes que pasan por accidente, o reutilizar identificadores ya existentes (`D-*`). Mantener la arquitectura, las decisiones de producto y la revisión final en manos del equipo fue indispensable para que la velocidad de generación no se convirtiera en deuda técnica.

## 5. Fuentes de algoritmos y referencias sugeridos por la IA

| Tema | Fuente | Dónde se usa |
|---|---|---|
| Generador xorshift32 | G. Marsaglia, "Xorshift RNGs", *Journal of Statistical Software* 8(14), 1–6, 2003, <https://doi.org/10.18637/jss.v008.i14> | RN-COM-43, E-COM-1 (D-14); `hexa_engine/lib/src/random/xorshift32.dart`; `tools/reference-sim/hexsim.py` |
| Coordenadas axiales y cúbicas de hexágonos, vecindad, rotación y distancia; conversión entre píxeles y celdas *pointy-top* y redondeo cúbico | A. Patel, "Hexagonal Grids", Red Blob Games, <https://www.redblobgames.com/grids/hexagons/> | `02-RN-TOPOLOGIAS.md` (RN-HEX-*); `hexa_topologies/lib/src/hex/` (`hex_coord.dart`, `hex_topology.dart`); `tools/reference-sim/hexsim.py`; `app/lib/frameworks/ui/board/hex_layout.dart` |
| Riesgos de seguridad | OWASP API Security Top 10 (2023), OWASP Top 10:2025, OWASP MASVS, OWASP Top 10 for Agentic Applications (2026) | `docs/security/SECURITY-BASELINE.md` |
| Formato de commits | Conventional Commits 1.0.0 | Enunciado §6.2, ADR-001 §2.4 |
| Aspectos como decoradores de una abstracción genérica de un método (`ICommandService<TCommand>`) y su composición en el *Composition Root* | M. Seemann y S. van Deursen, *Dependency Injection Principles, Practices, and Patterns*, Manning, 2019, cap. 10 (§10.3) | D-160; `hexa_application/lib/src/command_service.dart`, `aspects/` |
| Arquitectura de pruebas: unidad de comportamiento, AAA, Object Mother, los cuatro pilares; Testing API y acoplamiento estructural | V. Khorikov, *Unit Testing: Principles, Practices, and Patterns*, Manning, 2020, cap. 2 a 4; R. C. Martin, *Clean Architecture*, Prentice Hall, 2018, cap. 28, "The Test Boundary". Son lecturas del curso, no sugerencias de la IA | D-176; #174; `ESTRATEGIA-PRUEBAS.md` §5.1; `hexa_test_support/lib/src/api/` |
| UUID aleatorio para el historial de gastos | K. Davis, B. Peabody y P. Leach, RFC 9562 §5.4, IETF, 2024, <https://www.rfc-editor.org/rfc/rfc9562.html#name-uuid-version-4> | `app/lib/config/dependencies.dart` |

Cuando el código implemente uno de estos algoritmos, el comentario de la clase cita la fuente (§7.3).

## 6. Plantilla para nuevas entradas

Copiar al final de la sección 3, con el siguiente ID libre (los IDs no se reutilizan):

```markdown
### IA-NN · <tarea> — <solo app | compartido>

| Campo | Contenido |
|---|---|
| Fecha | DD-MM-AAAA |
| Herramienta | <herramienta y modelo exacto> |
| Prompt | Literal o paráfrasis fiel |
| Resultado | Qué produjo (archivos, PR) |
| Modificaciones del equipo | Qué se cambió del resultado y por qué |
| Lecciones | Limitaciones o aprendizajes |
```

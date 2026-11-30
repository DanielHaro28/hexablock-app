---
paths:
  - "**/test/**"
  - "testing/**"
---

# Pruebas

Estrategia completa: `docs/testing/ESTRATEGIA-PRUEBAS.md`.

- **Nombre** `should_<resultado>_when_<condición>`, en inglés; bloques `// Arrange`, `// Act`, `// Assert`; un comportamiento por prueba (§5).
- **Arquitectura de pruebas del curso** (D-176, §5.1). Modelo: `hexa_application/test/use_cases/apply_move_use_case_test.dart`.
  1. **La prueba** solo dice qué pasa: `// Arrange` con `given…`, `// Act` con un solo `when…`, `// Assert` con `then…`. No toca los dobles. Nunca construye un `…UseCase`, un `GameCubit` ni un `GameEngine` (ni `GameEngine.paused`), ni siquiera en un ayudante de `test/` fuera de `test/support/`: eso lo prohíbe `tool/check_architecture.dart`. Lo demás lo revisa una persona en el PR.
  2. **Testing API** `<Área>TestApi`: los `given…` devuelven `this`, los `when…` ejecutan una acción y los `then…` tienen los `expect`, sobre el estado visible y no sobre las llamadas (Khorikov, p. 37). Vive en `testing/hexa_test_support/lib/src/api/` (motor y casos de uso) o en el `test/support/` de cada variante o de la app. Las topologías no tienen: usan la excepción.
  3. **Object Mother** `<Objeto>Mother`: métodos estáticos que devuelven objetos válidos, con parámetros por defecto para las variantes. En lugar de fábricas locales (`stateWith`, `sessionOf`). Los de las variantes viven en `testing/hexa_variants_test_support/lib/src/<variante>/`, porque también los usa la app (D-177); los de las topologías, en `packages/hexa_topologies/test/support/`, nunca en `hexa_test_support` (RNF-04).
  - **Excepción:** los objetos de valor y las funciones puras (`Xorshift32`, `HexCoord`, `Either`, `Redactor`, `GameKeys`, las operaciones de `GridTopology` y de cada topología) se construyen directo o con su Mother. La lista completa está en §5.1.
  - `tool/test_api_pending.txt` quedó vacía al cerrar #174: no agregues archivos. Una prueba nueva nace con la Testing API de su área; si el área no tiene una, créala donde dice §5.1.
  - Todo el código de prueba compartido vive en `testing/`, fuera de `packages/` (D-177). `hexa_test_support` no depende de variantes ni de topologías. Los paquetes de `testing/` solo son `dev_dependency` de la app y de `packages/`, y ningún `lib/` de producción importa ayudantes de prueba.
- **El `group` lleva el ID** del ejemplo o la regla (`group('E-HS-3', …)`). El CI falla si un `E-*` de los documentos no tiene prueba (§6).
- **Dobles** (D-56): *fakes* y *stubs* escritos a mano en `testing/hexa_test_support`. `mocktail` solo para comprobar que algo se llamó o no se llamó, nunca para devolver datos.
- **Sin azar ni esperas reales**: semilla fija y `FakeClock`. Una prueba intermitente se arregla o se borra.
- **Drift en pruebas**: `NativeDatabase.memory()` (D-57).
- **Cobertura mínima** (D-58): 90 % en el dominio, 80 % en los casos de uso, 70 % en total.
- Si escribiste las pruebas, dilo en el PR para que una persona las revise (D-59).

"""Checks the bundled levels (app/assets/levels) and writes their catalog for team review.

Usage:  python3 -I tools/reference-sim/levelcheck.py            (from the repo root)
Needs:  jsonschema >= 4.18 (same as docs/contracts/check_contracts.py)

1. Every level validates against docs/contracts/schemas/level.schema.json.
2. Hexa Fit: RN-HF-12 a-g and RN-HF-14, the reference solution is valid with the modifiers of
   the level (RN-MOD-05), the number of solutions fits the tier (D-54) and the search effort grows
   from one level to the next. Level 16 starts the curve again, since 16-18 each teach a new
   modifier (RN-MOD-10, 11).
3. Hexa Sort: RN-HS-12, the greedy bot wins (D-55) and its moves grow from one level to the next;
   levels 1-6 use topology 'any' without stacks and 7 onwards use hex with stacks (D-28); 11-15 introduce modifiers (RN-MOD-11).
4. Ids, order and file names match (D-47); each variant has the number of levels that
   tools/variants.json gives it (18 Fit and 15 Sort), and every folder of levels
   belongs to a variant registered there (D-130).
5. Contract examples with the same id are identical to the real level, and the stars in
   E-COM-2 and E-COM-3 are possible with the thresholds of the real levels (RN-HF-62).
6. Writes docs/levels/CATALOGO.md with a drawing of each level (outside assets/, so it is not in the APK).
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from hexsim import hexagon, normalize, render  # noqa: E402
from levelkit import fit_solve, sort_board, sort_play  # noqa: E402
from jsonschema import Draft202012Validator  # noqa: E402
from referencing import Registry, Resource  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
LEVELS = ROOT / "app/assets/levels"
CONTRACTS = ROOT / "docs/contracts"
FIT_MAX_SOLUTIONS = [99, 99, 99, 40, 30, 20, 12, 10, 8, 6, 6, 4, 4, 4, 4, 4, 4, 4]
FIT_FIRST_MODIFIED = 15  # index of level 16 (RN-MOD-11)
FIT_MODIFIERS = {"anchored": "anclada", "spare": "de sobra", "noRotate": "sin giro"}
errors = []


def fail(msg):
    errors.append(msg)
    print("FAIL", msg)


def load(p):
    return json.loads(p.read_text(encoding="utf-8"))


schemas = [load(f) for f in (CONTRACTS / "schemas").glob("*.schema.json")]
registry = Registry().with_resources((s["$id"], Resource.from_contents(s)) for s in schemas)
level_schema = next(s for s in schemas if s["$id"].endswith("/level.schema.json"))
validator = Draft202012Validator(level_schema, registry=registry)

# The variants played by levels and how many each one bundles come from the registry of
# variants of the team's tools (D-130). VALIDATED are the ones this script checks in depth
# below; a new variant with levels needs its own section here.
VARIANTS = load(ROOT / "tools/variants.json")["variants"]
BY_LEVELS = {v["gameId"]: v["levels"] for v in VARIANTS if v["levels"] is not None}
VALIDATED = {"hexa-fit", "hexa-sort"}
for folder in sorted(p.name for p in LEVELS.iterdir() if p.is_dir()):
    if folder not in BY_LEVELS:
        fail(f"app/assets/levels/{folder}: not a variant with levels in tools/variants.json (D-130)")
for game, count in BY_LEVELS.items():
    found = len(list((LEVELS / game).glob("*.json")))
    if found != count:
        fail(f"{game}: expected {count} levels (tools/variants.json), found {found}")
    if game not in VALIDATED:
        fail(f"{game}: levelcheck.py has no validator for its levels yet (D-130)")

fit = [load(f) for f in sorted((LEVELS / "hexa-fit").glob("*.json"))]
sort = [load(f) for f in sorted((LEVELS / "hexa-sort").glob("*.json"))]

for f in sorted(LEVELS.glob("hexa-*/*.json")):
    lvl = load(f)
    for e in validator.iter_errors(lvl):
        fail(f"{f.name}: {e.json_path}: {e.message}")
    if f.stem != lvl["id"]:
        fail(f"{f.name}: file name differs from id {lvl['id']}")

# ---------- Hexa Fit ----------
fit_rows, prev = [], 0
for i, lvl in enumerate(sorted(fit, key=lambda l: l["order"])):
    v = lvl["variant"]
    if lvl["order"] != i + 1 or lvl["id"] != f"fit-hex-{i + 1:03d}":
        fail(f"{lvl['id']}: order/id out of sequence")
    figure = {tuple(c) for c in v["figure"]}
    sizes = [len(p["shape"]) for p in v["pieces"]]
    in_figure = [p for p in v["pieces"] if not p.get("spare")]
    used = [tuple(c) for cells in v["solution"].values() for c in cells]
    if sum(len(p["shape"]) for p in in_figure) != len(figure): fail(f"{lvl['id']}: RN-HF-12 a (areas)")
    if set(v["solution"]) != {p["id"] for p in in_figure}:
        fail(f"{lvl['id']}: RN-HF-14 d (the solution has exactly the pieces that are not spare)")
        continue
    if any(p.get("anchored") and p.get("spare") for p in v["pieces"]): fail(f"{lvl['id']}: RN-HF-14 (anchored and spare)")
    for p in in_figure:
        if p.get("noRotate") and normalize([tuple(c) for c in p["shape"]]) != normalize([tuple(c) for c in v["solution"][p["id"]]]):
            fail(f"{lvl['id']}: RN-HF-14 h ({p['id']} is turned in the solution)")
    if all(p.get("anchored") for p in in_figure): fail(f"{lvl['id']}: RN-HF-14 i (nothing to place)")
    if i < FIT_FIRST_MODIFIED and any(p.get(m) for p in v["pieces"] for m in FIT_MODIFIERS):
        fail(f"{lvl['id']}: modifiers start at level 16 (RN-MOD-11)")
    if set(used) != figure or len(used) != len(set(used)): fail(f"{lvl['id']}: RN-HF-12 d (solution covers the figure)")
    if v["starThresholds"]["moves"] < len(sizes): fail(f"{lvl['id']}: RN-HF-63 (m >= pieces)")
    if v["starThresholds"] != {"moves": len(sizes) + 1, "timeMs": 20000 * len(sizes)}:
        fail(f"{lvl['id']}: thresholds differ from D-54")
    st = fit_solve(lvl, cap=1000)
    if not st["reference_ok"]: fail(f"{lvl['id']}: RN-HF-12 f (reference solution is not a rotation of the pieces)")
    if st["solutions"] > FIT_MAX_SOLUTIONS[i]: fail(f"{lvl['id']}: {st['solutions']} solutions, tier allows {FIT_MAX_SOLUTIONS[i]}")
    if i == FIT_FIRST_MODIFIED: prev = 0
    if st["nodes"] <= prev: fail(f"{lvl['id']}: search effort {st['nodes']} does not grow (previous {prev})")
    prev = st["nodes"]
    fit_rows.append((lvl, st))

# ---------- Hexa Sort ----------
sort_rows, prev = [], 0
sort_modifier_fields = {"board": 11, "wasps": 12, "honeyCells": 13, "covered": 14}
for i, lvl in enumerate(sorted(sort, key=lambda l: l["order"])):
    v = lvl["variant"]
    expected_topology = "any" if i < 6 else "hex"
    if lvl["topology"] != expected_topology or lvl["id"] != f"sort-{expected_topology}-{i + 1:03d}":
        fail(f"{lvl['id']}: topology or id does not follow D-28")
    board = set(sort_board(lvl))
    stacks = v.get("initialStacks", [])
    stack_cells = {tuple(s["cell"]) for s in stacks}
    wasps = [tuple(item["cell"]) for item in v.get("wasps", [])]
    honey = [tuple(cell) for cell in v.get("honeyCells", [])]
    covered = [tuple(item["cell"]) for item in v.get("covered", [])]
    modifiers = wasps + honey + covered
    if (len(modifiers) != len(set(modifiers)) or not set(modifiers) <= board
            or not set(wasps) <= stack_cells or stack_cells.intersection(honey + covered)):
        fail(f"{lvl['id']}: RN-HS-13 (modifier cells)")
        continue
    for field, first in sort_modifier_fields.items():
        if bool(v.get(field)) != (i + 1 >= first):
            fail(f"{lvl['id']}: RN-MOD-11 ({field} starts at level {first})")
    if i + 1 >= 11 and not board < set(hexagon(2)):
        fail(f"{lvl['id']}: RN-HS-100 (custom board must have holes)")
    if len(stack_cells) != len(stacks):
        fail(f"{lvl['id']}: RN-HS-12 (repeated initial stack cell)")
    if (i < 6) == bool(stacks): fail(f"{lvl['id']}: initial stacks do not follow D-28")
    for s in stacks:
        top = s["stack"][-1]; run = 0
        for c in reversed(s["stack"]):
            if c != top: break
            run += 1
        if tuple(s["cell"]) not in board or not set(s["stack"]) <= set(v["palette"]) or run >= 10:
            fail(f"{lvl['id']}: RN-HS-12 (initial stack {s['cell']})")
    if len(stacks) + len(covered) >= len(board): fail(f"{lvl['id']}: RN-HS-12/13 (no empty cell)")
    g = sort_play(lvl, beam=1, max_moves=300)
    b = sort_play(lvl, beam=30, max_moves=300)
    if not b["won"]: fail(f"{lvl['id']}: beam of 30 does not win")
    if not g["won"]: fail(f"{lvl['id']}: the greedy bot does not win (D-55)")
    elif g["moves"] <= prev: fail(f"{lvl['id']}: greedy moves {g['moves']} do not grow (previous {prev})")
    prev = g.get("moves", prev)
    sort_rows.append((lvl, g, b))

# ---------- contract examples ----------
ex = CONTRACTS / "examples"
by_id = {l["id"]: l for l in fit + sort}
for f in ex.glob("*.level.json"):
    e = load(f)
    if e["id"] in by_id and e != by_id[e["id"]]:
        fail(f"{f.name}: differs from the real level {e['id']}")


def stars(level, moves, time_ms):
    t = level["variant"]["starThresholds"]
    return 1 + (moves <= t["moves"]) + (time_ms <= t["timeMs"])


for f in list(ex.glob("E-COM-2.*.progress.json")) + [ex / "sync.progress-update.json"]:
    for lid, a in load(f)["sections"]["hex"]["levels"].items():
        if stars(by_id[lid], a["moves"], a["timeMs"]) != a["stars"]:
            fail(f"{f.name}: {lid} has {a['stars']} stars, impossible with its thresholds")
lb = load(ex / "E-COM-3.fit-level.leaderboard.json")
for e in lb["entries"]:
    if stars(by_id[lb["levelId"]], e["moves"], e["timeMs"]) != e["stars"]:
        fail(f"E-COM-3 fit: {e['displayName']} has impossible stars")
lb = load(ex / "E-COM-3.sort-level.leaderboard.json")
goals = by_id[lb["levelId"]]["variant"]["goals"]
for e in lb["entries"]:
    if e["score"] < 100 * goals + goals:
        fail(f"E-COM-3 sort: {e['displayName']} has an impossible score for {goals} goals")

# ---------- catalog ----------
out = ["# Catálogo de niveles", "",
       "Generado por `tools/reference-sim/levelcheck.py`; no se edita a mano.", "",
       "**Origen y estado.** Los propuso el generador como herramienta de autor (D-53), y cada uno pasa las comprobaciones de este script. "
       "Según la respuesta a P-14 (20-11), cuentan como diseñados manualmente cuando el equipo los elige, juega, ajusta y nombra. "
       "Esa revisión en el APK es R-05 ([#78](https://github.com/DanielHaro28/hexablock-app/issues/78)): este catálogo solo afirma lo que el script comprueba, "
       "y lo que el equipo jugó, ajustó y aprobó se registra en ese Issue.", "",
       f"## Hexa Fit ({len(fit_rows)}, hexágonos)", "",
       "| # | Id | Nombre | Piezas | Celdas | Soluciones | Esfuerzo (nodos) | `m` | `t` | Modificador |", "|---|---|---|---|---|---|---|---|---|---|"]


def modifiers_of(v):
    return ", ".join(f"{name} ({p['id']})" for p in v["pieces"] for key, name in FIT_MODIFIERS.items() if p.get(key)) or "-"


for lvl, st in fit_rows:
    v = lvl["variant"]
    out.append(f"| {lvl['order']} | `{lvl['id']}` | {lvl['name']['es']} / {lvl['name']['en']} | {st['pieces']} | {st['cells']} | {st['solutions']} | {st['nodes']} | {v['starThresholds']['moves']} | {v['starThresholds']['timeMs'] // 1000} s | {modifiers_of(v)} |")
out += ["", f"## Hexa Sort ({len(sort_rows)})", "",
        "| # | Id | Nombre | Figura | Metas | Colores | Pilas iniciales | Huecos / avispas / miel / tapados | Voraz | Haz de 30 |", "|---|---|---|---|---|---|---|---|---|---|"]
for lvl, g, b in sort_rows:
    v = lvl["variant"]
    counts = [len(hexagon(2)) - len(sort_board(lvl)),
              *(len(v.get(field, [])) for field in ("wasps", "honeyCells", "covered"))]
    modifiers = " / ".join(map(str, counts))
    out.append(f"| {lvl['order']} | `{lvl['id']}` | {lvl['name']['es']} / {lvl['name']['en']} | {lvl['topology']} | {v['goals']} | {len(v['palette'])} | {len(v.get('initialStacks', []))} | {modifiers} | {g['moves']} mov., {g.get('score', '-')} pts | {b['moves']} mov. |")
out += ["", "La columna **Voraz** es lo que logra un jugador que elige siempre la mejor jugada inmediata; **Haz de 30** mira varias jugadas adelante. Las dos ganan todos los niveles. Verificado solo en hexágonos; los niveles `any` se prueban en las otras figuras cuando cada una esté implementada.", "",
        "## Figuras de Hexa Fit", "",
        "Cada letra es la pieza que cubre esa celda en la solución de referencia. El jugador ve las piezas en la bandeja, cada una en otra orientación (salvo las que no giran), y la figura vacía (salvo las piezas ancladas). Una pieza de sobra no aparece en el dibujo.", ""]
for lvl, st in fit_rows:
    content = {tuple(c): pid for pid, cells in lvl["variant"]["solution"].items() for c in cells}
    out += [f"### {lvl['order']}. {lvl['name']['es']} (`{lvl['id']}`)", "", "```", render(set(content), content), "```", ""]
(ROOT / "docs/levels").mkdir(parents=True, exist_ok=True)
(ROOT / "docs/levels/CATALOGO.md").write_text("\n".join(out), encoding="utf-8")

print(f"Fit: {len(fit_rows)} levels, Sort: {len(sort_rows)} levels")
print("OK" if not errors else f"{len(errors)} FAILURES")
sys.exit(1 if errors else 0)

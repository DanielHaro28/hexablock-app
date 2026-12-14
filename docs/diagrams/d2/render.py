"""Write the diagrams of the app from the class model that model.dart extracts.

Usage, from the repository root (render.sh runs both steps):
    dart docs/diagrams/d2/model.dart > model.json
    python3 docs/diagrams/d2/render.py model.json           writes and renders
    python3 docs/diagrams/d2/render.py model.json --check   fails if a generated
                                                           file is out of date

It writes, next to this file:
- <layer>.d2: the general view of a layer: its modules and parts, and how many
  relationships go from one module to another;
- <layer>/<part>.d2: the UML detail of a part, with every member and every
  relationship; a gray box stands for a declaration of another part;
- datos.d2: the local data model, read from the Drift tables;
- architecture.svg: the four rings, one box per selected class;
- dependencies.md: the references that cross a layer;
- index.html: the offline viewer, built from viewer.template.html.
D2 0.11.0 renders every .d2 file to an .svg file with the same name, and
extensibility.d2, the only diagram edited by hand, when it changes.
"""
from collections import Counter, defaultdict
from fnmatch import fnmatch
import json
from pathlib import Path
import re
import subprocess
import sys

from rings import render_architecture

HERE = Path(__file__).resolve().parent
HEADER = '# Generado por render.py desde model.dart: no se edita a mano.\n'

LAYERS = {
    1: ('01-domain', 'Dominio', '#1E3A5F', '#EFF5FC'),
    2: ('02-application', 'Aplicación', '#00675F', '#ECF9F5'),
    3: ('03-adapters', 'Adaptadores', '#754091', '#F8F2FC'),
    4: ('04-frameworks', 'Infraestructura', '#944813', '#FFF6EB'),
}

MODULES = {
    'engine': 'hexa_engine', 'topologies': 'hexa_topologies', 'variants': 'hexa_variants',
    'ports': 'puertos', 'aspects': 'aspectos', 'use_cases': 'casos de uso',
    'model': 'modelo de la aplicación',
    'gateways': 'gateways y métricas', 'mappers': 'mappers', 'codecs': 'códecs',
    'repositories': 'repositorios', 'presentation': 'presentación',
    'presentation_game': 'presentación de la partida',
    'presentation_variants': 'presentación de los juegos',
    'config': 'configuración', 'persistence': 'persistencia', 'platform': 'plataforma',
    'theme': 'tema', 'components': 'componentes', 'screens': 'pantallas',
    'game_ui': 'pantalla de partida', 'board_ui': 'tablero y navegación',
    'variants_ui': 'vistas de los juegos',
}

# Every declaration falls in the first rule that matches its file: (glob,
# module, part, part title). A file that no rule matches stops the script.
# As in fnmatch, '*' also matches '/', so a folder rule covers its subfolders.
VARIANTS = [('fit', 'Hexa Fit'), ('lines', 'Hexa Lines'), ('merge', 'Hexa Merge'),
            ('sort', 'Hexa Sort')]
APP = 'packages/hexa_application/lib/src/'
PRESENTATION = 'app/lib/adapters/presentation/'
UI = 'app/lib/frameworks/ui/'
RULES = [
    ('packages/hexa_engine/lib/src/game/*', 'engine', 'partida', 'partida, fases y reglas'),
    ('packages/hexa_engine/lib/src/board/*', 'engine', 'tablero', 'tablero y coordenadas'),
    ('packages/hexa_engine/lib/*', 'engine', 'sesion',
     'sesión, estrategias, deshacer y tiempo'),
    ('packages/hexa_topologies/lib/*', 'topologies', 'hex', 'topología hexagonal'),
    *[(f'packages/hexa_variants/lib/src/hexa_{v}/*', 'variants', v, title)
      for v, title in VARIANTS],
    *[(APP + f'ports/{f}', 'ports', 'locales', 'persistencia local') for f in (
        '*_repository.dart', 'unit_of_work.dart', 'sync_outbox.dart', 'session_store.dart',
        'game_state_codec.dart', 'progress_models.dart', 'level_source.dart')],
    (APP + 'ports/*', 'ports', 'servicios', 'red, reloj, registro y configuración'),
    (APP + 'aspects/*', 'aspects', 'aspectos', 'aspectos'),
    *[(APP + f'use_cases/{f}_use_case.dart', 'use_cases', 'turnos', 'turnos de la partida')
      for f in ('apply_move', 'check_move', 'end_rescue', 'redo_move', 'undo_move',
                'use_power')],
    *[(APP + f'use_cases/{f}_use_case.dart', 'use_cases', 'ciclo', 'ciclo de la partida')
      for f in ('close_game', 'continue_playing', 'finish_game', 'leave_game', 'pause_game',
                'resume_game', 'start_game', 'has_saved_game')],
    *[(APP + f'use_cases/{f}_use_case.dart', 'use_cases', 'progreso',
       'niveles, progreso y sincronización') for f in (
        'load_levels', 'download_levels', 'resolve_next_level', 'get_progress',
        'save_progress', 'sync_progress', 'pull_progress', 'read_device_data',
        'has_guest_progress', 'import_guest_progress')],
    (APP + 'use_cases/*', 'use_cases', 'cuenta', 'cuenta, ajustes, economía y ranking'),
    *[(APP + f, 'model', 'proyecciones', 'proyecciones de la partida')
      for f in ('game_projections.dart', 'game_projector.dart')],
    *[(APP + f, 'model', 'partida', 'sesión y ciclo de la partida') for f in (
        'active_game_session.dart', 'game_lifecycle_coordinator.dart', 'game_completion.dart',
        'game_keys.dart', 'game_owner.dart')],
    *[(APP + f, 'model', 'progreso', 'niveles y progreso') for f in (
        'progress*.dart', 'game_progress_consolidator.dart', 'sync.dart', 'level*.dart',
        'guest_import.dart')],
    *[(APP + f, 'model', 'cuenta', 'cuenta, perfil y ajustes') for f in (
        'account*.dart', 'profile.dart', 'session.dart', 'settings.dart',
        'cosmetic_choice.dart', 'guarded_session_store.dart')],
    *[(APP + f, 'model', 'economia', 'economía, tienda y ranking') for f in (
        'economy.dart', 'reward_policy.dart', 'shop.dart', 'wallet*.dart', 'leaderboard.dart')],
    (APP + '*', 'model', 'errores', 'errores, Either y comandos'),
    ('app/lib/adapters/gateways/*', 'gateways', 'gateways', 'gateways HTTP y métricas'),
    ('app/lib/adapters/metrics/*', 'gateways', 'gateways', 'gateways HTTP y métricas'),
    ('app/lib/adapters/mappers/*', 'mappers', 'mappers', 'mappers JSON'),
    ('app/lib/adapters/codecs/*', 'codecs', 'codecs', 'códecs de la partida guardada'),
    ('app/lib/adapters/repositories/memory/*', 'repositories', 'memoria',
     'repositorios en memoria'),
    ('app/lib/adapters/repositories/*', 'repositories', 'locales', 'repositorios locales'),
    (PRESENTATION + 'game/game_presentation_models.dart', 'presentation_game', 'modelos',
     'modelos de vista'),
    (PRESENTATION + 'game/*', 'presentation_game', 'presentadores', 'presentadores'),
    *[(PRESENTATION + f'hexa_{v}/*', 'presentation_variants', v, title)
      for v, title in VARIANTS],
    *[(PRESENTATION + f'{f}/*', 'presentation', 'cuenta', 'cuenta y sincronización')
      for f in ('account', 'sync', 'avatar', 'cosmetic')],
    *[(PRESENTATION + f'{f}/*', 'presentation', 'tienda', 'tienda, billetera y ranking')
      for f in ('shop', 'wallet', 'leaderboard')],
    (PRESENTATION + '*', 'presentation', 'inicio', 'inicio, arranque, niveles y ajustes'),
    *[(f'app/lib/config/{f}', 'config', 'juegos', 'registro de los juegos') for f in (
        'hexa_*_module.dart', 'variant_module.dart', 'registries.dart', 'topology_entry.dart',
        'game_catalog*.dart', '*_level_validator.dart')],
    ('app/lib/config/dependencies.dart', 'config', 'dependencias', 'registro de dependencias'),
    ('app/lib/config/*', 'config', 'composicion', 'composición y arranque'),
    ('app/lib/main.dart', 'config', 'composicion', 'composición y arranque'),
    ('app/lib/frameworks/persistence/memory/*', 'persistence', 'memoria',
     'almacenamiento en memoria'),
    ('app/lib/frameworks/persistence/*', 'persistence', 'drift', 'Drift y almacenamiento'),
    ('app/lib/frameworks/audio/*', 'platform', 'audio', 'audio'),
    *[(f'app/lib/frameworks/{f}/*', 'platform', 'red', 'red, ciclo de vida y plataforma')
      for f in ('network', 'platform', 'lifecycle')],
    ('app/lib/frameworks/theme/*', 'theme', 'tema', 'tema'),
    *[(UI + f'components/{f}', 'components', 'abi', 'Abi y hojas') for f in (
        '*abi*', 'hexa_blob.dart', 'sheet_sections.dart', 'hexa_sheet_dialog.dart')],
    *[(UI + f'components/{f}', 'components', 'indicadores', 'indicadores') for f in (
        'hexa_progress_bar.dart', 'hexa_star_row.dart', 'hexa_stat_chip.dart',
        'hexa_jar_counter.dart', 'hexa_power_bar.dart', 'hexa_level_bubble.dart',
        'hexa_leaderboard_row.dart', 'hexa_variant_card.dart', 'grouped_number.dart')],
    (UI + 'components/*', 'components', 'controles', 'controles'),
    *[(UI + f'screens/{f}/*', 'screens', 'cuenta', 'cuenta y arranque')
      for f in ('account', 'boot')],
    *[(UI + f'screens/{f}/*', 'screens', 'tienda', 'ranking y tienda')
      for f in ('leaderboard', 'shop')],
    (UI + 'screens/settings/*', 'screens', 'ajustes', 'ajustes'),
    (UI + 'screens/*', 'screens', 'inicio', 'inicio, niveles y ayuda'),
    (UI + 'game/game_page*.dart', 'game_ui', 'pagina', 'página de la partida'),
    *[(UI + f'game/{f}', 'game_ui', 'salidas', 'finales y salidas') for f in (
        'level_exits*', 'game_exits*', 'game_endings.dart', 'level_catalog_handoff.dart',
        'rescue_sheet.dart', 'defeat_sheet.dart')],
    (UI + 'game/*', 'game_ui', 'controles', 'pausa, poderes y animaciones'),
    *[(UI + f'hexa_{v}/*', 'variants_ui', v, title) for v, title in VARIANTS],
    (UI + 'board/*', 'board_ui', 'tablero', 'tablero y topologías'),
    (UI + 'topologies/*', 'board_ui', 'tablero', 'tablero y topologías'),
    (UI + '*', 'board_ui', 'navegacion', 'navegación'),
]

# Diamonds need proof of ownership, which the code does not state. Each pair is
# a reviewed field association: composition when the owner creates and keeps
# the part, aggregation when the part lives on its own.
OWNERSHIP = {
    'GameSession>GameEngine': 'composición',
    'GameSession>UndoHistory': 'composición', 'GameSession>ActiveTimer': 'composición',
    'UndoHistory>MoveCommand': 'composición', 'SavedGame>UndoSnapshot': 'composición',
    'CriteriaProgressModel>Criterion': 'composición', 'FitLevel>StarThresholds': 'composición',
    'FitLevel>FitPiece': 'composición', 'LinesModifiers>LinesModifierSpawn': 'composición',
    'HexaMergeRules>SlideMergeResolver': 'composición', 'ColorStack>TileColor': 'composición',
    'RejectedMove>RejectionReason': 'composición', 'RejectedTurn>RejectionReason': 'composición',
    'LinesState>LinesPiece': 'composición', 'SortLevel>SortGeneration': 'composición',
    'Profile>ProfileId': 'composición', 'SignedIn>Session': 'composición',
    'LevelsProgress>LevelAttempt': 'composición', 'EconomyConfig>GameReward': 'composición',
    'EconomyConfig>Achievement': 'composición', 'ShopCatalog>ShopItem': 'agregación',
    'SpendsResult>SpendOutcome': 'composición', 'LeaderboardPage>LeaderboardEntry': 'composición',
    'GameProgress>VariantProgress': 'composición', 'LevelPage>LevelDefinition': 'composición',
    'GameSnapshot>GamePowersSnapshot': 'composición',
    'GameProgressConsolidator>GameProgressState': 'composición',
    'GameStateProjection>BoardProjection': 'composición',
    'GameStateProjection>GameActionsProjection': 'composición',
    'GameStateProjection>GamePowersProjection': 'composición',
    'BoardProjection>BoardCellProjection': 'composición',
    'GamePowersProjection>PowerSpecProjection': 'composición',
    'TurnOutcomeProjection>GameStateProjection': 'composición',
    'TurnOutcomeProjection>GameEventProjection': 'composición',
    'EndRescueOutcomeProjection>GameStateProjection': 'composición',
    'GameReady>MovePreview': 'composición', 'HomeReady>HomeCardStatus': 'composición',
    'LeaderboardState>LeaderboardContent': 'composición', 'ShopReady>ShopEntry': 'composición',
    'ProjectedGamePresenter>GamePresentationAdapter': 'composición',
    'BoardViewModel>BoardCellViewModel': 'composición', 'AudioScope>AudioFacade': 'agregación',
    'TopologyRegistry>TopologyEntry': 'agregación',
}

LEGEND = '''  d2-legend: {
    a: "Clase" { shape: class; style.fill: "#FFFFFF"; style.font-color: "#182D49" }
    b: "Otra parte o capa" { style: { fill: "#E7EBF0"; stroke: "#8995A5"; font-color: "#354254" } }
    a -> b: "asociación" { target-arrowhead.shape: arrow }
    a -> b: "dependencia «usa»" { style.stroke-dash: 3; target-arrowhead.shape: arrow }
    a -> b: "herencia" { target-arrowhead: { shape: triangle; style.filled: false } }
    a -> b: "implementación" { style.stroke-dash: 4; target-arrowhead: { shape: triangle; style.filled: false } }
    a <-> b: "composición" { source-arrowhead: { shape: diamond; style.filled: true }; target-arrowhead.shape: arrow }
    a <-> b: "agregación" { source-arrowhead: { shape: diamond; style.filled: false }; target-arrowhead.shape: arrow }
  }
'''


def q(text):
    return json.dumps(text, ensure_ascii=False)


class Model:
    """The extracted model with a part for every declaration."""

    def __init__(self, data):
        self.types = {t['id']: t for t in data['types']}
        self.relations = data['relations']
        self.services = [line.split('\t') for line in data['services']]
        self.parts = {}
        problems = []
        for t in self.types.values():
            rule = next((r for r in RULES if fnmatch(t['file'], r[0])), None)
            if rule is None:
                problems.append(f"{t['id']} ({t['file']}) has no part")
                continue
            _, module, part, title = rule
            t['module'], t['part'] = module, f'{module}-{part}'
            key = (t['layer'], t['part'])
            self.parts.setdefault(key, (module, title))
        fields = {f"{r['from']}>{r['to']}" for r in self.relations if r['kind'] == 'asociación'}
        problems += [f'Review the ownership {pair}: no field holds it'
                     for pair in OWNERSHIP if pair not in fields]
        for r in self.relations:
            r['kind'] = OWNERSHIP.get(f"{r['from']}>{r['to']}", r['kind'])
        if problems:
            raise SystemExit('ERROR:\n  ' + '\n  '.join(problems))

    def layer_parts(self, layer):
        return [(part, module, title) for (l, part), (module, title) in self.parts.items()
                if l == layer]

    def where(self, t):
        """Folder of a declaration's detail and its label in a gray box."""
        name, title = LAYERS[t['layer']][:2]
        return f"{name}/{t['part']}", f"{title} · {MODULES[t['module']]}"


LONG = 150


def split_top(text):
    """Splits [text] at the commas outside brackets."""
    parts, depth, start = [], 0, 0
    for i, ch in enumerate(text):
        depth += ch in '<([{'
        depth -= ch in '>)]}'
        if ch == ',' and depth == 0:
            parts.append(text[start:i].strip())
            start = i + 1
    return parts + [text[start:].strip()] if text.strip() else parts


def shown(member):
    """A member as drawn. A long parameter list keeps only the names; the
    viewer shows the full signature."""
    key, *value = member
    if len(key) > LONG and '(' in key and key.endswith(')'):
        head, params = key[:key.index('(')], key[key.index('(') + 1:-1]
        names = [p.split(':')[0].strip() for p in split_top(params)]
        kept = []
        for name in names:
            if len(head) + len(', '.join(kept + [name])) > LONG:
                break
            kept.append(name)
        rest = len(names) - len(kept)
        key = f"{head}({', '.join(kept)}{f', … +{rest}' if rest else ''})"
    if value and len(value[0]) > 80:
        value = [value[0][:77] + '…']
    # Without a type D2 would print void: constructors, setters and enum values.
    return [key, *(value or [''])]


def header(t):
    kind = f"«{t['kind']}» " if t['kind'] else ''
    bases = ', '.join(t['bases'])
    return kind + t['name'] + t['generics'] + (f'\n{bases}' if bases else '')


def edge_style(kind, multiplicity=None, via=None, external=False):
    color = '#8995A5' if external else '#4A5B70'
    label = f'; label: {q("vía " + via)}' if via else ''
    if kind in ('composición', 'agregación'):
        filled = 'true' if kind == 'composición' else 'false'
        mult = f'; label: {q(multiplicity)}' if multiplicity else ''
        return ('<->', f'{{ style.stroke: "{color}"; source-arrowhead: {{ shape: diamond; '
                       f'style.filled: {filled} }}; target-arrowhead: {{ shape: arrow{mult} }} }}')
    if kind in ('extiende', 'implementa', 'mixin'):
        dash = '; style.stroke-dash: 4' if kind == 'implementa' else ''
        mixin = '; label: "«mixin»"' if kind == 'mixin' else ''
        return ('->', f'{{ style.stroke: "{color}"{dash}{mixin}; target-arrowhead: '
                      '{ shape: triangle; style.filled: false } }')
    if kind == 'asociación':
        mult = f'; label: {q(multiplicity)}' if multiplicity else ''
        return ('->', f'{{ style.stroke: "{color}"; target-arrowhead: {{ shape: arrow{mult} }} }}')
    return ('->', f'{{ style.stroke: "{"#A3AEBC" if external else "#7D8BA0"}"; '
                  f'style.stroke-dash: 3{label}; target-arrowhead.shape: arrow }}')


def detail(model, layer, part, title):
    """UML detail of one part: its classes and gray boxes for the others."""
    folder, layer_title, ink, fill = LAYERS[layer]
    own = sorted((t for t in model.types.values() if t['part'] == part and t['layer'] == layer),
                 key=lambda t: t['id'])
    ids = {t['id'] for t in own}
    module = MODULES[own[0]['module']]
    lines = [HEADER, 'vars: {', '  d2-config: { layout-engine: elk; pad: 24 }', LEGEND + '}',
             'direction: right', '',
             f'parte: {q(f"{layer} · {layer_title} › {module} › {title}")} {{',
             f'  style: {{ fill: "{fill}"; stroke: "{ink}"; font-color: "{ink}"; '
             'font-size: 28; bold: true }']
    # Ids get a prefix: D2 reserves names such as Direction, Shape or Left.
    for t in own:
        lines.append(f"  c_{t['id']}: {q(header(t))} {{")
        lines.append(f'    shape: class; style: {{ fill: "{ink}"; stroke: "#FFFFFF" }}')
        for member in t['members']:
            lines.append('    ' + ': '.join(q(m) for m in shown(member)))
        lines.append('  }')
    refs, edges = {}, []

    def ref(t, near):
        """A gray box for [t], one per class that uses it, so arrows stay short."""
        rid = f"ref_{near}_{t['id']}"
        if rid not in refs:
            path, label = model.where(t)
            other, name = path.split('/')
            link = f'{name}.svg' if other == folder else f'../{path}.svg'
            refs[rid] = (f'  {rid}: {q(t["name"] + chr(10) + label)} {{ link: {q(link)}; '
                         'style: { fill: "#E7EBF0"; stroke: "#8995A5"; font-color: "#354254"; '
                         'font-size: 18; border-radius: 6 } }')
        return rid

    connected = set()
    for r in model.relations:
        if r['from'] in ids:
            local = r['to'] in ids
            target = f"c_{r['to']}" if local else ref(model.types[r['to']], r['from'])
            op, style = edge_style(r['kind'], r.get('multiplicity'), r.get('via'), not local)
            edges.append(f"  c_{r['from']} {op} {target}: {style}")
            connected.add(r['from'])
            if local:
                connected.add(r['to'])
    # A class used only from other parts shows its callers, so it is not alone.
    # Past CALLERS callers, one box per calling part says how many there are.
    callers = defaultdict(list)
    for r in model.relations:
        if r['to'] in ids and r['to'] not in connected and r['from'] not in ids:
            callers[r['to']].append(r)
    for target, rows in sorted(callers.items()):
        if len(rows) <= CALLERS:
            for r in rows:
                op, style = edge_style(r['kind'], r.get('multiplicity'), r.get('via'), True)
                edges.append(f"  {ref(model.types[r['from']], target)} {op} c_{target}: {style}")
            continue
        by_part = defaultdict(list)
        for r in rows:
            by_part[model.where(model.types[r['from']])].append(r['from'])
        for (path, label), sources in sorted(by_part.items()):
            rid = f"ref_{target}_{path.replace('/', '_').replace('-', '_')}"
            other, name = path.split('/')
            link = f'{name}.svg' if other == folder else f'../{path}.svg'
            text = (f'{len(sources)} clases de' if len(sources) > 1 else sources[0]) + f'\n{label}'
            refs[rid] = (f'  {rid}: {q(text)} {{ link: {q(link)}; style: {{ fill: "#E7EBF0"; '
                         'stroke: "#8995A5"; font-color: "#354254"; font-size: 18; '
                         'border-radius: 6 } }')
            edges.append(f'  {rid} -> c_{target}: {{ style.stroke: "#A3AEBC"; '
                         'style.stroke-dash: 3; target-arrowhead.shape: arrow }')
    lines += sorted(refs.values()) + edges + ['}']
    return '\n'.join(lines) + '\n'


def overview(model, layer):
    """General view of a layer: its modules, their parts and the relationships
    between modules. Each part opens its detail."""
    folder, layer_title, ink, fill = LAYERS[layer]
    parts = model.layer_parts(layer)
    count = Counter(t['part'] for t in model.types.values() if t['layer'] == layer)
    lines = [HEADER, 'vars: { d2-config: { layout-engine: elk; pad: 24 } }', 'direction: right',
             '', f'capa: {q(f"{layer} · {layer_title}")} {{',
             f'  style: {{ fill: "{fill}"; stroke: "{ink}"; font-color: "{ink}"; '
             'font-size: 32; bold: true }']
    by_module = defaultdict(list)
    for part, module, title in parts:
        by_module[module].append((part, title))
    for module, items in by_module.items():
        lines += [f'  {module}: {q(MODULES[module])} {{',
                  f'    style: {{ fill: "#FFFFFF"; stroke: "{ink}"; stroke-dash: 4; '
                  'font-size: 22; bold: true }',
                  f'    grid-columns: {min(2, len(items))}', '    grid-gap: 16']
        for part, title in sorted(items):
            label = f'{title}\n{count[part]} clases'
            lines.append(f'    {part.replace("-", "_")}: {q(label)} {{ '
                         f'link: {q(f"{folder}/{part}.svg")}; style: {{ '
                         f'fill: "{ink}"; font-color: "#FFFFFF"; stroke: "#FFFFFF"; '
                         'border-radius: 8; font-size: 20; bold: true } }')
        lines.append('  }')
    lines.append('}')
    pairs = Counter()
    for r in model.relations:
        a, b = model.types[r['from']], model.types[r['to']]
        if a['layer'] == b['layer'] == layer and a['module'] != b['module']:
            pairs[a['module'], b['module']] += 1
    for (a, b), n in sorted(pairs.items()):
        label = '1 relación' if n == 1 else f'{n} relaciones'
        lines.append(f'capa.{a} -> capa.{b}: {q(label)} {{ style: {{ '
                     'stroke: "#6B7A8F"; stroke-width: 2; font-size: 18 }; '
                     'target-arrowhead.shape: arrow }')
    return '\n'.join(lines) + '\n'


CALLERS = 6
COLUMN = re.compile(r'=>\s*(\w+)\(\)')


def snake(name):
    return re.sub(r'(?<!^)(?=[A-Z])', '_', name).lower()


def data_model(model):
    """The Drift tables with their SQL names, keys and foreign keys."""
    tables = sorted((t for t in model.types.values() if t.get('columns')),
                    key=lambda t: t['id'])
    names = {t['name'] for t in tables}
    lines = [HEADER, 'vars: { d2-config: { layout-engine: elk; pad: 24 } }', 'direction: right',
             '']
    edges = []
    for t in tables:
        keys, rows = set(), []
        for column in t['columns']:
            body = column['body']
            if column['name'] == 'primaryKey':
                keys = {snake(k) for k in re.findall(r'\w+', body.split('=>')[1])}
            elif column['type'].startswith('Column<'):
                kind = COLUMN.search(body).group(1)
                null = ' · null' if '.nullable()' in body else ''
                rows.append((snake(column['name']), kind + null))
                target = re.search(r'\.references\((\w+),\s*#(\w+)', body)
                if target and target.group(1) in names:
                    rule = ' · on delete cascade' if 'KeyAction.cascade' in body else ''
                    edges.append((snake(t['name']), snake(column['name']),
                                  snake(target.group(1)), snake(target.group(2)), rule))
        lines.append(f"{snake(t['name'])}: {{ shape: sql_table; style.fill: \"#1E3A5F\"")
        foreign = {(e[0], e[1]) for e in edges}
        for name, kind in rows:
            constraint = (['primary_key'] if name in keys else []) + (
                ['foreign_key'] if (snake(t['name']), name) in foreign else [])
            suffix = f' {{ constraint: [{"; ".join(constraint)}] }}' if constraint else ''
            lines.append(f'  {name}: {q(kind)}{suffix}')
        lines.append('}')
    lines.append('')
    for table, column, other, key, rule in edges:
        lines.append(f'{table}.{column} -> {other}.{key}: {q("FK" + rule)} '
                     '{ style.stroke: "#4A5B70" }')
    return '\n'.join(lines) + '\n'


def dependencies(model):
    """Cross-layer references, linked to the source files."""
    names = {1: 'Domain', 2: 'Application', 3: 'Interface adapters',
             4: 'Frameworks & infrastructure'}

    def link(t):
        return f"[`{t['name']}`](../../../{t['file']})"

    lines = ['# Cross-layer references', '',
             'Each row links a declaration to the declarations it uses outside its layer. '
             'The links open the source files. `render.py` writes this file from the model '
             'that `model.dart` extracts.', '']
    out = defaultdict(lambda: defaultdict(set))
    for r in model.relations:
        a, b = model.types[r['from']], model.types[r['to']]
        if a['layer'] != b['layer']:
            out[a['id']][b['layer']].add(b['id'])
    for layer in (4, 3, 2):
        lines += [f'## {names[layer]}', '', '| Source | Target layer | References |',
                  '|---|---|---|']
        for source in sorted((s for s in out if model.types[s]['layer'] == layer),
                             key=str.lower):
            for target_layer in sorted(out[source]):
                refs = ', '.join(link(model.types[t])
                                 for t in sorted(out[source][target_layer], key=str.lower))
                lines.append(f'| {link(model.types[source])} | {names[target_layer]} | {refs} |')
        lines.append('')
    return '\n'.join(lines).rstrip() + '\n'


def outputs(model):
    files = {}
    for layer, (folder, *_rest) in LAYERS.items():
        files[f'{folder}.d2'] = overview(model, layer)
        for part, _, title in model.layer_parts(layer):
            files[f'{folder}/{part}.d2'] = detail(model, layer, part, title)
    files['datos.d2'] = data_model(model)
    files['dependencies.md'] = dependencies(model)
    return files


def viewer(model, graph):
    """The offline viewer: the architecture, the layer views and the classes."""
    order = sorted(model.types)
    index = {name: i for i, name in enumerate(order)}
    parts, part_index, rows = [], {}, []
    for name in order:
        t = model.types[name]
        path, label = model.where(t)
        if path not in part_index:
            part_index[path] = len(parts)
            parts.append([f"{label} › {model.parts[t['layer'], t['part']][1]}", f'{path}.svg'])
        members = '\n'.join(': '.join(m) for m in t['members'])
        rows.append([name, '' if t['name'] == name else t['name'], t['kind'], t['layer'],
                     part_index[path], members])
    kinds = sorted({r['kind'] for r in model.relations})
    links = sorted({(index[r['from']], index[r['to']], kinds.index(r['kind']))
                    for r in model.relations})
    svgs = []
    for name in ['architecture'] + [LAYERS[layer][0] for layer in LAYERS]:
        svg = (HERE / f'{name}.svg').read_text(encoding='utf-8')
        svgs.append(svg[svg.index('<svg'):].strip())
    template = (HERE / 'viewer.template.html').read_text(encoding='utf-8')
    titles = ['Arquitectura'] + [f'{layer} · {LAYERS[layer][1]}' for layer in LAYERS]
    compact = {'separators': (',', ':'), 'ensure_ascii': False}
    return (template.replace('/* types */ []', json.dumps(rows, **compact))
            .replace('/* parts */ []', json.dumps(parts, **compact))
            .replace('/* kinds */ []', json.dumps(kinds, **compact))
            .replace('/* relations */ []', json.dumps([list(l) for l in links], **compact))
            .replace('/* titles */ []', json.dumps(titles, **compact))
            .replace('<!-- diagrams -->', '\n'.join(svgs)))


LIMIT = 1024 * 1024


def sized(svg_path):
    """Browsers draw an SVG without width and height at 300 × 150."""
    svg = svg_path.read_text(encoding='utf-8')
    if len(svg.encode()) > LIMIT:
        sys.exit(f'{svg_path.name} exceeds 1 MB (D-73): split its part in RULES')
    start = svg.index('<svg')
    head = svg[start:svg.index('>', start)]
    if ' width=' not in head:
        _, _, w, h = re.search(r'viewBox="([-\d.]+) ([-\d.]+) ([\d.]+) ([\d.]+)"', head).groups()
        svg = svg.replace('<svg ', f'<svg width="{w}" height="{h}" ', 1)
        svg_path.write_text(svg, encoding='utf-8')


def stale(files):
    return [name for name, text in files.items()
            if not (HERE / name).exists()
            or (HERE / name).read_text(encoding='utf-8') != text]


def main(args):
    if not args or len(args) > 2 or (len(args) == 2 and args[1] != '--check'):
        sys.exit(__doc__)
    model = Model(json.loads(Path(args[0]).read_text(encoding='utf-8')))
    files = outputs(model)
    files['architecture.svg'], graph = render_architecture(model, LAYERS)
    changed = stale(files)
    if '--check' not in args:
        # The extensibility diagram is edited by hand: render it when it changes.
        source, image = HERE / 'extensibility.d2', HERE / 'extensibility.svg'
        if not image.exists() or image.stat().st_mtime < source.stat().st_mtime:
            subprocess.run(['d2', str(source), str(image)], check=True, capture_output=True)
            sized(image)
        for name in changed:
            (HERE / name).parent.mkdir(parents=True, exist_ok=True)
            (HERE / name).write_text(files[name], encoding='utf-8')
            if name.endswith('.d2'):
                svg = HERE / name.replace('.d2', '.svg')
                subprocess.run(['d2', str(HERE / name), str(svg)], check=True,
                               capture_output=True)
                sized(svg)
    # The viewer embeds the rendered SVG files, so it is written last.
    page = {'index.html': viewer(model, graph)}
    if '--check' in args:
        changed += stale(page)
        if changed:
            sys.exit('Out of date: ' + ', '.join(changed) + '. Run render.sh.')
        print(f'OK: {len(model.types)} declarations, {len(model.relations)} relationships')
        return
    if len(page['index.html'].encode()) > LIMIT:
        sys.exit('index.html exceeds 1 MB (D-73)')
    for name in stale(page):
        (HERE / name).write_text(page[name], encoding='utf-8')
        changed.append(name)
    print(f'{len(changed)} files written; {len(model.types)} declarations, '
          f'{len(model.relations)} relationships')


if __name__ == '__main__':
    main(sys.argv[1:])

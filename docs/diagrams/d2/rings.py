"""Draw the architecture as four rings, one box per selected class.

Each sector groups one feature through the layers, so a class sits in the ring
of its layer and in the sector of its feature. Every arrow is solid and means
"uses", whatever the kind of relationship in the class diagram. To keep lines
apart, the drawing only joins classes of the same sector in adjacent rings;
the viewer lists every relationship of a class. Ports are light green.
"""
from math import cos, pi, sin
from xml.sax.saxutils import escape

# Clockwise from the top: (title, external services, classes). The ring of each
# class comes from the model, so a class that changes layer moves by itself.
SECTORS = [
    ('Ranking', [], '''LeaderboardScreen LeaderboardCubit HttpLeaderboardGateway LeaderboardMapper
     MemoryLeaderboardCache GetLeaderboardUseCase ILeaderboardGateway ILeaderboardCache'''),
    ('Niveles', [], '''LevelSelectScreen DriftDownloadedLevelStorage AssetLevelSource
     LevelValidatorRegistry LevelSelectCubit LocalLevelRepository HttpLevelGateway LevelMapper
     FitLevelMapper SortLevelMapper DownloadedLevelStorage BundledLevelSource LoadLevelsUseCase
     DownloadLevelsUseCase ResolveNextLevelUseCase ILevelRepository ILevelSource ILevelGateway
     ILevelValidator'''),
    ('Partida', ['audio'], '''GamePage GameWiring AudioFacade AudioplayersDevice GameCubit
     IGamePresenter LinesStateCodec FitStateCodec SortStateCodec MergeStateCodec StartGameUseCase
     ApplyMoveUseCase CheckMoveUseCase PauseGameUseCase ResumeGameUseCase LeaveGameUseCase
     ContinuePlayingUseCase UndoMoveUseCase RedoMoveUseCase UsePowerUseCase FinishGameUseCase
     CheckGameOwnerUseCase EndRescueUseCase CloseGameUseCase'''),
    ('Economía', [], '''ShopScreen AssetShopCatalog AssetEconomyConfig DriftSpendLedgerStorage
     DriftWalletSnapshotStorage ShopCubit WalletCubit LocalSpendLedgerRepository
     LocalWalletSnapshotRepository HttpWalletGateway WalletMapper EconomyConfigMapper
     ShopCatalogMapper SpendLedgerStorage WalletSnapshotStorage GetWalletUseCase
     PurchaseItemUseCase IWalletGateway ISpendLedgerRepository IWalletSnapshotRepository
     IEconomyConfig IShopCatalog'''),
    ('Ajustes', ['prefs'], '''SettingsScreen PrefsKeyValueStore SavedGameStore SettingsCubit
     LocalSettingsRepository LocalThemeRepository KeyValueStore SavedGameStorage
     GetSettingsUseCase UpdateSettingsUseCase GetCellShapeUseCase GetThemeUseCase
     SelectThemeUseCase ISettingsRepository IThemeRepository ISavedGameIndex'''),
    ('Progreso', ['sqlite'], '''HomeScreen DriftProgressStorage DriftUnitOfWork AppDatabase
     DeviceStorage HomeCubit LocalProgressRepository LocalSavedGameRepository ProgressStorage
     GetProgressUseCase SaveProgressUseCase HasSavedGameUseCase ReadDeviceDataUseCase
     IProgressRepository ISavedGameRepository IUnitOfWork'''),
    ('Cuenta', ['secure'], '''AccountScreen FlutterSecureKeyValueStore DriftProfileStorage
     AccountCubit SignOutCubit LocalSessionStore LocalProfileRepository HttpAuthGateway
     SecureKeyValueStore ProfileStorage LoginUseCase RegisterUseCase LogoutUseCase
     GetSignedInAccountUseCase HasGuestProgressUseCase ImportGuestProgressUseCase
     GetAvatarUseCase SelectAvatarUseCase IAuthGateway ISessionStore IProfileRepository'''),
    ('Sincronización', ['connectivity', 'api'], '''ConnectivityAdapter DioApiClient
     OfflineApiClient SyncCubit LocalSyncOutbox HttpProgressGateway ProgressMapper ApiClient
     PullProgressUseCase SyncProgressUseCase IProgressGateway IConnectivity ISyncOutbox'''),
]
DOMAIN = '''GameSession GameEngine VariantFamily GridTopology IUndoable IPowerCapable
IProgressModel IMonotonicClock'''.split()
SERVICES = {
    'api': 'hexablock-api · Dio', 'sqlite': 'SQLite · Drift',
    'secure': 'Almacenamiento seguro', 'prefs': 'Preferencias compartidas',
    'connectivity': 'Conectividad', 'audio': 'Audio · audioplayers',
}

WIDTH, HEIGHT, STEP, PAD = 330, 40, 52, 46
PORT = '#C9F2E7'
NAVY = '#152C47'
LINE = '#526986'


class Box:
    def __init__(self, t, x, y):
        self.t, self.x, self.y = t, x, y

    @property
    def left(self):
        return self.x - WIDTH / 2

    @property
    def right(self):
        return self.x + WIDTH / 2


def corners(cx, cy, w, h):
    return [(cx + dx, cy + dy) for dx in (-w / 2, w / 2) for dy in (-h / 2, h / 2)]


def place(blocks, inner, angle_of):
    """Center radius of each block so that it clears [inner] and its neighbors."""
    def at(name, radius):
        a = angle_of[name]
        return radius * sin(a), -radius * cos(a)

    def near(cx, cy, w, h):
        dx = max(0, abs(cx) - w / 2)
        dy = max(0, abs(cy) - h / 2)
        return (dx * dx + dy * dy) ** 0.5

    centers = {}
    for name, (w, h) in blocks.items():
        radius = inner
        while near(*at(name, radius), w, h) < inner + PAD:
            radius += 8
        centers[name] = radius
    names = list(blocks)
    moved = True
    while moved:
        moved = False
        for i, a in enumerate(names):
            for b in names[i + 1:]:
                (ax, ay), (bx, by) = at(a, centers[a]), at(b, centers[b])
                (aw, ah), (bw, bh) = blocks[a], blocks[b]
                if abs(ax - bx) < (aw + bw) / 2 + 40 and abs(ay - by) < (ah + bh) / 2 + 40:
                    centers[a] += 16
                    centers[b] += 16
                    moved = True
    outer = max(max((x * x + y * y) ** 0.5 for x, y in corners(*at(n, centers[n]), *blocks[n]))
                for n in blocks) + PAD
    return {n: at(n, r) for n, r in centers.items()}, outer


def render_architecture(model, layers):
    types = model.types
    sector_of, problems = {}, []
    for i, (_, _, names) in enumerate(SECTORS):
        for name in names.split():
            if name not in types:
                problems.append(f'{name} is not a declaration')
            sector_of[name] = i
    use_cases = {i for i in types if i.endswith('UseCase')}
    missing = use_cases - set(sector_of)
    problems += [f'{n} has no sector in rings.py' for n in sorted(missing)]
    problems += [f'{n} is not a declaration' for n in DOMAIN if n not in types]
    if problems:
        raise SystemExit('ERROR:\n  ' + '\n  '.join(problems))

    # Blocks: one column per sector and layer, plus the domain in the center.
    groups = {}
    for name, i in sector_of.items():
        groups.setdefault((i, types[name]['layer']), []).append(name)
    if any(layer == 1 for _, layer in groups):
        raise SystemExit('ERROR: the domain classes go in DOMAIN, at the center')
    size = {key: (WIDTH, len(names) * STEP + 34) for key, names in groups.items()}
    radii = {1: (len(DOMAIN) * STEP + 34) / 2 * 1.45 + PAD}
    centers = {(None, 1): (0, 0)}
    angle_of = {key: key[0] * pi / 4 for key in groups}
    for layer in (2, 3, 4):
        blocks = {key: size[key] for key in groups if key[1] == layer}
        placed, radii[layer] = place(blocks, radii[layer - 1], angle_of)
        centers.update(placed)
    groups[(None, 1)] = DOMAIN
    size[(None, 1)] = (WIDTH, len(DOMAIN) * STEP + 34)

    boxes = {}
    for key, names in groups.items():
        cx, cy = centers[key]
        top = cy - size[key][1] / 2 + 34
        order = sorted(names, key=lambda n: (types[n]['kind'] == 'interface', n))
        for j, name in enumerate(order):
            boxes[name] = Box(types[name], cx, top + STEP * j + HEIGHT / 2)

    # Services sit outside the rings, at the angle of their sector.
    outer = radii[4] + 150
    service_boxes = {}
    for i, (_, services, _) in enumerate(SECTORS):
        for k, service in enumerate(services):
            a = i * pi / 4 + (k - (len(services) - 1) / 2) * 0.16
            service_boxes[service] = (outer * sin(a), -outer * cos(a))

    svg = []
    half = outer + 260
    lanes = {}

    def lane(key):
        lanes[key] = lanes.get(key, -1) + 1
        return lanes[key]

    def path(points, color=LINE):
        d = 'M' + ' L'.join(f'{x:.0f} {y:.0f}' for x, y in points)
        svg.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="2.5" '
                   'marker-end="url(#tip)"/>')

    # Arrows: each one leaves a box at its side and runs in its own lane.
    graph = set()
    drawn = []
    for r in model.relations:
        a, b = boxes.get(r['from']), boxes.get(r['to'])
        if not a or not b or a is b:
            continue
        graph.add((r['from'], r['to'], 'usa'))
        la, lb = a.t['layer'], b.t['layer']
        sa = sector_of.get(r['from'])
        sb = sector_of.get(r['to'])
        if la != lb + 1 or (lb > 1 and sa != sb):
            continue
        if lb == 1 and sa is None:
            continue
        drawn.append((a, b))
    for a, b in sorted(drawn, key=lambda e: (e[0].t['id'], e[1].t['id'])):
        if b.left - a.right > 60 or a.left - b.right > 60:
            forward = b.left > a.right
            start = a.right if forward else a.left
            end = b.left if forward else b.right
            gap = (start, end) if forward else (end, start)
            n = lane(('gap', round(gap[0]), round(gap[1])))
            x = gap[0] + 18 + (n * 9) % max(10, gap[1] - gap[0] - 36)
            dy = (n % 5 - 2) * 3
            path([(start, a.y + dy), (x, a.y + dy), (x, b.y + dy), (end + (-8 if forward else 8), b.y + dy)])
        else:
            side = 1 if a.x >= 0 else -1
            edge = max(a.right, b.right) if side > 0 else min(a.left, b.left)
            n = lane(('side', side, round(edge)))
            x = edge + side * (16 + 9 * n)
            dy = (n % 5 - 2) * 3
            start = a.right if side > 0 else a.left
            end = b.right if side > 0 else b.left
            path([(start, a.y + dy), (x, a.y + dy), (x, b.y + dy), (end + side * 8, b.y + dy)])
    for consumer, service in model.services:
        if service not in service_boxes:
            continue
        graph.add((consumer, SERVICES[service], 'usa'))
        box = boxes.get(consumer)
        if not box or sector_of.get(consumer) is None:
            continue
        sx, sy = service_boxes[service]
        if SECTORS[sector_of[consumer]][1].count(service) == 0:
            continue
        start_x = box.right if sx >= box.x else box.left
        mid = start_x + (sx - start_x) / 2
        path([(start_x, box.y), (mid, box.y), (mid, sy), (sx + (-130 if sx > mid else 130), sy)])

    # Rings, titles and boxes, drawn below and above the arrows.
    below = []
    for layer in (4, 3, 2, 1):
        _, title, ink, fill = layers[layer]
        below.append(f'<circle r="{radii[layer]:.0f}" fill="{fill}" stroke="{ink}" '
                     'stroke-width="4"/>')
    above = []

    def text(x, y, value, size, color, weight='bold'):
        above.append(f'<text x="{x:.0f}" y="{y:.0f}" text-anchor="middle" '
                     f'dominant-baseline="central" font-size="{size}" font-weight="{weight}" '
                     f'fill="{color}">{escape(value)}</text>')

    for layer in (4, 3, 2, 1):
        _, title, ink, _ = layers[layer]
        r = radii[layer]
        a = -pi / 8
        text(r * sin(a) * 0.93, -r * cos(a) * 0.93 + (40 if layer == 1 else 0),
             f'{layer} · {title}', 34, ink)
    for (i, layer), (cx, cy) in centers.items():
        if i is not None:
            text(cx, cy - size[(i, layer)][1] / 2 + 14, SECTORS[i][0].upper(), 20,
                 layers[layer][2])
    for name, box in boxes.items():
        ink = layers[box.t['layer']][2]
        port = box.t['kind'] == 'interface' and box.t['layer'] in (2, 3)
        label = name + ('()' if box.t['kind'] == 'function' else '')
        font = min(17, int(WIDTH / (0.6 * len(label))))
        above.append(f'<g data-name="{escape(name)}"><rect x="{box.left:.0f}" '
                     f'y="{box.y - HEIGHT / 2:.0f}" width="{WIDTH}" height="{HEIGHT}" rx="8" '
                     f'fill="{PORT if port else "#FFFFFF"}" stroke="{ink}" stroke-width="2"/>'
                     f'<text x="{box.x:.0f}" y="{box.y:.0f}" text-anchor="middle" '
                     f'dominant-baseline="central" font-size="{font}" font-weight="bold" '
                     f'fill="{ink}">{escape(label)}</text></g>')
    for service, (sx, sy) in service_boxes.items():
        label = SERVICES[service]
        above.append(f'<g data-name="{escape(label)}"><rect x="{sx - 130:.0f}" '
                     f'y="{sy - 26:.0f}" width="260" height="52" rx="10" fill="{NAVY}"/>'
                     f'<text x="{sx:.0f}" y="{sy:.0f}" text-anchor="middle" '
                     'dominant-baseline="central" font-size="19" font-weight="bold" '
                     f'fill="#FFFFFF">{escape(label)}</text></g>')
    text(0, -half + 70, 'Honeycomb Buzzle · Arquitectura', 52, NAVY)
    text(0, half - 70, '→ usa  ·  verde claro: puerto  ·  cada sector agrupa una '
         'funcionalidad; el visor lista todas las relaciones', 24, NAVY, 'normal')
    size_px = round(2 * half)
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{size_px}" height="{size_px}" '
           f'viewBox="{-half:.0f} {-half:.0f} {size_px} {size_px}" '
           'font-family="Arial, Helvetica, sans-serif">',
           '<title>Honeycomb Buzzle · Arquitectura</title>',
           f'<rect x="{-half:.0f}" y="{-half:.0f}" width="{size_px}" height="{size_px}" '
           'fill="#FFFFFF"/>',
           f'<defs><marker id="tip" markerWidth="10" markerHeight="10" refX="9" refY="5" '
           f'orient="auto"><path d="M0 0 L10 5 L0 10 Z" fill="{LINE}"/></marker></defs>']
    out += below + svg + above + ['</svg>']
    return '\n'.join(out) + '\n', sorted(graph)

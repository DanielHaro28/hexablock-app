"""Create the SVG and linked dependency index from resolved Dart references."""
from collections import defaultdict
from math import pi, sin, cos
from pathlib import Path
import sys
from xml.sax.saxutils import escape

HERE = Path(__file__).resolve().parent
LAYERS = {
    1: ('Domain', '#ffe9b8', '#88480a'),
    2: ('Application', '#ebdffa', '#623c97'),
    3: ('Interface adapters', '#d8e6ff', '#214e92'),
    4: ('Frameworks & infrastructure', '#ddf5ef', '#125e59'),
    5: ('External services', '#203858', '#203858'),
}


def read_edges(lines):
    edges = defaultdict(set)
    for line in lines:
        a, path, name, b, other, target = line.rstrip().split('\t')
        edges[int(a), path, name].add((int(b), other, target))
    if any(not 1 <= s[0] <= 4 or not (t[0] < s[0] or t[0] == 5)
           for s, refs in edges.items() for t in refs):
        raise ValueError('Unexpected layer dependency')
    if not edges:
        raise ValueError('No resolved references')
    return edges


def link(node):
    _, path, name = node
    name = name.removeprefix('@')
    return f'[`{name}`](../../../{path})' if path != '-' else name


def index(edges):
    lines = ['# Cross-layer references', '',
             'Each row links a declaration to the declarations it uses outside its layer. '
             'The links open the source files. Service names identify direct SDK integrations.', '']
    for layer in sorted({src[0] for src in edges}, reverse=True):
        lines += [f'## {LAYERS[layer][0]}', '', '| Source | Target layer | References |',
                  '|---|---|---|']
        for source in sorted(edges, key=lambda n: n[2].lower()):
            if source[0] != layer:
                continue
            for dest in sorted({n[0] for n in edges[source]}):
                targets = sorted(n for n in edges[source] if n[0] == dest)
                refs = ', '.join(map(link, targets))
                lines.append(f'| {link(source)} | {LAYERS[dest][0]} | {refs} |')
        lines.append('')
    return '\n'.join(lines)


# Clockwise from the top. Each sector groups responsibilities, not call stacks.
# Lists run from the outside (integration) toward the application.
SECTORS = [
    ('Gameplay', 'Flutter · AudioPlayers',
     'GamePage GameWiring AudioFacade AudioplayersDevice',
     'GameCubit LinesStateCodec FitStateCodec SortStateCodec MergeStateCodec',
     'StartGame ApplyMove CheckMove PauseGame ResumeGame LeaveGame ContinuePlaying UndoMove RedoMove UsePower FinishGame CheckGameOwner EndRescue CloseGame',
     'ISavedGameRepository'),
    ('Levels', 'Level assets',
     'LevelSelectScreen DriftDownloadedLevelStorage AssetLevelSource LevelValidatorRegistry',
     'LevelSelectCubit LocalLevelRepository HttpLevelGateway LevelMapper FitLevelMapper SortLevelMapper',
     'LoadLevels DownloadLevels ResolveNextLevel',
     'ILevelRepository ILevelGateway ILevelValidator'),
    ('Sync', 'Connectivity Plus',
     'ConnectivityAdapter DriftProgressStorage DioApiClient OfflineApiClient',
     'SyncCubit LocalSyncOutbox HttpProgressGateway ProgressMapper ApiClient',
     'PullProgress SyncProgress',
     'IProgressGateway IConnectivity ISyncOutbox'),
    ('Economy', 'Shop & economy JSON',
     'ShopScreen AssetShopCatalog AssetEconomyConfig DriftSpendLedgerStorage DriftWalletSnapshotStorage',
     'ShopCubit WalletCubit LocalSpendLedgerRepository LocalWalletSnapshotRepository HttpWalletGateway WalletMapper EconomyConfigMapper ShopCatalogMapper',
     'GetWallet PurchaseItem',
     'IWalletGateway ISpendLedgerRepository IWalletSnapshotRepository IEconomyConfig IShopCatalog'),
    ('Leaderboard', 'HexaBlock API · Dio',
     'LeaderboardScreen MemoryLeaderboardCache DioApiClient',
     'LeaderboardCubit HttpLeaderboardGateway LeaderboardMapper ApiClient',
     'GetLeaderboard',
     'ILeaderboardGateway ILeaderboardCache'),
    ('Account', 'Secure storage',
     'AccountScreen FlutterSecureKeyValueStore DriftProfileStorage',
     'AccountCubit SignOutCubit LocalSessionStore LocalProfileRepository HttpAuthGateway',
     'Login Register Logout GetSignedInAccount HasGuestProgress ImportGuestProgress GetAvatar SelectAvatar',
     'IAuthGateway ISessionStore IProfileRepository'),
    ('Settings', 'Shared preferences',
     'SettingsScreen PrefsKeyValueStore SavedGameStore',
     'SettingsCubit LocalSettingsRepository LocalThemeRepository',
     'GetSettings UpdateSettings GetCellShape GetTheme SelectTheme',
     'ISettingsRepository ISavedGameIndex'),
    ('Progress', 'SQLite · Drift',
     'HomeScreen DriftProgressStorage SavedGameStorage DriftUnitOfWork AppDatabase',
     'HomeCubit LocalProgressRepository LocalSavedGameRepository',
     'GetProgress SaveProgress HasSavedGame ReadDeviceData',
     'IProgressRepository ISavedGameRepository IUnitOfWork'),
]


def svg(graph):
    names = {n[2] for n in set(graph).union(*graph.values())}
    actions_by_sector = [a+'UseCase' for sector in SECTORS for a in sector[4].split()]
    resolved = {name for name in names if name.endswith('UseCase')}
    if len(actions_by_sector) != len(set(actions_by_sector)):
        raise ValueError('Repeated application action')
    if resolved != set(actions_by_sector):
        raise ValueError(f'Application actions out of date: {resolved ^ set(actions_by_sector)}')
    out = ['''<svg xmlns="http://www.w3.org/2000/svg" width="3500" height="3410" viewBox="-1750 -1680 3500 3410">
<title>HexaBlock · Responsibilities by layer</title>
<rect x="-1750" y="-1680" width="3500" height="3410" fill="white"/>
<defs><marker id="tip" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto">
<path d="M0 0 L8 4 L0 8 Z" fill="#425672"/></marker></defs>
<g text-anchor="middle" font-family="DejaVu Sans, sans-serif">''']

    def text(x, y, value, size=20, color='#172e49', weight=400):
        out.append(f'<text x="{x}" y="{y+size*.34}" font-size="{size}" '
                   f'font-weight="{weight}" fill="{color}">{escape(value)}</text>')

    def box(x, y, width, height, fill, ink):
        out.append(f'<rect x="{x-width/2}" y="{y-height/2}" width="{width}" '
                   f'height="{height}" rx="16" fill="{fill}" stroke="{ink}" stroke-width="2"/>')

    for layer, radius in [(4, 1425), (3, 1045), (2, 690), (1, 238)]:
        _, fill, ink = LAYERS[layer]
        out.append(f'<circle r="{radius}" fill="{fill}" stroke="{ink}" stroke-width="2"/>')

    text(0, -1610, 'HexaBlock   /   Architecture', 48, weight=700)
    for layer, x in enumerate((-900, -345, 230, 855), 1):
        name, fill, ink = LAYERS[layer]
        box(x, 1590, 535, 70, fill, ink)
        text(x, 1590, f'0{layer}   {name}', 26, ink, 700)
    text(0, 1670, 'Arrows show dependencies between groups.  ·  Dark labels show external integrations.  ·  Application actions omit the UseCase suffix.', 24)

    def card(x, y, layer, title, lines, width=318):
        ink = LAYERS[layer][2]
        height = 56 + len(lines)*24
        box(x, y, width, height, 'white', ink)
        top = y-height/2
        text(x, top+25, title, 21, ink, 700)
        for j, item in enumerate(lines):
            text(x, top+58+j*24, item, min(20, 476//len(item)))
        return width/2, height/2

    for i, (title, service, frameworks, adapters, actions, ports) in enumerate(SECTORS):
        dx, dy = sin(i*pi/4), -cos(i*pi/4)

        def point(radius):
            return round(radius*dx), round(radius*dy)

        def arrow(start, end):
            x, y = point(start)
            a, b = point(end)
            out.append(f'<path d="M{x} {y} L{a} {b}" stroke="#425672" stroke-width="3" marker-end="url(#tip)"/>')

        def reach(bounds):
            return min(size/max(.001, abs(direction)) for size, direction in zip(bounds, (dx, dy)))

        # Verify the application entries against the resolved dependency index.
        required = [a+'UseCase' for a in actions.split()] + ports.split()
        missing = set(required)-names
        if missing:
            raise ValueError(f'Unresolved application declarations: {missing}')
        x, y = point(1580 if i in (2, 6) else 1510 if i%2 == 0 else 1640)
        box(x, y, 325, 58, '#203858', '#203858')
        text(x, y, service, 22, 'white', 700)
        outer = reach(card(*point(1235), 4, title.upper(), frameworks.split()))
        middle = reach(card(*point(870), 3, 'Adapters', adapters.split()))
        lines = actions.split() + ports.split()
        if i == 0:
            moves = actions.split()
            lines = [' · '.join(moves[k:k+2]) for k in range(0, len(moves), 2)] + ports.split()
        inner = reach(card(*point(490), 2, 'Use cases & ports', lines, 300))
        arrow(1235-outer, 870+middle+4)
        arrow(870-middle, 490+inner+4)
        if i in (0, 7):
            arrow(490-inner, 242)
        arrow(1235+outer, (1580 if i in (2, 6) else 1510 if i%2 == 0 else 1640)-reach((162.5,29))-4)

    card(-1450, -1350, 4, 'Composition', ['registerDependencies', 'VariantRegistry · VariantModule', 'TopologyRegistry · GameWiring'], 390)
    card(1450, -1350, 2, 'Command pipeline', ['ICommandService · AspectChain', 'SessionAspect · RetryAspect', 'ExceptionAspect', 'MetricsAspect · LoggingAspect'], 390)
    card(-1450, 1350, 4, 'Local storage', ['Application ports', '↑ Local*Repository (Layer 3)', 'Drift*Storage · AppDatabase · SQLite'], 390)
    card(1450, 1350, 3, 'Remote access', ['HTTP gateways → ApiClient', 'DioApiClient → HexaBlock API', 'OfflineApiClient · local mode'], 390)
    text(0, -158, '01   DOMAIN', 24, '#88480a', 700)
    text(0, -88, 'GameSession', 38, weight=700)
    text(0, -35, 'GameEngine', 38, weight=700)
    for j, label in enumerate(['VariantFamily · GridTopology', 'IUndoable · IPowerCapable',
                               'IProgressModel', 'IMonotonicClock']):
        text(0, 30+j*34, label, 21)
    out.append('</g></svg>')
    return '\n'.join(out) + '\n'


if __name__ == '__main__':
    graph = read_edges(sys.stdin)
    outputs = {'architecture.svg': svg(graph), 'dependencies.md': index(graph)}
    for filename, content in outputs.items():
        path = HERE / filename
        if '--check' in sys.argv:
            if path.read_text() != content:
                raise SystemExit(f'Out of date: {filename}')
        else:
            path.write_text(content, encoding='utf-8')

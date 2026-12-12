"""Render concentric dependency boundaries using only the standard library."""
from pathlib import Path
from xml.sax.saxutils import escape

svg = ['''<svg xmlns="http://www.w3.org/2000/svg" viewBox="-1000 -870 2000 1770" width="2000" height="1770">
<title>HexaBlock · Cross-layer dependencies</title>
<defs>
  <marker id="arrow" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto">
    <path d="M0 0 L8 4 L0 8 Z" fill="#344965"/>
  </marker>
</defs>
<rect x="-1000" y="-870" width="2000" height="1770" fill="white"/>
<g font-family="DejaVu Sans, sans-serif" text-anchor="middle" fill="#172e49">''']


def label(x, y, text, size=18):
    svg.append(f'<text x="{x}" y="{y+6}" font-size="{size}" font-weight="600">{escape(text)}</text>')


def node(x, y, name, width=250, external=False):
    fill, ink = ('#203858', 'white') if external else ('white', '#172e49')
    svg.append(f'<rect x="{x-width/2}" y="{y-24}" width="{width}" height="48" '
               f'rx="10" stroke="#627b9c" stroke-width="1.6" fill="{fill}"/>')
    svg.append(f'<g fill="{ink}">')
    label(x, y, name, 16)
    svg.append('</g>')


def edge(path, implements=False):
    dash = 'stroke-dasharray="7 5"' if implements else ''
    svg.append(f'<path d="{path}" fill="none" stroke="#344965" stroke-width="2" '
               f'{dash} marker-end="url(#arrow)"/>')


for radius, color in [(755, '#f6f9ff'), (590, '#d8e6ff'), (405, '#ebdffa'), (202, '#ffe9b8')]:
    svg.append(f'<circle r="{radius}" fill="{color}" stroke="#a1b1cb" stroke-dasharray="5 5"/>')

label(0, -810, 'HexaBlock   /   Cross-layer dependencies', 30)
label(0, -707, '04   Frameworks & infrastructure', 21)
label(0, -550, '03   Interface adapters', 21)
label(0, -360, '02   Application', 21)
label(0, -141, '01   Domain', 21)

# GameCubit invokes the injected command. ApplyMoveUseCase implements it.
node(0, -649, 'GamePage')
node(0, -485, 'GameCubit')
node(-145, -274, 'ICommandService')
node(145, -274, 'ApplyMoveUseCase')
node(0, -55, 'GameSession')
edge('M0 -625 V-581 H-155 V-485 H-126')
edge('M-75 -461 V-422 H-145 V-299')
edge('M20 -274 H-19', True)
edge('M145 -250 V-184 H75 V-80')

# Infrastructure implementations point to the application ports.
node(-293, 0, 'ISessionStore', 170)
node(-657, 0, 'SecureSessionStore', 195)
node(-878, 0, 'Secure storage', 187, True)
edge('M-559 0 H-379', True)
edge('M-755 0 H-783')
node(300, 0, 'ISavedGameRepository', 218)
node(655, 0, 'DriftSavedGameRepository', 255)
node(898, 0, 'Drift / SQLite', 170, True)
edge('M527 0 H410', True)
edge('M783 0 H812')
edge('M238 -250 V-100 H300 V-25')

# Both HTTP gateways use the same adapter contract.
for sign, family in [(-1, 'Auth'), (1, 'Progress')]:
    x = sign * 143
    node(x, 263, f'I{family}Gateway')
    node(x, 426, f'Http{family}Gateway')
    edge(f'M{x} 402 V288', True)
    edge(f'M{x} 450 V520 H{sign*126}')
node(0, 520, 'ApiClient')
node(0, 673, 'DioApiClient')
edge('M0 649 V545', True)
node(0, 825, 'HexaBlock API · HTTPS', 268, True)
edge('M0 697 V800')

edge('M-920 780 h80')
label(-714, 780, 'Uses', 17)
edge('M-920 828 h80', True)
label(-714, 828, 'Implements', 17)
svg.append('</g></svg>')
Path(__file__).with_suffix('.svg').write_text('\n'.join(svg) + '\n', encoding='utf-8')

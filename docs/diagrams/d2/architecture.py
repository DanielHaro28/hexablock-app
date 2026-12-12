"""Create the SVG and linked dependency index from resolved Dart references."""
from collections import Counter, defaultdict
from math import hypot, pi, sin, cos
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


def slots(inner, outer):
    """Keep every corner inside the ring, leaving room for the layer heading."""
    for x in range(-(outer // 320) * 320, outer + 1, 320):
        for y in range(-outer + 96, outer, 54):
            if hypot(abs(x) + 150, abs(y) + 20) > outer - 10:
                continue
            if inner and hypot(max(0, abs(x)-150), max(0, abs(y)-20)) < inner + 10:
                continue
            yield x, y


def layout(nodes):
    points, rings = {}, {}
    radius = 0
    for layer in range(1, 5):
        group = sorted((n for n in nodes if n[0] == layer), key=lambda n: (n[1], n[2]))
        inner = radius
        radius += 180
        while len(places := list(slots(inner, radius))) < len(group):
            radius += 10
        rings[layer] = radius
        # Distribute the few unused positions around the circumference.
        for i, node in enumerate(group):
            points[node] = places[i * len(places) // len(group)]
    services = sorted(n for n in nodes if n[0] == 5)
    for i, node in enumerate(services):
        angle = 2 * pi * i / len(services)
        points[node] = round((radius+225)*cos(angle)), round((radius+225)*sin(angle))
    return points, rings


def svg(graph):
    # A top-level function has no class box. Attach its connections to
    # the layer heading and preserve its exact name in the linked index.
    def endpoint(node):
        return (node[0], '', '') if node[2].startswith('@') else node

    edges = defaultdict(set)
    for source, targets in graph.items():
        edges[endpoint(source)].update(map(endpoint, targets))
    nodes = set(edges).union(*edges.values())
    points, rings = layout({n for n in nodes if n[2]})
    for node in nodes:
        if not node[2]:
            points[node] = (0, -rings[node[0]] + 46)
    size = rings[4] + 410
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{-size} {-size} {size*2} {size*2}" '
           f'width="{size*2}" height="{size*2}">',
           '<title>HexaBlock · Cross-layer dependencies</title>',
           '''<style>
text { font-family: DejaVu Sans, sans-serif; text-anchor: middle; }
.links { fill: none; stroke-width: 1.2; opacity: .12; pointer-events: none; }
.links.service { opacity: .44; stroke-width: 2; }
.focus { display: none; pointer-events: none; }
.type:hover .focus { display: inline; }
.type:hover rect { stroke-width: 4; }
</style>''',
           f'<rect x="{-size}" y="{-size}" width="{size*2}" height="{size*2}" fill="white"/>']
    for layer, radius in reversed(rings.items()):
        _, fill, ink = LAYERS[layer]
        out.append(f'<circle r="{radius}" fill="{fill}" stroke="{ink}" stroke-width="2"/>')

    def paths(source, targets):
        x, y = points[source]
        return ' '.join(f'M{x} {y}L{points[t][0]} {points[t][1]}' for t in targets)

    for src in sorted(edges):
        for layer in sorted({t[0] for t in edges[src]}):
            targets = sorted(t for t in edges[src] if t[0] == layer)
            kind = ' service' if layer == 5 else ''
            out.append(f'<path class="links{kind}" stroke="{LAYERS[layer][2]}" '
                       f'd="{paths(src, targets)}"/>')

    for layer, radius in rings.items():
        name, fill, ink = LAYERS[layer]
        y = -radius + 46
        out.append(f'<rect x="-288" y="{y-25}" width="576" height="48" rx="22" fill="{ink}"/>')
        out.append(f'<text y="{y+9}" font-size="28" font-weight="bold" fill="white">0{layer} · {escape(name)}</text>')

    counts = Counter(node[2] for node in points)
    for node, (x, y) in points.items():
        layer, file, name = node
        if not name:
            continue
        ink = LAYERS[layer][2]
        fill, text = (ink, 'white') if layer == 5 else ('white', ink)
        targets = sorted(edges.get(node, ()))
        title = file + ' → ' + ', '.join(t[2] or LAYERS[t[0]][0] for t in targets) if targets else name
        out.append(f'<g class="type"><title>{escape(title)}</title>')
        if targets:
            out.append(f'<path class="focus" stroke="{ink}" stroke-width="4" fill="none" d="{paths(node, targets)}"/>')
        out.append(f'<rect x="{x-150}" y="{y-20}" width="300" height="40" rx="9" '
                   f'fill="{fill}" stroke="{ink}"/>')
        if counts[name] > 1:
            name += ' · ' + Path(file).stem.split('_')[0]
        font = min(18, 440 // len(name))
        out.append(f'<text x="{x}" y="{y+6}" font-size="{font}" fill="{text}">{escape(name)}</text></g>')
    out.append('</svg>')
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

"""Generate the shared, projected atlas polygons from the plate sources (Pillow)."""
import json
from collections import defaultdict
from math import cos, hypot, radians, sin, sqrt

from generate_atlas_maps import ROOT, URLS, rings, source

# FIPS state codes, omitting DC and territories.
STATES = dict(zip(
    "01 02 04 05 06 08 09 10 12 13 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 "
    "30 31 32 33 34 35 36 37 38 39 40 41 42 44 45 46 47 48 49 50 51 53 54 55 56".split(),
    "AL AK AZ AR CA CO CT DE FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO "
    "MT NE NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY".split(),
    strict=True,
))
REGIONS = set("01 02 03 04 06 11 24 27 28 32 44 52 53 75 76 84 93 94".split())


def albers(center, lower, upper):
    """Spherical Albers equal-area conic, with y increasing southwards."""
    n = (sin(radians(lower)) + sin(radians(upper))) / 2
    c = cos(radians(lower)) ** 2 + 2 * n * sin(radians(lower))

    def project(lon, lat):
        r = sqrt(c - 2 * n * sin(radians(lat))) / n
        a = n * radians(lon - center)
        return r * sin(a), r * cos(a)

    return project


def bounds(points):
    xs, ys = zip(*points)
    return min(xs), min(ys), max(xs) - min(xs), max(ys) - min(ys)


def simplify(line, tolerance=0.23):
    """Douglas-Peucker between fixed junctions, with a consistent split on ties."""
    if len(line) <= 2:
        return line
    x, y = line[0]
    dx, dy = line[-1][0] - x, line[-1][1] - y
    distance, _, split = max(
        (abs(dx * (v - y) - dy * (u - x)), (u, v), i)
        for i, (u, v) in enumerate(line[1:-1], 1)
    )
    if distance <= tolerance * hypot(dx, dy):
        return [line[0], line[-1]]
    return simplify(line[:split+1])[:-1] + simplify(line[split:])


def reduce_ring(line, anchors):
    # Split at shared boundaries and ring starts so both sides simplify identically.
    result = []
    start = 0
    for i, point in enumerate(line[1:], 1):
        if point in anchors:
            result.extend(simplify(line[start:i+1])[:-1])
            start = i
    return result + [line[0]]


def crossings(lines):
    """Sweep left to right for edges that simplification caused to cross."""
    def side(a, b, p):
        return (b[0]-a[0]) * (p[1]-a[1]) - (b[1]-a[1]) * (p[0]-a[0])

    edges = {(min(a, b), max(a, b)) for line in lines for a, b in zip(line, line[1:])}
    active = []
    for a, b in sorted(edges):
        active = [(c, d) for c, d in active if d[0] >= a[0]]
        for c, d in active:
            if a in (c, d) or b in (c, d):
                continue
            if max(a[1], b[1]) < min(c[1], d[1]) or max(c[1], d[1]) < min(a[1], b[1]):
                continue
            if side(a, b, c)*side(a, b, d) <= 0 and side(c, d, a)*side(c, d, b) <= 0:
                yield a, b
                yield c, d
        active.append((a, b))


def protect_topology(projected, anchors):
    lines = [line for area in projected for line in area]
    while True:
        reduced = [reduce_ring(line, anchors) for line in lines]
        # Restore the detailed local contour on both sides of each crossing.
        conflicts = set(crossings(reduced))
        if not conflicts:
            return
        original_count = len(anchors)
        for line, simplified in zip(lines, reduced):
            for a, b in zip(simplified, simplified[1:]):
                if (min(a, b), max(a, b)) in conflicts:
                    start = line.index(a)
                    end = line.index(b, start+1)
                    anchors.update(line[start:end+1])
        if len(anchors) == original_count:
            # PublicaMundi has overlapping Alaskan islands at subpixel scale.
            # Keep the source edges when no further detail can be restored.
            return


def pane(features, rect, projection=None):
    if projection is None:
        lon, lat, w, h = bounds(p for f in features for poly in rings(f) for p in poly[0])
        correction = cos(radians(lat + h / 2))
        def projection(x, y):
            return x * correction, -y

    projected = [
        [[projection(*p) for p in ring] for poly in rings(f) for ring in poly]
        for f in features
    ]
    left, top, width, height = bounds(p for area in projected for line in area for p in line)
    x, y, w, h = rect
    scale = min(w / width, h / height)
    x += (w - scale * width) / 2
    y += (h - scale * height) / 2
    neighbors = defaultdict(set)
    anchors = set()
    for area in projected:
        for line in area:
            assert line[0] == line[-1]
            line[:] = [(round(x + (u - left) * scale, 2), round(y + (v - top) * scale, 2)) for u, v in line]
            anchors.update((line[0], min(line), max(line)))
            for a, b in zip(line, line[1:]):
                neighbors[a].add(b)
                neighbors[b].add(a)
    anchors.update(p for p, adjacent in neighbors.items() if len(adjacent) != 2)

    protect_topology(projected, anchors)
    for feature, area in zip(features, projected):
        code = feature["properties"].get("code") or STATES[feature["id"]]
        output = []
        for line in area:
            points = reduce_ring(line, anchors)
            if len(set(points)) >= 3:
                output.append(points)
        box = bounds(p for line in output for p in line)
        assert box[2] > 0 and box[3] > 0
        yield dict(id=code, bounds=[round(v, 2) for v in box],
                   rings=[[v for p in line for v in p] for line in output])


def generate(country, features, rect, projection, height, positions):
    main = [f for code, f in features.items() if code not in positions]
    areas = list(pane(main, rect, projection))
    insets = []
    for code, (x, y) in positions.items():
        insets.append(dict(id=code, bounds=[x, y, 174, 150]))
        # Keep 36 units clear below the silhouette for the caption.
        areas.extend(pane([features[code]], (x+10, y+10, 154, 104),
                          albers(-154, 55, 65) if code == "AK" else None))

    expected = REGIONS if country == "fr" else set(STATES.values())
    assert len(areas) == len(expected) and {a["id"] for a in areas} == expected
    data = dict(width=1000, height=height, areas=areas, insets=insets)
    content = json.dumps(data, separators=(",", ":"), allow_nan=False) + "\n"
    for folder in ("front/src/app/structure-politique/atlas", "mobile/assets/data/atlas"):
        target = ROOT / folder / f"{country}-map.json"
        target.parent.mkdir(exist_ok=True, parents=True)
        target.write_text(content, encoding="utf-8")


if __name__ == "__main__":
    generate("fr", {f["properties"]["code"]: f for f in source(URLS[0])},
             (12, 12, 786, 826), albers(3, 44, 49), 850,
             {code: (812, 14 + 168*i) for i, code in enumerate(["01", "02", "03", "04", "06"])})
    generate("us", {STATES[f["id"]]: f for f in source(URLS[2]) if f["id"] in STATES},
             (12, 12, 976, 600), albers(-96, 29.5, 45.5), 712,
             {"AK": (12, 550), "HI": (196, 550)})

"""Builds assets/map/salamanca.map, the offline base map the app draws itself.

    python tool/build_map.py [--refresh]

Reads OpenStreetMap data for Castilla y León (Geofabrik's extract, downloaded
to tool/.cache) and keeps Salamanca and the towns of the metropolitan lines
(BBOX). Everything is sorted into the kinds of things the app draws (water,
parks, buildings, roads by class, railways...), clipped to the area,
simplified, and written in a compact binary format that
lib/map/city_map.dart reads. Street, river, park and place names get their
positions here, per zoom level, so they don't overlap.

The area's features are cached in tool/.cache/map_extract.json, so later runs
take seconds (delete it after changing what extract() keeps); --refresh
downloads the extract again and rebuilds the cache.
Needs pyosmium (pip install osmium) only for that step.

Map data © OpenStreetMap contributors, under the Open Database Licence.
"""
import json
import math
import struct
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "tool" / ".cache"
PBF = CACHE / "castilla-y-leon.osm.pbf"
PBF_URL = "https://download.geofabrik.de/europe/spain/castilla-y-leon-latest.osm.pbf"
EXTRACT = CACHE / "map_extract.json"
OUT = ROOT / "assets" / "map" / "salamanca.map"
UA = "SalamancaBus/1.0 (offline map builder)"

# South, west, north, east: the city and metropolitan stops plus 1.5-3 km.
# lib/map/city_tiles.dart's cityMapBounds must match.
BBOX = (40.905, -5.765, 41.025, -5.575)

# Web Mercator in whole units, 2^ZOOM_BITS across the world: about 11 cm
# here, one pixel at zoom 20.
ZOOM_BITS = 28
# Douglas-Peucker tolerance, in units.
SIMPLIFY = 1.0

# Kinds: the numbers lib/map/city_map.dart's MapKind uses.
WATER, PARK, WOOD, FARMLAND, RESIDENTIAL, COMMERCIAL, INDUSTRIAL, INSTITUTION = 1, 2, 3, 4, 5, 6, 7, 8
CEMETERY, SPORT, PARKING, PEDESTRIAN_AREA, BUILDING, LANDMARK, BRIDGE_AREA = 9, 10, 11, 12, 13, 14, 15
MOTORWAY, TRUNK, PRIMARY, SECONDARY, TERTIARY, STREET, SERVICE, PEDESTRIAN, PATH, RAIL, RIVER, STREAM = range(20, 32)
KIND_NAMES = {v: k for k, v in globals().items() if isinstance(v, int) and k.isupper() and k not in ("ZOOM_BITS",)}

BRIDGE, TUNNEL = 1, 2

# Labels: lib/map/city_map.dart's LabelKind.
L_STREET, L_MAJOR, L_WATER, L_TOWN, L_SUBURB, L_NEIGHBOURHOOD, L_AREA = range(7)
LABEL_ZOOMS = range(11, 19)

KEEP_TAGS = {
    "building", "highway", "landuse", "leisure", "natural", "waterway", "amenity", "railway", "place",
    "water", "area", "area:highway", "man_made", "bridge", "tunnel", "name", "historic", "tourism",
    "footway",
}
KEYS = ("building", "highway", "landuse", "leisure", "natural", "waterway", "amenity", "railway",
        "place", "water", "area:highway", "man_made")

# ---------------------------------------------------------------------------
# Reading OSM.


def in_bbox(lon_min, lat_min, lon_max, lat_max):
    s, w, n, e = BBOX
    return not (lon_max < w or lon_min > e or lat_max < s or lat_min > n)


def extract():
    """The area's ways, areas and place nodes, from the extract (cached)."""
    if EXTRACT.exists() and "--refresh" not in sys.argv:
        return json.loads(EXTRACT.read_text(encoding="utf-8"))
    if not PBF.exists() or "--refresh" in sys.argv:
        print("Downloading", PBF_URL)
        subprocess.run(["curl", "-sSL", "-A", UA, "-o", str(PBF), PBF_URL], check=True)
    import osmium  # Only needed here.

    ways, areas, places = [], [], []
    fp = (osmium.FileProcessor(str(PBF))
          .with_areas(osmium.filter.KeyFilter(*KEYS))
          .with_filter(osmium.filter.KeyFilter(*KEYS)))

    def tags_of(o):
        return {t.k: t.v for t in o.tags if t.k in KEEP_TAGS}

    def coords(nodes):
        out = []
        for n in nodes:
            if not n.location.valid():
                return None
            out.append((round(n.lon, 7), round(n.lat, 7)))
        return out

    def box(pts):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        return min(xs), min(ys), max(xs), max(ys)

    seen = 0
    for o in fp:
        seen += 1
        if seen % 2_000_000 == 0:
            print(f"  {seen:,} objects read, {len(ways):,} ways, {len(areas):,} areas kept")
        if o.is_node():
            if "place" in o.tags and o.location.valid() and in_bbox(o.lon, o.lat, o.lon, o.lat):
                places.append({"tags": tags_of(o), "at": (round(o.lon, 7), round(o.lat, 7))})
        elif o.is_way():
            pts = coords(o.nodes)
            if pts and len(pts) >= 2 and in_bbox(*box(pts)):
                ways.append({"id": o.id, "tags": tags_of(o), "pts": pts})
        elif o.is_area():
            polys = []
            for outer in o.outer_rings():
                ring = coords(outer)
                if not ring or not in_bbox(*box(ring)):
                    continue
                holes = [h for h in (coords(inner) for inner in o.inner_rings(outer)) if h]
                polys.append([ring, *holes])
            if polys:
                areas.append({"id": o.orig_id(), "way": o.from_way(), "tags": tags_of(o), "polys": polys})
    data = {"ways": ways, "areas": areas, "places": places}
    EXTRACT.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    return data


# ---------------------------------------------------------------------------
# Sorting into kinds.

LANDMARK_BUILDINGS = {"cathedral", "church", "chapel", "basilica", "monastery", "convent", "castle", "palace", "temple"}


def area_kind(t):
    b = t.get("building")
    if b and b != "no":
        if (b in LANDMARK_BUILDINGS or t.get("amenity") == "place_of_worship" or "historic" in t
                or t.get("tourism") in ("museum", "attraction")):
            return LANDMARK
        return BUILDING
    lu, le, na, am = t.get("landuse"), t.get("leisure"), t.get("natural"), t.get("amenity")
    if na == "water" or t.get("waterway") in ("riverbank", "dock") or lu in ("reservoir", "basin") or le == "swimming_pool":
        return WATER
    if t.get("man_made") == "bridge":
        return BRIDGE_AREA
    hw = t.get("highway")
    if (hw in ("pedestrian", "footway") and t.get("area") == "yes") or t.get("area:highway") in ("pedestrian", "footway") \
            or t.get("place") == "square" or am == "marketplace":
        return PEDESTRIAN_AREA
    if le in ("park", "garden", "playground", "recreation_ground", "dog_park") or lu in ("grass", "village_green", "recreation_ground", "flowerbed"):
        return PARK
    if le in ("pitch", "sports_centre", "stadium", "track", "golf_course"):
        return SPORT
    if lu == "forest" or na in ("wood", "scrub"):
        return WOOD
    if lu in ("farmland", "farmyard", "orchard", "vineyard", "meadow", "allotments", "greenhouse_horticulture", "plant_nursery") \
            or na in ("grassland", "heath"):
        return FARMLAND
    if lu == "cemetery" or am == "grave_yard":
        return CEMETERY
    if am in ("school", "university", "college", "kindergarten", "hospital") or lu == "education":
        return INSTITUTION
    if am == "parking":
        return PARKING
    if lu == "residential":
        return RESIDENTIAL
    if lu in ("commercial", "retail"):
        return COMMERCIAL
    if lu in ("industrial", "railway", "construction", "brownfield", "quarry", "landfill", "garages"):
        return INDUSTRIAL
    return None


HIGHWAYS = {
    "motorway": MOTORWAY, "motorway_link": MOTORWAY, "trunk": TRUNK, "trunk_link": TRUNK,
    "primary": PRIMARY, "primary_link": PRIMARY, "secondary": SECONDARY, "secondary_link": SECONDARY,
    "tertiary": TERTIARY, "tertiary_link": TERTIARY, "residential": STREET, "unclassified": STREET,
    "living_street": STREET, "road": STREET, "service": SERVICE, "pedestrian": PEDESTRIAN,
    "footway": PATH, "path": PATH, "cycleway": PATH, "steps": PATH, "bridleway": PATH, "track": PATH,
}


def line_kind(t):
    if t.get("area") == "yes":
        return None
    if "highway" in t:
        return HIGHWAYS.get(t["highway"])
    if t.get("railway") in ("rail", "light_rail"):
        return RAIL
    wa = t.get("waterway")
    if wa in ("river", "canal"):
        return RIVER
    if wa in ("stream", "drain", "ditch"):
        return STREAM
    return None


def flags_of(t):
    f = 0
    if t.get("bridge", "no") not in ("no", "abandoned"):
        f |= BRIDGE
    if t.get("tunnel") in ("yes", "culvert"):
        f |= TUNNEL
    return f


LINE_MIN_ZOOM = {MOTORWAY: 10, TRUNK: 10, PRIMARY: 10, SECONDARY: 11, TERTIARY: 12, STREET: 13, SERVICE: 14,
                 PEDESTRIAN: 14, PATH: 15, RAIL: 11, RIVER: 10, STREAM: 13}
AREA_MIN_ZOOM = {BUILDING: 14, LANDMARK: 13, PARKING: 14, PEDESTRIAN_AREA: 14, BRIDGE_AREA: 14}

# ---------------------------------------------------------------------------
# Geometry, in map units from the north-west corner.

WORLD = 1 << ZOOM_BITS


def project(lon, lat):
    x = (lon + 180) / 360 * WORLD
    s = math.sin(math.radians(lat))
    y = (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * WORLD
    return x, y


ORIGIN_X, ORIGIN_Y = (math.floor(v) for v in project(BBOX[1], BBOX[2]))
_ex, _ey = project(BBOX[3], BBOX[0])
WIDTH, HEIGHT = math.ceil(_ex) - ORIGIN_X, math.ceil(_ey) - ORIGIN_Y
CLIP = (-2000, -2000, WIDTH + 2000, HEIGHT + 2000)  # About 220 m outside.


def to_units(pts):
    out = []
    for lon, lat in pts:
        x, y = project(lon, lat)
        out.append((x - ORIGIN_X, y - ORIGIN_Y))
    return out


def simplify(pts, tol=SIMPLIFY):
    """Douglas-Peucker."""
    if len(pts) < 3:
        return pts
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        (ax, ay), (bx, by) = pts[a], pts[b]
        dx, dy = bx - ax, by - ay
        norm = math.hypot(dx, dy)
        best, idx = -1.0, -1
        for i in range(a + 1, b):
            px, py = pts[i]
            d = abs(dy * (px - ax) - dx * (py - ay)) / norm if norm else math.hypot(px - ax, py - ay)
            if d > best:
                best, idx = d, i
        if best > tol:
            keep[idx] = True
            stack += [(a, idx), (idx, b)]
    return [p for p, k in zip(pts, keep) if k]


def clip_ring(ring, box=CLIP):
    """Sutherland-Hodgman against a rectangle."""
    x0, y0, x1, y1 = box
    edges = [
        (lambda p: p[0] >= x0, lambda a, b: (x0, a[1] + (b[1] - a[1]) * (x0 - a[0]) / (b[0] - a[0]))),
        (lambda p: p[0] <= x1, lambda a, b: (x1, a[1] + (b[1] - a[1]) * (x1 - a[0]) / (b[0] - a[0]))),
        (lambda p: p[1] >= y0, lambda a, b: (a[0] + (b[0] - a[0]) * (y0 - a[1]) / (b[1] - a[1]), y0)),
        (lambda p: p[1] <= y1, lambda a, b: (a[0] + (b[0] - a[0]) * (y1 - a[1]) / (b[1] - a[1]), y1)),
    ]
    out = ring[:-1] if ring[0] == ring[-1] else ring
    for inside, cross in edges:
        src, out = out, []
        if not src:
            break
        prev = src[-1]
        for p in src:
            if inside(p):
                if not inside(prev):
                    out.append(cross(prev, p))
                out.append(p)
            elif inside(prev):
                out.append(cross(prev, p))
            prev = p
    return out


def clip_line(pts, box=CLIP):
    """The parts of a polyline inside a rectangle (Liang-Barsky per segment)."""
    x0, y0, x1, y1 = box
    parts, cur = [], []
    for a, b in zip(pts, pts[1:]):
        t0, t1 = 0.0, 1.0
        dx, dy = b[0] - a[0], b[1] - a[1]
        ok = True
        for p, q in ((-dx, a[0] - x0), (dx, x1 - a[0]), (-dy, a[1] - y0), (dy, y1 - a[1])):
            if p == 0:
                if q < 0:
                    ok = False
                    break
            else:
                t = q / p
                if p < 0:
                    t0 = max(t0, t)
                else:
                    t1 = min(t1, t)
        if not ok or t0 > t1:
            if cur:
                parts.append(cur)
                cur = []
            continue
        s = (a[0] + t0 * dx, a[1] + t0 * dy)
        e = (a[0] + t1 * dx, a[1] + t1 * dy)
        if not cur:
            cur = [s]
        cur.append(e)
        if t1 < 1:
            parts.append(cur)
            cur = []
    if cur:
        parts.append(cur)
    return [p for p in parts if len(p) >= 2]


def signed_area(ring):
    """Positive when clockwise on screen (y down)."""
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) / 2


def quantize(pts):
    out = []
    for x, y in pts:
        q = (round(x), round(y))
        if not out or q != out[-1]:
            out.append(q)
    return out


# ---------------------------------------------------------------------------
# Features.


def area_min_zoom(kind, area_units):
    """From the zoom where the area covers ~8 square pixels (px = units *
    2^(z - 20) at zoom z)."""
    base = AREA_MIN_ZOOM.get(kind, 9)
    if area_units <= 0:
        return 18
    z = math.ceil(20 + math.log(8 / area_units, 4))
    return max(base, min(18, z))


def build_features(data):
    features = []  # (kind, flags, min_zoom, rings)
    for a in data["areas"]:
        kind = area_kind(a["tags"])
        if kind is None:
            continue
        rings, total = [], 0.0
        for poly in a["polys"]:
            for n, ring in enumerate(poly):
                r = quantize(simplify(clip_ring(to_units(ring))))
                if len(r) < 3:
                    if n == 0:
                        break  # No outer ring left: skip its holes.
                    continue
                area = signed_area(r)
                # Outer rings clockwise, holes anticlockwise: drawn with the
                # non-zero rule, overlapping areas add up and holes stay open.
                if (area < 0) == (n == 0):
                    r.reverse()
                total += abs(area) if n == 0 else -abs(area)
                rings.append(r)
        if rings:
            features.append((kind, 0, area_min_zoom(kind, total), rings))
    for w in data["ways"]:
        kind = line_kind(w["tags"])
        if kind is None:
            continue
        parts = [quantize(simplify(p)) for p in clip_line(to_units(w["pts"]))]
        parts = [p for p in parts if len(p) >= 2]
        if parts:
            min_zoom = LINE_MIN_ZOOM[kind]
            # Sidewalks are mapped as footpaths along most streets here: only
            # close up, or they outline every block.
            if w["tags"].get("footway") in ("sidewalk", "crossing"):
                min_zoom = 17
            features.append((kind, flags_of(w["tags"]), min_zoom, parts))
    features.sort(key=lambda f: (f[0], f[2]))
    return features


# ---------------------------------------------------------------------------
# Labels.


def curve(stops, z, cap=None):
    """lib/map/map_style.dart's ZoomCurve.at."""
    if z < stops[0][0]:
        return 0
    for (z0, a), (z1, b) in zip(stops, stops[1:]):
        if z <= z1:
            return a * (b / a) ** ((z - z0) / (z1 - z0))
    v = stops[-1][1] * 2 ** (z - stops[-1][0])
    return min(v, cap) if cap else v


# Font sizes and letter spacing of the Classic style; other styles should
# stay close, as these decide which names fit.
LABEL_SIZE = {
    L_STREET: ([(15, 10), (16, 11), (17, 12), (18, 13)], 13, 0, False),
    L_MAJOR: ([(13, 10), (15, 11), (17, 12.5), (18, 13.5)], 13.5, 0, False),
    L_WATER: ([(13, 11), (16, 13)], 14, 0, False),
    L_TOWN: ([(11, 12), (13, 15), (14, 16)], 17, 0, False),
    L_SUBURB: ([(13, 10.5), (15, 12), (16, 13)], 13, 1.2, True),
    L_NEIGHBOURHOOD: ([(15, 10.5), (17, 12)], 12, 0.6, False),
    L_AREA: ([(15, 10), (17, 11.5)], 12, 0, False),
}

NARROW = set("iljtfrI.,:;'!| -")
WIDE = set("mwMWÑ@")


def text_size(text, kind, z):
    """Estimated (width, height) in pixels, or None when hidden at z."""
    stops, cap, spacing, upper = LABEL_SIZE[kind]
    size = curve(stops, z, cap)
    if not size:
        return None
    if upper:
        text = text.upper()
    em = 0.0
    for c in text:
        em += 0.3 if c in NARROW else 0.85 if c in WIDE else 0.68 if c.isupper() else 0.55
    return em * size + spacing * len(text) + 4, size * 1.3 + 4


class Boxes:
    """Placed labels as rotated rectangles, to keep new ones off them."""

    def __init__(self, cell):
        self.cell = cell
        self.grid = defaultdict(list)

    @staticmethod
    def corners(cx, cy, hw, hh, angle):
        c, s = math.cos(angle), math.sin(angle)
        return [(cx + c * dx - s * dy, cy + s * dx + c * dy) for dx, dy in ((-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh))]

    @staticmethod
    def separated(a, b):
        for poly in (a, b):
            for i in range(4):
                (x1, y1), (x2, y2) = poly[i], poly[(i + 1) % 4]
                nx, ny = y2 - y1, x1 - x2
                pa = [nx * x + ny * y for x, y in a]
                pb = [nx * x + ny * y for x, y in b]
                if max(pa) < min(pb) or max(pb) < min(pa):
                    return True
        return False

    def _cells(self, poly):
        xs = [p[0] for p in poly]
        ys = [p[1] for p in poly]
        for gx in range(int(min(xs) // self.cell), int(max(xs) // self.cell) + 1):
            for gy in range(int(min(ys) // self.cell), int(max(ys) // self.cell) + 1):
                yield gx, gy

    def try_add(self, poly):
        others = {id(o): o for cell in self._cells(poly) for o in self.grid[cell]}
        if any(not self.separated(poly, o) for o in others.values()):
            return False
        for cell in self._cells(poly):
            self.grid[cell].append(poly)
        return True


def chains(ways):
    """Joins ways of one name into polylines where their ends meet."""
    lines = [list(w) for w in ways]
    merged = True
    while merged:
        merged = False
        ends = {}
        for i, l in enumerate(lines):
            ends.setdefault(l[0], []).append(i)
            ends.setdefault(l[-1], []).append(i)
        used = set()
        out = []
        for i, l in enumerate(lines):
            if i in used:
                continue
            used.add(i)
            grown = True
            while grown:
                grown = False
                for end_is_last in (True, False):
                    p = l[-1] if end_is_last else l[0]
                    for j in ends.get(p, []):
                        if j in used:
                            continue
                        m = lines[j]
                        if m[0] != p and m[-1] != p:
                            continue
                        used.add(j)
                        if end_is_last:
                            l = l + (m[1:] if m[0] == p else m[::-1][1:])
                        else:
                            l = (m[:-1] if m[-1] == p else m[::-1][:-1]) + l
                        merged = grown = True
                        break
                    if grown:
                        break
            out.append(l)
        lines = out
    return lines


def upright(angle):
    if angle > math.pi / 2:
        angle -= math.pi
    elif angle < -math.pi / 2:
        angle += math.pi
    return angle


def place_along(boxes, line, kind, text, z, out):
    """Names along a polyline: at its middle, and repeated on long ones."""
    size = text_size(text, kind, z)
    if not size:
        return
    w, h = size
    ppu = 2.0 ** (z - 20)
    pts = [(x * ppu, y * ppu) for x, y in line]
    cum = [0.0]
    for a, b in zip(pts, pts[1:]):
        cum.append(cum[-1] + math.dist(a, b))
    total = cum[-1]
    if total < w + 6:
        return

    def at(d):
        for i in range(1, len(cum)):
            if cum[i] >= d:
                t = (d - cum[i - 1]) / ((cum[i] - cum[i - 1]) or 1)
                (ax, ay), (bx, by) = pts[i - 1], pts[i]
                return ax + (bx - ax) * t, ay + (by - ay) * t
        return pts[-1]

    step = w + 280
    centres = [total / 2]
    k = 1
    while total / 2 + k * step + w / 2 < total:
        centres += [total / 2 + k * step, total / 2 - k * step]
        k += 1
    for d in centres:
        a, b = d - w / 2, d + w / 2
        if a < 0 or b > total:
            continue
        (ax, ay), (bx, by) = at(a), at(b)
        length = math.hypot(bx - ax, by - ay)
        if length < w * 0.9:
            continue  # Too curvy here.
        # Straight enough: no corner strays far from the chord.
        straight = all(
            abs((by - ay) * (pts[i][0] - ax) - (bx - ax) * (pts[i][1] - ay)) / length <= h * 0.3
            for i in range(len(pts)) if a < cum[i] < b
        )
        if not straight:
            continue
        angle = upright(math.atan2(by - ay, bx - ax))
        cx, cy = (ax + bx) / 2, (ay + by) / 2
        if boxes.try_add(Boxes.corners(cx, cy, w / 2, h / 2, angle)):
            out.append((z, kind, text, cx / ppu, cy / ppu, angle))


def place_at(boxes, x, y, kind, text, z, out, fit_width=None):
    size = text_size(text, kind, z)
    if not size:
        return
    w, h = size
    ppu = 2.0 ** (z - 20)
    if fit_width is not None and fit_width * ppu < w:
        return
    if boxes.try_add(Boxes.corners(x * ppu, y * ppu, w / 2, h / 2, 0)):
        out.append((z, kind, text, x, y, 0.0))


PLACE_ZOOMS = {
    "city": (L_TOWN, 11, 12), "town": (L_TOWN, 11, 15), "village": (L_TOWN, 11, 15),
    "suburb": (L_SUBURB, 13, 16), "quarter": (L_SUBURB, 13, 16),
    "neighbourhood": (L_NEIGHBOURHOOD, 15, 17), "hamlet": (L_NEIGHBOURHOOD, 14, 17),
}
PLACE_RANK = ["city", "town", "village", "suburb", "quarter", "hamlet", "neighbourhood"]
ROAD_RANK = [MOTORWAY, TRUNK, PRIMARY, SECONDARY, TERTIARY, STREET, PEDESTRIAN, SERVICE]
NAMED_AREAS = {PARK, CEMETERY, LANDMARK, INSTITUTION, SPORT, WATER}


def build_labels(data):
    # Named roads and rivers, joined into polylines per name.
    roads = defaultdict(list)  # (name) -> [(rank, line)]
    rivers = defaultdict(list)
    for w in data["ways"]:
        name = w["tags"].get("name")
        kind = line_kind(w["tags"])
        if not name or kind is None or w["tags"].get("tunnel"):
            continue
        for part in clip_line(to_units(w["pts"]), (0, 0, WIDTH, HEIGHT)):
            line = quantize(part)
            if len(line) < 2:
                continue
            if kind in (RIVER, STREAM):
                rivers[name].append(line)
            elif kind in ROAD_RANK:
                roads[name].append((ROAD_RANK.index(kind), line))
    road_chains = []
    for name, items in roads.items():
        rank = min(r for r, _ in items)
        for line in chains([l for _, l in items]):
            length = sum(math.dist(a, b) for a, b in zip(line, line[1:]))
            road_chains.append((rank, -length, name, line))
    road_chains.sort()
    river_chains = [(name, line) for name, ls in rivers.items() for line in chains(ls)]

    places = []
    for p in data["places"]:
        t = p["tags"]
        if t.get("place") in PLACE_ZOOMS and t.get("name"):
            x, y = to_units([p["at"]])[0]
            if 0 <= x <= WIDTH and 0 <= y <= HEIGHT:
                places.append((PLACE_RANK.index(t["place"]), t["name"], t["place"], x, y))
    places.sort()

    areas = []
    for a in data["areas"]:
        kind = area_kind(a["tags"])
        name = a["tags"].get("name")
        if kind not in NAMED_AREAS or not name or not a["polys"]:
            continue
        outer = to_units(a["polys"][0][0])
        xs = [p[0] for p in outer]
        ys = [p[1] for p in outer]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        if 0 <= cx <= WIDTH and 0 <= cy <= HEIGHT:
            areas.append((-(max(xs) - min(xs)) * (max(ys) - min(ys)), name, cx, cy, max(xs) - min(xs)))
    areas.sort()

    labels = []
    for z in LABEL_ZOOMS:
        boxes = Boxes(cell=256)
        for _, name, place, x, y in places:
            kind, z0, z1 = PLACE_ZOOMS[place]
            if z0 <= z <= z1:
                place_at(boxes, x, y, kind, name, z, labels)
        for rank, _, name, line in road_chains:
            if rank <= ROAD_RANK.index(TERTIARY):
                place_along(boxes, line, L_MAJOR, name, z, labels)
        for name, line in river_chains:
            place_along(boxes, line, L_WATER, name, z, labels)
        for rank, _, name, line in road_chains:
            if rank > ROAD_RANK.index(TERTIARY):
                place_along(boxes, line, L_STREET, name, z, labels)
        for _, name, x, y, width in areas:
            place_at(boxes, x, y, L_AREA, name, z, labels, fit_width=width)
    return labels


# ---------------------------------------------------------------------------
# Writing.


def varint(n):
    out = bytearray()
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def zigzag(n):
    return varint((n << 1) ^ (n >> 63))


def write(features, labels):
    strings = sorted({t for _, _, t, _, _, _ in labels})
    index = {s: i for i, s in enumerate(strings)}
    out = bytearray(b"SBMAP\0\0")
    out += struct.pack("<BB", 1, ZOOM_BITS)
    out += struct.pack("<iiii", ORIGIN_X, ORIGIN_Y, WIDTH, HEIGHT)
    out += varint(len(strings))
    for s in strings:
        b = s.encode("utf-8")
        out += varint(len(b)) + b
    out += varint(len(features))
    for kind, flags, min_zoom, rings in features:
        out += struct.pack("<BBB", kind, flags, min_zoom)
        out += varint(0)  # Name: not used yet.
        out += varint(len(rings))
        for ring in rings:
            out += varint(len(ring))
            px = py = 0
            for x, y in ring:
                out += zigzag(x - px) + zigzag(y - py)
                px, py = x, y
    out += varint(len(labels))
    for z, kind, text, x, y, angle in labels:
        out += struct.pack("<BB", z, kind)
        out += varint(index[text]) + varint(max(0, round(x))) + varint(max(0, round(y)))
        out += struct.pack("<h", round(angle * 1000))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(bytes(out))


def main():
    data = extract()
    print(f"{len(data['ways']):,} ways, {len(data['areas']):,} areas, {len(data['places'])} places in the area")
    features = build_features(data)
    labels = build_labels(data)
    write(features, labels)

    counts = Counter(f[0] for f in features)
    points = Counter()
    for kind, _, _, rings in features:
        points[kind] += sum(len(r) for r in rings)
    for kind in sorted(counts):
        print(f"  {KIND_NAMES.get(kind, kind):16} {counts[kind]:7,} features {points[kind]:9,} points")
    per_zoom = Counter(l[0] for l in labels)
    print("  labels per zoom:", dict(sorted(per_zoom.items())))
    print(f"{OUT.relative_to(ROOT)}: {OUT.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()

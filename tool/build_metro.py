"""Builds assets/metro.json from tool/metro_source.json and OpenStreetMap.

    python tool/build_metro.py [--refresh]

Timetables and official stop names come from the hand-transcribed source file.
OSM supplies each direction's route shape and the stop coordinates, matched by
name to OSM bus stops near the route. City stop numbers (OSM `ref` tags) are
kept when the city API has a stop with that number nearby, so a metropolitan
stop can link to the live city stop at the same place.

OSM responses are cached in tool/.cache; pass --refresh to download them again.
The report printed at the end lists every match so it can be reviewed.
"""
import difflib
import json
import math
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "tool" / "metro_source.json"
OUT = ROOT / "assets" / "metro.json"
CACHE = ROOT / "tool" / ".cache"
OVERPASS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
]
CITY_STOPS = ["https://salamancadetransportes.com/api/siri/stops"]
UA = "SalamancaBus/1.0 (metro timetable builder)"
BBOX = "40.88,-5.80,41.06,-5.55"

MAX_STOP_TO_ROUTE_M = 120
MIN_NAME_SCORE = 0.8
CITY_REF_MAX_M = 80

# Arrival estimates: average bus speed including stops and traffic, and how
# much longer than a straight line the road is when there is no route shape.
AVG_SPEED_KMH = 18
DETOUR_FACTOR = 1.3


def fetch(name, urls, data=None, refresh=False):
    """GETs (or POSTs an Overpass query to) the first of [urls] that answers."""
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / name
    if path.exists() and not refresh:
        return json.loads(path.read_text(encoding="utf-8"))
    body = urllib.parse.urlencode({"data": data}).encode() if data else None
    errors = []
    for attempt in range(3):
        for url in urls:
            try:
                req = urllib.request.Request(url, data=body, headers={"User-Agent": UA})
                with urllib.request.urlopen(req, timeout=180) as res:
                    text = res.read().decode("utf-8")
                path.write_text(text, encoding="utf-8")
                return json.loads(text)
            except (urllib.error.URLError, TimeoutError) as e:
                errors.append(f"{url}: {e}")
        time.sleep(10 * (attempt + 1))
    raise SystemExit(f"Could not download {name}:\n  " + "\n  ".join(errors))


def meters(a, b):
    lat = math.radians((a[0] + b[0]) / 2)
    dx = (b[1] - a[1]) * 111320 * math.cos(lat)
    dy = (b[0] - a[0]) * 110540
    return math.hypot(dx, dy)


def distance_to_path(p, path):
    """Approximate distance from p to a polyline (point-to-segment, flat earth)."""
    best = float("inf")
    for a, b in zip(path, path[1:]):
        ax, ay = 0.0, 0.0
        bx = (b[1] - a[1]) * 111320 * math.cos(math.radians(a[0]))
        by = (b[0] - a[0]) * 110540
        px = (p[1] - a[1]) * 111320 * math.cos(math.radians(a[0]))
        py = (p[0] - a[0]) * 110540
        seg = bx * bx + by * by
        t = 0 if seg == 0 else max(0, min(1, ((px - ax) * bx + (py - ay) * by) / seg))
        best = min(best, math.hypot(px - t * bx, py - t * by))
    return best


def _project(p, a, b):
    """(distance from p to segment ab, fraction t along it), flat earth."""
    k = math.cos(math.radians(a[0]))
    bx, by = (b[1] - a[1]) * 111320 * k, (b[0] - a[0]) * 110540
    px, py = (p[1] - a[1]) * 111320 * k, (p[0] - a[0]) * 110540
    seg = bx * bx + by * by
    t = 0 if seg == 0 else max(0, min(1, (px * bx + py * by) / seg))
    return math.hypot(px - t * bx, py - t * by), t


def along_route(stops, path):
    """Metres along the route for each stop, or None where unknown.

    Projects stops in order, only searching forward from the previous stop so
    that loops and out-and-back roads don't send a stop backwards. The first
    segment within 40 m wins; otherwise the nearest one within range.
    """
    cum = [0.0]
    for a, b in zip(path, path[1:]):
        cum.append(cum[-1] + meters(a, b))
    result, start = [], 0.0
    for s in stops:
        if "lat" not in s or len(path) < 2:
            result.append(None)
            continue
        p = (s["lat"], s["lon"])
        first, best = None, (float("inf"), None)
        for i, (a, b) in enumerate(zip(path, path[1:])):
            if cum[i + 1] < start - 30:
                continue
            dist, t = _project(p, a, b)
            pos = cum[i] + t * (cum[i + 1] - cum[i])
            if dist <= 40 and pos >= start - 30:
                first = pos
                break
            if dist < best[0]:
                best = (dist, pos)
        pos = first if first is not None else (best[1] if best[0] <= MAX_STOP_TO_ROUTE_M else None)
        result.append(pos)
        if pos is not None:
            start = pos
    return result


def along_straight(stops):
    """Fallback without a route shape: straight lines between located stops."""
    result, total, prev = [], 0.0, None
    for s in stops:
        if "lat" not in s:
            result.append(None)
            continue
        p = (s["lat"], s["lon"])
        if prev is not None:
            total += meters(prev, p) * DETOUR_FACTOR
        prev = p
        result.append(total)
    return result


def cap_detours(stops, along):
    """Replaces route legs that are far longer than the straight line.

    OSM relations sometimes include a variant (e.g. a loop via a shopping
    centre) that the main service skips; such a leg is replaced by the
    straight distance times DETOUR_FACTOR.
    """
    known = [i for i, v in enumerate(along) if v is not None]
    out = list(along)
    shift = 0.0
    for i, j in zip(known, known[1:]):
        leg = along[j] - along[i]
        straight = meters((stops[i]["lat"], stops[i]["lon"]), (stops[j]["lat"], stops[j]["lon"]))
        if leg > max(2.0 * straight, straight + 800):
            shift += leg - straight * DETOUR_FACTOR
        out[j] = along[j] - shift
    return out


def fill_gaps(values, default_spacing=400):
    """Interpolates missing entries by stop index between known neighbours,
    and extrapolates past either end at the median stop spacing (the mean
    would be skewed by long legs between towns)."""
    known = [i for i, v in enumerate(values) if v is not None]
    if not known:
        return values
    legs = sorted((values[j] - values[i]) / (j - i) for i, j in zip(known, known[1:]) if values[j] > values[i])
    # Unmapped stops are mostly in villages, where stops are a few hundred metres apart.
    spacing = min(legs[len(legs) // 2], 600) if legs else default_spacing
    out = list(values)
    for i in range(len(out)):
        if out[i] is not None:
            continue
        before = max((k for k in known if k < i), default=None)
        after = min((k for k in known if k > i), default=None)
        if before is not None and after is not None:
            f = (i - before) / (after - before)
            out[i] = values[before] + f * (values[after] - values[before])
        elif before is not None:
            out[i] = values[before] + (i - before) * spacing
        else:
            out[i] = values[after] - (after - i) * spacing
    return out


def estimate_offsets(direction, timed_at):
    """Minutes from the stop the timetable refers to, for every stop."""
    stops, path = direction["stops"], direction["path"]
    along = cap_detours(stops, along_route(stops, path)) if len(path) >= 2 else along_straight(stops)
    along = fill_gaps(along)
    if any(v is None for v in along):
        return None
    names = [s["name"] for s in stops]
    origin = along[names.index(timed_at)] if timed_at in names else along[0]
    per_min = AVG_SPEED_KMH * 1000 / 60
    return [round((v - origin) / per_min, 1) for v in along]


ABBREVIATIONS = {
    "av": "avenida", "avd": "avenida", "avda": "avenida", "ad": "avenida",
    "c": "calle", "cl": "calle", "ctra": "carretera", "cra": "carretera",
    "p": "paseo", "po": "paseo", "pso": "paseo", "urb": "urbanizacion",
    "pza": "plaza", "pl": "plaza", "co": "camino", "sn": "", "n": "", "no": "",
    "fren": "frente", "de": "", "del": "", "la": "", "las": "", "el": "", "los": "", "con": "", "y": "",
}

# Street-type words: they say little about which stop it is.
GENERIC = {"avenida", "calle", "carretera", "paseo", "urbanizacion", "plaza", "camino", "frente"}


def normalize(name):
    s = unicodedata.normalize("NFKD", name.lower().replace("º", "o").replace("ª", "a"))
    s = "".join(ch for ch in s if not unicodedata.combining(ch))
    words = re.findall(r"[a-z0-9]+", s)
    return [w for w in (ABBREVIATIONS.get(w, w) for w in words) if w]


def _same_word(a, b):
    return a == b or (len(a) > 4 and difflib.SequenceMatcher(None, a, b).ratio() >= 0.85)


def name_score(a, b):
    """How well stop name b matches official name a, from 0 to 1.

    Street numbers must agree, and the distinctive words of a must appear in b
    (allowing small spelling differences such as Trashoguero/Trasogero).
    """
    wa, wb = normalize(a), normalize(b)
    na, nb = {w for w in wa if w.isdigit()}, {w for w in wb if w.isdigit()}
    if na and na != nb:
        return 0.0
    da = [w for w in wa if not w.isdigit() and w not in GENERIC] or wa
    db = [w for w in wb if not w.isdigit() and w not in GENERIC] or wb
    if not da or not db:
        return 0.0
    coverage = sum(any(_same_word(x, y) for y in db) for x in da) / len(da)
    precision = sum(any(_same_word(y, x) for x in da) for y in db) / len(db)
    return coverage * 0.75 + precision * 0.25


def best_match(name, candidates):
    """(score, candidate) of the best-named candidate; candidates need a 'name'."""
    best = (0.0, None)
    for c in candidates:
        score = name_score(name, c["name"])
        if score > best[0]:
            best = (score, c)
    return best


def main_part(name):
    """The name without a parenthesised or dashed qualifier, if it has one."""
    short = re.split(r"\s*[\(\-/]\s*", name)[0].strip()
    return short if short and short != name else None


def chain_ways(members):
    """Joins a route relation's way geometries into one polyline.

    Ways are listed in travel order but each may point either way, so every
    way is flipped as needed to start where the path so far ends.
    """
    ways = [
        [(g["lat"], g["lon"]) for g in m["geometry"]]
        for m in members
        if m["type"] == "way" and m.get("role") in ("", "forward", "backward") and m.get("geometry")
    ]
    if not ways:
        return []
    path = list(ways[0])
    if len(ways) > 1:
        nxt = ways[1]
        start_gap = min(meters(path[0], nxt[0]), meters(path[0], nxt[-1]))
        end_gap = min(meters(path[-1], nxt[0]), meters(path[-1], nxt[-1]))
        if start_gap < end_gap:
            path.reverse()
    for pts in ways[1:]:
        if meters(path[-1], pts[-1]) < meters(path[-1], pts[0]):
            pts = pts[::-1]
        path += pts[1:] if pts[0] == path[-1] else pts
    return path


def simplify(path, tolerance_m=4):
    """Drops points closer than tolerance to the previous kept point."""
    out = []
    for p in path:
        if not out or meters(out[-1], p) >= tolerance_m:
            out.append(p)
    if path and out[-1] != path[-1]:
        out.append(path[-1])
    return out


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    refresh = "--refresh" in sys.argv
    source = json.loads(SOURCE.read_text(encoding="utf-8"))
    rel_ids = sorted({d["osm"] for l in source["lines"] for d in l["directions"] if d.get("osm")})

    relations = fetch(
        "relations.json", OVERPASS,
        f"[out:json][timeout:120];rel(id:{','.join(map(str, rel_ids))});out geom;", refresh)
    stops_osm = fetch(
        "bus_stops.json", OVERPASS,
        f'[out:json][timeout:120];(node["highway"="bus_stop"]({BBOX});node["public_transport"="platform"]({BBOX}););out;',
        refresh)
    city = fetch("city_stops.json", CITY_STOPS, refresh=refresh)

    rels = {e["id"]: e for e in relations["elements"]}
    osm_stops = [
        {"id": e["id"], "name": e["tags"]["name"], "at": (e["lat"], e["lon"]), "ref": e["tags"].get("ref")}
        for e in stops_osm["elements"] if e.get("tags", {}).get("name")
    ]
    by_id = {s["id"]: s for s in osm_stops}
    city_by_ref = {s["stopRef"]: (float(s["latitude"]), float(s["longitude"])) for s in city["data"]}

    report, out_lines = [], []
    for line in source["lines"]:
        out_dirs = []
        for d in line["directions"]:
            rel = rels.get(d.get("osm"))
            path = simplify(chain_ways(rel["members"])) if rel else []
            near = [s for s in osm_stops if path and distance_to_path(s["at"], path) <= MAX_STOP_TO_ROUTE_M]
            stops = []
            report.append(f"\n{line['ref']}  {d['from']} -> {d['to']}  (path {len(path)} pts, {len(near)} OSM stops near route)")
            for raw in d["stops"]:
                spec = raw if isinstance(raw, dict) else {"name": raw}
                stop = {"name": spec["name"]}
                if spec.get("note"):
                    stop["note"] = spec["note"]
                match, how = None, ""
                if "at" in spec:
                    stop["lat"], stop["lon"] = spec["at"]
                    how = "pinned coordinates"
                elif "osm" in spec:
                    match, how = by_id.get(spec["osm"]), "pinned OSM node"
                elif near:
                    score, cand = best_match(spec["name"], near)
                    short = main_part(spec["name"])
                    if score < MIN_NAME_SCORE and short:
                        score, cand = best_match(short, near)
                    if score >= MIN_NAME_SCORE:
                        match, how = cand, f"{score:.2f} ~ {cand['name']!r}"
                    else:
                        how = f"UNMATCHED (best {score:.2f} {cand['name']!r})" if cand else "UNMATCHED"
                else:
                    how = "UNMATCHED (no route geometry)"
                if match:
                    stop["lat"], stop["lon"] = match["at"]
                    ref = match.get("ref")
                    if ref in city_by_ref and meters(city_by_ref[ref], match["at"]) <= CITY_REF_MAX_M:
                        stop["cityRef"] = ref
                        how += f"  [city stop {ref}]"
                report.append(f"   {spec['name']:<45} {how}")
                stops.append(stop)
            markers = {**line.get("markers", {}), **d.get("markers", {})}
            out_dirs.append({
                "from": d["from"],
                "to": d["to"],
                "stops": stops,
                "path": [[round(lat, 6), round(lon, 6)] for lat, lon in path],
                "markers": markers,
                "notes": d.get("notes", []),
                "departures": d["departures"],
                "timedAt": d.get("timedAt", stops[0]["name"]),
            })
        out_lines.append({
            k: line[k] for k in ("id", "ref", "name", "color", "operator", "source", "published", "notes")
        } | {"directions": out_dirs})

    # Stops still without coordinates (e.g. on N34, which OSM doesn't map)
    # borrow them from a stop with the same name on another line.
    located = [s for l in out_lines for d in l["directions"] for s in d["stops"] if "lat" in s]
    report.append("\nBorrowed from other lines:")
    for l in out_lines:
        for d in l["directions"]:
            for s in d["stops"]:
                if "lat" in s:
                    continue
                score, other = best_match(s["name"], located)
                if other and score >= 0.9:
                    s.update({k: other[k] for k in ("lat", "lon", "cityRef") if k in other})
                    report.append(f"   {l['ref']:<5} {s['name']:<45} <- {other['name']!r}")
    missing = [f"{l['ref']}: {s['name']}" for l in out_lines for d in l["directions"]
               for s in d["stops"] if "lat" not in s]
    report.append(f"\nWithout coordinates ({len(missing)}):\n   " + "\n   ".join(sorted(set(missing))))

    report.append(f"\nEstimated minutes from the timed stop (at {AVG_SPEED_KMH} km/h):")
    for l in out_lines:
        for d in l["directions"]:
            offsets = estimate_offsets(d, d["timedAt"])
            if offsets is None:
                report.append(f"   {l['ref']:<5} {d['from']}: no estimate (no located stops)")
                continue
            for s, m in zip(d["stops"], offsets):
                s["etaMin"] = m
            report.append(f"   {l['ref']:<5} {d['from'][:30]:<30} " + " ".join(f"{m:g}" for m in offsets))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({
        "attribution": "Timetables: Avanza (salamanca.avanzagrupo.com). Stops and routes: © OpenStreetMap contributors (ODbL).",
        "lines": out_lines,
    }, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print("\n".join(report))
    print(f"\nWrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()

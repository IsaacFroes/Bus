"""Builds assets/city_directions.json: each city line's stops per direction.

    python tool/build_city_directions.py [--refresh]

The operator's route files (/routes/line-N.json) list a line's stops along
its corridor with both directions interleaved. Per-direction, ordered stop
lists come from OpenStreetMap's route relations, whose stops carry the city
stop numbers. Stops OSM is missing, and lines OSM doesn't map at all, are
placed using live arrivals: each one says which direction the bus is on,
e.g. "Buenos Aires (16) > Chinchibarra (351)". Run it during the day, when
buses are running, so the live lookups find something.

OSM downloads are cached in tool/.cache; pass --refresh to fetch them again.
"""
import json
import math
import re
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_metro import CACHE, OVERPASS, ROOT, fetch, meters  # noqa: E402

OUT = ROOT / "assets" / "city_directions.json"
BASE = "https://salamancadetransportes.com"
OSM_REFS = {"91": "N1", "92": "N2"}


def live(path):
    """Uncached GET of the city API, politely spaced."""
    import urllib.request

    time.sleep(0.25)
    req = urllib.request.Request(BASE + path, headers={"User-Agent": "SalamancaBus/1.0 (directions builder)"})
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.loads(res.read().decode("utf-8"))


def live_directions(stop, line):
    """Direction names of the line's buses heading to [stop], most common first."""
    try:
        data = live(f"/api/siri/arrivals?stop={stop}&line={line}")["data"]
    except Exception:
        return []
    counts = {}
    for a in data:
        name = a.get("directionName") or ""
        counts[name] = counts.get(name, 0) + 1
    return sorted((n for n in counts if n), key=lambda n: -counts[n])


def destination_ref(direction_name):
    refs = re.findall(r"\((\d+)\)", direction_name)
    return refs[-1] if refs else None


def label(direction_name):
    """'Buenos Aires (16) > Chinchibarra (351)' -> 'Buenos Aires → Chinchibarra'."""
    return re.sub(r"\s*\(\d+\)", "", direction_name).replace(" > ", " → ").strip()


def osm_label(name):
    """'12. Barrio Blanco → San José' or 'N1 - Servicio nocturno' without the line prefix."""
    return re.sub(r"^\w+\s*[.\-]\s*", "", name).strip()


def insert_best(seq, ref, pos):
    """Inserts ref where it adds the least distance to the sequence."""
    if not seq:
        return [ref]
    best_i, best_cost = len(seq), meters(pos[seq[-1]], pos[ref])
    if meters(pos[ref], pos[seq[0]]) < best_cost:
        best_i, best_cost = 0, meters(pos[ref], pos[seq[0]])
    for i in range(1, len(seq)):
        a, b = pos[seq[i - 1]], pos[seq[i]]
        cost = meters(a, pos[ref]) + meters(pos[ref], b) - meters(a, b)
        if cost < best_cost:
            best_i, best_cost = i, cost
    return seq[:best_i] + [ref] + seq[best_i:]


def order_by_chain(refs, pos, start):
    """Orders stops by repeatedly taking the nearest one, from [start]."""
    left = [r for r in refs if r != start]
    seq = [start] if start in refs else []
    while left:
        here = pos[seq[-1]] if seq else pos[left[0]]
        nxt = min(left, key=lambda r: meters(here, pos[r]))
        seq.append(nxt)
        left.remove(nxt)
    return seq


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    refresh = "--refresh" in sys.argv
    osm = fetch(
        "city_routes.json", OVERPASS,
        '[out:json][timeout:120];rel["route"="bus"]["network"="Autobuses Urbanos de Salamanca"];out body;node(r);out tags;',
        refresh)
    node_ref = {e["id"]: e.get("tags", {}).get("ref") for e in osm["elements"] if e["type"] == "node"}
    osm_dirs = {}
    for r in (e for e in osm["elements"] if e["type"] == "relation"):
        refs = []
        for m in r["members"]:
            ref = node_ref.get(m["ref"]) if m["type"] == "node" and m["role"].startswith("platform") else None
            if ref and (not refs or refs[-1] != ref):
                refs.append(ref)
        osm_dirs.setdefault(r["tags"].get("ref"), []).append((r["tags"].get("name", ""), refs))

    lines = [l for l in live("/api/siri/lines")["data"] if int(l["lineRef"]) < 93]
    out, report = {}, []
    for line in lines:
        ref = line["lineRef"]
        try:
            route = live(f"/routes/line-{ref}.json")
        except Exception as e:
            report.append(f"{ref}: no route file ({e})")
            continue
        current = [s["stopRef"] for s in route["stops"]]
        pos = {s["stopRef"]: (s["latitude"], s["longitude"]) for s in route["stops"]}
        dirs = []
        for name, refs in osm_dirs.get(OSM_REFS.get(ref, ref), []):
            seq = [r for r in refs if r in pos]
            if len(seq) >= 2:
                dirs.append({"osmName": name, "stops": seq})

        # Name each direction like the live data, from a bus heading along it.
        names_seen = set()
        for d in dirs:
            for probe in d["stops"][1:4]:
                found = [n for n in live_directions(probe, ref) if destination_ref(n) in (d["stops"][-1], None)]
                found = found or live_directions(probe, ref)
                if found:
                    d["live"] = found[0]
                    break
            names_seen.add(d.get("live"))

        missing = [r for r in current if not any(r in d["stops"] for d in dirs)]
        placed = []
        for stop in missing:
            names = live_directions(stop, ref)
            target = None
            for n in names:
                target = next((d for d in dirs if d.get("live") == n), None)
                if target is None and n not in names_seen:
                    # A direction OSM doesn't have: start it from this stop.
                    target = {"live": n, "stops": []}
                    dirs.append(target)
                    names_seen.add(n)
                if target:
                    break
            if target is None and dirs:
                # No live bus: put it in the direction with the closest stop.
                target = min(dirs, key=lambda d: min((meters(pos[stop], pos[r]) for r in d["stops"]), default=1e9))
            if target is None:
                continue
            target["stops"] = insert_best(target["stops"], stop, pos) if target["stops"] else [stop]
            placed.append(f"{stop}->{label(target.get('live', target.get('osmName', '?')))}")

        # Directions built only from live data have no order yet.
        for d in dirs:
            if "osmName" not in d and len(d["stops"]) > 1:
                origin = re.findall(r"\((\d+)\)", d["live"])
                start = origin[0] if origin and origin[0] in d["stops"] else d["stops"][0]
                d["stops"] = order_by_chain(d["stops"], pos, start)

        dirs = [d for d in dirs if d["stops"]]
        # With two directions and only one seen live, the other is its reverse
        # (OSM's own names can be out of date).
        if len(dirs) == 2 and sum(1 for d in dirs if d.get("live")) == 1:
            known = next(d["live"] for d in dirs if d.get("live"))
            a, _, b = known.partition(" > ")
            if b:
                next(d for d in dirs if not d.get("live"))["live"] = f"{b} > {a}"
        names = [label(d["live"]) if d.get("live") else osm_label(d["osmName"]) for d in dirs]
        # Route variants (line 12) share a live name; OSM's names tell them apart.
        names = [osm_label(d["osmName"]) if names.count(n) > 1 and d.get("osmName") else n
                 for n, d in zip(names, dirs)]
        out[ref] = [{"name": n, "stops": d["stops"]} for n, d in zip(names, dirs)]

        # Reinforcement lines ("Refuerzo Línea 13") run along their parent line:
        # stops nothing else could place take the parent's directions and order.
        parent = re.search(r"Refuerzo L[ií]nea (\d+)", line["lineName"])
        unplaced = [r for r in current if not any(r in d["stops"] for d in out[ref])]
        if parent and parent.group(1) in out and unplaced:
            for pd in out[parent.group(1)]:
                seq = [r for r in pd["stops"] if r in unplaced]
                if seq:
                    out[ref].append({"name": pd["name"], "stops": seq})
                    placed.append(f"{len(seq)} stops->{pd['name']} (from line {parent.group(1)})")
        covered = {r for d in out[ref] for r in d["stops"]}
        report.append(
            f"{ref:>3}: {len(current)} stops, {len(out[ref])} directions "
            f"[{', '.join(f'{d['name']} ({len(d['stops'])})' for d in out[ref])}]"
            + (f"; placed live {placed}" if placed else "")
            + (f"; UNPLACED {[r for r in current if r not in covered]}" if covered != set(current) else ""))

    OUT.write_text(json.dumps({"generated": time.strftime("%Y-%m-%d"), "lines": out},
                              ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print("\n".join(report))
    print(f"\nWrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()

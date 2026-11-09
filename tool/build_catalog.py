"""Builds assets/catalog.json: the city lines and stops bundled with the app.

    python tool/build_catalog.py

The app downloads the catalog at startup and keeps the last good one, but a
fresh install, or a phone whose saved copy was lost, starts from this file.
That way it still opens when the server answers with no data (which it does
during outages), so run this again when lines or stops change.

Refuses to write anything if the server sends no lines or no stops.
"""
import datetime
import json
import pathlib
import sys
import urllib.request

BASE = "https://salamancadetransportes.com"
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "catalog.json"


def get(path):
    req = urllib.request.Request(BASE + path, headers={"User-Agent": "SalamancaBus/1.0", "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.load(res)["data"]


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    lines = [{"lineRef": str(l["lineRef"]), "lineName": l.get("lineName") or ""} for l in get("/api/siri/lines")]
    stops = []
    for s in get("/api/siri/stops"):
        stops.append({
            "stopRef": str(s["stopRef"]),
            "stopName": s.get("stopName") or "",
            "latitude": float(s["latitude"]),
            "longitude": float(s["longitude"]),
            # The API repeats line refs; keep each once, in numeric order.
            "lineRefs": sorted({str(r) for r in s.get("lineRefs") or []}, key=lambda r: (not r.isdigit(), int(r) if r.isdigit() else 0, r)),
        })
    if not lines or not stops:
        sys.exit(f"The server sent {len(lines)} lines and {len(stops)} stops; keeping {OUT.name} as it is.")
    OUT.write_text(json.dumps({
        "source": "salamancadetransportes.com /api/siri/lines and /api/siri/stops",
        "fetched": datetime.date.today().isoformat(),
        "lines": lines,
        "stops": stops,
    }, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Wrote {len(lines)} lines and {len(stops)} stops to {OUT}")


if __name__ == "__main__":
    main()

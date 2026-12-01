"""Builds assets/schedule.json: the city buses' timetable, from the official GTFS.

    python tool/build_schedule.py [feed.zip]

The GTFS comes from Spain's National Access Point (nap.transportes.gob.es,
"Salamanca de Transportes", free account needed). Each file covers about a
month, so download the new one, drop it in assets/ (git ignores zips there)
and run this again; with no argument it uses the newest zip in assets/.

The app shows these scheduled times beyond the ~30 minutes the live arrivals
reach, and for buses that aren't tracked live yet.

Output, kept small:
- patterns: one per distinct trip shape: line, destination, stops in order,
  and minutes from the trip's first stop to each stop.
- timetables: per distinct service day, its trips as flat
  [pattern, start minute, pattern, start minute, ...].
- days: "YYYYMMDD" -> timetable index.

Licence: Licencia de datos abiertos del Ministerio de Transportes y Movilidad
Sostenible; apps must show "Powered by MITRAMS" with a link to
https://www.transportes.gob.es/ (the app does, on the Lines screen).
"""
import collections
import csv
import datetime
import io
import json
import pathlib
import re
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "schedule.json"


def rows(feed, name):
    with feed.open(f"{name}.txt") as raw:
        yield from csv.DictReader(io.TextIOWrapper(raw, encoding="utf-8-sig", newline=""))


def destination(route):
    """'Cementerio (295) > Puente Ladrillo (309)' -> 'Puente Ladrillo'."""
    last = route["route_long_name"].split(">")[-1]
    return re.sub(r"\s*\(\d+\)\s*$", "", last).strip()


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    if len(sys.argv) > 1:
        source = pathlib.Path(sys.argv[1])
    else:
        zips = sorted((ROOT / "assets").glob("*.zip"), key=lambda p: p.stat().st_mtime)
        if not zips:
            sys.exit("No GTFS zip given and none in assets/.")
        source = zips[-1]

    with zipfile.ZipFile(source) as feed:
        routes = {r["route_id"]: r for r in rows(feed, "routes")}
        trips = {t["trip_id"]: t for t in rows(feed, "trips")}
        dates = collections.defaultdict(list)
        for r in rows(feed, "calendar_dates"):
            if r["exception_type"] == "1":
                dates[r["service_id"]].append(r["date"])
        if "calendar.txt" in feed.namelist():
            sys.exit("calendar.txt isn't supported yet; the feed only used calendar_dates.txt so far.")
        stop_times = collections.defaultdict(list)
        for r in rows(feed, "stop_times"):
            h, m, _ = map(int, r["arrival_time"].split(":"))
            stop_times[r["trip_id"]].append((int(r["stop_sequence"]), r["stop_id"], h * 60 + m))

    patterns, pattern_index = [], {}
    by_service = collections.defaultdict(list)
    for trip_id, trip in trips.items():
        calls = sorted(stop_times.get(trip_id, []))
        if len(calls) < 2:
            continue
        route = routes[trip["route_id"]]
        start = calls[0][2]
        key = (
            route["route_short_name"],
            destination(route) or trip["trip_headsign"].title(),
            tuple(c[1] for c in calls),
            tuple(c[2] - start for c in calls),
        )
        if key not in pattern_index:
            pattern_index[key] = len(patterns)
            patterns.append({"l": key[0], "d": key[1], "s": list(key[2]), "o": list(key[3])})
        by_service[trip["service_id"]].append((pattern_index[key], start))

    timetables, timetable_index, days = [], {}, {}
    for service, service_trips in by_service.items():
        flat = tuple(x for trip in sorted(service_trips, key=lambda t: (t[1], t[0])) for x in trip)
        if flat not in timetable_index:
            timetable_index[flat] = len(timetables)
            timetables.append(list(flat))
        for date in dates.get(service, []):
            days[date] = timetable_index[flat]
    if not days:
        sys.exit("The feed has no service days.")

    OUT.write_text(json.dumps({
        "source": f"NAP (nap.transportes.gob.es), {source.name}",
        "generated": datetime.date.today().isoformat(),
        "validFrom": min(days),
        "validTo": max(days),
        "patterns": patterns,
        "timetables": timetables,
        "days": dict(sorted(days.items())),
    }, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"{len(patterns)} patterns, {len(timetables)} day timetables, {len(days)} days "
          f"({min(days)}-{max(days)}), {OUT.stat().st_size // 1024} KB -> {OUT}")


if __name__ == "__main__":
    main()

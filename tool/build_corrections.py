"""Builds assets/schedule_corrections.json: how early or late the city buses
really run against the official timetable, per line, destination, stop and
hour, from bus positions recorded with tool/watch_buses.py.

    python tool/build_corrections.py [--check]

The official timetable (assets/schedule.json) is off at some stops: line 10
is timetabled at Pº. San Vicente 101 (39) at :08/:28/:48, but in the morning
it passes some 7 minutes earlier. The app adds these corrections to the
timetabled times it shows on weekdays with the full weekday service.

How:
1. Every time a bus came within 30 m of a stop of its line, from its
   positions every 20 s (where it got closest; at a trip's first stop, when
   it left). A pass only counts for a direction when the bus also passed
   the stop before it, or the one after it, in that direction, within 10
   minutes; so buses going the other way, on the other side of the street,
   don't.
2. Per line, destination, stop and day, the passes are matched in order to
   the timetabled calls (while the recorder ran), nearest first, at most 20
   minutes apart.
3. Per hour, the median of how far each pass was from its call, over that
   hour and half an hour either side, when there are at least 5; rounded
   down to whole minutes, so a bus that passes 7.4 minutes early is shown 8
   early rather than 7, as missing a bus costs more than waiting a minute.

--check builds the corrections from all days but one, and measures them on
that day, for each day in turn.

Recorded so far: Wed 2 to Fri 4 December 2026, 7:00 to midnight.
"""
import bisect
import collections
import datetime
import json
import math
import pathlib
import statistics
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
WATCH = ROOT / "tool" / ".cache" / "watch"
OUT = ROOT / "assets" / "schedule_corrections.json"
MADRID = datetime.timezone(datetime.timedelta(hours=1))  # Recorded in December: no summer time.

RADIUS = 30       # m from a stop that counts as passing it
NEIGHBOUR = 600   # s: the stop before or after must be passed within this
SKIP = 8 * 60     # s: matching cost of a pass or a call left unmatched
MAX_APART = 1200  # s: furthest a pass is matched from its call
MIN_SAMPLES = 5   # passes an hour needs for a correction

LAT0 = 40.965
KX, KY = 111320 * math.cos(math.radians(LAT0)), 110540


def xy(lat, lon):
    return lon * KX, lat * KY


def load():
    sched = json.load(open(ROOT / "assets" / "schedule.json", encoding="utf-8"))
    catalog = json.load(open(ROOT / "assets" / "catalog.json", encoding="utf-8"))
    stops = {s["stopRef"]: xy(s["latitude"], s["longitude"]) for s in catalog["stops"]}
    points = collections.defaultdict(list)
    samples = []
    for f in sorted(WATCH.glob("positions-*.jsonl")):
        for row in open(f, encoding="utf-8"):
            r = json.loads(row)
            samples.append(r["t"])
            for vehicle, line, lat, lon, _bearing, _speed in r["b"]:
                points[(vehicle, line)].append((r["t"], *xy(lat, lon)))
    samples.sort()
    # Tracks split where the bus wasn't seen for over 90 s.
    tracks = collections.defaultdict(list)
    for key, p in points.items():
        p.sort()
        start = 0
        for i in range(1, len(p) + 1):
            if i == len(p) or p[i][0] - p[i - 1][0] > 90:
                if i - start >= 2:
                    tracks[key].append(np.array(p[start:i], dtype=float))
                start = i
    return sched, stops, tracks, samples


def visits(track, sx, sy):
    """(arrived, left) for each time [track] came within RADIUS of (sx, sy):
    the closest approach on the first and last segment within it."""
    t, x, y = track[:, 0], track[:, 1], track[:, 2]
    ax, ay, bx, by = x[:-1], y[:-1], x[1:], y[1:]
    idx = np.nonzero(np.minimum(np.hypot(ax - sx, ay - sy), np.hypot(bx - sx, by - sy)) < RADIUS + 500)[0]
    if idx.size == 0:
        return []
    dx, dy = bx[idx] - ax[idx], by[idx] - ay[idx]
    l2 = dx * dx + dy * dy
    u = np.where(l2 > 0, ((sx - ax[idx]) * dx + (sy - ay[idx]) * dy) / np.where(l2 > 0, l2, 1), 0).clip(0, 1)
    d = np.hypot(ax[idx] + u * dx - sx, ay[idx] + u * dy - sy)
    out = []
    for k in np.nonzero(d <= RADIUS)[0]:
        i = idx[k]
        at = float(t[i] + u[k] * (t[i + 1] - t[i]))
        if out and t[i] <= out[-1][2] + 60:
            out[-1][1], out[-1][2] = at, t[i + 1]
        else:
            out.append([at, at, t[i + 1]])
    return [(a, b) for a, b, _ in out]


def align(passes, calls):
    """Passes matched to calls, in order, at the least total time apart: [(call, pass)]."""
    n, m = len(passes), len(calls)
    inf = float("inf")
    cost = [[inf] * (m + 1) for _ in range(n + 1)]
    back = [[None] * (m + 1) for _ in range(n + 1)]
    cost[0][0] = 0
    for i in range(n + 1):
        for j in range(m + 1):
            c = cost[i][j]
            if c == inf:
                continue
            if i < n and c + SKIP < cost[i + 1][j]:
                cost[i + 1][j], back[i + 1][j] = c + SKIP, (i, j, False)
            if j < m and c + SKIP < cost[i][j + 1]:
                cost[i][j + 1], back[i][j + 1] = c + SKIP, (i, j, False)
            if i < n and j < m and abs(passes[i] - calls[j]) <= MAX_APART:
                cc = c + abs(passes[i] - calls[j])
                if cc < cost[i + 1][j + 1]:
                    cost[i + 1][j + 1], back[i + 1][j + 1] = cc, (i, j, True)
    out, i, j = [], n, m
    while (i, j) != (0, 0):
        pi, pj, matched = back[i][j]
        if matched:
            out.append((calls[pj], passes[pi]))
        i, j = pi, pj
    return out[::-1]


def measure(sched, stops, tracks, samples):
    """Every matched call: (day, line, destination, stop, timetabled unix time, seconds late)."""
    patterns = sched["patterns"]

    def recorded(a, b):
        i, j = bisect.bisect_left(samples, a), bisect.bisect_right(samples, b)
        if i >= len(samples) or samples[i] > a + 120 or j == 0 or samples[j - 1] < b - 120:
            return False
        return all(q - p <= 120 for p, q in zip(samples[i:j - 1], samples[i + 1:j]))

    before, after, first = collections.defaultdict(set), collections.defaultdict(set), set()
    line_stops = collections.defaultdict(set)
    for p in patterns:
        key = (p["l"], p["d"])
        first.add(key + (p["s"][0],))
        for i, s in enumerate(p["s"]):
            line_stops[p["l"]].add(s)
            if i > 0:
                before[key + (s,)].add(p["s"][i - 1])
            if i + 1 < len(p["s"]):
                after[key + (s,)].add(p["s"][i + 1])

    seen = collections.defaultdict(list)  # (line, vehicle, stop) -> [(arrived, left)]
    for (vehicle, line), runs in tracks.items():
        for track in runs:
            for s in line_stops.get(line, ()):
                if s in stops:
                    seen[(line, vehicle, s)] += visits(track, *stops[s])
    by_stop = collections.defaultdict(list)  # (line, stop) -> [(arrived, left, vehicle)]
    arrivals = {}
    for (line, vehicle, s), vs in seen.items():
        vs.sort()
        arrivals[(line, vehicle, s)] = [a for a, _ in vs]
        by_stop[(line, s)] += [(a, b, vehicle) for a, b in vs]

    def passed(line, vehicle, stop_set, a, b):
        for s in stop_set:
            ts = arrivals.get((line, vehicle, s), ())
            i = bisect.bisect_left(ts, a)
            if i < len(ts) and ts[i] <= b:
                return True
        return False

    days = sorted({datetime.datetime.fromtimestamp(t, MADRID).strftime("%Y%m%d") for t in samples})
    out = []
    for day in days:
        if day not in sched["days"]:
            continue
        midnight = datetime.datetime.strptime(day, "%Y%m%d").replace(tzinfo=MADRID).timestamp()
        trips = sched["timetables"][sched["days"][day]]
        calls = collections.defaultdict(set)
        for k in range(0, len(trips), 2):
            p = patterns[trips[k]]
            for i in range(len(p["s"]) - 1):
                calls[(p["l"], p["d"], p["s"][i])].add(midnight + (trips[k + 1] + p["o"][i]) * 60)
        for (line, dest, s), times in calls.items():
            times = sorted(t for t in times if recorded(t - 600, t + MAX_APART))
            if not times or s not in stops:
                continue
            key = (line, dest, s)
            # A trip waits at its first stop: it's when the bus leaves that counts.
            at_start = key in first
            passes = sorted(
                (b if at_start else a)
                for a, b, vehicle in by_stop.get((line, s), ())
                if times[0] - MAX_APART <= a <= times[-1] + MAX_APART
                and (passed(line, vehicle, before[key], a - NEIGHBOUR, a - 1)
                     or passed(line, vehicle, after[key], a + 1, a + NEIGHBOUR)))
            for call, p in align(passes, times):
                out.append((day, line, dest, s, call, p - call))
    return out


def hour_of(t):
    d = datetime.datetime.fromtimestamp(t, MADRID)
    return d.hour + d.minute / 60


def corrections(measured):
    """(line, destination, stop) -> {hour: minutes}."""
    by_key = collections.defaultdict(list)
    for _day, line, dest, s, call, late in measured:
        by_key[(line, dest, s)].append((hour_of(call), late))
    out = {}
    for key, xs in by_key.items():
        hours = {}
        for h in range(24):
            near = [late for at, late in xs if h - 0.5 <= at < h + 1.5]
            if len(near) >= MIN_SAMPLES:
                hours[h] = math.floor(statistics.median(near) / 60)
        if any(hours.values()):
            out[key] = hours
    return out


def correction_at(hours, at):
    """[hours] at [at] hours past midnight: straight between the middles of
    the hours, flat past the first and last. The app does the same
    (ScheduleCorrections.minutes in lib/schedule.dart)."""
    known = sorted(hours)
    if not known:
        return 0
    x = at - 0.5
    if x <= known[0]:
        return hours[known[0]]
    if x >= known[-1]:
        return hours[known[-1]]
    lo = max(h for h in known if h <= x)
    hi = min(h for h in known if h >= x)
    if lo == hi or hi - lo > 2:
        return hours[lo] if x - lo <= hi - x else hours[hi]
    return hours[lo] + (hours[hi] - hours[lo]) * (x - lo) / (hi - lo)


def check(measured):
    days = sorted({m[0] for m in measured})
    for day in days:
        table = corrections([m for m in measured if m[0] != day])
        before, after, missed_before, missed_after = [], [], 0, 0
        for d, line, dest, s, call, late in measured:
            if d != day:
                continue
            v = correction_at(table.get((line, dest, s), {}), hour_of(call))
            fix = math.copysign(math.floor(abs(v) + 0.5), v) * 60  # as Dart rounds
            before.append(abs(late))
            after.append(abs(late - fix))
            # Gone over a minute before the time shown.
            missed_before += late < -60
            missed_after += late - fix < -60
        n = len(before)
        print(f"{day}: {n} calls; off by {statistics.mean(before) / 60:.1f} min on average with the timetable, "
              f"{statistics.mean(after) / 60:.1f} corrected; gone over a minute before the time shown: "
              f"{100 * missed_before / n:.0f}% -> {100 * missed_after / n:.0f}%")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    sched, stops, tracks, samples = load()
    measured = measure(sched, stops, tracks, samples)
    print(len(measured), "timetabled calls matched to a bus")
    if "--check" in sys.argv:
        check(measured)
        return
    table = corrections(measured)
    days = sorted({m[0] for m in measured})
    compact = {}
    for (line, dest, s), hours in sorted(table.items()):
        lo, hi = min(hours), max(hours)
        # From the first hour: minutes per hour, null where unknown.
        compact.setdefault(line, {}).setdefault(dest, {})[s] = [lo] + [hours.get(h) for h in range(lo, hi + 1)]
    OUT.write_text(json.dumps({
        "source": "bus positions recorded with tool/watch_buses.py, " + ", ".join(days),
        "timetable": sched["generated"],
        "lines": compact,
    }, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"{len(table)} stops with corrections -> {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()

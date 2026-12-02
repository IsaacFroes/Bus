"""Records where every city bus is for a few days, to learn real stop times.

    pythonw tool/watch_buses.py [--until 2026-12-05T00:00] [--every 20] [--stop 39]

Or double-click tool/watch_start.cmd, and tool/watch_stop.cmd to pause it
(e.g. before turning the PC off); starting again resumes, appending to the
same files, and never runs two copies at once.

Every --every seconds it asks /api/siri/positions for all buses at once (one
request, as the app's live map does) and appends them to
tool/.cache/watch/positions-YYYYMMDD.jsonl, one line per sample:
    {"t": unix time, "b": [[vehicle, line, lat, lon, bearing, speed], ...]}
Once a minute it also saves the arrivals feed for --stop, to judge its live
estimates: arrivals-YYYYMMDD.jsonl.

Comparing when buses really pass each stop with the official timetable
(assets/schedule.json) gives the corrections the app applies to scheduled
times. While it runs it keeps the PC from sleeping (the screen can still
turn off). Stop it early by creating tool/.cache/watch/STOP; progress goes
to tool/.cache/watch/watch.log.
"""
import argparse
import ctypes
import datetime
import json
import pathlib
import sys
import time
import urllib.request

BASE = "https://salamancadetransportes.com"
OUT = pathlib.Path(__file__).resolve().parent / ".cache" / "watch"


def get(path):
    req = urllib.request.Request(BASE + path, headers={"User-Agent": "SalamancaBus/1.0", "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.load(res)["data"]


def append(name, record):
    day = datetime.datetime.now().strftime("%Y%m%d")
    with open(OUT / f"{name}-{day}.jsonl", "a", encoding="utf-8") as f:
        f.write(json.dumps(record, separators=(",", ":"), ensure_ascii=False) + "\n")


def log(message):
    with open(OUT / "watch.log", "a", encoding="utf-8") as f:
        f.write(f"{datetime.datetime.now():%Y-%m-%d %H:%M:%S} {message}\n")


def keep_awake(on):
    """Windows: stop the PC sleeping while this runs (ES_CONTINUOUS | ES_SYSTEM_REQUIRED)."""
    if sys.platform == "win32":
        ctypes.windll.kernel32.SetThreadExecutionState(0x80000000 | (0x00000001 if on else 0))


def single_instance():
    """A lock held while recording, so starting again doesn't run two copies."""
    f = open(OUT / "watch.lock", "a+")
    try:
        if sys.platform == "win32":
            import msvcrt
            msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            import fcntl
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        f.close()
        return None
    return f


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--until", default="2026-12-05T00:00", help="local time to stop")
    parser.add_argument("--every", type=int, default=20, help="seconds between samples")
    parser.add_argument("--stop", default="39", help="stop whose arrivals are also saved")
    args = parser.parse_args()
    until = datetime.datetime.fromisoformat(args.until)
    OUT.mkdir(parents=True, exist_ok=True)
    lock = single_instance()
    if lock is None:
        return  # already recording
    (OUT / "STOP").unlink(missing_ok=True)
    keep_awake(True)
    log(f"started: every {args.every}s until {until}, arrivals for stop {args.stop}")
    samples = errors = 0
    last_arrivals = last_report = 0.0
    try:
        while datetime.datetime.now() < until and not (OUT / "STOP").exists():
            started = time.time()
            try:
                buses = get("/api/siri/positions")
                append("positions", {"t": round(started), "b": [
                    [b["vehicleId"], b["lineCode"], float(b["latitude"]), float(b["longitude"]),
                     float(b.get("bearing") or 0), float(b.get("speed") or 0)]
                    for b in buses
                ]})
                samples += 1
                if started - last_arrivals >= 60:
                    last_arrivals = started
                    append("arrivals", {"t": round(started), "stop": args.stop,
                                        "a": get(f"/api/siri/arrivals?stop={args.stop}")})
            except Exception as e:  # network trouble or an outage: try again next time
                errors += 1
                if errors % 30 == 1:
                    log(f"error #{errors}: {e}")
            if started - last_report >= 3600:
                last_report = started
                log(f"{samples} samples, {errors} errors so far")
            time.sleep(max(1.0, args.every - (time.time() - started)))
    finally:
        keep_awake(False)
        log(f"stopped: {samples} samples, {errors} errors")


if __name__ == "__main__":
    main()

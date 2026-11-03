"""Groups OCR'd timetable words (from tool/ocr.ps1) into columns of times.

Usage: python tool/ocr_columns.py words.json [min_y] [max_y]

Prints each column (left to right) with its x position and times top to bottom,
plus any tokens in the table area that don't look like a time, so misreads can
be checked against the image by hand.

Windows OCR often splits narrow timetable digits ("1" + "5:00" for 15:00), so
fragments that touch on the same line are joined before parsing.
"""
import json
import re
import sys

TIME = re.compile(r"^(\d{1,2})[:.,;](\d{2})(\*{0,3})$")
FIX = str.maketrans({"O": "0", "o": "0", "I": "1", "l": "1", "|": "1", "S": "5", "B": "8"})


def join_fragments(words):
    """Joins words on the same text line whose gap is narrower than a digit."""
    rows = []
    for w in sorted(words, key=lambda w: (w["y"], w["x"])):
        for row in rows:
            if abs(row[0]["y"] - w["y"]) <= max(6, row[0]["h"] // 3):
                row.append(w)
                break
        else:
            rows.append([w])
    joined = []
    for row in rows:
        row.sort(key=lambda w: w["x"])
        cur = dict(row[0])
        for w in row[1:]:
            gap = w["x"] - (cur["x"] + cur["w"])
            if gap <= max(4, cur["h"] * 0.45):
                cur["t"] += w["t"]
                cur["w"] = w["x"] + w["w"] - cur["x"]
            else:
                joined.append(cur)
                cur = dict(w)
        joined.append(cur)
    return joined


def main():
    words = json.load(open(sys.argv[1], encoding="utf-8-sig"))
    min_y = int(sys.argv[2]) if len(sys.argv) > 2 else 0
    max_y = int(sys.argv[3]) if len(sys.argv) > 3 else 10**9
    words = [w for w in words if min_y <= w["y"] <= max_y]
    times, other = [], []
    for w in join_fragments(words):
        text = w["t"].strip().translate(FIX)
        m = TIME.match(text)
        if m and int(m.group(1)) <= 26 and int(m.group(2)) < 60:
            times.append((w["x"] + w["w"], w["y"], f"{int(m.group(1)):02d}:{m.group(2)}{m.group(3)}"))
        else:
            other.append(w)

    # Columns are right-aligned more reliably than left-aligned, so cluster on
    # the right edge.
    times.sort()
    columns = []
    for x, y, t in times:
        if columns and x - columns[-1]["x"] < 30:
            columns[-1]["items"].append((y, t))
        else:
            columns.append({"x": x, "items": [(y, t)]})

    for c in columns:
        items = sorted(c["items"])
        print(f"x={c['x']:5d} n={len(items):3d}: " + " ".join(t for _, t in items))
    print("\nOther tokens:")
    for w in sorted(other, key=lambda w: (w["y"], w["x"])):
        print(f"  ({w['x']},{w['y']}) {w['t']!r}")


if __name__ == "__main__":
    main()

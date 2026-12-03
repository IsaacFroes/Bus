"""Writes lib/themes/glyphs.dart: line drawings for the themes, taken from
the monochrome Noto Emoji font (SIL Open Font License 1.1).

    pip install fonttools numpy pillow scipy
    python tool/build_art.py

A drawing is a code point, or the name of a glyph the font only reaches
by a sequence (the astronaut: person, zero-width joiner, rocket).

Each drawing becomes two paths in a box 100 units high: its ink (the lines,
as the font draws them) and its shape (only the outer contours, filled
behind the ink so the drawing doesn't show the map through it). Some
drawings' lines are rings cut open into one contour, which leaves nothing
outside them to fill: their shape is traced from the drawing, rasterised
with its insides filled (RASTER_SHAPE).
"""
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
from fontTools.pens.basePen import BasePen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from PIL import Image, ImageDraw
from scipy.ndimage import binary_erosion, binary_fill_holes

ROOT = Path(__file__).resolve().parent.parent
FONT = ROOT / "tool" / ".cache" / "NotoEmoji.ttf"
FONT_URL = "https://raw.githubusercontent.com/google/fonts/main/ofl/notoemoji/NotoEmoji%5Bwght%5D.ttf"
OUT = ROOT / "lib" / "themes" / "glyphs.dart"

GLYPHS = {
    "horse": (0x1F40E, "A galloping horse, facing left."),
    "compass": (0x1F9ED, "A compass."),
    "star": (0x2B50, "A five-pointed star."),
    "cactus": (0x1F335, "A cactus."),
    # Seasons.
    "blossom": (0x1F338, "A cherry blossom."),
    "sun": (0x2600, "The sun, with rays."),
    "maple": (0x1F341, "A maple leaf."),
    "snowman": (0x26C4, "A snowman."),
    # Christmas.
    "deer": (0x1F98C, "A deer with antlers."),
    "tree": (0x1F384, "A Christmas tree."),
    "gift": (0x1F381, "A wrapped present."),
    # Halloween.
    "ghost": (0x1F47B, "A ghost."),
    "pumpkin": (0x1F383, "A carved pumpkin."),
    "bat": (0x1F987, "A bat."),
    # Atlantis.
    "jellyfish": (0x1FABC, "A jellyfish."),
    "anchor": (0x2693, "An anchor."),
    # Hidden in Plaza Mayor (one per theme).
    "frog": (0x1F438, "A frog's face."),
    "tulip": (0x1F337, "A tulip."),
    "parasol": (0x26F1, "A beach umbrella."),
    "hedgehog": (0x1F994, "A hedgehog."),
    "penguin": (0x1F427, "A penguin."),
    "astronaut": ("astronaut", "An astronaut."),
    "octopus": (0x1F419, "An octopus."),
    "cat": (0x1F408, "A cat, walking."),
    # Legend.
    "rooster": (0x1F413, "A rooster."),
}
WEIGHT = 700

# Drawings whose shape is traced from a rasterised silhouette.
RASTER_SHAPE = {"snowman", "tree", "gift", "pumpkin", "tulip", "octopus"}

MOVE, LINE, QUAD, CUBIC, CLOSE = range(5)


class Recorder(BasePen):
    """Contours as lists of (op, points), with quadratic curves split up."""

    def __init__(self, glyphset):
        super().__init__(glyphset)
        self.contours = []

    def _moveTo(self, p):
        self.contours.append([(MOVE, [p])])

    def _lineTo(self, p):
        self.contours[-1].append((LINE, [p]))

    def _qCurveToOne(self, p1, p2):
        self.contours[-1].append((QUAD, [p1, p2]))

    def _curveToOne(self, p1, p2, p3):
        self.contours[-1].append((CUBIC, [p1, p2, p3]))

    def _closePath(self):
        self.contours[-1].append((CLOSE, []))


def signed_area(contour):
    pts = [ps[-1] for op, ps in contour if ps]
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])) / 2


def encode(contours, x0, y1, scale):
    out = []
    for contour in contours:
        for op, ps in contour:
            out.append(op)
            for x, y in ps:
                out += [round((x - x0) * scale, 1), round((y1 - y) * scale, 1)]
    return out


def flatten(contour, x0, y1, scale, steps=8):
    """A contour as points in output units, curves sampled."""
    out = []
    to = lambda p: ((p[0] - x0) * scale, (y1 - p[1]) * scale)
    for op, ps in contour:
        if op in (MOVE, LINE):
            out.append(to(ps[0]))
        elif op == QUAD:
            a, (b, c) = out[-1], map(to, ps)
            for i in range(1, steps + 1):
                t = i / steps
                out.append(tuple((1 - t) ** 2 * a[k] + 2 * (1 - t) * t * b[k] + t * t * c[k] for k in (0, 1)))
        elif op == CUBIC:
            a, (b, c, d) = out[-1], map(to, ps)
            for i in range(1, steps + 1):
                t = i / steps
                out.append(tuple(
                    (1 - t) ** 3 * a[k] + 3 * (1 - t) ** 2 * t * b[k] + 3 * (1 - t) * t * t * c[k] + t ** 3 * d[k]
                    for k in (0, 1)))
    return out


def trace(mask):
    """Outlines of a mask's regions, as loops of pixel corners."""
    out = defaultdict(list)
    pad = np.pad(mask, 1)
    for y, x in zip(*np.nonzero(mask)):
        # Each side facing out, walked with the inside on the right (y down).
        if not pad[y, x + 1]:
            out[(x, y)].append((x + 1, y))
        if not pad[y + 1, x + 2]:
            out[(x + 1, y)].append((x + 1, y + 1))
        if not pad[y + 2, x + 1]:
            out[(x + 1, y + 1)].append((x, y + 1))
        if not pad[y + 1, x]:
            out[(x, y + 1)].append((x, y))
    loops = []
    while out:
        start = v = next(iter(out))
        d = None
        loop = [start]
        while True:
            ends = out[v]
            if d is None or len(ends) == 1:
                e = ends[0]
            else:
                # Where two regions touch at a corner, keep them apart.
                right = (v[0] - d[1], v[1] + d[0])
                e = right if right in ends else ends[0]
            ends.remove(e)
            if not ends:
                del out[v]
            d = (e[0] - v[0], e[1] - v[1])
            v = e
            if v == start:
                break
            loop.append(v)
        loops.append(loop)
    return loops


def simplify(points, eps):
    """Ramer-Douglas-Peucker, on a closed loop."""
    def rdp(pts):
        if len(pts) < 3:
            return pts
        (ax, ay), (bx, by) = pts[0], pts[-1]
        dx, dy = bx - ax, by - ay
        norm = (dx * dx + dy * dy) ** 0.5 or 1
        dists = [abs(dy * (x - ax) - dx * (y - ay)) / norm for x, y in pts[1:-1]]
        i = max(range(len(dists)), key=dists.__getitem__)
        if dists[i] <= eps:
            return [pts[0], pts[-1]]
        return rdp(pts[: i + 2])[:-1] + rdp(pts[i + 1:])
    far = max(range(len(points)), key=lambda i: (points[i][0] - points[0][0]) ** 2 + (points[i][1] - points[0][1]) ** 2)
    return rdp(points[: far + 1])[:-1] + rdp(points[far:] + [points[0]])[:-1]


def raster_shape(contours, x0, y1, scale, width):
    """The drawing's silhouette, slightly inside its lines, encoded."""
    res, pad = 4, 2  # pixels a unit; pixels around
    img = Image.new("1", (int(width * res) + 2 * pad + 1, 100 * res + 2 * pad + 1), 0)
    draw = ImageDraw.Draw(img)
    for contour in contours:
        pts = [(x * res + pad, y * res + pad) for x, y in flatten(contour, x0, y1, scale)]
        if len(pts) > 2:
            draw.polygon(pts, fill=1)
    mask = binary_erosion(binary_fill_holes(np.array(img, dtype=bool)), iterations=3)
    out = []
    for loop in trace(mask):
        if len(loop) < 8:
            continue
        for i, (x, y) in enumerate(simplify(loop, 0.8)):
            out += [MOVE if i == 0 else LINE, round((x - pad) / res, 1), round((y - pad) / res, 1)]
        out.append(CLOSE)
    return out


def main():
    if not FONT.exists():
        subprocess.run(["curl", "-sSL", "-o", str(FONT), FONT_URL], check=True)
    font = instantiateVariableFont(TTFont(str(FONT)), {"wght": WEIGHT})
    cmap = font.getBestCmap()
    glyphs = font.getGlyphSet()

    lines = [
        "// Generated by tool/build_art.py from Noto Emoji (SIL Open Font License",
        "// 1.1, https://github.com/googlefonts/noto-emoji). Do not edit.",
        "",
        "import 'glyph.dart';",
        "",
    ]
    for name, (codepoint, doc) in GLYPHS.items():
        rec = Recorder(glyphs)
        glyphs[codepoint if isinstance(codepoint, str) else cmap[codepoint]].draw(rec)
        pts = [p for c in rec.contours for _, ps in c for p in ps]
        x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts)
        y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
        scale = 100 / (y1 - y0)
        # TrueType draws outer contours clockwise: negative area, y up.
        outer = [c for c in rec.contours if signed_area(c) < 0]
        ink = encode(rec.contours, x0, y1, scale)
        if name in RASTER_SHAPE:
            shape = raster_shape(rec.contours, x0, y1, scale, (x1 - x0) * scale)
        else:
            shape = encode(outer, x0, y1, scale)
        fmt = lambda v: ", ".join(str(int(x)) if float(x).is_integer() else str(x) for x in v)
        lines += [
            f"/// {doc}",
            f"const {name} = Glyph({round((x1 - x0) * scale, 1)}, 100, [{fmt(ink)}], [{fmt(shape)}]);",
            "",
        ]
        print(f"{name}: {len(rec.contours)} contours, {len(outer)} outer, {len(ink)} numbers")
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"{OUT.relative_to(ROOT)}: {OUT.stat().st_size / 1000:.0f} kB")


if __name__ == "__main__":
    sys.exit(main())

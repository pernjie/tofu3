"""Ghost Stories (Service / Joy) -> assets/models/stall_ghost.glb

A cozy storyteller's booth for ghost stories (kaidan). Its main item is a giant open Edo storybook
standing upright on an easel and facing the street, with curved pages, a thick block of pages and
indigo covers. The left page is a picture: a little ghost peeking out from under a dotted indigo
blanket, scared by its own story, drawn as an old picture-book print (bold ink outlines, flat
colour, a ruled frame, no shading, and a face unlike the guests'), so it never looks like a guest
and the stall never looks occupied. The right page has columns of brush writing and a red seal.
The book stands low enough that the street camera sees all of it, covers included, under the
front eave; a guest on the cushion in front of it (the game seats service guests across the
stall's centre) hides part of the picture, as guests do on the theatre's screen. Around it: the storyteller's low
desk, a tea tray, a folded quilt and two amber paper lamps (andon). The pages, the lamps and the
shoji back wall glow with the stall's interior glow, so they dim with it. Plain dark cedar posts,
nothing like the puppet theatre. Same node names as the Shadow Theatre, so StreetStall drives it
as a service stall; it carries no roof (the game puts the roof for its need on it).

Run: blender --background --factory-startup --python tools/blender/build_stall_ghost.py [-- --out=PATH]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    MAT,
    Kit,
    col,
    empty,
    export_glb,
    kit_object,
    lerp,
    m_chain,
    m_rot_y,
    m_translate,
    out_path,
    reset_scene,
    surface,
    wrap_emblem,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import HOOK_Y, STALL_HOOK_X  # noqa: E402

D = {"postX": 1.4, "postZF": 0.86, "postZB": -0.98, "floorY": 0.34, "lintelY": 2.5}
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.22), (STALL_HOOK_X, HOOK_Y, 1.22)]
PIP_C = (0.0, 0.27, 1.06)
# the book: each page's size, the spine's place, how far the pages open toward the street
BOOK = {"pw": 0.8, "ph": 1.06, "spine": (0.0, 1.2, -0.42), "open": 0.26, "bow": 0.05}

PAGE = col("#f4e4bf", 0.45)
INK = col("#1c1418")
SEAL = col("#b8322e")
COVER = col("#28305a")
EDGE = col("#e2cfa2")
# the blanket in the picture: indigo with white dots and a red hem, printed flat
QUILT = col("#33478f")
QUILT_DOT = col("#f2ead6")
HEM = col("#c4402f")


def _pz(x):
    """The page's curve: it bows out toward the street between the gutter and the edge."""
    pw = BOOK["pw"]
    return BOOK["bow"] * math.sin(math.pi * min(max(x / pw, 0.0), 1.0))


def _flat(k, inside, center, max_r, color, h=0.004, mat=0, segs=96):
    """A flat filled shape printed on the page (page coordinates, following its curve)."""
    k.add(wrap_emblem(inside, lambda u, v, hh: (u, v, _pz(u) + hh), center, max_r, segs, 4, h, 0.0), None, color,
          mat=mat, ow=0.0)


def _ink(k, pts, r=0.009, z=0.008, taper=None, color=None, closed=False):
    """A brush stroke on the page: flat, a little thicker in the middle unless tapered."""
    k.tube([(x, y, _pz(x) + z) for x, y in pts], color or INK, rx=r, ry=r * 0.45, segs=6, ow=0.0,
           radius_fn=taper or (lambda t: 0.7 + 0.3 * math.sin(math.pi * t)), closed=closed)


def _frame(k, pw, ph):
    """The ruled ink frame of an Edo picture-book page (a double line), so the drawing reads as a
    printed picture."""
    for inset, r in ((0.05, 0.007), (0.068, 0.0035)):
        x0, x1, y0, y1 = inset, pw - inset, inset, ph - inset
        pts = [(x0 + (x1 - x0) * t / 16, y0) for t in range(17)] + [(x1, y0 + (y1 - y0) * t / 16) for t in range(1, 17)]
        pts += [(x1 - (x1 - x0) * t / 16, y1) for t in range(1, 17)] + [(x0, y1 - (y1 - y0) * t / 16) for t in range(1, 16)]
        _ink(k, pts, r, z=0.006, taper=lambda t: 1.0, closed=True)


def ghost_page(pw, ph):
    """The picture on the left page, in page coordinates (x 0..pw, the gutter at x = pw): a little
    ghost peeking out from under a dotted blanket, scared by its own story, in the middle of the page.
    Drawn as an old picture-book print: bold ink outlines, flat colour, no shading, and a face unlike
    the guests' (round staring eyes with dot pupils, worried brows, a wobbly mouth). The ghost is
    left in the paper's colour, with a soft curled wisp on its head."""
    k = Kit()
    _frame(k, pw, ph)
    s = 1.0
    hx, hy, r = pw * 0.5, ph * 0.58, 0.19 * s

    def P(dx, dy):
        return (hx + dx * s, hy + dy * s)

    # the blanket: a dotted indigo mound pulled up to the ghost's nose, with a red hem
    by, bx0, bx1 = hy - 0.07 * s, pw * 0.2, pw * 0.8

    def top(u):
        return by + 0.035 * s * math.sin((u - bx0) / (bx1 - bx0) * math.pi) - 0.08 * ((u - hx) / (bx1 - bx0)) ** 2

    bottom = ph * 0.22

    def quilt(u, v):
        return bx0 < u < bx1 and bottom < v < top(u) - 0.02

    # the head: round, rising at the top into a soft wisp that leans over and curls to one side,
    # one continuous ink outline, drawn only above the blanket
    def circ(deg):
        a = math.radians(deg)
        return (hx + r * math.cos(a), hy + r * math.sin(a))

    def bez(p0, c, p1, n=14):
        return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * c[0] + t * t * p1[0],
                 (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * c[1] + t * t * p1[1]) for t in [i / n for i in range(n + 1)]]

    tip = P(0.085, 0.27)
    outline = [circ(70 - d) for d in range(0, 316, 4)]
    outline += bez(circ(-245), P(-0.06, 0.29), P(0.04, 0.31))[1:]
    outline += bez(P(0.04, 0.31), P(0.1, 0.31), tip)[1:]
    outline += bez(tip, P(0.06, 0.22), circ(70))[1:]
    run = []
    for pnt in outline:
        if pnt[1] > top(pnt[0]) - 0.015:
            run.append(pnt)
            continue
        if len(run) > 1:
            _ink(k, run, 0.02, z=0.005, taper=lambda t: 1.0)
        run = []
    if len(run) > 1:
        _ink(k, run, 0.02, z=0.005, taper=lambda t: 1.0)
    # the white triangle headband of a ghost, the Edo sign of one
    ty = hy + r * 0.6
    _flat(k, lambda u, v: v > ty and abs(u - hx) < (ty + 0.08 * s - v) * 0.66, (hx, ty + 0.025 * s), 0.12,
          col("#ffffff"), h=0.007)
    _ink(k, [(hx - 0.053 * s, ty), (hx + 0.053 * s, ty), (hx, ty + 0.08 * s)], 0.007, z=0.009, taper=lambda t: 1.0,
         closed=True)
    _ink(k, [(hx - r * 0.93, hy + r * 0.48), (hx + r * 0.93, hy + r * 0.48)], 0.008, z=0.009)
    # round staring eyes with dot pupils, eyebrows up in fright, a bead of sweat
    for side in (-1, 1):
        ex, ey = P(side * 0.065, 0.01)
        ring = [(ex + 0.038 * s * math.cos(math.pi * 2 * i / 28), ey + 0.046 * s * math.sin(math.pi * 2 * i / 28))
                for i in range(29)]
        _ink(k, ring, 0.011, z=0.009, taper=lambda t: 1.0, closed=True)
        _flat(k, lambda u, v, ex=ex, ey=ey, side=side: math.hypot(u - ex - side * 0.008 * s, v - ey + 0.01 * s) <
              0.018 * s, (ex + side * 0.008 * s, ey - 0.01 * s), 0.04, INK, h=0.01)
        _ink(k, [P(side * 0.035, 0.08), P(side * 0.093, 0.098)], 0.011, z=0.009)
    dx0, dy0 = P(0.19 + 0.04, 0.06)
    _flat(k, lambda u, v: math.hypot(u - dx0, (v - dy0) * 0.8) < 0.022 * s or
          (abs(u - dx0) < 0.022 * s * (dy0 + 0.05 * s - v) / (0.05 * s) and dy0 < v < dy0 + 0.05 * s),
          (dx0, dy0 + 0.005), 0.1, col("#8cc6e8"), h=0.008)
    # trembling lines either side
    for side in (-1, 1):
        for j in range(2):
            x0 = hx + side * (r + (0.045 + 0.03 * j) * s)
            _ink(k, [(x0, hy + (0.04 - 0.02 * j) * s), (x0 + side * 0.012 * s, hy - (0.01 + 0.02 * j) * s),
                     (x0, hy - (0.06 + 0.02 * j) * s)], 0.006, z=0.007)
    _flat(k, quilt, (hx, (by + bottom) / 2), 0.7, QUILT, h=0.007, segs=200)
    for i in range(-4, 5):
        for j in range(6):
            dx, dy = hx + i * 0.085 + (0.042 if j % 2 else 0.0), bottom + 0.05 + j * 0.075
            if quilt(dx - 0.022, dy + 0.022) and quilt(dx + 0.022, dy - 0.022) and quilt(dx + 0.022, dy + 0.022) \
                    and quilt(dx - 0.022, dy - 0.022):
                _flat(k, lambda u, v, dx=dx, dy=dy: math.hypot(u - dx, v - dy) < 0.017, (dx, dy), 0.03, QUILT_DOT,
                      h=0.009, segs=20)
    hem = [(bx0 + (bx1 - bx0) * t / 30, top(bx0 + (bx1 - bx0) * t / 30) - 0.02) for t in range(31)]
    _ink(k, hem, 0.018, z=0.01, taper=lambda t: 1.0, color=HEM)
    _ink(k, [(bx0, bottom)] + [(p[0], p[1] + 0.025) for p in hem] + [(bx1, bottom), (bx0, bottom)], 0.01, z=0.011,
         taper=lambda t: 1.0)
    for x in (hx - 0.1, hx + 0.12):
        _ink(k, [(x, top(x) - 0.08), (x + 0.025, (top(x) + bottom) / 2), (x - 0.012, bottom + 0.04)], 0.007,
             z=0.011)
    # two small hands clutching the hem
    for side in (-1, 1):
        cx = hx + side * 0.1
        cy = top(cx) - 0.005
        hw, hh = 0.032, 0.023
        hand = [(cx + hw * math.cos(math.pi * 2 * i / 24), cy + hh * math.sin(math.pi * 2 * i / 24)) for i in range(25)]
        _flat(k, lambda u, v, cx=cx, cy=cy: ((u - cx) / hw) ** 2 + ((v - cy) / hh) ** 2 < 1, (cx, cy), 0.06, PAGE,
              h=0.012, mat=MAT["interior"], segs=28)
        _ink(k, hand, 0.008, z=0.013, taper=lambda t: 1.0, closed=True)
    return k


def text_page(pw, ph):
    """Columns of brush writing on the right page, read right to left; no real text."""
    k = Kit()
    _frame(k, pw, ph)
    cols = 6
    for c in range(cols):
        x = pw * (0.84 - c * 0.135)
        y = ph * 0.88
        n = 0
        while y > ph * 0.14:
            ln = 0.03 + 0.035 * abs(math.sin(c * 7.3 + n * 2.9))
            _ink(k, [(x + 0.008 * math.sin(n), y), (x - 0.006 * math.sin(n * 1.7), y - ln)], 0.011,
                 taper=lambda t: 1.0 - 0.6 * t)
            y -= ln + 0.028
            n += 1
            if c == 1 and n == 6:
                break
    # the storyteller's red seal at the end of the text
    _flat(k, lambda u, v: abs(u - pw * 0.22) < 0.045 and abs(v - ph * 0.19) < 0.045, (pw * 0.22, ph * 0.19), 0.08,
          SEAL, h=0.012)
    return k


def book():
    """The open book on its easel, facing +Z, spine at BOOK["spine"]: indigo covers, a thick block
    of pages and curved pages."""
    k = Kit()
    pw, ph, op = BOOK["pw"], BOOK["ph"], BOOK["open"]
    sx, sy, sz = BOOK["spine"]
    y0 = sy - ph / 2
    for side in (-1, 1):
        m = m_chain(m_translate((sx, y0, sz)), m_rot_y(-side * op))
        page = Kit()
        # the cover board, a little larger than the pages
        page.box((side * pw / 2, ph / 2, -0.075), (pw / 2 + 0.04, ph / 2 + 0.04, 0.015), COVER, r=0.012)
        # the block of pages under the top page, its edges showing
        page.box((side * (pw / 2 - 0.005), ph / 2, -0.035), (pw / 2 - 0.005, ph / 2 - 0.005, 0.03), EDGE, r=0.01, ow=0.5)
        for j in range(3):
            page.box((side * (pw - 0.004), ph / 2, -0.05 + j * 0.016), (0.004, ph / 2 - 0.01, 0.002), col("#b89f74"),
                     r=0.001, ow=0.0)
        # the top page, bowed toward the street
        x_sign = side

        def fn(u, v, x_sign=x_sign):
            x = u * pw
            return (x_sign * x, v * ph, _pz(x))

        page.add(surface(fn, 24, 4, hint=(0.0, 0.0, 1.0), thick=0.006), None, PAGE, mat=MAT["interior"], ow=0.5)
        drawing = ghost_page(pw, ph) if side < 0 else text_page(pw, ph)
        # the drawings are made with x running from the page's outer edge (0) to the gutter (pw) on
        # the left page, and from the gutter (0) outward on the right page
        page.merge(drawing, m_translate((-pw if side < 0 else 0.0, 0.0, 0.0)))
        k.merge(page, m)
    # the stitched binding at the spine
    for i in range(5):
        k.box((sx, y0 + ph * (0.1 + 0.2 * i), sz - 0.03), (0.012, 0.03, 0.025), PAL["cream"], r=0.006, ow=0.0)
    # the easel: two legs and a ledge the book rests on
    fy = D["floorY"]
    k.box((sx, y0 - 0.05, sz + 0.04), (pw * 0.95, 0.03, 0.09), PAL["cedarDark"], r=0.015)
    for s in (-1, 1):
        k.box((sx + s * 0.55, (fy + y0) / 2, sz + 0.02), (0.035, (y0 - fy) / 2, 0.035), PAL["cedarDark"], r=0.012)
    k.box((sx, y0 + ph * 0.6, sz - 0.25), (0.03, ph * 0.6, 0.03), PAL["cedarDark"], r=0.012, rx=0.3)
    return k


def andon(k, x, z):
    """A standing paper lamp (andon): a dark frame around four glowing amber paper sides."""
    fy = D["floorY"]
    h, w = 0.5, 0.13
    y = fy + 0.08 + h / 2
    k.box((x, y, z), (w, h / 2, w), col("#ffbf66", 0.8), r=0.01, mat=MAT["interior"], ow=0.6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            k.box((x + sx * w, y, z + sz * w), (0.015, h / 2 + 0.02, 0.015), PAL["cedarDark"], r=0.005, ow=0.4)
    k.box((x, y + h / 2 + 0.02, z), (w + 0.02, 0.015, w + 0.02), PAL["cedarDark"], r=0.005)
    k.box((x, fy + 0.04, z), (w + 0.02, 0.04, w + 0.02), PAL["cedarDark"], r=0.008)
    # the paper lattice on the two faces the street sees, so it reads as a lamp, not a panel
    for fx, fz, ry in ((0.0, w + 0.004, 0.0), (w + 0.004, 0.0, math.pi / 2)):
        for j in (1, 2):
            k.box((x + fx, y - h / 2 + h * j / 3, z + fz), (w, 0.008, 0.006), PAL["cedarDark"], r=0.003, ry=ry, ow=0.0)
        k.box((x + fx, y, z + fz), (0.008, h / 2, 0.006), PAL["cedarDark"], r=0.003, ry=ry, ow=0.0)


def cozy(k):
    """Story night: a tea tray on the floor by the desk, a folded quilt by the cushion."""
    fy = D["floorY"]
    tx, tz = 0.6, 0.62
    k.lathe([(0, 0), (0.17, 0), (0.18, 0.025), (0.165, 0.03), (0, 0.03)], (tx, fy + 0.01, tz), PAL["lacquer"], segs=28)
    k.lathe([(0, 0), (0.06, 0), (0.075, 0.04), (0.07, 0.08), (0.04, 0.1), (0, 0.105)], (tx - 0.05, fy + 0.04, tz),
            col("#5a6a5a"), segs=20)
    k.tube([(tx + 0.015, fy + 0.1, tz), (tx + 0.06, fy + 0.13, tz)], col("#5a6a5a"), rx=0.012, ry=0.012, segs=6)
    for dx in (0.07, 0.11):
        k.lathe([(0, 0), (0.022, 0), (0.026, 0.04), (0, 0.04)], (tx + dx, fy + 0.04, tz + 0.06 - dx * 0.5),
                PAL["cream"], segs=14)
    # a folded quilt in the picture's indigo with white dots, so the room and the page match
    for j in range(3):
        k.box((1.05, fy + 0.04 + j * 0.055, 0.35), (0.2, 0.026, 0.17 - j * 0.01), QUILT if j != 1 else HEM, r=0.02)
    for (dx, dz) in ((-0.1, -0.06), (0.05, 0.05), (0.12, -0.08), (-0.03, 0.08)):
        k.box((1.05 + dx, fy + 0.04 + 2 * 0.055 + 0.027, 0.35 + dz), (0.016, 0.002, 0.016), QUILT_DOT, r=0.004,
              ow=0.0)


def base():
    k = Kit()
    post_x, zf, zb, fy = D["postX"], D["postZF"], D["postZB"], D["floorY"]
    # raised tatami floor on a dark cedar platform, a step at the front
    k.box((0, fy / 2, -0.06), (1.62, fy / 2, 1.06), PAL["cedarDark"], r=0.04)
    k.box((0, fy + 0.008, -0.06), (1.54, 0.014, 0.98), col("#a8a26c"), r=0.01, ow=0.3)
    for i in range(-1, 2):
        k.box((i * 1.02, fy + 0.024, -0.06), (0.012, 0.004, 0.97), col("#4a3a2a"), r=0.003, ow=0.0)
    k.box((0, fy + 0.024, -0.06), (1.53, 0.004, 0.012), col("#4a3a2a"), r=0.003, ow=0.0)
    k.box((0, 0.27, 1.0), (1.5, 0.1, 0.06), PAL["cedarMid"], r=0.025)
    k.box((0, 0.085, 1.24), (0.98, 0.085, 0.2), PAL["cedar"], r=0.03)
    housing = Kit()
    lenses = pip_bar(housing, PIP_C, 3, 0.27, r_lens=0.066, bar=(0.42, 0.075, 0.02), bar_color=col("#2a1915"),
                     ring=PAL["brass"])
    # plain dark cedar frame (no lacquer red, no curtains: that's the puppet theatre)
    for s in (-1, 1):
        for z in (zf, zb):
            k.box((s * post_x, 1.42, z), (0.09, 1.1, 0.09), PAL["cedarDark"], r=0.03)
        k.box((s * post_x, D["lintelY"], -0.06), (0.08, 0.08, 0.96), PAL["cedar"], r=0.03)
    k.box((0, D["lintelY"], zf), (1.5, 0.09, 0.1), PAL["cedar"], r=0.03)
    k.box((0, D["lintelY"], zb), (1.5, 0.09, 0.1), PAL["cedar"], r=0.03)
    # lamplit shoji back wall: warm paper in a dark lattice, dimmer than the book's pages
    k.box((0, 1.42, zb - 0.02), (1.32, 1.06, 0.03), col("#f0c48e", 0.62), r=0.01, mat=MAT["interior"], ow=0.3)
    for i in range(-3, 4):
        k.box((i * 0.37, 1.42, zb + 0.02), (0.018, 1.06, 0.015), PAL["cedarDark"], r=0.005, ow=0.0)
    for j in range(5):
        k.box((0, 0.52 + j * 0.45, zb + 0.02), (1.32, 0.018, 0.015), PAL["cedarDark"], r=0.005, ow=0.0)
    # the purple cushion where the guest sits, centred like the game's service guests, and the
    # storyteller's own small book on a low black desk (kendai)
    k.box((0.0, fy + 0.06, 0.42), (0.3, 0.05, 0.28), col("#5a3a7a"), r=0.05)
    k.box((0.0, fy + 0.115, 0.42), (0.035, 0.008, 0.035), PAL["gold"], r=0.01, mat=MAT["gold"], ow=0.0)
    dx, dz = -0.78, 0.45
    for s in (-1, 1):
        k.box((dx + s * 0.24, fy + 0.13, dz), (0.03, 0.13, 0.12), PAL["iron"], r=0.01)
    k.box((dx, fy + 0.27, dz), (0.3, 0.02, 0.16), col("#1e1418"), r=0.012)
    for s in (-1, 1):
        k.box((dx + s * 0.13, fy + 0.31, dz + 0.02), (0.125, 0.01, 0.13), PAL["cream"], r=0.008, rz=-s * 0.12,
              rx=-0.25, ow=0.6)
    k.box((dx, fy + 0.3, dz + 0.02), (0.01, 0.014, 0.13), PAL["cedarDark"], r=0.004, rx=-0.25, ow=0.0)
    return k, housing, lenses


def main():
    reset_scene()
    root = empty("StallGhost")
    base_kit, housing, lenses = base()
    base_kit.merge(book(), None or m_translate((0.0, 0.0, 0.0)))
    for x, z in ((-1.08, -0.35), (1.08, -0.35)):
        andon(base_kit, x, z)
    cozy(base_kit)
    kit_object("Base", base_kit, root)
    kit_object("PipHousing", housing, root)
    empty("Anchor_Markers", (PIP_C[0], PIP_C[1], PIP_C[2] + 0.02), root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    sx, sy, sz = BOOK["spine"]
    empty("Anchor_LightMain", (sx, sy, sz + 0.6), root)
    empty("Anchor_LightAccent", (sx, sy - 0.4, sz + 1.0), root)
    empty("Anchor_Guest", (0.0, D["floorY"], 0.42), root)
    # where guests stand (GuestArea: the game's shared layout fits any number into one line here):
    # at the front of the floor, so the open book on its stand shows above the listeners' heads
    area = empty("GuestArea", (0.0, D["floorY"], 0.62), root)
    area["hw"], area["hd"], area["bow"] = 1.0, 0.16, 0.0
    export_glb(out_path("assets/models/stall_ghost.glb"))


main()

"""EMBER CIRCUIT v1.1 KOF XIII-grade procedural pixel sprite authoring.

Renders articulated fighters (~205 px tall) with 5-tone directional cel shading,
accent back-edge rim lighting, internal anatomy/cloth fold linework, wide martial
pants, 20 bespoke KOF-inspired headgear/hair/costume silhouettes, 6 locomotion
families, dynamic smears, and dark arcade outlines.
"""
import json
import math
import multiprocessing
import os
from pathlib import Path

from fighter_poses import animate_character
from roster_expansion import LOOKS, ROSTER_ORDER

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
CELL_W, CELL_H = 280, 264
FEET_Y = 250
COLS = 12

FIRST_ACTIVE_POSE = {
    "a": 2, "b": 2, "c": 2, "d": 2,
    "special": 3, "special_alt": 3, "super": 4, "throw": 2,
    "combo_bridge": 2, "combo_ender": 2, "super_2": 2,
    "climax": 3, "climax_2": 2, "climax_3": 3,
}
STYLE_CLIPS = [
    "a", "b", "c", "d", "crouch_a", "crouch_b", "crouch_c", "crouch_d",
    "air_a", "air_c", "throw", "special", "special_alt", "super",
    "combo_bridge", "combo_ender", "super_2", "climax", "climax_2", "climax_3",
]


def _hex(value):
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16))


def _scale_rgb(rgb, factor, lift=0):
    return tuple(max(0, min(255, int(c * factor + lift))) for c in rgb)


# ---------------------------------------------------------------- colour sets
def pal(**kw):
    base = dict(
        skin=(224, 168, 126), skin_dark=(176, 120, 88),
        hair=(38, 32, 40), hair_hi=(96, 78, 84),
        top=(196, 92, 52), top_dark=(132, 58, 36), top_hi=(240, 140, 96),
        trim=(238, 214, 170), pants=(48, 58, 84), pants_dark=(30, 38, 58),
        boot=(32, 34, 44), boot_hi=(92, 96, 112),
        glove=(44, 44, 54), accent=(240, 176, 96), accent2=(118, 210, 226),
        eye=(24, 22, 30),
    )
    base.update(kw)
    if "skin_hi" not in base:
        base["skin_hi"] = _scale_rgb(base["skin"], 1.12, 18)
    if "pants_hi" not in base:
        base["pants_hi"] = _scale_rgb(base["pants"], 1.24, 20)
    if "glove_hi" not in base:
        base["glove_hi"] = _scale_rgb(base["glove"], 1.22, 26)
    return {k: (tuple(v) if not isinstance(v, tuple) else v) for k, v in base.items()}


EXTRA_ACCENTS = {
    "kofi": dict(accent=(242, 198, 72), accent2=(82, 214, 152), pants=(30, 44, 38), glove=(230, 188, 78), trim=(246, 212, 108)),
    "suri": dict(accent=(240, 164, 72), accent2=(214, 82, 62), pants=(56, 36, 44), glove=(226, 212, 184), trim=(232, 96, 68)),
    "jin": dict(accent=(116, 196, 248), accent2=(44, 74, 148), pants=(222, 226, 234), glove=(48, 62, 96), trim=(42, 68, 134)),
    "mei": dict(accent=(246, 184, 88), accent2=(236, 94, 82), pants=(42, 42, 54), glove=(212, 66, 62), trim=(246, 206, 120)),
    "akira": dict(accent=(188, 134, 232), accent2=(234, 226, 244), pants=(48, 42, 62), glove=(218, 210, 226), trim=(234, 224, 240)),
    "ren": dict(accent=(120, 164, 242), accent2=(230, 234, 244), pants=(56, 72, 118), glove=(44, 48, 64), trim=(34, 38, 52)),
    "ayu": dict(accent=(98, 224, 182), accent2=(234, 188, 86), pants=(34, 52, 50), glove=(56, 86, 78), trim=(234, 192, 96)),
    "rafa": dict(accent=(104, 174, 246), accent2=(242, 184, 92), pants=(36, 48, 74), glove=(178, 132, 82), trim=(238, 196, 108)),
    "dae": dict(accent=(234, 194, 98), accent2=(204, 78, 66), pants=(66, 62, 46), glove=(184, 152, 102), trim=(216, 72, 62)),
    "celine": dict(accent=(242, 122, 168), accent2=(238, 226, 232), pants=(44, 34, 52), glove=(224, 214, 220), trim=(242, 146, 182)),
    "bianca": dict(accent=(156, 216, 250), accent2=(236, 242, 250), pants=(44, 58, 78), glove=(226, 232, 242), trim=(242, 246, 252)),
    "luana": dict(accent=(250, 206, 84), accent2=(74, 204, 134), pants=(234, 230, 214), glove=(78, 178, 116), trim=(62, 174, 108)),
    "amadou": dict(accent=(244, 144, 92), accent2=(238, 196, 82), pants=(58, 38, 36), glove=(208, 152, 82), trim=(238, 194, 88)),
    "tariq": dict(accent=(242, 188, 92), accent2=(214, 76, 72), pants=(42, 54, 82), glove=(172, 128, 84), trim=(214, 78, 68)),
    "olga": dict(accent=(242, 118, 128), accent2=(102, 164, 238), pants=(42, 50, 74), glove=(48, 56, 84), trim=(94, 152, 226)),
    "mateo": dict(accent=(84, 232, 174), accent2=(238, 86, 86), pants=(34, 58, 54), glove=(226, 78, 78), trim=(246, 206, 92)),
}

PALETTES = {
    "cinder": pal(top=(226, 111, 32), top_hi=(255, 186, 82), accent2=(114, 225, 214),
                  skin=(195, 122, 77), skin_dark=(150, 84, 53)),
    "vale": pal(top=(42, 157, 174), top_dark=(25, 100, 117), top_hi=(112, 232, 227),
                hair=(58, 30, 40), hair_hi=(140, 72, 76), accent=(246, 150, 130),
                skin=(164, 97, 69), skin_dark=(119, 58, 43), pants=(32, 65, 81), glove=(222, 225, 222),
                trim=(240, 240, 236), accent2=(150, 232, 240)),
    "atlas": pal(top=(78, 88, 106), top_dark=(52, 54, 68), top_hi=(129, 185, 207),
                 hair=(121, 124, 139), hair_hi=(191, 194, 202), skin=(220, 152, 109),
                 skin_dark=(164, 98, 66), pants=(51, 56, 74), boot=(32, 35, 43),
                 accent=(230, 118, 54), trim=(226, 168, 104)),
    "nox": pal(top=(95, 59, 145), top_dark=(51, 31, 82), top_hi=(163, 119, 203),
               hair=(228, 226, 236), hair_hi=(255, 255, 255),
               pants=(30, 28, 44), boot=(24, 22, 34), accent=(178, 130, 236),
               accent2=(208, 44, 130), trim=(206, 190, 236)),
    "ember": pal(top=(136, 24, 34), top_dark=(68, 14, 22), top_hi=(214, 56, 48),
                 hair=(252, 168, 44), hair_hi=(255, 238, 132),
                 skin=(196, 140, 108), skin_dark=(142, 92, 68),
                 pants=(28, 20, 28), boot=(22, 16, 22), glove=(42, 22, 26),
                 accent=(255, 206, 72), accent2=(255, 92, 38), trim=(248, 214, 110)),
}

# Shoulder spread, body mass, leg length, torso length, arm reach and boot size.
BODY = {
    "cinder": (10, 1.05, 1.00, 0.96, 1.00, 1.03),
    "vale": (7, 0.83, 0.97, 0.90, 0.96, 0.84),
    "atlas": (18, 1.52, 0.98, 1.08, 1.08, 1.31),
    "nox": (9, 0.89, 1.08, 1.04, 1.10, 0.79),
    "ember": (15, 1.24, 1.02, 1.04, 1.06, 1.10),
}

for _ident, (_body, _top_hex, _skin_hex, _hair_hex, _outfit, _hair) in LOOKS.items():
    BODY[_ident] = _body
    _top = _hex(_top_hex)
    _skin = _hex(_skin_hex)
    _hair_rgb = _hex(_hair_hex)
    PALETTES[_ident] = pal(
        top=_top,
        top_dark=_scale_rgb(_top, 0.62),
        top_hi=_scale_rgb(_top, 1.18, 28),
        skin=_skin,
        skin_dark=_scale_rgb(_skin, 0.74),
        hair=_hair_rgb,
        hair_hi=_scale_rgb(_hair_rgb, 1.25, 36),
        **EXTRA_ACCENTS[_ident],
    )

MULT = (0.48, 0.72, 0.98, 1.18, 1.36)
LIGHT = (0.48, -0.84)
OPEN_PALM_FIGHTERS = {"atlas", "ren", "dae", "amadou", "olga", "ayu", "akira"}
BAREFOOT_FIGHTERS = {"suri", "jin", "ren", "dae", "amadou", "luana"}
WIDE_PANTS_FIGHTERS = {"jin", "akira", "luana", "ren", "tariq"}
MUAY_SHORTS_FIGHTERS = {"suri", "kofi"}

# v1.2 per-character build: height, head, shoulder, waist, hip, bust, belly, limb thickness.
BUILD = {
    "cinder": (1.00, 1.00, 1.08, 1.00, 1.00, 0.00, 0.00, 1.02),
    "vale":   (1.01, 0.97, 0.92, 0.74, 1.04, 0.45, 0.00, 0.90),
    "atlas":  (0.98, 1.04, 1.18, 1.12, 1.06, 0.00, 0.45, 1.06),
    "nox":    (1.08, 0.92, 1.04, 0.82, 0.92, 0.00, 0.00, 0.92),
    "kofi":   (0.97, 1.02, 1.12, 1.04, 1.02, 0.00, 0.00, 1.06),
    "suri":   (0.95, 0.98, 0.90, 0.70, 1.06, 0.50, 0.00, 0.90),
    "jin":    (1.04, 0.96, 1.00, 0.86, 0.96, 0.00, 0.00, 0.96),
    "mei":    (0.95, 1.00, 0.84, 0.62, 1.12, 0.85, 0.00, 0.86),
    "akira":  (1.00, 0.98, 1.02, 0.90, 0.98, 0.00, 0.00, 0.98),
    "ren":    (1.02, 1.00, 1.20, 1.08, 1.04, 0.00, 0.15, 1.08),
    "ayu":    (1.05, 0.94, 0.88, 0.66, 1.02, 0.40, 0.00, 0.86),
    "rafa":   (1.06, 0.94, 1.00, 0.82, 0.94, 0.00, 0.00, 0.94),
    "dae":    (0.92, 1.06, 1.22, 1.50, 1.30, 0.00, 1.00, 1.04),
    "celine": (1.06, 0.94, 0.90, 0.68, 1.04, 0.45, 0.00, 0.88),
    "bianca": (1.00, 0.96, 0.86, 0.64, 1.06, 0.60, 0.00, 0.84),
    "luana":  (0.99, 0.98, 0.92, 0.72, 1.12, 0.60, 0.00, 0.94),
    "amadou": (1.04, 1.00, 1.16, 0.96, 1.00, 0.00, 0.00, 1.06),
    "tariq":  (1.07, 0.96, 1.02, 0.86, 0.94, 0.00, 0.00, 0.94),
    "olga":   (0.98, 0.98, 0.98, 0.76, 1.10, 0.75, 0.00, 0.96),
    "mateo":  (0.97, 1.02, 1.10, 0.98, 1.02, 0.00, 0.10, 1.02),
    "ember":  (1.09, 0.95, 1.16, 0.92, 1.00, 0.00, 0.00, 1.02),
}

# v1.2 per-character face kit: eye, brow, iris rgb, jaw, beard, mouth, mark.
FACE = {
    "cinder": ("sharp", "thick", (64, 132, 214), "square", "stubble", "smirk", ""),
    "vale":   ("lash", "thin", (52, 196, 196), "pointed", "", "lips", "earring"),
    "atlas":  ("narrow", "angry", (92, 92, 104), "heavy", "", "flat", "scar"),
    "nox":    ("red", "angry", (255, 42, 64), "pointed", "", "smirk", "earring"),
    "kofi":   ("sharp", "thick", (96, 64, 40), "square", "stubble", "grin", "scar"),
    "suri":   ("lash", "arched", (110, 70, 40), "round", "", "grin", ""),
    "jin":    ("round", "thick", (44, 44, 70), "square", "", "flat", ""),
    "mei":    ("lash", "arched", (150, 64, 40), "pointed", "", "lips", ""),
    "akira":  ("sharp", "angry", (214, 96, 40), "square", "", "smirk", ""),
    "ren":    ("shades", "thick", (40, 40, 40), "heavy", "stubble", "flat", ""),
    "ayu":    ("hidden", "thin", (226, 40, 64), "pointed", "", "lips", "earring"),
    "rafa":   ("narrow", "thin", (96, 164, 255), "pointed", "", "smirk", "earring"),
    "dae":    ("narrow", "thick", (64, 52, 40), "heavy", "mustache", "grin", ""),
    "celine": ("lash", "arched", (64, 150, 96), "pointed", "", "lips", ""),
    "bianca": ("calm", "thin", (150, 176, 226), "pointed", "", "lips", ""),
    "luana":  ("lash", "arched", (90, 56, 30), "round", "", "grin", "earring"),
    "amadou": ("shades", "angry", (40, 40, 40), "square", "goatee", "flat", ""),
    "tariq":  ("sharp", "thick", (96, 64, 30), "square", "", "smirk", ""),
    "olga":   ("lash", "arched", (64, 124, 210), "round", "", "lips", ""),
    "mateo":  ("round", "thick", (246, 204, 64), "square", "", "grin", ""),
    "ember":  ("red", "angry", (255, 214, 64), "pointed", "", "smirk", "scar"),
}

JAW_SHAPES = {
    "square": [(-2, 12.5), (10.5, 10.5), (16.5, 3.0), (17.5, -1.0), (14.5, -3.2), (13.5, -10.5), (4.5, -14.0), (-4.5, -7.5)],
    "pointed": [(-2, 12.5), (10.5, 10.5), (16.0, 3.0), (16.8, -1.0), (14.0, -3.2), (12.4, -9.4), (7.6, -15.2), (-3.5, -8.4)],
    "round": [(-2, 12.5), (10.5, 10.5), (16.5, 3.0), (17.2, -1.0), (15.0, -4.0), (13.8, -9.4), (6.0, -13.6), (-4.5, -7.0)],
    "heavy": [(-2, 12.5), (10.5, 10.5), (17.0, 3.0), (18.2, -1.0), (15.6, -3.2), (15.2, -11.6), (4.0, -15.6), (-5.6, -8.2)],
}

# Hand and footwear styles for at-a-glance identity.
HAND_STYLE = {
    "kofi": "boxing", "cinder": "fingerless", "akira": "fingerless", "suri": "wrap", "luana": "wrap",
    "tariq": "wrap", "bianca": "silk", "celine": "silk", "nox": "leather", "vale": "leather", "ember": "leather",
}
SHOE_STYLE = {
    "cinder": "sneaker", "rafa": "sneaker", "akira": "sneaker", "kofi": "sneaker",
    "vale": "boot", "amadou": "boot", "olga": "boot", "atlas": "boot", "ember": "boot",
    "mateo": "tall", "celine": "heel", "bianca": "heel", "mei": "tabi", "nox": "dress", "tariq": "dress",
    "ayu": "boot", "jin": "sneaker",
}


# ------------------------------------------------------------------ geometry
def d(angle):
    a = math.radians(angle)
    return (math.sin(a), -math.cos(a))


def add(p, v, s=1.0):
    return (p[0] + v[0] * s, p[1] + v[1] * s)


class Figure:
    """Articulated skeleton in local space: origin at feet, +y up, +x forward."""

    def __init__(self, ch, pose):
        p = pose
        spread, mass, leg, torso, reach, boot = BODY[ch]
        build = BUILD[ch]
        height = build[0]
        leg *= height
        torso *= height
        reach *= 0.5 + 0.5 * height
        spread *= build[2]
        self.build = build
        lean = p.get("lean", 0)
        crouch = p.get("crouch", 0)
        twist = float(p.get("twist", 0.0))
        coil = min(0.32, max(0.0, (crouch - 20.0) * 0.008))
        eff_torso = torso * (1.0 - coil)
        self.hip = (p.get("hipx", 0), (104 - crouch) * leg)
        spine = (math.sin(math.radians(lean)), math.cos(math.radians(lean)))
        self.waist = add(self.hip, spine, 16 * eff_torso)
        self.chest = add(self.hip, spine, 44 * eff_torso)
        self.shoulder = add(self.chest, spine, 8 * (1.0 - coil * 0.5))
        self.neck = add(self.shoulder, spine, 7)
        self.head = add(self.neck, spine, 14 * torso)
        self.mass = mass
        self.boot = boot
        self.twist = twist

        eff_spread = spread * (1.0 - abs(twist) * 0.25)
        arms = p["arms"]
        self.joints = {}
        for side, sign in (("back", -1), ("front", 1)):
            upper, bend, _ = arms[side]
            sh_x = self.shoulder[0] + sign * eff_spread + twist * 4.5 * sign
            sh_y = self.shoulder[1] - 2 - sign * 3
            sh = (sh_x, sh_y)
            e = add(sh, d(90 + upper), 27 * reach)
            w = add(e, d(90 + upper + bend), 25 * reach)
            self.joints[side + "arm"] = (sh, e, w)
        legs = p["legs"]
        for side, sign in (("back", -1), ("front", 1)):
            thigh, bend, _ = legs[side]
            hp = (self.hip[0] + sign * (5.5 + spread / 4.2), self.hip[1] + 2)
            k = add(hp, d(-thigh), 45 * leg)
            a = add(k, d(-thigh - bend), 43 * leg)
            self.joints[side + "leg"] = (hp, k, a)


# ------------------------------------------------------------------- raster
def blank():
    return [[0.0, 0.0, 0.0, 0.0] for _ in range(CELL_W * CELL_H)]


def capsule(buf, a, b, r0, r1, colour, shade=True, depth=1.0, rim_col=None):
    """Rasterise a tapered capsule with crisp 5-tone directional cel shading & rim light."""
    rmax = r0 if r0 > r1 else r1
    ax, ay = a
    bx, by = b
    x0 = max(3, int((ax if ax < bx else bx) - rmax - 2))
    x1 = min(CELL_W - 4, int((ax if ax > bx else bx) + rmax + 2))
    y0 = max(3, int((ay if ay < by else by) - rmax - 2))
    y1 = min(CELL_H - 4, int((ay if ay > by else by) + rmax + 2))
    dx, dy = bx - ax, by - ay
    seg2 = dx * dx + dy * dy or 1e-6
    inv_seg2 = 1.0 / seg2
    dr = r1 - r0
    lx, ly = LIGHT
    c0, c1, c2 = colour
    mults = MULT
    sqrt = math.sqrt
    has_rim = shade and rim_col is not None and depth >= 0.9
    if has_rim:
        rc0, rc1, rc2 = rim_col
    for y in range(y0, y1 + 1):
        row = y * CELL_W
        py = y - ay
        for x in range(x0, x1 + 1):
            t = ((x - ax) * dx + py * dy) * inv_seg2
            if t < 0.0:
                t = 0.0
            elif t > 1.0:
                t = 1.0
            cx = ax + dx * t
            cy = ay + dy * t
            r = r0 + dr * t
            vx = x - cx
            vy = y - cy
            d2 = vx * vx + vy * vy
            if d2 > r * r:
                continue
            dist = sqrt(d2)
            if dist < 0.0001:
                nx, ny = -dy, dx
                nlen = sqrt(nx * nx + ny * ny) or 1.0
                nx /= nlen
                ny /= nlen
            else:
                inv_d = 1.0 / dist
                nx = vx * inv_d
                ny = vy * inv_d
            if shade:
                dot = nx * lx + ny * ly
                tone = int((dot + 1.0) * 2.15)
                if tone < 0:
                    tone = 0
                elif tone > 4:
                    tone = 4
                m = mults[tone] * depth
            else:
                dot = 0.0
                m = depth
            rcol = c0 * m
            gcol = c1 * m
            bcol = c2 * m
            if has_rim and dist > r * 0.78 and dot < -0.24:
                rcol = rcol * 0.72 + rc0 * 0.28
                gcol = gcol * 0.72 + rc1 * 0.28
                bcol = bcol * 0.72 + rc2 * 0.28
            elif shade and dist > r * 0.89:
                rcol *= 0.90
                gcol *= 0.90
                bcol *= 0.90
            if rcol > 255.0:
                rcol = 255.0
            elif rcol < 0.0:
                rcol = 0.0
            if gcol > 255.0:
                gcol = 255.0
            elif gcol < 0.0:
                gcol = 0.0
            if bcol > 255.0:
                bcol = 255.0
            elif bcol < 0.0:
                bcol = 0.0
            buf[row + x] = [rcol, gcol, bcol, 1.0]


def disk(buf, c, r, colour, depth=1.0, shade=True, rim_col=None):
    capsule(buf, (c[0], c[1] - 0.5), (c[0], c[1] + 0.5), r, r, colour, shade, depth, rim_col)


def shaded_polygon(buf, points, colour, hi_col=None, dark_col=None, depth=1.0):
    """Fill a polygon with directional 4-tone cel shading instead of flat color."""
    if len(points) < 3:
        return
    edges = list(zip(points, points[1:] + points[:1]))
    edges = [(a, b) if a[1] < b[1] else (b, a) for a, b in edges]
    min_y = min(y for _, y in points)
    max_y = max(y for _, y in points)
    min_x = min(x for x, _ in points)
    max_x = max(x for x, _ in points)
    cx = (min_x + max_x) * 0.5
    cy = (min_y + max_y) * 0.5
    span = max(8.0, (max_x - min_x + max_y - min_y) * 0.45)
    inv_span = 1.0 / span
    lx, ly = LIGHT
    base_px = [min(255.0, colour[0] * depth), min(255.0, colour[1] * depth), min(255.0, colour[2] * depth), 1.0]
    hi = hi_col if hi_col is not None else _scale_rgb(colour, 1.18, 16)
    spec = _scale_rgb(hi, 1.12, 18)
    dk = dark_col if dark_col is not None else _scale_rgb(colour, 0.64)
    spec_px = [min(255.0, spec[0] * depth), min(255.0, spec[1] * depth), min(255.0, spec[2] * depth), 1.0]
    hi_px = [min(255.0, hi[0] * depth), min(255.0, hi[1] * depth), min(255.0, hi[2] * depth), 1.0]
    dk_px = [min(255.0, dk[0] * depth), min(255.0, dk[1] * depth), min(255.0, dk[2] * depth), 1.0]
    first_row = max(3, math.ceil(min_y))
    last_row = min(CELL_H - 4, math.floor(max_y))
    for y in range(first_row, last_row + 1):
        crossings = sorted(ax + (y - ay) * (bx - ax) / (by - ay)
                           for (ax, ay), (bx, by) in edges if ay <= y < by)
        dy_l = (y - cy) * ly * inv_span
        row = y * CELL_W
        for left, right in zip(crossings[::2], crossings[1::2]):
            lx0 = max(3, math.ceil(left))
            rx1 = min(CELL_W - 4, math.floor(right))
            for x in range(lx0, rx1 + 1):
                dot = (x - cx) * lx * inv_span + dy_l
                if dot > 0.42:
                    buf[row + x] = spec_px
                elif dot > 0.14:
                    buf[row + x] = hi_px
                elif dot < -0.24:
                    buf[row + x] = dk_px
                else:
                    buf[row + x] = base_px


def outline(buf, colour=(16, 15, 24), width=2):
    mask = [
        sum(1 << column for column, pixel in enumerate(buf[start:start + CELL_W]) if pixel[3] > 0.5)
        for start in range(0, len(buf), CELL_W)
    ]
    grow = mask[:]
    cell_mask = (1 << CELL_W) - 1
    for _ in range(width):
        above, below = [0, *grow[:-1]], [*grow[1:], 0]
        grow = [
            (row | (row << 1) | (row >> 1) | previous | following) & cell_mask
            for row, previous, following in zip(grow, above, below)
        ]
    ink = [*colour, 1.0]
    for y, (expanded, original) in enumerate(zip(grow, mask)):
        ring = expanded ^ original
        while ring:
            edge = ring & -ring
            buf[y * CELL_W + edge.bit_length() - 1] = ink
            ring ^= edge


def to_image(buf):
    return [(int(p[0]), int(p[1]), int(p[2]), 255 if p[3] > 0.5 else 0) for p in buf]


# ------------------------------------------------------------- figure drawing
def draw_figure(pose, palette, ch):
    fig = Figure(ch, pose)
    buf = blank()
    mass = fig.mass
    center_x = CELL_W / 2 + pose.get("xoff", 0)
    lift = pose.get("yoff", 0)
    outfit = LOOKS[ch][4] if ch in LOOKS else ch
    hair_style = LOOKS[ch][5] if ch in LOOKS else ch
    expr = pose.get("expr", "calm")
    wind = max(-14.0, min(26.0, -pose.get("hipx", 0) * 0.5 + pose.get("lean", 0) * 0.35 + pose.get("pitch", 0) * 0.28))

    rot_deg = pose.get("roll_angle", 0) + pose.get("pitch", 0)
    rotation = math.radians(-rot_deg)
    cos_r, sin_r = math.cos(rotation), math.sin(rotation)

    def _rot(point):
        if rotation:
            x, y = point[0] - fig.hip[0], point[1] - fig.hip[1]
            return fig.hip[0] + x * cos_r - y * sin_r, fig.hip[1] + x * sin_r + y * cos_r
        return point

    # Pre-check rig bounding extremes so dynamic pitches/yoffs/tall hair/handstands never clip tile edges.
    check_pts = [fig.head, fig.chest, fig.hip]
    for side in ("front", "back"):
        check_pts.extend(fig.joints[side + "arm"])
        check_pts.extend(fig.joints[side + "leg"])
    rot_pts = [_rot(pt) for pt in check_pts]
    head_r = _rot(fig.head)
    tall_pad = 36.0 if ch in ("rafa", "mateo", "nox") else 28.0
    min_leg_dy = min(min(j[1][1], j[2][1]) for side in ("front", "back") for j in [fig.joints[side + "leg"]]) - fig.hip[1]
    nox_hem = max(-56 + 49 * pose.get("floor", 0), min_leg_dy - 1)
    min_py = min(min(pt[1] for pt in rot_pts) - 18 * max(fig.boot, mass), head_r[1] - tall_pad)
    max_py = max(max(pt[1] for pt in rot_pts) + 28 * mass, head_r[1] + tall_pad)
    if ch == "nox":
        min_py = min(min_py, fig.hip[1] + nox_hem - 4)
    elif ch in ("ayu", "mei") or outfit == "sash":
        min_py = min(min_py, max(fig.chest[1] - 32 * mass, fig.hip[1] + min_leg_dy))

    if pose.get("roll_angle", 0):
        sprite_origin_y = CELL_H / 2 + fig.hip[1]
    else:
        sprite_origin_y = min(FEET_Y - lift, CELL_H - 9 + min_py)
    if sprite_origin_y - max_py < 8:
        sprite_origin_y = max_py + 8

    min_px = min(min(pt[0] for pt in rot_pts) - 24 * mass, head_r[0] - 42.0)
    max_px = max(max(pt[0] for pt in rot_pts) + 24 * mass, head_r[0] + 28.0)
    if center_x + min_px < 10:
        center_x = 10 - min_px
    elif center_x + max_px > CELL_W - 10:
        center_x = CELL_W - 10 - max_px

    rim_rgb = _scale_rgb(palette["accent"], 1.12, 34)

    def project(point):
        pt = _rot(point)
        return center_x + pt[0], sprite_origin_y - pt[1]

    def stroke(a, b, r0, r1, color, depth=1.0, shade=True):
        capsule(buf, project(a), project(b), r0, r1, palette[color], shade, depth, rim_rgb if (shade and depth >= 0.9) else None)

    def panel(origin, points, color, hi=None, dk=None, depth=1.0):
        hi_c = palette[hi] if hi else None
        dk_c = palette[dk] if dk else None
        shaded_polygon(buf, [project(add(origin, point)) for point in points], palette[color], hi_c, dk_c, depth)

    def arm(side, depth):
        sh, elbow, wrist = fig.joints[side + "arm"]
        radius = 7.8 * mass * fig.build[7]
        long_sleeve = ch in ("nox", "bianca", "celine", "jin", "akira", "ren", "olga")
        short_sleeve = ch in ("cinder", "mei", "ayu", "mateo") or outfit in ("sash", "stripe")
        if ch in ("cinder", "kofi", "rafa", "suri", "dae", "amadou", "tariq", "luana"):
            long_sleeve = False
            short_sleeve = ch in ("cinder", "luana")
        sleeve = "top" if (long_sleeve or short_sleeve) else "skin"
        forearm_col = "top" if ch in ("nox", "bianca", "celine", "olga") else ("top_hi" if ch == "jin" else "skin")
        bicep_mid = add(sh, (elbow[0] - sh[0], elbow[1] - sh[1]), 0.45)
        cuff = add(elbow, (wrist[0] - elbow[0], wrist[1] - elbow[1]), 0.62)
        # Deltoid shoulder cap + sculpted bicep + forearm taper + muscle crease.
        disk(buf, project(sh), radius * 1.24, palette["top_hi"] if ch in ("atlas", "bianca") else palette[sleeve], depth, True, rim_rgb if depth >= 0.9 else None)
        stroke(sh, bicep_mid, radius * 1.22, radius * 1.12, sleeve, depth)
        stroke(bicep_mid, elbow, radius * 1.10, radius * 0.88, sleeve, depth)
        stroke(elbow, wrist, radius * 0.94, radius * 0.64, forearm_col, depth)
        # Subtle elbow crease / deltoid cut for KOF XIII pixel readability.
        if depth >= 0.9:
            stroke(add(bicep_mid, (-2, -1)), add(elbow, (-1, 1)), 1.2, 0.9, "skin_dark" if sleeve == "skin" else "top_dark", depth, False)
        # Wrist wrap / cuff + articulated hand/fist.
        glove_col = "accent" if (ch == "amadou" and side == "front") else "glove"
        stroke(cuff, wrist, radius * 0.78, radius * 0.86, glove_col, depth)
        vx, vy = wrist[0] - elbow[0], wrist[1] - elbow[1]
        vlen = math.hypot(vx, vy) or 1.0
        ux, uy = vx / vlen, vy / vlen
        nx, ny = -uy, ux
        hand_tip = (wrist[0] + ux * (6.5 * mass), wrist[1] + uy * (6.5 * mass))
        if ch in OPEN_PALM_FIGHTERS:
            stroke(wrist, hand_tip, radius * 0.72, radius * 0.46, "skin" if ch != "amadou" else glove_col, depth)
            thumb = (wrist[0] + ux * 3.5 + nx * 4.5, wrist[1] + uy * 3.5 + ny * 4.5)
            stroke(wrist, thumb, radius * 0.36, radius * 0.28, "skin" if ch != "amadou" else glove_col, depth)
        else:
            hand_style = HAND_STYLE.get(ch, "")
            fist_r = radius * (1.06 if outfit == "vest" else 0.92) * (1.30 if hand_style == "boxing" else 1.0)
            fist_c = add(wrist, (ux * 3.2, uy * 3.2))
            disk(buf, project(fist_c), fist_r, palette[glove_col], depth, True, rim_rgb if depth >= 0.9 else None)
            knuckle = add(wrist, (ux * 6.0 + nx * 2.2, uy * 6.0 + ny * 2.2))
            if depth >= 0.9:
                if hand_style == "boxing":
                    stroke(add(wrist, (-ux * 2.0, -uy * 2.0)), add(wrist, (ux * 0.5, uy * 0.5)), radius * 0.92, radius * 0.92, "trim", depth, False)
                elif hand_style == "fingerless":
                    for fo in (-2.2, 0.0, 2.2):
                        disk(buf, project(add(wrist, (ux * 6.8 + nx * fo, uy * 6.8 + ny * fo))), radius * 0.26, palette["skin"], depth, shade=False)
                elif hand_style == "wrap":
                    stroke(add(wrist, (ux * 1.0 + nx * 3.0, uy * 1.0 + ny * 3.0)), add(wrist, (ux * 4.5 - nx * 3.0, uy * 4.5 - ny * 3.0)), 0.9, 0.9, "trim", depth, False)
                elif hand_style == "silk":
                    disk(buf, project(add(wrist, (-ux * 1.5, -uy * 1.5))), radius * 0.70, palette["trim"], depth, shade=False)
                if hand_style != "boxing":
                    for fo in (-1.4, 1.4):
                        stroke(add(wrist, (ux * 4.6 + nx * fo, uy * 4.6 + ny * fo)), add(wrist, (ux * 7.0 + nx * fo, uy * 7.0 + ny * fo)), 0.55, 0.45, "top_dark" if glove_col != "glove" else "boot", depth, False)
            disk(buf, project(knuckle), radius * 0.36, palette["glove_hi"], depth, shade=False)

        if ch == "cinder":
            stripe = add(sh, (elbow[0] - sh[0], elbow[1] - sh[1]), 0.58)
            disk(buf, project(stripe), radius * 0.98, palette["trim"], depth)
        elif ch == "nox":
            disk(buf, project(cuff), radius * 0.84, palette["accent2"], depth)
        elif ch == "suri":
            # Muay Thai Pra Jiad arm ribbon + long taped hands
            armband = add(sh, (elbow[0] - sh[0], elbow[1] - sh[1]), 0.54)
            disk(buf, project(armband), radius * 0.98, palette["accent2"], depth)
            stroke(armband, add(armband, (-7 - wind * 0.4, -12)), 2.4, 1.2, "accent", depth, False)
            stroke(add(elbow, (wrist[0] - elbow[0], wrist[1] - elbow[1]), 0.30), wrist,
                   radius * 0.82, radius * 0.88, "glove", depth)
        elif ch == "amadou" and side == "front":
            # K'-inspired crimson fiery energy band on right glove
            disk(buf, project(cuff), radius * 0.92, palette["trim"], depth, shade=False)
        elif ch == "bianca":
            disk(buf, project(sh), radius * 1.28, palette["trim"], depth)
            disk(buf, project(cuff), radius * 0.84, palette["accent"], depth)
        elif ch == "olga":
            disk(buf, project(cuff), radius * 0.90, palette["trim"], depth)
        elif outfit in ("sash", "belt", "mask"):
            disk(buf, project(cuff), radius * 0.84, palette["trim"], depth)

    def leg(side, depth):
        hip, knee, ankle = fig.joints[side + "leg"]
        radius = 10.1 * mass * fig.build[7]
        bare_shin = ch in BAREFOOT_FIGHTERS and ch in ("suri", "dae", "amadou")
        thigh_mid = add(hip, (knee[0] - hip[0], knee[1] - hip[1]), 0.52)
        calf_mid = add(knee, (ankle[0] - knee[0], ankle[1] - knee[1]), 0.38)
        if ch in MUAY_SHORTS_FIGHTERS:
            # Flared Muay Thai / boxing trunks on thigh with gold hem trim + sculpted shin/calf!
            stroke(hip, thigh_mid, radius * 1.38, radius * 1.28, "pants", depth)
            stroke(thigh_mid, knee, radius * 1.02, radius * 0.80, "skin" if ch == "suri" else "pants", depth)
            if ch == "suri":
                stroke(add(thigh_mid, (-6, -2)), add(thigh_mid, (7, -2)), 2.2, 2.0, "accent", depth, False)
            disk(buf, project(knee), radius * 0.62, palette["skin_hi"] if ch == "suri" else palette["pants_hi"], depth)
            shin_col = "skin" if ch == "suri" else "pants"
            stroke(knee, calf_mid, radius * 0.82, radius * 0.90, shin_col, depth)
            stroke(calf_mid, ankle, radius * 0.88, radius * 0.62, shin_col, depth)
            if depth >= 0.9 and ch == "suri":
                stroke(add(knee, (-2, -4)), add(calf_mid, (-1, 2)), 1.3, 1.0, "skin_dark", depth, False)
        elif ch in WIDE_PANTS_FIGHTERS:
            # Wide flared martial-arts dobok / gi / abadá pants!
            stroke(hip, thigh_mid, radius * 1.40, radius * 1.28, "pants", depth)
            stroke(thigh_mid, knee, radius * 1.26, radius * 1.04, "pants", depth)
            stroke(knee, calf_mid, radius * 1.12, radius * 1.18, "pants", depth)
            stroke(calf_mid, ankle, radius * 1.16, radius * 0.96, "pants", depth)
            # Crisp cloth fold crease down the wide trouser leg
            if depth >= 0.9:
                stroke(add(hip, (-2, -4)), add(knee, (-2, 2)), 1.5, 1.1, "pants_dark", depth, False)
                stroke(add(knee, (3, -2)), add(ankle, (3, 4)), 1.4, 1.0, "pants_hi", depth, False)
        else:
            stroke(hip, thigh_mid, radius * 1.26, radius * 1.06, "pants", depth)
            stroke(thigh_mid, knee, radius * 1.04, radius * 0.78, "pants", depth)
            disk(buf, project(knee), radius * 0.64, palette["boot_hi"] if (ch == "atlas" or outfit == "pad") else palette["pants_hi"], depth)
            shin_col = "skin" if bare_shin else "pants"
            stroke(knee, calf_mid, radius * 0.82, radius * 0.90, shin_col, depth)
            stroke(calf_mid, ankle, radius * 0.88, radius * 0.60, shin_col, depth)
            if depth >= 0.9 and not bare_shin:
                stroke(add(knee, (-2, -3)), add(ankle, (-1, 4)), 1.3, 1.0, "pants_dark", depth, False)
        if ch in ("vale", "cinder", "celine", "mateo") or outfit in ("stripe", "vest", "mask"):
            stripe = "accent2" if ch == "vale" else ("top_dark" if ch == "cinder" else "trim")
            stroke(add(hip, (-3, -8)), add(knee, (-3, 2)), 2.6, 1.5, stripe, depth, False)
        if ch == "ayu":
            # Iconic Iori-style crimson knee strap ribbon
            stroke(add(knee, (-6, 1)), add(knee, (6, 1)), 2.6, 2.4, "accent2", depth, False)
            stroke(add(knee, (-5, 0)), add(knee, (-13 - wind * 0.25, -8)), 2.0, 1.1, "accent2", depth, False)
        boot = fig.boot
        if ch in BAREFOOT_FIGHTERS and ch != "jin":
            # Sculpted ankle wrap + bare foot instep.
            stroke(add(ankle, (0, 9 * boot)), add(ankle, (0, 1)), radius * 0.68, radius * 0.64, "glove", depth)
            stroke(add(ankle, (-4 * boot, -3)), add(ankle, (12 * boot, -4)), 5.0 * boot, 3.8 * boot, "skin", depth)
            stroke(add(ankle, (-4 * boot, -6)), add(ankle, (11 * boot, -6)), 1.6, 1.2, "skin_dark", depth, False)
        else:
            shoe = SHOE_STYLE.get(ch, "")
            boot_col = "accent2" if ch == "mateo" else ("trim" if ch == "celine" else ("glove" if ch == "jin" else "boot"))
            if shoe == "tabi":
                boot_col = "trim"
            shaft = {"boot": 17, "tall": 26, "heel": 15}.get(shoe, 12)
            sole_w = 0.82 if shoe in ("heel", "tabi") else (1.08 if shoe == "boot" else 1.0)
            stroke(add(ankle, (0, shaft * boot)), ankle, radius * 0.64, radius * 0.74 * sole_w, boot_col, depth)
            stroke(add(ankle, (-6 * boot, -3)), add(ankle, (14 * boot * sole_w, -3)), 5.8 * boot * sole_w, 4.4 * boot * sole_w, boot_col, depth)
            disk(buf, project(add(ankle, (12 * boot * sole_w, -2))), 3.4 * boot * sole_w, palette["boot_hi"], depth)
            stroke(add(ankle, (-6 * boot, -7)), add(ankle, (15 * boot * sole_w, -7)), 1.9, 1.5, "trim" if ch in ("mateo", "cinder", "bianca") else "boot_hi", depth, False)
            if depth >= 0.9:
                if shoe == "sneaker":
                    stroke(add(ankle, (-6 * boot, -8.2)), add(ankle, (15 * boot, -8.2)), 1.6, 1.6, "trim", depth, False)
                    disk(buf, project(add(ankle, (6 * boot, 1))), 1.4, palette["accent"], depth, shade=False)
                elif shoe == "heel":
                    stroke(add(ankle, (-5 * boot, -4)), add(ankle, (-5.5 * boot, -9)), 1.4, 1.0, "boot", depth, False)
                elif shoe == "tabi":
                    stroke(add(ankle, (8 * boot, -2)), add(ankle, (12 * boot, -6)), 0.7, 0.6, "top_dark", depth, False)
                elif shoe in ("boot", "tall"):
                    stroke(add(ankle, (-3, shaft * boot * 0.85)), add(ankle, (5, shaft * boot * 0.85)), 1.6, 1.6, "boot_hi" if shoe == "boot" else "trim", depth, False)
                elif shoe == "dress":
                    disk(buf, project(add(ankle, (11 * boot, -1))), 1.6, (236, 236, 246), depth, shade=False)

    arm("back", 0.68)
    leg("back", 0.72)

    # Sculpted pelvis / martial shorts bridge so legs connect solidly to torso.
    hip, waist, chest, head = fig.hip, fig.waist, fig.chest, fig.head
    hw = fig.build[4]
    panel(hip, [(-13 * mass * hw, 8), (13 * mass * hw, 8), (15 * mass * hw, -9), (4 * mass * hw, -14), (-14 * mass * hw, -10)],
          "pants", "pants_hi", "pants_dark")

    leg("front", 1.0)

    if ch == "nox":
        floor = pose.get("floor", 0)
        coat_wind = 17 + max(0, pose.get("lean", 0)) * 0.63 + wind * 0.45 + 26 * floor
        hem = nox_hem
        panel(hip, [(13, 22), (18, -3), (-coat_wind + 13, hem + 7), (-coat_wind, hem),
                    (-coat_wind - 14, hem + 13), (-16, 13)], "top_dark", "top", "boot")
        panel(hip, [(13, 4), (-coat_wind + 13, hem + 7), (-coat_wind, hem), (-7, -3)], "accent2", "trim", "top_dark")
    elif ch == "ayu":
        # Iori-style fluttering back jacket tail (never hangs below knee/foot floor in crouch)
        tail_w = 15 + wind * 0.48
        tail_hem = max(-22, min_leg_dy + 4)
        panel(hip, [(-4, 14), (8, 4), (-tail_w + 6, tail_hem), (-tail_w - 8, tail_hem + 4), (-14, 10)], "top_dark", "top", "boot")
        stroke(add(hip, (-6, -2)), add(hip, (-tail_w - 4, tail_hem + 4)), 2.2, 1.2, "accent", shade=False)
    elif ch == "mei":
        # Mai-style long flowing crimson obi sash tails behind waist
        obi_w = 18 + wind * 0.55
        panel(hip, [(-6, 8), (6, 2), (-obi_w + 2, -26), (-obi_w - 10, -20)], "top", "top_hi", "top_dark")
        stroke(add(hip, (-5, 2)), add(hip, (-obi_w - 6, -22)), 2.4, 1.4, "trim", shade=False)
    elif ch == "mateo":
        # Tizoc / Lucha Libre billowing shoulder cape
        cape_w = 22 + wind * 0.55
        panel(chest, [(-10, 12), (4, 8), (-cape_w + 4, -28), (-cape_w - 10, -20), (-16, 4)], "accent2", "trim", "top_dark")
    elif ch == "ember":
        # Final Boss: burning crimson-gold imperial cape
        cape_w = 24 + wind * 0.65
        cape_hem = max(-42, min_leg_dy + 6)
        panel(chest, [(-12, 16), (6, 12), (-cape_w + 6, cape_hem), (-cape_w - 12, cape_hem + 8), (-18, 6)], "top_dark", "top", "boot")
        stroke(add(chest, (-10, 10)), add(chest, (-cape_w - 10, cape_hem + 8)), 2.8, 1.8, "accent", shade=False)
        stroke(add(chest, (-8, 2)), add(chest, (-cape_w + 4, cape_hem + 2)), 2.4, 1.4, "accent2", shade=False)

    # 2-segment tapered athletic torso (waist + chest) with anatomy/cloth creases.
    torso_col = "skin" if ch in ("suri", "dae") else "top"
    torso_hi = "skin_hi" if torso_col == "skin" else "top_hi"
    torso_dk = "skin_dark" if torso_col == "skin" else "top_dark"
    _bh, _bhead, b_sh, b_waist, b_hip, b_bust, b_belly, _bl = fig.build
    stroke(hip, waist, 12.6 * mass * (0.5 * b_hip + 0.5 * b_waist), 13.8 * mass * b_waist, torso_col)
    stroke(waist, chest, 13.8 * mass * b_waist, 18.2 * mass * (0.55 + 0.45 * b_sh), torso_col)
    panel(chest, [(-14 * mass, 10), (11 * mass, 6), (7 * mass, -22), (-10 * mass, -18)],
          torso_col, torso_hi, torso_dk)
    # v1.2 body identity: belly mass and feminine chest volume, drawn before costume details.
    if b_belly > 0.05:
        belly_c = add(waist, (5.0 * mass, -1.0))
        disk(buf, project(belly_c), (9.0 + 11.0 * b_belly) * mass, palette[torso_col], 1.0, True, rim_rgb)
        disk(buf, project(add(belly_c, (4.0 * mass, -2.0))), 1.3, palette[torso_dk], shade=False)
    if b_bust > 0.05:
        bust_c = add(chest, (7.5 * mass, -3.0))
        disk(buf, project(bust_c), (4.5 + 4.2 * b_bust) * mass, palette[torso_col], 1.0, True, rim_rgb)
        stroke(add(bust_c, (-3.0 * mass, -(4.0 + 3.2 * b_bust) * mass)), add(bust_c, (3.5 * mass, -(3.6 + 3.0 * b_bust) * mass)), 1.1, 0.8, torso_dk, shade=False)
    if torso_col == "skin":
        # Sculpted pectoral ridge, serratus & abs linework
        stroke(add(chest, (-8 * mass, 3)), add(chest, (10 * mass, 2)), 2.2, 1.5, "skin_dark", shade=False)
        stroke(add(chest, (2 * mass, 8)), add(waist, (3 * mass, -4)), 1.4, 1.1, "skin_dark", shade=False)
        stroke(add(waist, (-5 * mass, 4)), add(waist, (7 * mass, 4)), 1.6, 1.2, "skin_dark", shade=False)
        stroke(add(waist, (-4 * mass, -2)), add(waist, (6 * mass, -2)), 1.4, 1.0, "skin_dark", shade=False)

    if ch == "cinder":
        # Terry Bogard: sleeveless red-orange vest open over white tee + star/stripe trim
        panel(chest, [(-4, 12), (10, 10), (8, -22), (-4, -20)], "trim", "trim", "skin_hi")
        panel(chest, [(-16, 12), (-3, 12), (-3, -22), (-14, -20)], "top", "top_hi", "top_dark")
        stroke(add(chest, (-3, 10)), add(hip, (-3, 2)), 2.0, 1.6, "top_dark", shade=False)
        stroke(add(hip, (-9, 5)), add(hip, (-9, -5)), 5.4, 5.6, "top_hi")
    elif ch == "vale":
        # Leona: tactical vest + shoulder harness + chest badge
        panel(chest, [(-20, 15), (9, 10), (6, -7), (-21, -12), (-30, -3)], "top_hi", "accent2", "top")
        stroke(add(chest, (-12, 11)), add(hip, (9, -4)), 2.8, 2.2, "boot", shade=False)
        stroke(add(chest, (6, -4)), add(hip, (5, 4)), 3.1, 2.2, "trim", shade=False)
    elif ch == "atlas":
        for side in (-1, 1):
            stroke(add(chest, (side * 15, 12)), add(hip, (side * 11, -2)), 5.5, 4.8, "accent")
            disk(buf, project(add(chest, (side * 15, 0))), 3.7, palette["trim"], shade=False)
    elif ch == "nox":
        # Rugal: high popped collar + crimson lining + gold military aiguillette
        panel(chest, [(-18, 6), (-25, 26), (-6, 19), (7, -27)], "accent2", "trim", "top_dark")
        stroke(add(chest, (-8, 10)), add(chest, (10, 4)), 2.6, 2.0, "trim", shade=False)
        stroke(add(chest, (11, 8)), add(hip, (4, 6)), 3.4, 1.3, "top_hi", shade=False)
    elif ch == "jin":
        # Kim: crisp white dobok with bold royal-blue V-neck collar & fluttering black belt
        stroke(add(chest, (-10 * mass, 12)), add(chest, (4 * mass, -6)), 4.6, 3.8, "trim")
        stroke(add(chest, (11 * mass, 11)), add(chest, (2 * mass, -6)), 4.2, 3.6, "trim")
        stroke(add(hip, (-13 * mass, -2)), add(hip, (13 * mass, -2)), 4.6, 4.0, "boot")
        stroke(add(hip, (-8 * mass, -3)), add(hip, (-18 * mass - wind * 0.5, -22)), 3.0, 2.0, "boot")
    elif ch == "mei":
        # Mai: crimson-and-white kunoichi tabard with golden chest trim & waist bow
        panel(chest, [(-10 * mass, 11), (12 * mass, 9), (9 * mass, -20), (-8 * mass, -18)], "top", "top_hi", "top_dark")
        stroke(add(chest, (-6 * mass, 11)), add(chest, (10 * mass, 9)), 3.4, 2.8, "trim", shade=False)
        stroke(add(hip, (-12 * mass, -1)), add(hip, (12 * mass, -1)), 5.2, 4.6, "trim")
        panel(hip, [(1 * mass, 0), (11 * mass, -2), (8 * mass, -24), (-2 * mass, -22)], "top", "top_hi", "top_dark")
    elif ch == "akira":
        # Kyo: high-collar jacket open over white tee + sun emblem
        panel(chest, [(-3 * mass, 12), (10 * mass, 10), (8 * mass, -20), (-3 * mass, -18)], "trim", "trim", "top_hi")
        panel(chest, [(-15 * mass, 12), (-10 * mass, 21), (-2 * mass, 16), (-4 * mass, -18), (-14 * mass, -16)], "top", "top_hi", "top_dark")
        stroke(add(hip, (-12 * mass, -1)), add(hip, (12 * mass, -1)), 4.2, 3.6, "boot")
        stroke(add(hip, (-8 * mass, -3)), add(hip, (-16 * mass - wind * 0.45, -18)), 2.8, 1.8, "boot")
    elif ch == "celine":
        # King: tailored crimson waistcoat + crisp white shirt V-front + magenta bow-tie!
        panel(chest, [(-5 * mass, 12), (9 * mass, 11), (6 * mass, -8), (-4 * mass, -8)], "trim", "trim", "top_hi")
        disk(buf, project(add(chest, (4 * mass, 8))), 3.4, palette["accent"], shade=False)
        stroke(add(chest, (-8 * mass, 10)), add(hip, (-5 * mass, -6)), 2.4, 2.0, "top_dark", shade=False)
        stroke(add(chest, (9 * mass, 8)), add(hip, (7 * mass, -6)), 2.2, 1.8, "top_dark", shade=False)
    elif ch == "bianca":
        # Chizuru/Elisabeth: regal aristocratic shoulder mantle + gold double-breasted buttons
        panel(chest, [(-18 * mass, 13), (15 * mass, 11), (11 * mass, -4), (-16 * mass, -2)], "trim", "trim", "top")
        stroke(add(chest, (-12 * mass, -2)), add(chest, (12 * mass, -2)), 2.6, 2.4, "accent", shade=False)
        for by in (-8, -15):
            disk(buf, project(add(chest, (5 * mass, by))), 2.1, palette["accent"], shade=False)
    elif ch == "rafa":
        # Benimaru: sleek electric tank top + bold golden diagonal lightning strap
        panel(chest, [(-12 * mass, 11), (10 * mass, 10), (8 * mass, -18), (-10 * mass, -16)], "top", "top_hi", "top_dark")
        stroke(add(chest, (-12 * mass, 10)), add(hip, (11 * mass, -4)), 3.6, 2.8, "accent2", shade=False)
        stroke(add(chest, (-10 * mass, 11)), add(chest, (10 * mass, 10)), 2.4, 2.0, "trim", shade=False)
    elif ch == "amadou":
        # K' × Maxima: massive popped-collar open cyber-leather jacket over sculpted dark chest
        panel(chest, [(-18 * mass, 10), (-22 * mass, 24), (-8 * mass, 18), (-6 * mass, -20), (-16 * mass, -18)], "boot", "top_hi", "boot")
        panel(chest, [(-4 * mass, 10), (12 * mass, 8), (10 * mass, -18), (-4 * mass, -16)], "skin", "skin_hi", "skin_dark")
        stroke(add(chest, (-7 * mass, 10)), add(hip, (-5 * mass, -8)), 2.8, 2.4, "accent", shade=False)
        stroke(add(hip, (-14 * mass, 0)), add(hip, (14 * mass, 0)), 5.8, 5.2, "accent2")
    elif ch == "olga":
        # Shermie/Mary: cropped crimson biker/sambo jacket + high white fur collar
        panel(chest, [(-16 * mass, 12), (14 * mass, 11), (11 * mass, 5), (-14 * mass, 5)], "trim", "trim", "top_hi")
        stroke(add(chest, (-10 * mass, 6)), add(hip, (-6 * mass, -2)), 3.0, 2.4, "top_hi", shade=False)
        stroke(add(hip, (-13 * mass, 0)), add(hip, (13 * mass, 0)), 5.6, 5.0, "accent2")
    elif ch == "tariq":
        # Billy Kane: studded desert vest + crimson waist sash
        panel(chest, [(-15 * mass, 11), (13 * mass, 10), (10 * mass, -18), (-12 * mass, -16)], "top", "top_hi", "top_dark")
        stroke(add(chest, (-12 * mass, 10)), add(chest, (11 * mass, 9)), 2.8, 2.4, "accent", shade=False)
        stroke(add(hip, (-13 * mass, -1)), add(hip, (13 * mass, -1)), 5.2, 4.6, "accent2")
        stroke(add(hip, (-11 * mass, -2)), add(hip, (-20 * mass - wind * 0.5, -18)), 3.2, 1.8, "accent2")
    elif ch == "ember":
        # Final Boss: dark crimson gilded sovereign coat with molten-gold pauldrons & chest emblem
        panel(chest, [(-18 * mass, 14), (-22 * mass, 23), (-6 * mass, 18), (13 * mass, 10), (10 * mass, -22), (-14 * mass, -20)], "top", "top_hi", "top_dark")
        stroke(add(chest, (-14 * mass, 12)), add(chest, (12 * mass, 10)), 3.6, 3.0, "accent", shade=False)
        stroke(add(chest, (-8 * mass, 8)), add(hip, (6 * mass, -6)), 2.6, 2.0, "trim", shade=False)
        stroke(add(chest, (8 * mass, 8)), add(hip, (-6 * mass, -6)), 2.6, 2.0, "trim", shade=False)
        disk(buf, project(add(chest, (2 * mass, 2))), 4.2, palette["accent"], shade=False)
    elif outfit == "lapel":
        stroke(add(chest, (-10 * mass, 11)), add(hip, (8 * mass, 3)), 4.2, 3.2, "trim")
        stroke(add(chest, (10 * mass, 11)), add(hip, (-6 * mass, 3)), 3.4, 2.5, "top_hi")
        stroke(add(hip, (-10 * mass, -2)), add(hip, (-16 * mass - wind * 0.4, -16)), 2.8, 1.8, "boot")
    elif outfit == "sash":
        panel(chest, [(-15 * mass, 10), (-7 * mass, 13), (12 * mass, -24), (3 * mass, -27)], "accent2", "trim", "top_dark")
        stroke(add(hip, (-13 * mass, -1)), add(hip, (13 * mass, -1)), 4.6, 4.0, "trim")
        stroke(add(hip, (-11 * mass, -2)), add(hip, (-19 * mass - wind * 0.45, -18)), 3.2, 1.8, "accent2")
    elif outfit == "stripe":
        stroke(add(chest, (8 * mass, 10)), add(hip, (7 * mass, -2)), 3.6, 2.8, "accent2")
        stroke(add(chest, (-10 * mass, 8)), add(hip, (-9 * mass, -2)), 3.0, 2.4, "trim")
        stroke(add(hip, (-12 * mass, 0)), add(hip, (12 * mass, 0)), 4.4, 3.8, "accent2")
    elif outfit == "belt":
        # Chang/Dae heavy iron-studded waist belt
        stroke(add(hip, (-15 * mass, 1)), add(hip, (15 * mass, 1)), 6.6, 5.8, "accent2")
        for sx in (-9, 0, 9):
            disk(buf, project(add(hip, (sx * mass, 1))), 2.4, palette["trim"], shade=False)
        stroke(add(hip, (6 * mass, 2)), add(hip, (10 * mass - wind * 0.3, -17)), 3.6, 2.4, "trim")
    elif outfit == "wrap":
        stroke(add(chest, (-12 * mass, 8)), add(hip, (10 * mass, -4)), 3.4, 2.8, "accent")
        stroke(add(hip, (-13 * mass, 0)), add(hip, (13 * mass, 0)), 5.8, 5.2, "accent2")
    elif outfit == "vest":
        # Ralf (kofi): tactical olive flak vest + diagonal chest ammo strap
        panel(chest, [(-13 * mass, 11), (13 * mass, 11), (10 * mass, -20), (-10 * mass, -20)], "top", "top_hi", "top_dark")
        stroke(add(chest, (-11 * mass, 12)), add(hip, (10 * mass, -8)), 3.6, 3.0, "boot")
        stroke(add(chest, (-8 * mass, 12)), add(hip, (-6 * mass, -10)), 2.4, 2.0, "trim", shade=False)
        stroke(add(chest, (8 * mass, 12)), add(hip, (6 * mass, -10)), 2.4, 2.0, "trim", shade=False)
    elif outfit == "mask":
        stroke(add(chest, (-12 * mass, 11)), add(hip, (11 * mass, -8)), 3.6, 3.0, "accent2")
        stroke(add(chest, (12 * mass, 11)), add(hip, (-11 * mass, -8)), 3.6, 3.0, "trim")

    # Waist belt & buckle + neck with crisp under-chin shadow separation.
    stroke(add(hip, (-11.5 * mass, -3)), add(hip, (11.5 * mass, -3)), 3.9, 3.1, "boot")
    disk(buf, project(add(hip, (6 * mass, -3))), 3.1, palette["trim"], shade=False)
    stroke(fig.neck, add(head, (-1, -5)), 6.8, 6.4, "skin_dark")

    # High-clarity 6.6-head arcade 3/4 face: bright lit plane, crisp jawline, eyes & expression.
    head_size = (14.5 + mass * 0.95) * fig.build[1]
    face_kit = FACE[ch]
    disk(buf, project(add(head, (-2.5, 0.5))), head_size, palette["skin"], 1.0, True, rim_rgb)
    panel(head, JAW_SHAPES[face_kit[3]],
          "skin", "skin_hi", "skin")
    # Crisp bridge of nose & cheekbone highlight + under-jaw separation line.
    stroke(add(head, (10.5, 5.2)), add(head, (15.5, 0.2)), 2.2, 1.4, "skin_hi", shade=False)
    stroke(add(head, (1.5, -13.2)), add(head, (12.2, -10.2)), 1.6, 1.1, "skin_dark", shade=False)
    disk(buf, project(add(head, (-9.2, -0.5))), 3.5, palette["skin_dark"])

    # 20 bespoke KOF-inspired headgear & hair silhouettes (all strictly above eyebrow line y >= 9.0!).
    if ch == "cinder":
        # Terry Bogard: iconic red-orange peaked baseball cap + white front patch + trailing ponytail!
        panel(head, [(-17, 10), (-14, 21), (8, 21), (15, 11), (0, 10)], "top", "top_hi", "top_dark")
        panel(head, [(3, 12), (12, 12), (11, 18), (3, 18)], "trim", "trim", "top_hi")
        stroke(add(head, (6, 11.2)), add(head, (23, 11.4)), 2.8, 1.9, "top_dark", shade=False)
        stroke(add(head, (10, 12.2)), add(head, (22, 12.2)), 1.2, 0.9, "top_hi", shade=False)
        tail = [add(head, (-15, 8)), add(head, (-24 - wind * 0.35, 1)), add(head, (-32 - wind * 0.55, -7))]
        for a, b in zip(tail, tail[1:]):
            stroke(a, b, 4.4, 3.0, "accent")
    elif ch == "vale":
        # Leona: spiked teal-dark hair + long sweeping high combat ponytail
        panel(head, [(-17, 3), (-19, 13), (-8, 20), (6, 19), (15, 11), (1, 10), (-10, -2)], "hair", "hair_hi", "boot")
        stroke(add(head, (-15, 11)), add(head, (13, 10.5)), 2.4, 2.2, "accent2", shade=False)
        braid = [add(head, (-14, 11)), add(head, (-24 - wind * 0.3, 3)),
                 add(head, (-34 - wind * 0.5, -5)), add(head, (-41 - wind * 0.65, -14))]
        for a, b in zip(braid, braid[1:]):
            stroke(a, b, 5.0, 3.6, "hair")
            disk(buf, project(b), 2.8, palette["hair_hi"])
    elif ch == "atlas":
        # Daimon: broad forehead headband + full sculpted beard
        stroke(add(head, (-16, 11.0)), add(head, (14, 10.6)), 3.6, 3.2, "trim", shade=False)
        stroke(add(head, (-16, 10.5)), add(head, (-26 - wind * 0.4, 5)), 2.4, 1.4, "trim", shade=False)
        panel(head, [(-12, -3), (13, -4), (12, -15), (1, -22), (-10, -14)], "hair", "hair_hi", "boot")
        panel(head, [(-6, -8), (8, -6), (5, -16), (-2, -19)], "hair_hi", "trim", "hair")
    elif ch == "nox":
        # Rugal: slicked-back aristocratic silver-white boss hair with sharp side-swept spikes
        panel(head, [(-22, 10), (-10, 22), (10, 19), (22, 11), (7, 10), (-12, -4)], "hair", "hair_hi", "top_hi")
        stroke(add(head, (-18, 15)), add(head, (14, 13)), 2.6, 1.3, "hair_hi", shade=False)
    elif ch == "kofi":
        # Ralf: crimson/gold forehead bandana with twin long trailing tails
        panel(head, [(-16, 4), (-16, 13), (-5, 19), (7, 19), (13, 11), (0, 10), (-10, 0)], "hair", "hair_hi", "boot")
        stroke(add(head, (-16, 11.0)), add(head, (14, 10.6)), 3.8, 3.4, "accent", shade=False)
        stroke(add(head, (-16, 10.8)), add(head, (-30 - wind * 0.6, 4)), 2.8, 1.6, "accent", shade=False)
        stroke(add(head, (-16, 9.2)), add(head, (-27 - wind * 0.5, -4)), 2.4, 1.4, "trim", shade=False)
    elif ch == "suri":
        # Joe Higashi: spiked crown hair + Muay Thai sacred Mongkhon headband
        panel(head, [(-16, 5), (-18, 15), (-10, 23), (-2, 19), (5, 22), (13, 12), (0, 10), (-10, 1)], "hair", "hair_hi", "boot")
        stroke(add(head, (-16, 11.2)), add(head, (14, 10.8)), 3.4, 3.0, "accent2", shade=False)
        stroke(add(head, (-16, 11.0)), add(head, (-26 - wind * 0.45, 7)), 2.6, 1.4, "accent", shade=False)
    elif ch == "jin":
        # Kim Kaphwan: crisp clean swept martial crown with parted forehead gleam
        panel(head, [(-16, 3), (-18, 12), (-6, 19), (9, 19), (16, 11), (2, 10), (-10, -1)], "hair", "hair_hi", "boot")
        stroke(add(head, (-10, 14)), add(head, (11, 13)), 2.4, 1.3, "hair_hi", shade=False)
    elif ch == "mei":
        # Mai Shiranui: high kunoichi bun + ornate golden hairpin + twin flowing crimson ribbons!
        panel(head, [(-16, 3), (-17, 12), (-6, 19), (7, 19), (14, 11), (0, 10), (-10, -1)], "hair", "hair_hi", "boot")
        disk(buf, project(add(head, (-16, 14))), 7.6, palette["hair"])
        stroke(add(head, (-23, 19)), add(head, (-9, 10)), 1.9, 1.4, "accent", shade=False)
        stroke(add(head, (-16, 13)), add(head, (-31 - wind * 0.6, 5)), 3.0, 1.6, "top_hi", shade=False)
        stroke(add(head, (-16, 11)), add(head, (-28 - wind * 0.5, -5)), 2.6, 1.4, "trim", shade=False)
    elif ch == "akira":
        # Kyo Kusanagi: iconic white forehead headband + windswept spiky dark bangs
        panel(head, [(-17, 4), (-19, 14), (-8, 21), (3, 18), (11, 20), (16, 11), (1, 10), (-11, -2)], "hair", "hair_hi", "boot")
        stroke(add(head, (-16, 10.6)), add(head, (15, 10.2)), 3.4, 3.0, "trim", shade=False)
        stroke(add(head, (-16, 10.4)), add(head, (-28 - wind * 0.55, 4)), 2.6, 1.4, "trim", shade=False)
    elif ch == "ren":
        # Clark: tactical blue military cap with short forward visor & emblem
        panel(head, [(-16, 9), (-14, 20), (8, 20), (14, 11), (0, 10)], "top", "top_hi", "top_dark")
        stroke(add(head, (5, 11.0)), add(head, (21, 10.8)), 2.8, 2.0, "boot", shade=False)
        disk(buf, project(add(head, (7, 15))), 2.6, palette["trim"], shade=False)
    elif ch == "ayu":
        # Iori/Chris: dramatic asymmetric long side-swept hair + glowing accent streak
        panel(head, [(-20, 1), (-19, 12), (-7, 17.5), (8, 17), (18, 11), (3, 10), (-11, -7)], "hair", "hair_hi", "boot")
        stroke(add(head, (-14, 13.5)), add(head, (15, 11.2)), 2.4, 1.3, "accent", shade=False)
        stroke(add(head, (-16, 6)), add(head, (-26 - wind * 0.4, -7)), 4.0, 2.4, "hair")
    elif ch == "rafa":
        # Benimaru: ICONIC TALL VERTICAL SPIKY GOLDEN-BLUE LIGHTNING HAIR!
        panel(head, [(-15, 7), (-16, 26), (-8, 32), (-1, 27), (5, 31), (13, 24), (13, 11), (0, 10), (-10, 0)],
              "accent2", "trim", "hair")
        stroke(add(head, (-9, 12)), add(head, (-7, 29)), 2.2, 1.2, "trim", shade=False)
        stroke(add(head, (2, 12)), add(head, (4, 28)), 2.2, 1.2, "trim", shade=False)
    elif ch == "dae":
        # Chang/Colossus: shaved crown with rugged top-tuft & heavy jaw beard
        panel(head, [(-14, 6), (-14, 15), (-4, 18), (6, 17), (12, 11), (0, 10), (-9, 2)], "hair", "hair_hi", "boot")
        panel(head, [(-8, -5), (12, -6), (10, -16), (0, -19), (-8, -13)], "hair", "hair_hi", "boot")
    elif ch == "celine":
        # King: sharp stylish cropped auburn-crimson bob haircut
        panel(head, [(-17, 1), (-18, 13), (-6, 19), (9, 19), (16, 11), (2, 10), (-12, -5)], "hair", "hair_hi", "top_dark")
        stroke(add(head, (-12, 14)), add(head, (11, 12)), 2.4, 1.3, "hair_hi", shade=False)
    elif ch == "bianca":
        # Chizuru/Elisabeth: regal flowing silver-white cape-hair cascading down back!
        panel(head, [(-18, 8), (-8, 20), (10, 18), (19, 10), (6, 10), (-12, -4)], "hair", "hair_hi", "top")
        panel(head, [(-16, 10), (-10, -2), (-24 - wind * 0.4, -18), (-33 - wind * 0.55, -8)], "hair", "hair_hi", "top")
        stroke(add(head, (-10, 13)), add(head, (12, 12)), 2.4, 1.2, "trim", shade=False)
    elif ch == "luana":
        # Robert/Capoeira: voluminous curly crown + golden hairband
        for off in ((-15, 11), (-8, 18), (2, 18), (11, 12), (-18, 3), (-13, -4)):
            disk(buf, project(add(head, off)), 6.6, palette["hair"])
        stroke(add(head, (-15, 11.2)), add(head, (13, 10.8)), 2.8, 2.4, "accent", shade=False)
        disk(buf, project(add(head, (-4, 17))), 3.4, palette["hair_hi"], shade=False)
    elif ch == "amadou":
        # K' × Maxima: crisp cropped fade crown (plus sleek reflective K' shades drawn after eyes!)
        panel(head, [(-15, 5), (-16, 13), (-5, 19), (7, 19), (13, 11), (0, 10), (-10, 2)], "hair", "hair_hi", "boot")
        stroke(add(head, (-10, 14)), add(head, (9, 13)), 2.2, 1.2, "hair_hi", shade=False)
    elif ch == "tariq":
        # Billy Kane: iconic crimson-gold bandana head-wrap + sculpted beard
        panel(head, [(-16, 7), (-16, 18), (-4, 21), (9, 20), (14, 11), (0, 10), (-10, 3)], "accent2", "accent", "top_dark")
        stroke(add(head, (-16, 11.5)), add(head, (14, 11.0)), 2.8, 2.4, "accent", shade=False)
        stroke(add(head, (-16, 11.0)), add(head, (-28 - wind * 0.5, 4)), 2.6, 1.5, "accent2", shade=False)
        panel(head, [(-6, -7), (12, -7), (9, -16), (-2, -16)], "hair", "hair_hi", "boot")
    elif ch == "olga":
        # Shermie/Mary: full golden-brown hair + thick swinging high braid
        panel(head, [(-16, 3), (-17, 12), (-6, 19), (8, 19), (15, 11), (1, 10), (-10, -2)], "hair", "hair_hi", "boot")
        braid = [add(head, (-14, 9)), add(head, (-23 - wind * 0.35, 1)), add(head, (-32 - wind * 0.55, -8))]
        for a, b in zip(braid, braid[1:]):
            stroke(a, b, 4.8, 3.6, "hair")
            disk(buf, project(b), 2.6, palette["hair_hi"])
    elif ch == "ember":
        # Final Boss: flaming golden-crimson sovereign crown hair
        panel(head, [(-18, 6), (-20, 18), (-11, 25), (-4, 19), (2, 26), (9, 19), (16, 23), (15, 11), (0, 10), (-11, 0)],
              "hair", "hair_hi", "accent2")
        stroke(add(head, (-16, 11.4)), add(head, (15, 11.0)), 3.2, 2.8, "trim", shade=False)
        stroke(add(head, (-10, 13)), add(head, (-10, 23)), 2.0, 1.0, "hair_hi", shade=False)
        stroke(add(head, (2, 13)), add(head, (2, 24)), 2.0, 1.0, "hair_hi", shade=False)
    else:  # mateo (Athena × Tizoc: full eagle lucha mask + twin feathered crest plumes!)
        disk(buf, project(add(head, (-1, 1))), head_size * 1.04, palette["top"], 1.0, True, rim_rgb)
        panel(head, [(-7, 16), (6, 17), (15, 8), (6, 6), (-6, 9)], "accent2", "trim", "top_dark")
        # Twin eagle crest plumes rising above mask crown
        panel(head, [(-8, 16), (-14, 28), (-3, 22)], "accent2", "trim", "top_dark")
        panel(head, [(1, 16), (-1, 29), (8, 20)], "trim", "trim", "accent2")
        stroke(add(head, (-10, 9.2)), add(head, (13, 8.8)), 2.4, 2.0, "trim", shade=False)
        capsule(buf, project(add(head, (4.0, 2.8))), project(add(head, (13.0, 2.5))), 4.0, 3.6, palette["skin"], shade=False)
        panel(head, [(2, -4), (14, -4), (12, -13), (2, -12)], "skin", "skin_hi", "skin")

    # v1.2 per-character face kit: brow, eye shape, iris colour, beard, mouth and marks.
    eye_kind, brow_kind, iris_rgb, _jaw, beard_kind, mouth_kind, mark_kind = face_kit
    ink_col = (20, 16, 26)
    brow_tilt = 1.4 if expr == "shout" else (-0.9 if expr == "pain" else 0.5)
    if brow_kind == "angry":
        brow_tilt += 1.1
    brow_w = {"thick": 1.55, "angry": 1.35, "thin": 0.80, "arched": 0.85}.get(brow_kind, 1.15)
    if brow_kind == "arched":
        capsule(buf, project(add(head, (3.6, 7.0))), project(add(head, (8.2, 8.7))), brow_w, brow_w, ink_col, shade=False)
        capsule(buf, project(add(head, (8.2, 8.7))), project(add(head, (12.8, 7.2))), brow_w, brow_w * 0.8, ink_col, shade=False)
    else:
        capsule(buf, project(add(head, (3.4, 7.6 + brow_tilt * 0.5))), project(add(head, (12.6, 6.7 - brow_tilt * 0.5))),
                brow_w, brow_w * 0.8, ink_col, shade=False)

    # Beard and stubble sit under the mouth layer.
    if beard_kind == "stubble":
        panel(head, [(-3, -3.5), (14.2, -3.5), (13.2, -9.8), (5.2, -13.6), (-3.2, -8.0)], "skin_dark", "skin", "skin_dark")
    elif beard_kind == "goatee":
        panel(head, [(5.5, -8.6), (11.6, -8.6), (10.4, -14.6), (6.6, -14.6)], "hair", "hair_hi", "boot")
        capsule(buf, project(add(head, (5.6, -5.4))), project(add(head, (11.8, -5.2))), 1.0, 0.9, palette["hair"], shade=False)
    elif beard_kind == "mustache":
        capsule(buf, project(add(head, (5.0, -5.2))), project(add(head, (12.6, -5.0))), 1.8, 1.6, palette["hair"], shade=False)
        capsule(buf, project(add(head, (5.0, -5.2))), project(add(head, (3.6, -8.6))), 1.4, 1.0, palette["hair"], shade=False)

    if eye_kind == "shades":
        capsule(buf, project(add(head, (3.4, 3.2))), project(add(head, (15.6, 2.6))), 2.6, 2.2, (26, 20, 32), shade=False)
        capsule(buf, project(add(head, (5.2, 4.0))), project(add(head, (8.6, 2.2))), 0.9, 0.8, (255, 214, 130), shade=False)
        capsule(buf, project(add(head, (11.8, 3.8))), project(add(head, (14.2, 2.4))), 0.8, 0.7, (255, 240, 200), shade=False)
    else:
        eye_r = {"round": 2.75, "narrow": 1.45, "lash": 2.45, "calm": 1.75, "hidden": 2.3, "red": 2.0}.get(eye_kind, 2.25)
        capsule(buf, project(add(head, (5.0, 2.5))), project(add(head, (10.8, 2.4))), eye_r, eye_r * 0.88, (248, 250, 255), shade=False)
        iris_r = max(1.15, eye_r * 0.82)
        if eye_kind == "red":
            disk(buf, project(add(head, (9.0, 2.5))), iris_r + 0.9, (255, 120, 120), shade=False)
        disk(buf, project(add(head, (9.0, 2.5))), iris_r, iris_rgb, shade=False)
        disk(buf, project(add(head, (9.4, 2.4))), iris_r * 0.48, (14, 12, 22), shade=False)
        disk(buf, project(add(head, (8.2, 3.3))), 0.9, (255, 255, 255), shade=False)
        lid_w = 1.3 if eye_kind == "lash" else (1.15 if eye_kind in ("narrow", "calm") else 0.85)
        lid_y = 2.5 + eye_r * 0.86
        capsule(buf, project(add(head, (4.4, lid_y))), project(add(head, (11.5, lid_y - 0.3))), lid_w, lid_w * 0.85, ink_col, shade=False)
        if eye_kind == "lash":
            capsule(buf, project(add(head, (11.2, lid_y - 0.2))), project(add(head, (13.6, lid_y + 1.5))), 0.95, 0.6, ink_col, shade=False)
            capsule(buf, project(add(head, (6.0, 2.5 - eye_r * 0.9))), project(add(head, (10.2, 2.5 - eye_r * 0.9))), 0.5, 0.45, palette["skin_dark"], shade=False)
        if eye_kind != "hidden":
            disk(buf, project(add(head, (14.4, 2.6))), 1.25, (244, 248, 255), shade=False)
            disk(buf, project(add(head, (14.9, 2.6))), 0.80, iris_rgb if eye_kind == "red" else (20, 20, 32), shade=False)
        else:
            # Long side-swept bang falls over the near eye: only a sliver of the red iris peeks out.
            panel(head, [(1.0, 11.0), (14.5, 9.5), (13.5, 2.6), (8.0, 1.6), (3.0, 4.5)], "hair", "hair_hi", "boot")

    # Nose underside shadow dot.
    disk(buf, project(add(head, (13.8, -2.0))), 1.25, palette["skin_dark"], shade=False)
    lip_rgb = _scale_rgb(palette["accent"], 0.62) if ch != "ayu" else (92, 26, 52)
    if mouth_kind == "lips" and ch in ("vale", "mei", "celine", "olga", "bianca"):
        lip_rgb = (196, 58, 78) if ch != "bianca" else (210, 132, 150)
    # Dynamic high-contrast mouth expression.
    if expr == "shout":
        capsule(buf, project(add(head, (6.2, -7.2))), project(add(head, (11.2, -7.2))), 2.8, 2.6, (88, 22, 30), shade=False)
        capsule(buf, project(add(head, (6.4, -5.6))), project(add(head, (11.0, -5.6))), 1.1, 1.0, (246, 246, 250), shade=False)
    elif expr == "pain":
        capsule(buf, project(add(head, (5.6, -7.0))), project(add(head, (11.6, -7.0))), 1.9, 1.7, (38, 24, 30), shade=False)
        capsule(buf, project(add(head, (6.2, -7.0))), project(add(head, (11.0, -7.0))), 1.2, 1.1, (246, 244, 248), shade=False)
    elif mouth_kind == "lips":
        capsule(buf, project(add(head, (6.6, -7.0))), project(add(head, (10.8, -6.8))), 1.55, 1.35, lip_rgb, shade=False)
        capsule(buf, project(add(head, (7.4, -6.4))), project(add(head, (9.6, -6.3))), 0.55, 0.5, _scale_rgb(lip_rgb, 1.3, 30), shade=False)
    elif mouth_kind == "grin":
        capsule(buf, project(add(head, (5.8, -7.2))), project(add(head, (11.4, -6.4))), 1.7, 1.6, (60, 26, 30), shade=False)
        capsule(buf, project(add(head, (6.4, -6.8))), project(add(head, (10.9, -6.2))), 1.0, 0.95, (246, 246, 250), shade=False)
    elif mouth_kind == "smirk":
        capsule(buf, project(add(head, (6.0, -7.4))), project(add(head, (10.6, -7.0))), 1.15, 1.0, (68, 32, 34), shade=False)
        capsule(buf, project(add(head, (10.6, -7.0))), project(add(head, (12.0, -5.6))), 1.0, 0.8, (68, 32, 34), shade=False)
    else:
        capsule(buf, project(add(head, (6.0, -6.9))), project(add(head, (11.0, -6.9))), 1.1, 1.0, (54, 42, 48), shade=False)

    if mark_kind == "scar":
        capsule(buf, project(add(head, (0.8, 2.0))), project(add(head, (4.6, -6.2))), 0.85, 0.7, (168, 64, 66), shade=False)
    elif mark_kind == "earring":
        disk(buf, project(add(head, (-9.4, -5.0))), 1.8, palette["accent"], shade=False)
        disk(buf, project(add(head, (-9.4, -5.0))), 0.8, (255, 255, 240), shade=False)

    arm("front", 1.0)
    smear_kind = pose.get("smear", "")
    if smear_kind:
        # Keep baked pixel smears & flurry mirages strictly above lowest foot and inside safe tile bounds.
        foot_ys = [project(fig.joints[s + "leg"][2])[1] for s in ("front", "back")]
        max_smear_y = min(CELL_H - 8, max(foot_ys) + 2.0)

        def clamp_pt(pt):
            return (max(8.0, min(CELL_W - 8.0, pt[0])), max(8.0, min(max_smear_y, pt[1])))

        accent_hi = _scale_rgb(palette["accent"], 1.18, 48)
        bright_core = (248, 252, 255)
        if smear_kind == "flurry_fist":
            sh, el, wr = fig.joints["frontarm"]
            p_sh, p_el, p_wr = project(sh), project(el), project(wr)
            dx, dy = p_wr[0] - p_sh[0], p_wr[1] - p_sh[1]
            for off_y, ext in ((-16.0, 1.18), (14.0, 1.08)):
                t0 = clamp_pt((p_el[0], p_el[1] + off_y * 0.45))
                t1 = clamp_pt((p_sh[0] + dx * ext + 12.0, p_sh[1] + dy * ext + off_y))
                capsule(buf, t0, t1, 5.2, 7.0, palette["accent"], shade=False, depth=0.92)
                capsule(buf, clamp_pt((t0[0] + 6.0, t0[1])), clamp_pt((t1[0] + 4.0, t1[1])), 2.4, 3.6, bright_core, shade=False)
                disk(buf, t1, 6.2 * mass, accent_hi, shade=False)
        elif smear_kind == "flurry_kick":
            hp, kn, ak = fig.joints["frontleg"]
            p_hp, p_kn, p_ak = project(hp), project(kn), project(ak)
            dx, dy = p_ak[0] - p_hp[0], p_ak[1] - p_hp[1]
            for off_y, ext in ((-20.0, 1.12), (16.0, 1.04)):
                t0 = clamp_pt((p_kn[0], p_kn[1] + off_y * 0.5))
                t1 = clamp_pt((p_hp[0] + dx * ext + 14.0, p_hp[1] + dy * ext + off_y))
                capsule(buf, t0, t1, 5.8, 7.6, palette["accent"], shade=False, depth=0.90)
                capsule(buf, clamp_pt((t0[0] + 6.0, t0[1])), clamp_pt((t1[0] + 4.0, t1[1])), 2.6, 3.8, bright_core, shade=False)
        elif smear_kind == "quad_kick":
            # Robert Garcia's Genei Kyaku: 4 fanned high-speed phantom kicking legs!
            hp, kn, ak = fig.joints["frontleg"]
            p_hp, p_ak = project(hp), project(ak)
            vx, vy = p_ak[0] - p_hp[0], p_ak[1] - p_hp[1]
            ang0 = math.atan2(vy, vx)
            leg_len = max(46.0, min(88.0, math.hypot(vx, vy) * 1.12))
            for idx_k, delta in enumerate((-0.44, -0.18, 0.16, 0.40)):
                a = ang0 + delta
                mid = clamp_pt((p_hp[0] + math.cos(a) * leg_len * 0.55, p_hp[1] + math.sin(a) * leg_len * 0.55))
                tip = clamp_pt((p_hp[0] + math.cos(a) * leg_len, p_hp[1] + math.sin(a) * leg_len))
                col = palette["accent2"] if idx_k % 2 == 0 else palette["accent"]
                capsule(buf, clamp_pt(p_hp), tip, 4.6, 7.2, col, shade=False, depth=0.92)
                capsule(buf, mid, tip, 2.2, 3.6, bright_core, shade=False)
                disk(buf, tip, 6.0 * fig.boot, accent_hi, shade=False)
        elif smear_kind == "tatsumaki_spin":
            # Ryu's Tatsumaki Senpukyaku: bilateral horizontal hurricane spin blades!
            hp, _, ak = fig.joints["frontleg"]
            p_hp, p_ak = project(hp), project(ak)
            cy = p_ak[1]
            for dy_s, rad_s, col in ((-10.0, 68.0, palette["accent"]), (0.0, 78.0, bright_core), (10.0, 62.0, palette["accent2"])):
                p_l = clamp_pt((p_hp[0] - rad_s, cy + dy_s))
                p_r = clamp_pt((p_hp[0] + rad_s, cy + dy_s))
                capsule(buf, p_l, p_r, 3.2, 3.2, col, shade=False, depth=0.90)
        elif smear_kind == "flurry_claw":
            # Iori's Ya Otome: criss-crossing dark-violet & magenta razor claw slashes!
            _, _, wr = fig.joints["frontarm"]
            p_wr = project(wr)
            cx_c, cy_c = p_wr[0] + 10.0, p_wr[1]
            for (dx0, dy0, dx1, dy1, col) in (
                (-22.0, -24.0, 26.0, 22.0, (238, 66, 212)),
                (-20.0, 22.0, 26.0, -22.0, (176, 86, 255)),
                (-24.0, 0.0, 30.0, -4.0, bright_core),
            ):
                p0 = clamp_pt((cx_c + dx0, cy_c + dy0))
                p1 = clamp_pt((cx_c + dx1, cy_c + dy1))
                capsule(buf, p0, p1, 3.6, 2.2, col, shade=False)
        else:
            # Baked 3-tone SF3/KOF pixel smear crescent along active strike arc.
            if smear_kind in ("arc_hi", "arc_low"):
                _, pivot, tip = fig.joints["frontleg"]
            else:
                _, pivot, tip = fig.joints["frontarm"]
            p_piv, p_tip = project(pivot), project(tip)
            vx, vy = p_tip[0] - p_piv[0], p_tip[1] - p_piv[1]
            ang = math.atan2(vy, vx)
            rad = max(24.0, min(56.0, math.hypot(vx, vy) * 1.15))
            sweep = -1.25 if smear_kind == "arc_hi" else (1.15 if smear_kind == "arc_low" else -1.10)
            outer_pts = []
            inner_pts = []
            for step in range(8):
                t = step / 7.0
                a = ang + sweep * (1.0 - t)
                w = (5.0 + 11.0 * math.sin(t * math.pi)) * (1.0 if smear_kind != "arc_low" else 0.8)
                ox = p_piv[0] + math.cos(a) * (rad + w)
                oy = p_piv[1] + math.sin(a) * (rad + w)
                ix = p_piv[0] + math.cos(a) * max(8.0, rad - w * 0.45)
                iy = p_piv[1] + math.sin(a) * max(8.0, rad - w * 0.45)
                outer_pts.append(clamp_pt((ox, oy)))
                inner_pts.append(clamp_pt((ix, iy)))
            shaded_polygon(buf, outer_pts + list(reversed(inner_pts)), palette["accent"], accent_hi, palette["top_dark"])
            for p0, p1 in zip(outer_pts, outer_pts[1:]):
                capsule(buf, p0, p1, 2.2, 1.8, bright_core, shade=False)

    outline(buf)
    grips = []
    for side in ("front", "back"):
        _, elbow, wrist = fig.joints[side + "arm"]
        a, b = project(wrist), project(elbow)
        grips.append([round(a[0]), round(a[1]), round(math.degrees(math.atan2(a[1] - b[1], a[0] - b[0])))])
    return to_image(buf), grips


# ---------------------------------------------------------------------- poses
STANCE = dict(lean=4, arms={"back": (14, 74, 4), "front": (-16, 68, 6)},
              legs={"back": (16, -12, 0), "front": (-12, 8, 0)})


def stance(**kw):
    p = {k: (dict(v) if isinstance(v, dict) else v) for k, v in STANCE.items()}
    for k, v in kw.items():
        if isinstance(v, dict) and isinstance(p.get(k), dict):
            p[k].update(v)
        else:
            p[k] = v
    return p


def clip(name, poses):
    return name, poses


def build_clips(ch):
    """Return [(clip, [pose,...])] for one character."""
    clips = []
    clips.append(clip("idle", [
        stance(), stance(lean=5, arms={"back": (15, 76, 4), "front": (-15, 66, 8)}),
        stance(lean=6, crouch=1, arms={"back": (13, 75, 5), "front": (-17, 70, 4)}),
        stance(lean=5, arms={"back": (14, 72, 6), "front": (-16, 67, 6)}),
    ]))
    clips.append(clip("walk", [
        stance(lean=8, legs={"front": (-24, 12, 0), "back": (26, -20, 0)}, arms={"front": (6, 60, 6), "back": (-2, 62, 6)}),
        stance(lean=9, crouch=2, legs={"front": (-16, 20, 0), "back": (18, -26, 0)}),
        stance(lean=10, legs={"front": (-6, 16, 0), "back": (12, -14, 0)}),
        stance(lean=8, legs={"front": (22, -20, 0), "back": (-22, 12, 0)}, arms={"front": (10, 64, 4), "back": (-6, 58, 8)}),
        stance(lean=9, crouch=2, legs={"front": (16, -26, 0), "back": (-16, 20, 0)}),
        stance(lean=10, legs={"front": (10, -14, 0), "back": (-6, 16, 0)}),
    ]))
    clips.append(clip("run", [
        stance(lean=18, legs={"front": (-46, 30, 0), "back": (40, -46, 0)}, arms={"front": (-40, 96, 0), "back": (46, 92, 0)}),
        stance(lean=20, legs={"front": (-20, 40, 0), "back": (24, -30, 0)}, arms={"front": (-30, 104, 0), "back": (38, 84, 0)}),
        stance(lean=18, yoff=5, legs={"front": (10, 10, 0), "back": (-30, 40, 0)}, arms={"front": (-10, 90, 0), "back": (20, 96, 0)}),
        stance(lean=18, legs={"front": (40, -46, 0), "back": (-46, 30, 0)}, arms={"front": (46, 92, 0), "back": (-40, 96, 0)}),
        stance(lean=20, legs={"front": (24, -30, 0), "back": (-20, 40, 0)}, arms={"front": (38, 84, 0), "back": (-30, 104, 0)}),
        stance(lean=18, yoff=5, legs={"front": (-30, 40, 0), "back": (10, 10, 0)}, arms={"front": (20, 96, 0), "back": (-10, 90, 0)}),
    ]))
    clips.append(clip("crouch", [
        stance(lean=38, crouch=66, arms={"back": (-52, 114, 0), "front": (-44, 102, 0)},
               legs={"front": (-100, 148, 0), "back": (-26, 120, 0)}),
        stance(lean=40, crouch=68, arms={"back": (-54, 116, 0), "front": (-46, 104, 0)},
               legs={"front": (-102, 150, 0), "back": (-28, 122, 0)}),
    ]))
    clips.append(clip("jump", [
        stance(lean=10, crouch=16, legs={"front": (-40, 62, 0), "back": (30, -50, 0)}, arms={"front": (-50, 40, 0), "back": (44, 44, 0)}),
        stance(lean=6, crouch=6, legs={"front": (-16, 40, 0), "back": (10, -34, 0)}, arms={"front": (-70, 26, 0), "back": (62, 30, 0)}),
        stance(lean=2, legs={"front": (-6, 26, 0), "back": (4, -22, 0)}, arms={"front": (-84, 14, 0), "back": (76, 18, 0)}),
    ]))
    clips.append(clip("fall", [
        stance(lean=-4, legs={"front": (-24, 20, 0), "back": (18, -18, 0)}, arms={"front": (-40, 30, 0), "back": (36, 34, 0)}),
        stance(lean=-6, crouch=6, legs={"front": (-34, 30, 0), "back": (26, -26, 0)}, arms={"front": (-28, 40, 0), "back": (24, 44, 0)}),
    ]))
    clips.append(clip("block", [
        stance(lean=-6, crouch=8, legs={"front": (-26, 22, 0), "back": (22, -16, 0)}, arms={"front": (64, 96, 0), "back": (52, 104, 0)}),
        stance(lean=-7, crouch=9, legs={"front": (-28, 24, 0), "back": (24, -18, 0)}, arms={"front": (66, 98, 0), "back": (54, 106, 0)}),
    ]))
    clips.append(clip("hit", [
        stance(lean=-24, crouch=6, arms={"front": (46, 26, 0), "back": (38, 34, 0)}, legs={"front": (-20, 26, 0), "back": (22, 14, 0)}),
        stance(lean=-34, crouch=10, arms={"front": (62, 16, 0), "back": (50, 22, 0)}, legs={"front": (-30, 34, 0), "back": (28, 18, 0)}),
        stance(lean=-24, crouch=8, arms={"front": (48, 28, 0), "back": (40, 34, 0)}),
    ]))
    clips.append(clip("down", [
        stance(lean=-70, crouch=52, arms={"front": (70, 20, 0), "back": (60, 30, 0)}, legs={"front": (-70, 40, 0), "back": (40, -20, 0)}),
        stance(lean=-84, crouch=64, arms={"front": (84, 10, 0), "back": (74, 20, 0)}, legs={"front": (-80, 30, 0), "back": (30, -10, 0)}),
        stance(lean=-88, crouch=68, arms={"front": (90, 6, 0), "back": (80, 14, 0)}, legs={"front": (-86, 24, 0), "back": (24, -6, 0)}),
        stance(lean=-86, crouch=66, arms={"front": (88, 8, 0), "back": (78, 16, 0)}, legs={"front": (-84, 28, 0), "back": (26, -8, 0)}),
    ]))
    clips.append(clip("rise", [
        stance(lean=-40, crouch=48, arms={"front": (50, 40, 0), "back": (40, 46, 0)}, legs={"front": (-60, 70, 0), "back": (30, -30, 0)}),
        stance(lean=-12, crouch=22, arms={"front": (24, 60, 0), "back": (20, 56, 0)}, legs={"front": (-40, 54, 0), "back": (28, -30, 0)}),
    ]))
    for move_key in ("a", "b", "c", "d", "special", "super", "throw"):
        clips.append(clip(move_key, [stance()]))
    clips.append(clip("evade", [
        stance(lean=-14, crouch=18, arms={"front": (40, 70, 0), "back": (30, 76, 0)}, legs={"front": (-34, 40, 0), "back": (30, -26, 0)}),
        stance(lean=-22, crouch=26, arms={"front": (50, 60, 0), "back": (38, 66, 0)}, legs={"front": (-44, 50, 0), "back": (36, -32, 0)}),
    ]))
    clips.append(clip("burst", [
        stance(lean=-8, crouch=14, arms={"front": (30, 90, 0), "back": (26, 92, 0)}, expr="shout"),
        stance(lean=-16, crouch=6, arms={"front": (70, 40, 0), "back": (64, 44, 0)}, expr="shout"),
        stance(lean=0, arms={"front": (60, 20, 0), "back": (54, 24, 0)}, expr="shout"),
    ]))
    return animate_character(ch, clips)


# --------------------------------------------------------------------- export
def png(path, w, h, pixels):
    import struct
    import zlib
    def chunk(k, b):
        return struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b) & 0xffffffff)
    raw = b"".join(b"\0" + bytes(pixels[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def _frame_bounds(frame):
    min_x, min_y = CELL_W, CELL_H
    max_x, max_y = -1, -1
    for y in range(CELL_H):
        row = y * CELL_W
        for x in range(CELL_W):
            if frame[row + x][3]:
                if x < min_x:
                    min_x = x
                if x > max_x:
                    max_x = x
                if y < min_y:
                    min_y = y
                if y > max_y:
                    max_y = y
    return min_x, min_y, max_x, max_y


def bake_character(ch):
    clips = list(build_clips(ch))
    count = sum(len(poses) for _, poses in clips)
    index = {}
    rows = (count + COLS - 1) // COLS
    W, H = COLS * CELL_W, rows * CELL_H
    canvas = bytearray(W * H * 4)
    frame_feet = []
    frame_grips = []
    idle_mask = None
    issues = []

    idle_h = None
    crouch_h = None
    low_block_h = None

    for name, poses in clips:
        index[name] = [len(frame_feet), len(poses)]
        for pose_idx, pose in enumerate(poses):
            i = len(frame_feet)
            frame, grips = draw_figure(pose, PALETTES[ch], ch)
            frame_grips.append(grips)
            min_x, min_y, max_x, max_y = _frame_bounds(frame)
            if max_x < 0:
                issues.append(f"{ch} {name}[{pose_idx}] empty frame")
                frame_feet.append(FEET_Y)
            else:
                if min_x <= 0 or min_y <= 0 or max_x >= CELL_W - 1 or max_y >= CELL_H - 1:
                    issues.append(f"{ch} {name}[{pose_idx}] clips tile: ({min_x},{min_y})-({max_x},{max_y})")
                frame_feet.append(max_y + 1)
                bh = max_y - min_y + 1
                if name == "idle" and pose_idx == 0:
                    idle_h = bh
                elif name == "crouch" and pose_idx == 0:
                    crouch_h = bh
                elif name == "low_block" and pose_idx == 0:
                    low_block_h = bh
                if name == "defeat" and pose_idx == len(poses) - 1:
                    bw = max_x - min_x + 1
                    if bw < bh * 2:
                        issues.append(f"{ch} defeat final pose ratio {bw}x{bh} < 2:1")
            if i == 0:
                idle_mask = bytes(1 if p[3] > 128 else 0 for p in frame)
            fx, fy = (i % COLS) * CELL_W, (i // COLS) * CELL_H
            for y, start in enumerate(range(0, len(frame), CELL_W)):
                dst = ((fy + y) * W + fx) * 4
                canvas[dst:dst + CELL_W * 4] = bytes(
                    channel for pixel in frame[start:start + CELL_W] for channel in pixel
                )

    if idle_h and crouch_h and crouch_h > int(float(idle_h) * 0.72):
        issues.append(f"{ch} crouch height {crouch_h} > 72% of idle {idle_h}")
    if idle_h and low_block_h and low_block_h > int(float(idle_h) * 0.74):
        issues.append(f"{ch} low_block height {low_block_h} > 74% of idle {idle_h}")

    # Alias cheat_o stages onto the baked Tatsumaki / Robert Genei / Hien clips to keep sheet compact.
    index["cheat_o"] = index["rush_kick"]
    index["cheat_o_2"] = index["rush_kick_2"]
    index["cheat_o_3"] = index["rush_kick_2"]
    index["cheat_o_4"] = index["rush_kick_3"]

    png(ASSETS / f"{ch}.png", W, H, canvas)
    (ASSETS / f"{ch}.json").write_text(json.dumps({
        "character": ch, "cell": [CELL_W, CELL_H], "cols": COLS, "rows": rows,
        "feet": FEET_Y, "frame_feet": frame_feet, "frame_grips": frame_grips, "frame_count": count, "clips": index,
        "source": "KOF XIII-grade 5-tone rim-lit pixel art (tools/pixel_figure.py v1.1)",
    }, indent=2) + "\n")

    signatures = {}
    for clip_name in STYLE_CLIPS:
        pose_key = clip_name.split("_", 1)[1] if clip_name.startswith(("air_", "crouch_")) else clip_name
        first_active = index[clip_name][0] + FIRST_ACTIVE_POSE[pose_key]
        grip = frame_grips[first_active]
        signatures[clip_name] = (int(grip[0][2]), int(grip[1][2]), int(grip[0][0]) - int(grip[1][0]))

    return ch, count, W, H, idle_mask, signatures, issues


def main():
    bake_targets = list(ROSTER_ORDER) + ["ember"]
    workers = min(len(bake_targets), max(1, os.cpu_count() or 1))
    with multiprocessing.Pool(workers) as pool:
        all_results = pool.map(bake_character, bake_targets)
    results = [r for r in all_results if r[0] != "ember"]
    boss_results = [r for r in all_results if r[0] == "ember"]

    seen_silhouettes = {}
    seen_grips = {clip_name: {} for clip_name in STYLE_CLIPS}
    all_issues = []

    for ch, count, W, H, idle_mask, signatures, issues in results:
        print(ch, "frames", count, "sheet", W, "x", H)
        all_issues.extend(issues)
        if idle_mask in seen_silhouettes:
            all_issues.append(f"{ch} idle silhouette collides with {seen_silhouettes[idle_mask]}")
        seen_silhouettes[idle_mask] = ch
        for clip_name, sig in signatures.items():
            if sig in seen_grips[clip_name]:
                all_issues.append(f"{ch} {clip_name} grip {sig} collides with {seen_grips[clip_name][sig]}")
            seen_grips[clip_name][sig] = ch
    for ch, count, W, H, _idle_mask, _signatures, issues in boss_results:
        print(ch, "(BOSS) frames", count, "sheet", W, "x", H)
        all_issues.extend(issues)

    # v1.2 distinctness gates: idle silhouettes must not overlap too much and heights must spread.
    bitsets = {}
    heights = {}
    for ch, _count, _w, _h, idle_mask, _sig, _iss in results:
        bitsets[ch] = int.from_bytes(bytes(idle_mask), "big")
        rows = [y for y in range(CELL_H) if any(idle_mask[y * CELL_W:(y + 1) * CELL_W])]
        heights[ch] = rows[-1] - rows[0] + 1 if rows else 0
    worst = (0.0, "", "")
    names = list(bitsets)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            inter = bin(bitsets[a] & bitsets[b]).count("1")
            union = bin(bitsets[a] | bitsets[b]).count("1") or 1
            iou = inter / union
            if iou > worst[0]:
                worst = (iou, a, b)
    spread = max(heights.values()) / max(1, min(heights.values()))
    print(f"IDLE_DISTINCTNESS max_iou={worst[0]:.3f} ({worst[1]} vs {worst[2]}) height_spread={spread:.3f}")
    if worst[0] >= 0.80:
        all_issues.append(f"idle silhouettes too similar: {worst[1]} vs {worst[2]} IoU {worst[0]:.3f}")
    if spread < 1.12:
        all_issues.append(f"idle height spread {spread:.3f} < 1.12")

    if all_issues:
        raise SystemExit("SPRITE QA FAILED:\n" + "\n".join(all_issues))
    print(f"ALL {len(results)} FIGHTERS BAKED AND PASSED SELF-CHECK")


if __name__ == "__main__":
    main()

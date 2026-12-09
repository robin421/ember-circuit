"""EMBER CIRCUIT original sprite authoring.

Renders articulated 7.5-head figures (~200 px tall, 37% of the 540 px viewport)
with capsule SDF shading, dark outlines, cloth overlays and per-frame posing.
No external assets, no AI service required. Output: RGBA sheets + manifest.
"""
import json, math
from pathlib import Path

from fighter_poses import animate_character

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
CELL_W, CELL_H = 280, 264
FEET_Y = 250
COLS = 12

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
    return {k: (tuple(v) if not isinstance(v, tuple) else v) for k, v in base.items()}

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
}
MULT = (0.50, 0.73, 0.97, 1.20)
LIGHT = (-0.44, -0.86)

# Shoulder spread, body mass, leg length, torso length, arm reach and boot size.
BODY = {
    "cinder": (10, 1.05, 1.00, 0.96, 1.00, 1.03),
    "vale": (7, 0.83, 0.97, 0.90, 0.96, 0.84),
    "atlas": (18, 1.52, 0.98, 1.08, 1.08, 1.31),
    "nox": (9, 0.89, 1.08, 1.04, 1.10, 0.79),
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
        lean = p.get("lean", 0)
        crouch = p.get("crouch", 0)
        self.hip = (p.get("hipx", 0), 104 * leg - crouch)
        spine = (math.sin(math.radians(lean)), math.cos(math.radians(lean)))
        self.chest = add(self.hip, spine, 43 * torso)
        self.shoulder = add(self.chest, spine, 8)
        self.neck = add(self.shoulder, spine, 7)
        self.head = add(self.neck, spine, 13 * torso)
        self.mass = mass
        self.boot = boot

        arms = p["arms"]
        self.joints = {}
        for side, sign in (("back", -1), ("front", 1)):
            upper, bend, _ = arms[side]
            sh = (self.shoulder[0] + sign * spread, self.shoulder[1] - 2 - sign * 3)
            # Attack poses are authored around a horizontal extension at zero degrees.
            e = add(sh, d(90 + upper), 27 * reach)
            w = add(e, d(90 + upper + bend), 25 * reach)
            self.joints[side + "arm"] = (sh, e, w)
        legs = p["legs"]
        for side, sign in (("back", -1), ("front", 1)):
            thigh, bend, _ = legs[side]
            hp = (self.hip[0] + sign * (5 + spread / 4), self.hip[1] + 2)
            k = add(hp, d(-thigh), 45 * leg)
            a = add(k, d(-thigh - bend), 43 * leg)
            self.joints[side + "leg"] = (hp, k, a)


# ------------------------------------------------------------------- raster
def blank():
    return [[0.0, 0.0, 0.0, 0.0] for _ in range(CELL_W * CELL_H)]


def capsule(buf, a, b, r0, r1, colour, shade=True, depth=1.0):
    """Rasterise a tapered capsule with directional shading."""
    x0 = max(0, int(min(a[0], b[0]) - max(r0, r1) - 2))
    x1 = min(CELL_W - 1, int(max(a[0], b[0]) + max(r0, r1) + 2))
    y0 = max(0, int(min(a[1], b[1]) - max(r0, r1) - 2))
    y1 = min(CELL_H - 1, int(max(a[1], b[1]) + max(r0, r1) + 2))
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    seg2 = dx * dx + dy * dy or 1e-6
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            t = ((x - ax) * dx + (y - ay) * dy) / seg2
            t = 0.0 if t < 0 else (1.0 if t > 1 else t)
            cx = ax + dx * t
            cy = ay + dy * t
            r = r0 + (r1 - r0) * t
            vx, vy = x - cx, y - cy
            dist = math.sqrt(vx * vx + vy * vy)
            if dist > r:
                continue
            if dist < 0.0001:
                vx, vy, dist = -dy, dx, 1.0
            nx, ny = vx / dist, vy / dist
            if shade:
                dot = nx * LIGHT[0] + ny * LIGHT[1]
                tone = int((dot + 1.0) * 1.6)  # 0..3
                tone = 0 if tone < 0 else (3 if tone > 3 else tone)
                m = MULT[tone] * depth
            else:
                m = 1.0 * depth
            col = (clamp(colour[0] * m), clamp(colour[1] * m), clamp(colour[2] * m))
            # simple edge darkening for form
            edge = 1.0 - dist / r
            if edge < 0.22:
                col = (col[0] * 0.86, col[1] * 0.86, col[2] * 0.86)
            buf[y * CELL_W + x] = [col[0], col[1], col[2], 1.0]


def clamp(v):
    return 0 if v < 0 else (255 if v > 255 else v)


def disk(buf, c, r, colour, depth=1.0, shade=True):
    capsule(buf, (c[0], c[1] - 0.5), (c[0], c[1] + 0.5), r, r, colour, shade, depth)


def outline(buf, colour=(18, 16, 26), width=2):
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
def polygon(buf, points, colour):
    edges = zip(points, points[1:] + points[:1])
    edges = [(a, b) if a[1] < b[1] else (b, a) for a, b in edges]
    first_row = max(0, math.ceil(min(y for _, y in points)))
    last_row = min(CELL_H - 1, math.floor(max(y for _, y in points)))
    pixel = [*colour, 1.0]
    for y in range(first_row, last_row + 1):
        crossings = sorted(ax + (y - ay) * (bx - ax) / (by - ay)
                           for (ax, ay), (bx, by) in edges if ay <= y < by)
        for left, right in zip(crossings[::2], crossings[1::2]):
            for x in range(max(0, math.ceil(left)), min(CELL_W - 1, math.floor(right)) + 1):
                buf[y * CELL_W + x] = pixel


def draw_figure(pose, palette, ch):
    fig = Figure(ch, pose)
    buf = blank()
    mass = fig.mass
    center_x = CELL_W / 2 + pose.get("xoff", 0)
    lift = pose.get("yoff", 0)
    # Low crouches and falls can extend beneath the rig origin. Reserve padding
    # before rasterizing, then store the actual ground contact with the frame.
    feet = min(fig.joints[side + "leg"][2][1] for side in ("front", "back")) - 13 * fig.boot
    hands = min(point[1] for side in ("front", "back") for point in fig.joints[side + "arm"]) - 12 * mass
    bottom = min(feet, hands, fig.head[1] - 24 * mass,
                 fig.hip[1] - 59 if ch == "nox" else fig.hip[1])
    sprite_origin_y = min(FEET_Y - lift, CELL_H - 5 + bottom)
    rotation = math.radians(-pose.get("roll_angle", 0))
    cos_roll, sin_roll = math.cos(rotation), math.sin(rotation)
    if rotation:
        sprite_origin_y = CELL_H / 2 + fig.hip[1]

    def project(point):
        if rotation:
            x, y = point[0] - fig.hip[0], point[1] - fig.hip[1]
            point = fig.hip[0] + x * cos_roll - y * sin_roll, fig.hip[1] + x * sin_roll + y * cos_roll
        return center_x + point[0], sprite_origin_y - point[1]

    def stroke(a, b, r0, r1, color, depth=1.0, shade=True):
        capsule(buf, project(a), project(b), r0, r1, palette[color], shade, depth)

    def panel(origin, points, color):
        polygon(buf, [project(add(origin, point)) for point in points], palette[color])

    def arm(side, depth):
        sh, elbow, wrist = fig.joints[side + "arm"]
        radius = 7.8 * mass
        sleeve = "top" if ch in ("cinder", "nox") else "skin"
        cuff = add(elbow, (wrist[0] - elbow[0], wrist[1] - elbow[1]), 0.65)
        stroke(sh, elbow, radius * 1.33, radius, sleeve, depth)
        stroke(elbow, wrist, radius * 0.93, radius * 0.69, "top" if ch == "nox" else "skin", depth)
        stroke(cuff, wrist, radius * 0.79, radius * 0.88, "glove", depth)
        if ch == "atlas":
            disk(buf, project(sh), radius * 1.25, palette["top_hi"], depth)
            stroke(wrist, add(wrist, (6, -2)), radius * 0.53, radius * 0.38, "skin", depth)
        elif ch == "cinder":
            stripe = add(sh, (elbow[0] - sh[0], elbow[1] - sh[1]), 0.61)
            disk(buf, project(stripe), radius * 0.98, palette["trim"], depth)
        elif ch == "nox":
            disk(buf, project(cuff), radius * 0.82, palette["accent2"], depth)

    def leg(side, depth):
        hip, knee, ankle = fig.joints[side + "leg"]
        radius = 10.1 * mass
        stroke(hip, knee, radius * 1.2, radius * 0.79, "pants", depth)
        stroke(knee, ankle, radius * 0.84, radius * 0.71, "pants", depth)
        if ch in ("vale", "cinder"):
            stripe = "accent2" if ch == "vale" else "top_dark"
            stroke(add(hip, (-3, -10)), add(knee, (-3, 2)), 2.5, 1.4, stripe, depth, False)
        if ch == "atlas":
            disk(buf, project(knee), radius * 0.63, palette["boot_hi"], depth)
        boot = fig.boot
        stroke(add(ankle, (0, 9 * boot)), ankle, radius * 0.59, radius * 0.68, "boot", depth)
        stroke(add(ankle, (-5 * boot, -4)), add(ankle, (13 * boot, -4)), 5.7 * boot, 4.5 * boot, "boot", depth)
        stroke(add(ankle, (-6 * boot, -7)), add(ankle, (14 * boot, -7)), 1.7, 1.3, "boot_hi", depth, False)

    arm("back", 0.70)
    leg("back", 0.72)
    leg("front", 1.0)
    hip, chest, head = fig.hip, fig.chest, fig.head
    if ch == "nox":
        floor = pose.get("floor", 0)
        wind = 17 + max(0, pose.get("lean", 0)) * 0.63 + 28 * floor
        hem = -58 + 51 * floor
        panel(hip, [(13, 22), (18, -3), (-wind + 13, hem + 7), (-wind, hem),
                    (-wind - 14, hem + 13), (-16, 13)], "top_dark")
        panel(hip, [(13, 4), (-wind + 13, hem + 7), (-wind, hem), (-7, -3)], "accent2")
    stroke(hip, chest, 13 * mass, 18 * mass, "top")
    polygon(buf, [project(add(chest, (-14 * mass, 10))), project(add(chest, (9 * mass, 5))),
                  project(add(hip, (5 * mass, 5))), project(add(hip, (-10 * mass, 13)))], palette["top_dark"])
    if ch == "cinder":
        panel(chest, [(-18, 1), (17, -8), (14, -13), (-17, -5)], "trim")
        stroke(add(hip, (-9, 5)), add(hip, (-9, -5)), 5.4, 5.6, "top_hi")
    elif ch == "vale":
        panel(chest, [(-20, 15), (8, 10), (6, -6), (-21, -12), (-30, -3)], "top_hi")
        stroke(add(chest, (6, -4)), add(hip, (5, 4)), 3.1, 2.2, "trim", shade=False)
    elif ch == "atlas":
        for side in (-1, 1):
            stroke(add(chest, (side * 15, 12)), add(hip, (side * 11, -2)), 5.5, 4.8, "accent")
            disk(buf, project(add(chest, (side * 15, 0))), 3.7, palette["trim"], shade=False)
    else:
        panel(chest, [(-18, 6), (-25, 25), (-6, 18), (7, -27)], "accent2")
        stroke(add(chest, (11, 8)), add(hip, (4, 6)), 3.4, 1.3, "top_hi", shade=False)
    stroke(add(hip, (-11 * mass, -3)), add(hip, (11 * mass, -3)), 3.8, 3.0, "boot")
    disk(buf, project(add(hip, (6 * mass, -3))), 2.9, palette["trim"], shade=False)
    stroke(fig.neck, head, 6.8, 7.2, "skin_dark")

    head_size = 12.1 + mass
    disk(buf, project(add(head, (-2, 0))), head_size, palette["skin"])
    panel(head, [(-1, 9), (8, 6), (14, 0), (10, -2), (9, -8), (2, -10), (-4, -3)], "skin")
    if ch == "atlas":
        panel(head, [(-12, 0), (11, -3), (10, -13), (0, -20), (-10, -12)], "hair")
        panel(head, [(-7, -7), (7, -5), (4, -14), (-2, -17)], "hair_hi")
    elif ch == "nox":
        panel(head, [(-16, 8), (-7, 15), (10, 13), (21, 6), (7, 7), (-10, -5)], "hair")
        stroke(add(head, (-11, 9)), add(head, (12, 9)), 2.2, 1.0, "hair_hi", shade=False)
    else:
        panel(head, [(-14, 0), (-16, 7), (-6, 14), (5, 15), (12, 7), (1, 6), (-9, -3)], "hair")
        if ch == "vale":
            braid = [add(head, (-12, 7)), add(head, (-21, 0)), add(head, (-31, -7)), add(head, (-39, -17))]
            for a, b in zip(braid, braid[1:]):
                stroke(a, b, 4.7, 3.7, "hair")
                disk(buf, project(b), 2.9, palette["hair_hi"])
        else:
            stroke(add(head, (-14, 8)), add(head, (12, 8)), 3.4, 3.3, "boot")
            stroke(add(head, (3, 8)), add(head, (12, 8)), 4.0, 3.1, "accent2")
    stroke(add(head, (4, 3)), add(head, (9, 4)), 1.6, 1.1, "eye", shade=False)
    arm("front", 1.0)
    outline(buf)
    grips = []
    for side in ("front", "back"):
        _, elbow, wrist = fig.joints[side + "arm"]
        a, b = project(wrist), project(elbow)
        grips.append([round(a[0]), round(a[1]), round(math.degrees(math.atan2(a[1]-b[1], a[0]-b[0])))])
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
        stance(lean=14, crouch=34, arms={"back": (18, 78, 4), "front": (-14, 72, 6)},
               legs={"front": (-66, 106, 0), "back": (58, -104, 0)}),
        stance(lean=15, crouch=36, arms={"back": (17, 79, 4), "front": (-15, 73, 6)},
               legs={"front": (-68, 108, 0), "back": (60, -106, 0)}),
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
        stance(lean=-16, crouch=4, arms={"front": (34, 40, 0), "back": (28, 46, 0)}, legs={"front": (-18, 24, 0), "back": (20, -10, 0)}),
        stance(lean=-22, crouch=8, arms={"front": (44, 30, 0), "back": (36, 36, 0)}, legs={"front": (-26, 30, 0), "back": (26, -14, 0)}),
        stance(lean=-18, crouch=6, arms={"front": (40, 34, 0), "back": (32, 40, 0)}),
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
    # A: quick straight
    clips.append(clip("a", [
        stance(lean=6, arms={"front": (-8, 78, 4), "back": (18, 74, 4)}),
        stance(lean=10, arms={"front": (-34, 96, 0), "back": (22, 60, 4)}),
        stance(lean=16, arms={"front": (2, 8, 0), "back": (26, 44, 6)}, legs={"front": (-20, 14, 0), "back": (18, -10, 0)}),
        stance(lean=16, arms={"front": (4, 4, 0), "back": (26, 44, 6)}, legs={"front": (-20, 14, 0), "back": (18, -10, 0)}),
        stance(lean=10, arms={"front": (-10, 62, 4), "back": (18, 60, 6)}),
    ]))
    # B: low kick
    clips.append(clip("b", [
        stance(lean=12, arms={"front": (10, 70, 4)}),
        stance(lean=16, crouch=10, arms={"front": (-4, 80, 0), "back": (30, 70, 0)}),
        stance(lean=22, crouch=14, arms={"front": (18, 76, 0), "back": (40, 64, 0)},
               legs={"front": (-4, 6, 0), "back": (44, -18, 0)}),
        stance(lean=22, crouch=14, arms={"front": (18, 76, 0), "back": (40, 64, 0)},
               legs={"front": (-4, 4, 0), "back": (46, -20, 0)}),
        stance(lean=14, crouch=6, arms={"front": (8, 70, 4)}),
    ]))
    # C: heavy roundhouse
    clips.append(clip("c", [
        stance(lean=8, arms={"front": (-6, 76, 4), "back": (20, 70, 4)}),
        stance(lean=-4, crouch=6, arms={"front": (-30, 60, 0), "back": (46, 60, 0)}),
        stance(lean=20, arms={"front": (40, 50, 0), "back": (66, 40, 0)},
               legs={"front": (-42, 8, 0), "back": (62, -10, 0)}),
        stance(lean=24, arms={"front": (52, 40, 0), "back": (74, 30, 0)},
               legs={"front": (-56, 4, 0), "back": (86, -6, 0)}),
        stance(lean=22, arms={"front": (46, 44, 0), "back": (70, 34, 0)},
               legs={"front": (-50, 6, 0), "back": (80, -8, 0)}),
        stance(lean=12, arms={"front": (20, 62, 0), "back": (40, 56, 0)}, legs={"front": (-30, 16, 0), "back": (44, -14, 0)}),
    ]))
    # D: overhead axe kick / anti-air
    clips.append(clip("d", [
        stance(lean=-2, crouch=8, arms={"front": (-20, 70, 0), "back": (24, 66, 0)}),
        stance(lean=-8, crouch=16, arms={"front": (-40, 84, 0), "back": (40, 60, 0)}),
        stance(lean=10, arms={"front": (30, 60, 0), "back": (54, 50, 0)},
               legs={"front": (-40, 20, 0), "back": (70, 30, 0)}),
        stance(lean=16, arms={"front": (44, 52, 0), "back": (64, 44, 0)},
               legs={"front": (-46, 12, 0), "back": (94, 16, 0)}),
        stance(lean=14, arms={"front": (40, 56, 0), "back": (60, 48, 0)},
               legs={"front": (-42, 16, 0), "back": (86, 14, 0)}),
        stance(lean=6, arms={"front": (12, 66, 0), "back": (30, 60, 0)}, legs={"front": (-26, 18, 0), "back": (40, -10, 0)}),
    ]))
    # special: lunging palm / travelling strike
    clips.append(clip("special", [
        stance(lean=10, arms={"front": (-10, 80, 0), "back": (24, 72, 0)}),
        stance(lean=-6, crouch=8, arms={"front": (-40, 92, 0), "back": (44, 70, 0)}),
        stance(lean=8, arms={"front": (30, 60, 0), "back": (50, 50, 0)}, legs={"front": (-32, 16, 0), "back": (46, -12, 0)}),
        stance(lean=20, arms={"front": (4, 2, 0), "back": (60, 40, 0)}, legs={"front": (-40, 12, 0), "back": (56, -14, 0)}),
        stance(lean=22, arms={"front": (6, 0, 0), "back": (62, 38, 0)}, legs={"front": (-44, 10, 0), "back": (60, -16, 0)}),
        stance(lean=18, arms={"front": (10, 10, 0), "back": (56, 42, 0)}, legs={"front": (-38, 14, 0), "back": (52, -12, 0)}),
        stance(lean=10, arms={"front": (-4, 50, 0), "back": (34, 56, 0)}),
    ]))
    # super: big committed power strike
    clips.append(clip("super", [
        stance(lean=-4, crouch=10, arms={"front": (-24, 84, 0), "back": (32, 70, 0)}),
        stance(lean=-10, crouch=18, arms={"front": (-50, 104, 0), "back": (50, 74, 0)}),
        stance(lean=-16, crouch=24, arms={"front": (-66, 116, 0), "back": (60, 78, 0)}),
        stance(lean=6, crouch=6, arms={"front": (26, 66, 0), "back": (52, 52, 0)}),
        stance(lean=24, arms={"front": (-4, -6, 0), "back": (70, 36, 0)}, legs={"front": (-48, 8, 0), "back": (64, -12, 0)}),
        stance(lean=26, arms={"front": (-6, -8, 0), "back": (72, 34, 0)}, legs={"front": (-52, 6, 0), "back": (68, -14, 0)}),
        stance(lean=24, arms={"front": (-2, -4, 0), "back": (68, 36, 0)}, legs={"front": (-48, 8, 0), "back": (64, -12, 0)}),
        stance(lean=12, arms={"front": (0, 40, 0), "back": (36, 50, 0)}),
    ]))
    # throw: grab, lift, toss
    clips.append(clip("throw", [
        stance(lean=10, arms={"front": (-20, 84, 0), "back": (22, 74, 0)}),
        stance(lean=14, arms={"front": (-46, 96, 0), "back": (26, 60, 0)}),
        stance(lean=6, arms={"front": (-70, 40, 0), "back": (30, 50, 0)}, crouch=6),
        stance(lean=-10, arms={"front": (-96, 20, 0), "back": (40, 40, 0)}, crouch=4),
        stance(lean=-20, arms={"front": (-110, 10, 0), "back": (50, 34, 0)}),
        stance(lean=6, arms={"front": (-30, 50, 0), "back": (24, 56, 0)}),
    ]))
    # evade / burst
    clips.append(clip("evade", [
        stance(lean=-14, crouch=18, arms={"front": (40, 70, 0), "back": (30, 76, 0)}, legs={"front": (-34, 40, 0), "back": (30, -26, 0)}),
        stance(lean=-22, crouch=26, arms={"front": (50, 60, 0), "back": (38, 66, 0)}, legs={"front": (-44, 50, 0), "back": (36, -32, 0)}),
    ]))
    clips.append(clip("burst", [
        stance(lean=-8, crouch=14, arms={"front": (30, 90, 0), "back": (26, 92, 0)}),
        stance(lean=-16, crouch=6, arms={"front": (70, 40, 0), "back": (64, 44, 0)}),
        stance(lean=0, arms={"front": (60, 20, 0), "back": (54, 24, 0)}),
    ]))
    return animate_character(ch, clips)


# --------------------------------------------------------------------- export
def png(path, w, h, pixels):
    import struct, zlib
    def chunk(k, b):
        return struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b) & 0xffffffff)
    raw = b"".join(b"\0" + bytes(pixels[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main():
    for ch in ("cinder", "vale", "atlas", "nox"):
        clips = list(build_clips(ch))
        count = sum(len(poses) for _, poses in clips)
        index = {}
        rows = (count + COLS - 1) // COLS
        W, H = COLS * CELL_W, rows * CELL_H
        canvas = bytearray(W * H * 4)
        frame_feet = []
        frame_grips = []
        for name, poses in clips:
            index[name] = [len(frame_feet), len(poses)]
            for pose in poses:
                i = len(frame_feet)
                frame, grips = draw_figure(pose, PALETTES[ch], ch)
                frame_grips.append(grips)
                fx, fy = (i % COLS) * CELL_W, (i // COLS) * CELL_H
                last_pixel = next(pixel for pixel in range(len(frame) - 1, -1, -1) if frame[pixel][3])
                frame_feet.append(last_pixel // CELL_W + 1)
                for y, start in enumerate(range(0, len(frame), CELL_W)):
                    dst = ((fy + y) * W + fx) * 4
                    canvas[dst:dst + CELL_W * 4] = bytes(
                        channel for pixel in frame[start:start + CELL_W] for channel in pixel
                    )
        png(ASSETS / f"{ch}.png", W, H, canvas)
        (ASSETS / f"{ch}.json").write_text(json.dumps({
            "character": ch, "cell": [CELL_W, CELL_H], "cols": COLS, "rows": rows,
            "feet": FEET_Y, "frame_feet": frame_feet, "frame_grips": frame_grips, "frame_count": count, "clips": index,
            "source": "procedural original pixel art (tools/pixel_figure.py)",
        }, indent=2) + "\n")
        print(ch, "frames", count, "sheet", W, "x", H)


if __name__ == "__main__":
    main()

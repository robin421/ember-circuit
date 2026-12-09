"""EMBER CIRCUIT original sprite authoring.

Renders articulated 7.5-head figures (~200 px tall, 37% of the 540 px viewport)
with capsule SDF shading, dark outlines, cloth overlays and per-frame posing.
No external assets, no AI service required. Output: RGBA sheets + manifest.
"""
import json, math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
CELL_W, CELL_H = 200, 264
FEET_Y = 250
COLS = 10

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
    "cinder": pal(),
    "vale": pal(top=(48, 158, 150), top_dark=(26, 96, 94), top_hi=(112, 226, 208),
                hair=(58, 30, 40), hair_hi=(140, 72, 76), accent=(246, 150, 130),
                pants=(40, 46, 66), glove=(30, 40, 48),
                trim=(240, 240, 236), accent2=(150, 232, 240)),
    "atlas": pal(top=(86, 88, 104), top_dark=(52, 54, 68), top_hi=(146, 148, 166),
                 hair=(30, 26, 26), hair_hi=(84, 74, 68), skin=(198, 140, 96),
                 skin_dark=(150, 98, 66), pants=(42, 46, 58), boot=(26, 26, 34),
                 accent=(214, 120, 60), trim=(198, 168, 120)),
    "nox": pal(top=(58, 46, 88), top_dark=(34, 26, 58), top_hi=(116, 96, 168),
               hair=(228, 226, 236), hair_hi=(255, 255, 255),
               pants=(30, 28, 44), boot=(24, 22, 34), accent=(178, 130, 236),
               accent2=(120, 96, 200), trim=(206, 190, 236)),
}
MULT = ((0.60, 1.02), (0.76, 1.0), (0.92, 1.0), (1.10, 1.0), (1.26, 0.96))
LIGHT = (-0.44, -0.86)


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
        scale = 1.0 + p.get("bulk", 0.0)
        self.ch = ch
        self.pose = p
        lean = p.get("lean", 0)
        crouch = p.get("crouch", 0)
        self.hip = (p.get("hipx", 0), 108 - crouch)
        self.chest = add(self.hip, d(lean + 180 if False else lean), 46)
        # spine: rotate UP vector by lean
        spine = (math.sin(math.radians(-lean)), math.cos(math.radians(-lean)))
        self.chest = (self.hip[0] + spine[0] * 46, self.hip[1] + spine[1] * 46)
        self.shoulder = (self.chest[0] + spine[0] * 8, self.chest[1] + spine[1] * 8)
        self.neck = (self.shoulder[0] + spine[0] * 7, self.shoulder[1] + spine[1] * 7)
        self.head = (self.neck[0] + spine[0] * 15, self.neck[1] + spine[1] * 15)
        self.lean = lean
        self.spine = spine
        self.scale = scale
        self.bulk = p.get("bulk", 0)

        arms = p.get("arms", {})
        self.joints = {}
        for side, sign in (("back", -1), ("front", 1)):
            a = arms.get(side, arms.get("both", (0, 0, 0)))
            sh = (self.shoulder[0] + sign * 0, self.shoulder[1] - 2)
            sh = (self.shoulder[0] + sign * 1 * self.scale, self.shoulder[1] - 2)
            e = add(sh, d(a[0] + lean), 27 * self.scale)
            w = add(e, d(a[0] + a[1] + lean), 25 * self.scale)
            self.joints[side + "arm"] = (sh, e, w)
        legs = p.get("legs", {})
        for side, sign in (("back", -1), ("front", 1)):
            l = legs.get(side, legs.get("both", (0, 0, 0)))
            hp = (self.hip[0] + sign * 6 * self.scale, self.hip[1] + 2)
            k = add(hp, d(l[0]), 46 * self.scale)
            a = add(k, d(l[0] + l[1]), 44 * self.scale)
            self.joints[side + "leg"] = (hp, k, a)


# ------------------------------------------------------------------- raster
def blank():
    return [[0.0, 0.0, 0.0, 0.0] for _ in range(CELL_W * CELL_H)]


def put(buf, idx, rgba, alpha=1.0):
    cur = buf[idx]
    if alpha >= 0.999 or cur[3] < 0.99:
        buf[idx] = [rgba[0], rgba[1], rgba[2], max(cur[3], alpha) * (1 if alpha > 0.5 else 1)]
    else:
        buf[idx] = [rgba[0], rgba[1], rgba[2], cur[3]]


def capsule(buf, a, b, r0, r1, colour, shade=True, depth=1.0, outline=False):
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
                m = MULT[tone][0] * depth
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
    mask = [1 if buf[i][3] > 0.5 else 0 for i in range(CELL_W * CELL_H)]
    grow = mask[:]
    for _ in range(width):
        nxt = grow[:]
        for y in range(CELL_H):
            row = y * CELL_W
            for x in range(CELL_W):
                i = row + x
                if grow[i]:
                    continue
                if (x > 0 and grow[i - 1]) or (x < CELL_W - 1 and grow[i + 1]) \
                   or (y > 0 and grow[i - CELL_W]) or (y < CELL_H - 1 and grow[i + CELL_W]):
                    nxt[i] = 1
        grow = nxt
    for i in range(CELL_W * CELL_H):
        if grow[i] and not mask[i]:
            buf[i] = [colour[0], colour[1], colour[2], 1.0]


def to_image(buf):
    return [(int(p[0]), int(p[1]), int(p[2]), 255 if p[3] > 0.5 else 0) for p in buf]


# ------------------------------------------------------------- figure drawing
def draw_figure(pose, palette, ch):
    fig = Figure(ch, pose)
    buf = blank()
    cx = CELL_W / 2 + pose.get("xoff", 0)
    lift = pose.get("yoff", 0)

    def T(p):
        return (cx + p[0], FEET_Y - p[1] - lift)

    lean = fig.lean
    b = fig.bulk
    for side, depth in (("back", 0.72), ("front", 1.0)):
        sh, e, w = fig.joints[side + "arm"]
        r = 5.6 + b * 1.6
        capsule(buf, T(sh), T(e), r, r * 0.86, palette["skin"], True, depth)
        capsule(buf, T(e), T(w), r * 0.86, r * 0.7, palette["skin"], True, depth)
        disk(buf, T(w), r * 0.82, palette["glove"], depth)
    for side, depth in (("back", 0.72), ("front", 1.0)):
        hp, k, an = fig.joints[side + "leg"]
        r = 7.6 + b * 1.8
        capsule(buf, T(hp), T(k), r, r * 0.78, palette["pants"], True, depth)
        capsule(buf, T(k), T(an), r * 0.78, r * 0.62, palette["pants"], True, depth)
        boot_col = palette["boot"]
        capsule(buf, T(an), (T(an)[0] + 9, T(an)[1] + 1), r * 0.72, r * 0.62, boot_col, True, depth)
        capsule(buf, (T(an)[0] - 3, T(an)[1] + 3), (T(an)[0] + 12, T(an)[1] + 3), 3.4, 3.0, boot_col, True, depth)

    # hips / torso
    hip = T(fig.hip)
    chest = T(fig.chest)
    capsule(buf, hip, chest, 11.0 + b * 2.0, 14.5 + b * 2.6, palette["top"], True, 1.0)
    # jacket skirt / coat tails
    if ch in ("nox", "cinder"):
        tail_len = 26 if ch == "nox" else 14
        capsule(buf, (hip[0], hip[1] + 2), (hip[0] - 12, hip[1] + tail_len), 7.5, 5.0, palette["top_dark"], True, 0.94)
    # chest shading slit + trim
    capsule(buf, (chest[0], chest[1] + 2), (hip[0] + 1, hip[1] - 4), 2.6, 2.0, palette["top_dark"], False, 0.9)
    capsule(buf, (chest[0] - 4, chest[1] - 2), (hip[0] - 2, hip[1]), 1.6, 1.4, palette["trim"], False, 1.05)
    # belt
    capsule(buf, (hip[0] - 9, hip[1] + 2), (hip[0] + 9, hip[1] + 2), 2.6, 2.6, palette["boot"], False, 1.02)
    capsule(buf, (hip[0] - 1, hip[1] + 2), (hip[0] + 3, hip[1] + 2), 2.2, 2.0, palette["accent"], False, 1.05)
    # shoulders
    for side, depth in (("back", 0.8), ("front", 1.0)):
        sh = fig.joints[side + "arm"][0]
        disk(buf, T(sh), 9.0 + b * 1.8, palette["top"], depth)
    if ch == "atlas":  # bare arms with wraps
        for side, depth in (("back", 0.8), ("front", 1.0)):
            sh, e, w = fig.joints[side + "arm"]
            capsule(buf, T(e), T(add(e, (0, 0), 1)), 5.2, 5.2, palette["skin_dark"], True, depth)
            capsule(buf, T(sh), T(e), 5.6, 5.0, palette["top_dark"], False, depth * 0.98)
    # neck + head
    neck = T(fig.neck)
    head = T(fig.head)
    capsule(buf, neck, head, 6.2, 6.6, palette["skin_dark"], True, 0.95)
    hx, hy = head
    hr = 12.4 + b * 1.6
    # hair mass sits back and above the skull
    disk(buf, (hx - hr * 0.22, hy + hr * 0.22), hr * 1.02, palette["hair"], 1.0)
    capsule(buf, (hx - hr * 0.1, hy - hr * 0.95), (hx + hr * 0.95, hy + hr * 0.1), hr * 0.5, hr * 0.3, palette["hair"], True, 1.0)
    if ch == "vale":  # ponytail out the back
        capsule(buf, (hx - hr * 0.95, hy + hr * 0.05), (hx - hr * 1.9 - 6, hy - hr * 0.7), 4.2, 1.6, palette["hair"], True, 0.96)
    if ch == "nox":  # long straight fall
        capsule(buf, (hx - hr * 0.9, hy + hr * 0.15), (hx - hr * 1.1, hy - hr * 1.5), 4.6, 3.0, palette["hair"], True, 0.96)
    # face disc drawn over the hair
    disk(buf, (hx + hr * 0.12, hy - hr * 0.05), hr * 0.82, palette["skin"], 1.03)
    capsule(buf, (hx + hr * 0.1, hy - hr * 0.2), (hx + hr * 0.34, hy - hr * 0.86), hr * 0.44, hr * 0.3, palette["skin"], True, 1.0)
    # forehead fringe
    capsule(buf, (hx - hr * 0.55, hy + hr * 0.62), (hx + hr * 0.82, hy + hr * 0.42), 3.6, 1.6, palette["hair"], True, 1.01)
    if ch == "atlas":
        capsule(buf, (hx - hr * 0.05, hy - hr * 0.55), (hx + hr * 0.55, hy - hr * 0.95), 4.6, 1.8, palette["hair"], True, 1.0)
    if ch == "nox":  # half mask
        capsule(buf, (hx + hr * 0.02, hy - hr * 0.5), (hx + hr * 0.75, hy - hr * 0.62), 5.0, 3.4, palette["boot"], True, 1.02)
    # face marks
    disk(buf, (hx + hr * 0.5, hy + hr * 0.1), 1.7, palette["eye"], 1.0, False)
    capsule(buf, (hx + hr * 0.18, hy - hr * 0.02), (hx + hr * 0.42, hy + hr * 0.22), 1.0, 0.8, palette["hair"], False, 0.9)
    capsule(buf, (hx + hr * 0.6, hy - hr * 0.12), (hx + hr * 0.9, hy - hr * 0.16), 1.3, 1.0, palette["skin"], False, 1.06)
    capsule(buf, (hx + hr * 0.3, hy - hr * 0.5), (hx + hr * 0.6, hy - hr * 0.52), 1.0, 0.7, palette["skin_dark"], False, 0.98)
    if ch == "nox":
        capsule(buf, (hx - hr * 0.9, hy + hr * 0.1), (hx - hr * 0.9, hy - hr * 1.6), 3.0, 1.4, palette["hair"], True, 0.97)
    if ch == "cinder":  # scarf tail
        capsule(buf, (neck[0] - 5, neck[1] + 3), (neck[0] - 17, neck[1] + 15), 3.4, 1.4, palette["accent"], True, 0.98)
    if ch == "nox":  # scarf tail
        capsule(buf, (neck[0] - 6, neck[1] + 2), (neck[0] - 18, neck[1] + 10), 3.4, 1.2, palette["accent"], True, 0.98)
    outline(buf, (18, 16, 26), 2)
    return to_image(buf)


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
    heavy = 1.06 if ch != "atlas" else 1.0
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
    return clips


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
        clips = build_clips(ch)
        frames = []
        index = {}
        for name, poses in clips:
            index[name] = [len(frames), len(poses)]
            for pose in poses:
                frames.append(draw_figure(pose, PALETTES[ch], ch))
        rows = (len(frames) + COLS - 1) // COLS
        W, H = COLS * CELL_W, rows * CELL_H
        canvas = bytearray(W * H * 4)
        frame_feet = []
        for i, frame in enumerate(frames):
            fx, fy = (i % COLS) * CELL_W, (i // COLS) * CELL_H
            last_pixel = next(pixel for pixel in range(len(frame) - 1, -1, -1) if frame[pixel][3])
            frame_feet.append(last_pixel // CELL_W + 1)
            row_bytes = [bytes(sum((list(px) for px in frame[y * CELL_W:(y + 1) * CELL_W]), [])) for y in range(CELL_H)]
            for y in range(CELL_H):
                dst = ((fy + y) * W + fx) * 4
                canvas[dst:dst + CELL_W * 4] = row_bytes[y]
        png(ASSETS / f"{ch}.png", W, H, canvas)
        (ASSETS / f"{ch}.json").write_text(json.dumps({
            "character": ch, "cell": [CELL_W, CELL_H], "cols": COLS, "rows": rows,
            "feet": FEET_Y, "frame_feet": frame_feet, "frame_count": len(frames), "clips": index,
            "source": "procedural original pixel art (tools/pixel_figure.py)",
        }, indent=2) + "\n")
        print(ch, "frames", len(frames), "sheet", W, "x", H)


if __name__ == "__main__":
    main()

"""Bake the sprite effect library (assets/vfx/*.png + assets/vfx/vfx.json).

    PYTHONDONTWRITEBYTECODE=1 python3 tools/vfx_baker.py

Every effect is drawn procedurally with numpy (fixed seeds, so re-baking is
reproducible).  Additive effects are stored as white/coloured light on black
alpha; "tint" effects are near-white so the runtime can colour them per
fighter."""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "vfx"
MAX_W = 4096


class Frame:
    def __init__(self, w, h):
        self.w, self.h = w, h
        ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
        self.X = xs + 0.5
        self.Y = ys + 0.5
        self.rgb = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)

    def light(self, mask, colour, strength=1.0):
        """Add light (premultiplied) where mask (0..1) is set."""
        c = np.array(colour, np.float32) / 255.0
        m = np.clip(mask * strength, 0.0, 4.0)
        self.rgb += m[..., None] * c
        self.a = np.maximum(self.a, np.clip(m, 0.0, 1.0))

    def paint(self, mask, colour, alpha=1.0):
        """Normal-blend paint (for dust and shadow effects)."""
        c = np.array(colour, np.float32) / 255.0
        m = np.clip(mask * alpha, 0.0, 1.0)
        self.rgb = self.rgb * (1.0 - m[..., None]) + c * m[..., None]
        self.a = self.a + m * (1.0 - self.a)

    def glow(self, cx, cy, r, colour, strength=1.0):
        d2 = (self.X - cx) ** 2 + (self.Y - cy) ** 2
        self.light(np.exp(-d2 / (2.0 * r * r)), colour, strength)

    def disk(self, cx, cy, r, colour, soft=1.5, strength=1.0):
        d = np.sqrt((self.X - cx) ** 2 + (self.Y - cy) ** 2)
        self.light(np.clip((r - d) / soft + 0.5, 0.0, 1.0), colour, strength)

    def streak(self, x0, y0, x1, y1, w0, w1, colour, strength=1.0):
        dx, dy = x1 - x0, y1 - y0
        seg = dx * dx + dy * dy or 1e-6
        t = np.clip(((self.X - x0) * dx + (self.Y - y0) * dy) / seg, 0.0, 1.0)
        px, py = x0 + dx * t, y0 + dy * t
        d = np.sqrt((self.X - px) ** 2 + (self.Y - py) ** 2)
        w = w0 + (w1 - w0) * t
        self.light(np.clip(1.0 - d / np.maximum(w, 0.3), 0.0, 1.0) ** 1.5, colour, strength)

    def ring(self, cx, cy, r, width, colour, strength=1.0):
        d = np.sqrt((self.X - cx) ** 2 + (self.Y - cy) ** 2)
        self.light(np.exp(-((d - r) ** 2) / (2.0 * width * width)), colour, strength)

    def arc(self, cx, cy, r, a0, a1, width, colour, strength=1.0):
        """Crescent from angle a0 to a1 (radians), thickest in the middle."""
        d = np.sqrt((self.X - cx) ** 2 + (self.Y - cy) ** 2)
        ang = np.arctan2(self.Y - cy, self.X - cx)
        lo, span = min(a0, a1), abs(a1 - a0)
        rel = np.mod(ang - lo, 2 * math.pi)
        t = np.clip(rel / max(1e-3, span), 0.0, 1.0)
        inside = rel <= span
        w = width * np.sin(t * math.pi) + 0.6
        self.light(np.where(inside, np.exp(-((d - r) ** 2) / (2.0 * w * w)), 0.0), colour, strength)

    def rgba(self):
        a = np.clip(self.a, 0.0, 1.0)
        rgb = np.clip(self.rgb / np.maximum(a, 1e-4)[..., None], 0.0, 1.0)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = (rgb * 255).astype(np.uint8)
        out[..., 3] = (a * 255).astype(np.uint8)
        out[a <= 0.003] = 0
        return out


def _ease(t):
    return 1.0 - (1.0 - t) ** 3


WHITE = (255, 255, 255)
WARM = (255, 236, 186)
GOLD = (255, 204, 92)
ORANGE = (255, 132, 40)
CYAN = (150, 230, 255)


def spark(n, size, rays, gold=False, seed=1):
    rng = np.random.RandomState(seed)
    angles = rng.uniform(0, 2 * math.pi, rays)
    lengths = rng.uniform(0.55, 1.0, rays)
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(size, size)
        c = size / 2
        core = (1.0 - t) ** 1.6
        f.glow(c, c, size * (0.08 + 0.10 * _ease(t)), GOLD if gold else WARM, 1.6 * core)
        f.disk(c, c, size * 0.07 * (1.0 - t), WHITE, strength=1.2 * core)
        reach = size * 0.46 * _ease(min(1.0, t * 1.6))
        for a, ln in zip(angles, lengths):
            r0 = reach * 0.25 + size * 0.02
            r1 = reach * ln
            col = GOLD if gold else (WARM if ln > 0.8 else WHITE)
            f.streak(c + math.cos(a) * r0, c + math.sin(a) * r0, c + math.cos(a) * r1, c + math.sin(a) * r1,
                     size * 0.022 * (1.0 - t * 0.7), 0.4, col, 1.3 * (1.0 - t))
        if gold:
            for k in range(4):
                a = k * math.pi / 2 + math.pi / 4
                ln = size * 0.42 * (1.0 - t * 0.4)
                f.streak(c - math.cos(a) * ln, c - math.sin(a) * ln, c + math.cos(a) * ln, c + math.sin(a) * ln,
                         size * 0.012, size * 0.012, WHITE, 0.9 * (1.0 - t))
        frames.append(f.rgba())
    return frames


def guard(n, size):
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(size, size)
        c = size / 2
        f.ring(c, c, size * (0.18 + 0.22 * _ease(t)), size * 0.035, WHITE, 1.4 * (1.0 - t))
        f.ring(c, c, size * (0.10 + 0.14 * _ease(t)), size * 0.02, WHITE, 0.8 * (1.0 - t))
        for k in range(6):
            a = k * math.pi / 3 + t * 0.6
            r = size * (0.2 + 0.18 * _ease(t))
            f.glow(c + math.cos(a) * r, c + math.sin(a) * r, size * 0.03, WHITE, 0.9 * (1.0 - t))
        f.glow(c, c, size * 0.14, WHITE, 0.8 * (1.0 - t) ** 2)
        frames.append(f.rgba())
    return frames


def slash(n, size):
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(size, size)
        c = size * 0.42
        sweep = _ease(min(1.0, t * 1.5))
        a0 = -2.1
        a1 = a0 + 2.6 * sweep
        fade = 1.0 if t < 0.5 else 1.0 - (t - 0.5) * 2.0
        f.arc(c, size * 0.5, size * 0.36, a0, a1, size * 0.05, WHITE, 1.2 * fade)
        f.arc(c, size * 0.5, size * 0.34, a0 + 0.3, a1, size * 0.018, WHITE, 1.6 * fade)
        frames.append(f.rgba())
    return frames


def ring_fx(n, size):
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(size, size)
        c = size / 2
        f.ring(c, c, size * 0.45 * _ease(t), size * (0.05 * (1.0 - t) + 0.006), WHITE, 1.3 * (1.0 - t))
        frames.append(f.rgba())
    return frames


def dust(n, size, seed=3):
    rng = np.random.RandomState(seed)
    puffs = [(rng.uniform(-0.3, 0.3), rng.uniform(-0.05, 0.05), rng.uniform(0.08, 0.15), rng.uniform(-0.3, 0.3)) for _ in range(7)]
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(size, size)
        for px, py, pr, drift in puffs:
            cx = size * (0.5 + px * (0.6 + t))
            cy = size * (0.78 + py - 0.22 * _ease(t) + drift * 0.05)
            r = size * pr * (0.7 + 1.1 * _ease(t))
            d = np.sqrt((f.X - cx) ** 2 + (f.Y - cy) ** 2)
            f.paint(np.clip((r - d) / (r * 0.5), 0.0, 1.0), (196, 186, 172), 0.55 * (1.0 - t) ** 1.2)
        frames.append(f.rgba())
    return frames


def fire_ramp(heat):
    """Heat 0..1+ -> premultiplied fire colour and alpha."""
    h = np.clip(heat, 0.0, 1.6)
    r = np.clip(h * 1.6, 0, 1)
    g = np.clip((h - 0.35) * 1.4, 0, 1)
    b = np.clip((h - 0.9) * 1.6, 0, 1)
    a = np.clip(h * 1.3, 0, 1)
    return np.stack([r, g * 0.92, b * 0.8], axis=-1), a


def flame(n, w, h, seed=5):
    rng = np.random.RandomState(seed)
    tongues = [(rng.uniform(0.32, 0.68), rng.uniform(0.55, 1.0), rng.uniform(0, 6.28), rng.uniform(0.07, 0.12)) for _ in range(7)]
    frames = []
    for i in range(n):
        ph = i / n * 2 * math.pi
        f = Frame(w, h)
        heat = np.zeros((h, w), np.float32)
        base_y = h * 0.96
        for x0, height, off, width in tongues:
            top = h * (0.96 - 0.82 * height * (0.82 + 0.18 * math.sin(ph + off)))
            for k in range(14):
                t = k / 13
                y = base_y + (top - base_y) * t
                cx = w * x0 + math.sin(ph * 2 + off + t * 3.0) * w * 0.05 * t
                r = w * width * (1.0 - t * 0.85) + 1.0
                heat += np.exp(-((f.X - cx) ** 2 + (f.Y - y) ** 2) / (2 * r * r)) * (0.15 * (1.0 - t * 0.5))
        heat *= np.clip((h - f.Y) / (h * 0.12), 0.0, 1.0)  # fade out before the bottom edge
        rgb, alpha = fire_ramp(heat * 0.8)
        f.rgb = rgb * alpha[..., None]
        f.a = alpha
        frames.append(f.rgba())
    return frames


def bolt(n, size, seed=7):
    rng = np.random.RandomState(seed)
    frames = []
    for i in range(n):
        f = Frame(size, size)
        c = size / 2
        for _ in range(4):
            a = rng.uniform(0, 2 * math.pi)
            pts = [(c, c)]
            for k in range(1, 6):
                r = size * 0.45 * k / 5
                a += rng.uniform(-0.6, 0.6)
                pts.append((c + math.cos(a) * r, c + math.sin(a) * r))
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                f.streak(x0, y0, x1, y1, size * 0.018, size * 0.008, WHITE, 1.4)
                f.streak(x0, y0, x1, y1, size * 0.05, size * 0.02, WHITE, 0.25)
        f.glow(c, c, size * 0.12, WHITE, 0.9)
        frames.append(f.rgba())
    return frames


def gale(n, size):
    frames = []
    for i in range(n):
        ph = i / n * 2 * math.pi
        f = Frame(size, size)
        c = size / 2
        for k in range(5):
            r = size * (0.14 + 0.065 * k)
            a0 = ph + k * 1.1
            f.arc(c, c, r, a0, a0 + 1.9, size * 0.03, WHITE, 1.5 - k * 0.15)
            f.arc(c, c, r, a0 + 0.2, a0 + 1.6, size * 0.012, WHITE, 1.8)
        frames.append(f.rgba())
    return frames


def shade(n, size, seed=9):
    rng = np.random.RandomState(seed)
    wisps = [(rng.uniform(0, 6.28), rng.uniform(0.15, 0.4), rng.uniform(0.06, 0.1)) for _ in range(9)]
    frames = []
    for i in range(n):
        ph = i / n * 2 * math.pi
        f = Frame(size, size)
        c = size / 2
        for a, r, w in wisps:
            ang = a + ph * 0.5
            cx = c + math.cos(ang) * size * r
            cy = c + math.sin(ang) * size * r * 0.7 - size * 0.08 * math.sin(ph + a)
            d = np.sqrt((f.X - cx) ** 2 + (f.Y - cy) ** 2)
            f.paint(np.clip((size * w - d) / (size * w * 0.6), 0.0, 1.0), (44, 16, 66), 0.75)
        for a, r, w in wisps[:5]:
            ang = a + ph * 0.5
            f.glow(c + math.cos(ang) * size * r, c + math.sin(ang) * size * r * 0.7, size * w * 0.35, (210, 120, 255), 0.5)
        frames.append(f.rgba())
    return frames


def quake(n, w, h, seed=11):
    rng = np.random.RandomState(seed)
    rocks = [(rng.uniform(-0.45, 0.45), rng.uniform(0.6, 1.4), rng.uniform(4, 9)) for _ in range(12)]
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(w, h)
        gy = h * 0.82
        f.ring(w / 2, gy, w * 0.45 * _ease(t), h * 0.04, WARM, 1.0 * (1.0 - t))
        for px, speed, r in rocks:
            x = w / 2 + px * w * (0.3 + 0.7 * _ease(t))
            y = gy - h * 0.7 * speed * (t * (1.2 - t)) * 1.6
            d = np.sqrt((f.X - x) ** 2 + (f.Y - y) ** 2)
            f.paint(np.clip((r - d) / 1.5 + 0.5, 0.0, 1.0), (92, 74, 60), 1.0 - t * 0.6)
        f.glow(w / 2, gy, w * 0.1, ORANGE, 0.9 * (1.0 - t))
        frames.append(f.rgba())
    return frames


def orb(n, size):
    frames = []
    for i in range(n):
        ph = i / n * 2 * math.pi
        f = Frame(size, size)
        c = size / 2
        f.glow(c, c, size * 0.2, WHITE, 0.9)
        f.disk(c, c, size * 0.11, WHITE, strength=1.3)
        for k in range(3):
            a = ph + k * 2.1
            f.arc(c, c, size * 0.2, a, a + 1.4, size * 0.014, WHITE, 0.9)
        f.streak(c - size * 0.45, c, c - size * 0.08, c, size * 0.02, size * 0.07, WHITE, 0.6)
        frames.append(f.rgba())
    return frames


def aura(n, w, h, seed=13):
    rng = np.random.RandomState(seed)
    licks = [(rng.uniform(0.15, 0.85), rng.uniform(0, 6.28), rng.uniform(0.5, 1.0)) for _ in range(10)]
    frames = []
    for i in range(n):
        ph = i / n * 2 * math.pi
        f = Frame(w, h)
        for x0, off, height in licks:
            prog = ((ph + off) % (2 * math.pi)) / (2 * math.pi)
            y = h * (0.95 - 0.85 * prog * height)
            x = w * x0 + math.sin(ph * 2 + off) * w * 0.03
            f.glow(x, y, w * 0.08 * (1.0 - prog * 0.6), WHITE, 1.3 * (1.0 - prog))
            f.streak(x, y, x, y + h * 0.12, w * 0.02, 0.5, WHITE, 0.8 * (1.0 - prog))
        f.ring(w / 2, h * 0.93, w * 0.38, h * 0.012, WHITE, 0.5)
        frames.append(f.rgba())
    return frames


def ko(n, size, seed=17):
    rng = np.random.RandomState(seed)
    rays = rng.uniform(0, 2 * math.pi, 18)
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(size, size)
        c = size / 2
        f.glow(c, c, size * (0.1 + 0.2 * _ease(t)), GOLD, 1.8 * (1.0 - t) ** 1.5)
        for a in rays:
            ln = size * 0.48 * _ease(min(1.0, t * 1.4))
            f.streak(c, c, c + math.cos(a) * ln, c + math.sin(a) * ln, size * 0.02 * (1.0 - t), 0.5, WARM, 1.2 * (1.0 - t))
        f.ring(c, c, size * 0.46 * _ease(t), size * 0.02, WHITE, 1.0 * (1.0 - t))
        frames.append(f.rgba())
    return frames


def pillar(n, w, h):
    frames = []
    for i in range(n):
        ph = i / n * 2 * math.pi
        f = Frame(w, h)
        core_w = w * (0.18 + 0.03 * math.sin(ph * 2))
        d = np.abs(f.X - w / 2)
        f.light(np.exp(-(d ** 2) / (2 * core_w * core_w)) * np.clip(f.Y / (h * 0.1), 0, 1), WHITE, 1.1)
        f.light(np.exp(-(d ** 2) / (2 * (core_w * 0.35) ** 2)), WHITE, 1.4)
        for k in range(4):
            y = (h * (k / 4 + ph / (2 * math.pi) / 4)) % h
            f.ring(w / 2, y, w * 0.32, h * 0.008, WHITE, 0.5)
        frames.append(f.rgba())
    return frames


# name: (builder, args, pivot (fraction), blend, tint, loop, fps)
EFFECTS = {
    "spark_light": (spark, (8, 192, 7), (0.5, 0.5), "add", False, False, 30),
    "spark_heavy": (spark, (10, 256, 12), (0.5, 0.5), "add", False, False, 30),
    "spark_counter": (lambda n, s, r: spark(n, s, r, gold=True, seed=4), (10, 288, 14), (0.5, 0.5), "add", False, False, 30),
    "guard": (guard, (8, 224), (0.5, 0.5), "add", True, False, 30),
    "slash": (slash, (7, 256), (0.42, 0.5), "add", True, False, 30),
    "ring": (ring_fx, (8, 256), (0.5, 0.5), "add", True, False, 30),
    "dust": (dust, (10, 192), (0.5, 0.78), "mix", False, False, 30),
    "flame": (flame, (8, 192, 256), (0.5, 0.95), "add", False, True, 20),
    "bolt": (bolt, (6, 256), (0.5, 0.5), "add", True, True, 20),
    "gale": (gale, (8, 256), (0.5, 0.5), "add", True, True, 24),
    "shade": (shade, (8, 256), (0.5, 0.5), "mix", False, True, 16),
    "quake": (quake, (8, 320, 160), (0.5, 0.82), "mix", False, False, 24),
    "orb": (orb, (6, 192), (0.5, 0.5), "add", True, True, 24),
    "aura": (aura, (8, 256, 320), (0.5, 0.93), "add", True, True, 20),
    "ko": (ko, (12, 384), (0.5, 0.5), "add", False, False, 30),
    "pillar": (pillar, (8, 192, 384), (0.5, 1.0), "add", True, True, 24),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    index = {}
    for name, (builder, args, pivot, blend, tint, loop, fps) in EFFECTS.items():
        frames = builder(*args)
        h, w = frames[0].shape[:2]
        cols = max(1, min(len(frames), MAX_W // w))
        rows = (len(frames) + cols - 1) // cols
        sheet = np.zeros((rows * h, cols * w, 4), np.uint8)
        for i, fr in enumerate(frames):
            r, c = divmod(i, cols)
            sheet[r * h:(r + 1) * h, c * w:(c + 1) * w] = fr
        Image.fromarray(sheet).save(OUT / f"{name}.png", compress_level=9)
        index[name] = {"frames": len(frames), "size": [w, h], "cols": cols, "pivot": [round(pivot[0] * w, 1), round(pivot[1] * h, 1)],
                       "blend": blend, "tint": tint, "loop": loop, "fps": fps}
        print(f"{name:14s} {len(frames):2d} frames {w}x{h}")
    (OUT / "vfx.json").write_text(json.dumps(index, indent=1) + "\n")
    print(f"VFX_BAKE effects={len(index)}")


if __name__ == "__main__":
    main()

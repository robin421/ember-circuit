"""Assemble layered stages (assets/stages/<id>/*.png) and write stages/<id>.json.

    PYTHONDONTWRITEBYTECODE=1 python3 tools/stage_painter.py

Each stage is an AI-painted backdrop (assets/source/stages/<id>.png, prompts
in assets/source/stages.md) scrolled at half the camera speed, plus a
procedurally painted foreground layer that frames the screen corners and
scrolls faster than the fighters.  The world is 1280 px wide, the floor line
is y=420 and the camera sees 960x540 at zoom 1; a layer with parallax p is
960 + 320*p px wide.  Foregrounds are painted at 2 px per world px with 2x
supersampling; everything is deterministic."""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "stages"
SRC = ROOT / "assets" / "source" / "stages"
DATA = ROOT / "stages"
VIEW_W, WORLD_W = 960, 1280
SCALE, SS = 2, 2
FLOOR = 420
BACKDROP_PARALLAX = 0.5
PAD = 0.08  # mirrored floor added below each painting so shake never shows an edge


def layer_width(parallax):
    return int(round(VIEW_W + (WORLD_W - VIEW_W) * parallax))


class Paint:
    """RGBA float canvas in world px (origin at the layer's top-left)."""

    def __init__(self, w, y0, y1):
        self.w, self.y0, self.y1 = w, y0, y1
        self.k = SCALE * SS
        self.W, self.H = int(w * self.k), int((y1 - y0) * self.k)
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)
        ys, xs = np.mgrid[0:self.H, 0:self.W].astype(np.float32)
        self.X = xs / self.k
        self.Y = ys / self.k + y0

    def _over(self, mask, colour, alpha=1.0):
        c = np.array(colour[:3], np.float32) / 255.0
        m = np.clip(mask, 0, 1) * alpha
        self.rgb = self.rgb * (1 - m[..., None]) + c * m[..., None]
        self.a = self.a + m * (1 - self.a)

    def _mask(self, draw_fn):
        img = Image.new("L", (self.W, self.H), 0)
        draw_fn(ImageDraw.Draw(img), lambda x, y: (x * self.k, (y - self.y0) * self.k))
        return np.asarray(img, np.float32) / 255.0

    def poly(self, pts, colour, alpha=1.0):
        mask = self._mask(lambda d, t: d.polygon([t(x, y) for x, y in pts], fill=255))
        self._over(mask, colour, alpha)
        return mask

    def rect(self, x0, y0, x1, y1, colour, alpha=1.0):
        return self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], colour, alpha)

    def ellipse(self, cx, cy, rx, ry, colour, alpha=1.0):
        mask = self._mask(lambda d, t: d.ellipse([t(cx - rx, cy - ry), t(cx + rx, cy + ry)], fill=255))
        self._over(mask, colour, alpha)

    def line(self, pts, width, colour, alpha=1.0):
        mask = self._mask(lambda d, t: d.line([t(x, y) for x, y in pts], fill=255, width=max(1, int(width * self.k)), joint="curve"))
        self._over(mask, colour, alpha)

    def vgrad(self, y0, y1, c0, c1, alpha=1.0, x0=0, x1=None):
        x1 = self.w if x1 is None else x1
        t = np.clip((self.Y - y0) / max(1e-3, y1 - y0), 0, 1)
        c0 = np.array(c0, np.float32) / 255.0
        c1 = np.array(c1, np.float32) / 255.0
        col = c0 + (c1 - c0) * t[..., None]
        inside = ((self.Y >= y0) & (self.Y <= y1) & (self.X >= x0) & (self.X <= x1)).astype(np.float32) * alpha
        self.rgb = self.rgb * (1 - inside[..., None]) + col * inside[..., None]
        self.a = self.a + inside * (1 - self.a)

    def glow(self, cx, cy, r, colour, strength=1.0):
        d2 = (self.X - cx) ** 2 + (self.Y - cy) ** 2
        g = np.exp(-d2 / (2 * r * r)) * strength
        c = np.array(colour, np.float32) / 255.0
        self.rgb = np.clip(self.rgb + c * g[..., None] * np.maximum(self.a, 0.35)[..., None], 0, 1.4)
        self.a = np.maximum(self.a, np.clip(g * 0.85, 0, 1))

    def shade_mask(self, mask, colour, alpha):
        """Tint already-painted pixels inside mask (keeps alpha)."""
        c = np.array(colour, np.float32) / 255.0
        m = np.clip(mask, 0, 1)[..., None] * alpha
        self.rgb = self.rgb * (1 - m) + c * m

    def noise_tint(self, seed, scale, amount, mask=None):
        rng = np.random.RandomState(seed)
        gw, gh = max(2, int(self.w / scale) + 2), max(2, int((self.y1 - self.y0) / scale) + 2)
        grid = rng.rand(gh, gw).astype(np.float32)
        img = Image.fromarray((grid * 255).astype(np.uint8)).resize((self.W, self.H), Image.BICUBIC)
        n = (np.asarray(img, np.float32) / 255.0 - 0.5) * amount
        m = 1.0 if mask is None else mask
        self.rgb = np.clip(self.rgb + (n * m)[..., None], 0, 1.4)

    def save(self, path):
        a = np.clip(self.a, 0, 1)
        rgb = np.clip(self.rgb, 0, 1)
        img = np.dstack([rgb, a[..., None]])
        im = Image.fromarray((img * 255).astype(np.uint8))
        im = im.resize((self.W // SS, self.H // SS), Image.LANCZOS)
        path.parent.mkdir(parents=True, exist_ok=True)
        im.save(path, compress_level=9)
        return im


def ridge(rng, x0, x1, base, amp, step, jag=0.6):
    pts = [(x0, base)]
    x = x0
    y = base - amp * rng.uniform(0.2, 0.8)
    while x < x1:
        pts.append((x, y))
        x += step * rng.uniform(0.6, 1.4)
        y = base - amp * rng.uniform(0.15, 1.0) ** jag
    pts.append((x1, y))
    pts.append((x1, base))
    return pts


# ----------------------------------------------------------------- stages
def harbor():
    """Night harbour: bollards and a mooring chain frame the bottom corners."""
    w = layer_width(1.2)
    p = Paint(w, 0, 560)
    for cx in (60, w - 70):
        p.ellipse(cx, 512, 34, 10, (14, 18, 26))
        p.rect(cx - 22, 470, cx + 22, 512, (16, 20, 30))
        p.ellipse(cx, 470, 30, 10, (22, 28, 40))
        p.rect(cx - 22, 470, cx - 18, 512, (230, 140, 60), 0.6)
    chain = [(60 + t * 120, 492 + 26 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 18)]
    p.line(chain, 5, (12, 16, 22))
    return p, {
        "name": "九号码头 · 夜雨", "floor_ratio": 0.81,
        "light": {"ambient": [0.9, 0.94, 1.02], "rim_left": [0.95, 0.56, 0.26], "rim_right": [0.42, 0.8, 0.98]},
        "post": {"tint": [0.98, 1.0, 1.03], "saturation": 1.06, "contrast": 1.05},
        "weather": "rain", "lightning": True,
        "glows": [{"u": 0.09, "v": 0.15, "r": 46, "colour": [1.0, 0.62, 0.25], "flicker": 0.25},
                  {"u": 0.135, "v": 0.38, "r": 34, "colour": [1.0, 0.62, 0.25], "flicker": 0.3},
                  {"u": 0.93, "v": 0.37, "r": 60, "colour": [1.0, 0.8, 0.5], "flicker": 0.08}],
    }


def foundry():
    """Boss foundry: hanging chains and dark girders at the screen edges."""
    w = layer_width(1.2)
    p = Paint(w, 0, 560)
    for cx in (34, w - 40):
        for k in range(14):
            p.ellipse(cx, k * 20 + 6, 7, 11, (18, 10, 12))
    p.poly([(0, 470), (130, 560), (0, 560)], (16, 10, 12))
    p.poly([(w, 480), (w - 110, 560), (w, 560)], (16, 10, 12))
    return p, {
        "name": "熔炉工厂 · 烬王王座", "floor_ratio": 0.77,
        "light": {"ambient": [1.0, 0.86, 0.8], "rim_left": [1.0, 0.5, 0.18], "rim_right": [0.9, 0.32, 0.14]},
        "post": {"tint": [1.04, 0.96, 0.9], "saturation": 1.08, "contrast": 1.06},
        "weather": "embers", "lightning": False,
        "glows": [{"u": 0.12, "v": 0.52, "r": 80, "colour": [1.0, 0.55, 0.15], "flicker": 0.3},
                  {"u": 0.86, "v": 0.36, "r": 70, "colour": [1.0, 0.45, 0.12], "flicker": 0.2}],
    }


def snowbridge():
    """Dawn snow bridge: snow-capped railing posts in the bottom corners."""
    w = layer_width(1.2)
    p = Paint(w, 0, 560)
    for cx in (40, w - 46):
        p.rect(cx - 16, 470, cx + 16, 560, (44, 52, 80))
        p.rect(cx - 16, 470, cx - 12, 560, (255, 186, 196), 0.5)
        p.ellipse(cx, 470, 20, 8, (244, 246, 255))
    p.line([(0, 30), (150, 0)], 8, (40, 46, 74))
    return p, {
        "name": "黎明雪桥", "floor_ratio": 0.81,
        "light": {"ambient": [0.95, 0.96, 1.06], "rim_left": [1.0, 0.68, 0.72], "rim_right": [0.55, 0.7, 1.0]},
        "post": {"tint": [1.02, 0.99, 1.04], "saturation": 1.0, "contrast": 1.03},
        "weather": "snow", "lightning": False,
        "glows": [{"u": 0.08, "v": 0.66, "r": 90, "colour": [1.0, 0.82, 0.72], "flicker": 0.05}],
    }


def backdrop(sid, floor_ratio):
    """Pad the painting with a mirrored floor strip and place it in the world."""
    img = Image.open(SRC / f"{sid}.png").convert("RGB")
    pad = int(img.height * PAD)
    strip = img.crop((0, img.height - pad, img.width, img.height)).transpose(Image.FLIP_TOP_BOTTOM)
    strip = strip.filter(ImageFilter.GaussianBlur(2)).point(lambda v: int(v * 0.8))
    full = Image.new("RGB", (img.width, img.height + pad))
    full.paste(img, (0, 0))
    full.paste(strip, (0, img.height))
    path = OUT / sid / "backdrop.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    full.save(path, compress_level=9)
    w = layer_width(BACKDROP_PARALLAX)
    k = w / img.width
    top = FLOOR - img.height * k * floor_ratio
    return {"texture": f"res://assets/stages/{sid}/backdrop.png", "parallax": BACKDROP_PARALLAX, "y": round(top, 1),
            "height": round(full.height * k, 1), "front": False}, (w, img.height * k, top)


STAGES = {"harbor_night": harbor, "foundry": foundry, "snow_bridge": snowbridge}


def main():
    DATA.mkdir(parents=True, exist_ok=True)
    for sid, builder in STAGES.items():
        paint, meta = builder()
        back, (bw, bh, top) = backdrop(sid, meta.pop("floor_ratio"))
        glows = []
        for g in meta.pop("glows"):
            glows.append({"x": round(g["u"] * bw, 1), "y": round(top + g["v"] * bh, 1), "r": g["r"], "colour": g["colour"],
                          "flicker": g["flicker"], "parallax": BACKDROP_PARALLAX})
        fg_path = OUT / sid / "fg.png"
        paint.save(fg_path)
        front = {"texture": f"res://assets/stages/{sid}/fg.png", "parallax": 1.2, "y": paint.y0,
                 "height": paint.y1 - paint.y0, "front": True}
        doc = {"id": sid, **meta, "glows": glows, "layers": [back, front]}
        (DATA / f"{sid}.json").write_text(json.dumps(doc, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(f"{sid:13s} backdrop top={top:.0f} layers=2")
    print(f"STAGE_PAINT stages={len(STAGES)}")


if __name__ == "__main__":
    main()

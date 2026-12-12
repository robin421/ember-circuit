"""Supersampled cel rasteriser.

Shapes are written into label buffers (base colour, light term, layer group,
material) at `scale` internal pixels per logical pixel.  `finish()` resolves
three-tone cel shading, cast shadows between layers, inner contour lines, the
outer ink line and a rim mask, then box-filters down by `ss`.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

_L = np.array([0.52, -0.62, 0.58], dtype=np.float32)
LIGHT = _L / np.linalg.norm(_L)
LIGHT_2D = np.array([LIGHT[0], LIGHT[1]]) / math.hypot(LIGHT[0], LIGHT[1])
SHADOW_AT = 0.26
GLOSS_AT = {1: 0.88, 2: 0.74}
SHADOW_MUL = np.array([0.54, 0.54, 0.72], dtype=np.float32)
SHADOW_ADD = np.array([6.0, 2.0, 16.0], dtype=np.float32)
INK = np.array([26.0, 19.0, 33.0], dtype=np.float32)


def rgb(value):
    if isinstance(value, str):
        value = value.lstrip("#")
        return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16))
    return tuple(value)


def shade(colour, factor, lift=0.0):
    c = rgb(colour)
    return tuple(max(0, min(255, int(round(v * factor + lift)))) for v in c)


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))


def _shift(arr, dx, dy, fill=0):
    """Value of arr at (x + dx, y + dy) for every pixel (out of range -> fill)."""
    out = np.full_like(arr, fill)
    h, w = arr.shape[:2]
    xs0, xs1 = max(0, dx), min(w, w + dx)
    ys0, ys1 = max(0, dy), min(h, h + dy)
    xd0, yd0 = max(0, -dx), max(0, -dy)
    if xs1 > xs0 and ys1 > ys0:
        out[yd0:yd0 + (ys1 - ys0), xd0:xd0 + (xs1 - xs0)] = arr[ys0:ys1, xs0:xs1]
    return out


def _disk_offsets(radius):
    r = int(math.ceil(radius))
    out = []
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if (dx or dy) and dx * dx + dy * dy <= radius * radius + 0.25:
                out.append((dx, dy))
    return out


class Canvas:
    """Logical window (x0, y0, w, h) rendered at `scale` px per logical px."""

    def __init__(self, x0, y0, w, h, scale, ss):
        self.s = float(scale)
        self.ss = int(ss)
        self.x0 = float(x0)
        self.y0 = float(y0)
        self.W = int(math.ceil(w * scale / ss)) * ss
        self.H = int(math.ceil(h * scale / ss)) * ss
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.lit = np.ones((self.H, self.W), np.float32)
        self.gloss = np.zeros((self.H, self.W), np.uint8)
        self.group = np.zeros((self.H, self.W), np.int32)
        self.mat = np.zeros((self.H, self.W), np.int32)
        self.ink = np.zeros((self.H, self.W), bool)
        self.glow = np.zeros((self.H, self.W), bool)
        self.filled = np.zeros((self.H, self.W), bool)
        self.group_id = 0
        self._mats = {}
        self.layer()

    # ------------------------------------------------------------ plumbing
    def layer(self):
        """Start a new z-ordered part; contour lines separate parts."""
        self.group_id += 1
        return self.group_id

    def _material(self, colour):
        key = (self.group_id, colour)
        if key not in self._mats:
            self._mats[key] = len(self._mats) + 1
        return self._mats[key]

    def _window(self, x0, y0, x1, y1):
        s = self.s
        i0 = max(0, int(math.floor((x0 - self.x0) * s)) - 1)
        i1 = min(self.W, int(math.ceil((x1 - self.x0) * s)) + 2)
        j0 = max(0, int(math.floor((y0 - self.y0) * s)) - 1)
        j1 = min(self.H, int(math.ceil((y1 - self.y0) * s)) + 2)
        if i1 <= i0 or j1 <= j0:
            return None
        xs = self.x0 + (np.arange(i0, i1, dtype=np.float32) + 0.5) / s
        ys = self.y0 + (np.arange(j0, j1, dtype=np.float32) + 0.5) / s
        return (slice(j0, j1), slice(i0, i1)), xs[None, :], ys[:, None]

    def _write(self, win, mask, colour, dot, mode, depth, gloss, glow):
        if not mask.any():
            return
        col = np.array(rgb(colour), np.float32)
        if mode == "paint":
            # Recolour an existing surface: keeps its light, layer and material.
            target = mask & self.filled[win]
            self.rgb[win][target] = col * depth
            return
        if mode == "ink":
            self.rgb[win][mask] = col
            self.ink[win][mask] = True
            self.glow[win][mask] = glow
            self.filled[win][mask] = True
            return
        self.rgb[win][mask] = col * depth
        self.lit[win][mask] = dot[mask] if isinstance(dot, np.ndarray) else dot
        self.gloss[win][mask] = gloss
        self.group[win][mask] = self.group_id
        self.mat[win][mask] = self._material(tuple(int(c) for c in col * depth))
        self.ink[win][mask] = False
        self.glow[win][mask] = glow
        self.filled[win][mask] = True

    # ---------------------------------------------------------- primitives
    def capsule(self, a, b, r0, r1, colour, mode="solid", depth=1.0, gloss=0, glow=False):
        ax, ay = a
        bx, by = b
        rm = max(r0, r1)
        found = self._window(min(ax, bx) - rm, min(ay, by) - rm, max(ax, bx) + rm, max(ay, by) + rm)
        if found is None:
            return
        win, X, Y = found
        dx, dy = bx - ax, by - ay
        seg = dx * dx + dy * dy
        if seg < 1e-9:
            t = np.zeros_like(X + Y)
        else:
            t = np.clip(((X - ax) * dx + (Y - ay) * dy) / seg, 0.0, 1.0)
        vx = X - (ax + dx * t)
        vy = Y - (ay + dy * t)
        r = r0 + (r1 - r0) * t
        d2 = vx * vx + vy * vy
        mask = d2 <= r * r
        dot = None
        if mode == "solid":
            inv = 1.0 / np.maximum(r, 1e-3)
            nz = np.sqrt(np.clip(1.0 - d2 * inv * inv, 0.0, 1.0))
            dot = vx * inv * LIGHT[0] + vy * inv * LIGHT[1] + nz * LIGHT[2]
        self._write(win, mask, colour, dot, mode, depth, gloss, glow)

    def ellipse(self, c, rx, ry, colour, angle=0.0, mode="solid", depth=1.0, gloss=0, glow=False):
        cx, cy = c
        rm = max(rx, ry)
        found = self._window(cx - rm, cy - rm, cx + rm, cy + rm)
        if found is None:
            return
        win, X, Y = found
        ca, sa = math.cos(angle), math.sin(angle)
        px, py = X - cx, Y - cy
        u = (px * ca + py * sa) / rx
        v = (-px * sa + py * ca) / ry
        d2 = u * u + v * v
        mask = d2 <= 1.0
        dot = None
        if mode == "solid":
            nx = u * ca - v * sa
            ny = u * sa + v * ca
            nz = np.sqrt(np.clip(1.0 - d2, 0.0, 1.0))
            dot = nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]
        self._write(win, mask, colour, dot, mode, depth, gloss, glow)

    def disk(self, c, r, colour, **kw):
        self.ellipse(c, r, r, colour, **kw)

    def polygon(self, points, colour, mode="solid", depth=1.0, gloss=0, normal=None, glow=False):
        """Filled polygon.  normal=None gives a pillow normal from the bounds;
        a 3-tuple gives a flat facet."""
        if len(points) < 3:
            return
        xs = [p[0] for p in points]
        ys = [p[1] for p in points]
        found = self._window(min(xs), min(ys), max(xs), max(ys))
        if found is None:
            return
        win, X, Y = found
        j0, i0 = win[0].start, win[1].start
        h, w = win[0].stop - j0, win[1].stop - i0
        img = Image.new("1", (w, h), 0)
        s = self.s
        local = [((x - self.x0) * s - i0 - 0.5, (y - self.y0) * s - j0 - 0.5) for x, y in points]
        ImageDraw.Draw(img).polygon(local, fill=1)
        mask = np.array(img, dtype=bool)
        dot = None
        if mode == "solid":
            if normal is not None:
                n = np.array(normal, np.float32)
                n /= np.linalg.norm(n)
                dot = float(n @ LIGHT)
            else:
                cx = (min(xs) + max(xs)) * 0.5
                cy = (min(ys) + max(ys)) * 0.5
                ex = max(1.0, (max(xs) - min(xs)) * 0.62)
                ey = max(1.0, (max(ys) - min(ys)) * 0.62)
                u = np.clip((X - cx) / ex, -1, 1)
                v = np.clip((Y - cy) / ey, -1, 1)
                nz = np.sqrt(np.clip(1.0 - (u * u + v * v) * 0.5, 0.0, 1.0))
                dot = u * 0.7 * LIGHT[0] + v * 0.7 * LIGHT[1] + nz * LIGHT[2] + (X * 0)
        self._write(win, mask, colour, dot, mode, depth, gloss, glow)

    def stroke(self, points, w0, w1, colour, mode="ink", depth=1.0, glow=False):
        """Polyline of capsules tapering from w0 to w1 (radius, logical px)."""
        n = len(points) - 1
        for i in range(n):
            ra = w0 + (w1 - w0) * (i / n)
            rb = w0 + (w1 - w0) * ((i + 1) / n)
            self.capsule(points[i], points[i + 1], ra, rb, colour, mode=mode, depth=depth, glow=glow)

    # -------------------------------------------------------------- resolve
    def finish(self, outline=1.25, inner=0.62, detail=0.42, rim=1.6):
        """Resolve to (rgba uint8 at scale/ss, rim mask LA uint8 at half that).

        Widths are in output pixels."""
        ss = self.ss
        unit = float(ss)  # internal px per output px
        filled = self.filled
        base = self.rgb
        surf = filled & ~self.ink

        # Cast shadow: a later layer between this pixel and the light.
        k = int(round(2.4 * self.s / 2.0))
        ox, oy = int(round(LIGHT_2D[0] * k)), int(round(LIGHT_2D[1] * k))
        over = _shift(self.group, ox, oy)
        cast = surf & (over > self.group)
        shadow = surf & ((self.lit < SHADOW_AT) | cast)
        hi = surf & ~shadow & (((self.gloss == 1) & (self.lit > GLOSS_AT[1])) |
                               ((self.gloss == 2) & (self.lit > GLOSS_AT[2])))
        col = base.copy()
        col[shadow] = base[shadow] * SHADOW_MUL + SHADOW_ADD
        col[hi] = base[hi] + (255.0 - base[hi]) * 0.34

        # Contour lines between layers (on the upper layer) and thinner
        # lines between materials inside a layer.
        part_line = np.zeros_like(filled)
        for dx, dy in _disk_offsets(inner * unit):
            nb = _shift(self.group, dx, dy)
            part_line |= surf & (nb > 0) & (nb < self.group)
        mat_line = np.zeros_like(filled)
        for dx, dy in _disk_offsets(detail * unit):
            nbm = _shift(self.mat, dx, dy)
            nbg = _shift(self.group, dx, dy)
            mat_line |= surf & (nbg == self.group) & (nbm > 0) & (nbm < self.mat)
        line_col = base * 0.30 + INK * 0.70
        col[mat_line] = line_col[mat_line] * 0.8 + col[mat_line] * 0.2
        col[part_line] = line_col[part_line]

        # Outer ink line: grow the silhouette and pull the line slightly inside.
        alpha_src = Image.fromarray((filled * 255).astype(np.uint8))
        sig_out = outline * 0.72 * unit * 0.5
        grown = np.array(alpha_src.filter(ImageFilter.GaussianBlur(sig_out))) > 6
        sig_in = 0.28 * unit
        inside = np.array(alpha_src.filter(ImageFilter.GaussianBlur(sig_in))) > 250
        ring = grown & ~(inside & filled)
        glow = self.glow & filled
        col[ring & ~glow] = INK
        alpha = grown.astype(np.float32)

        # Box-filter down with premultiplied alpha.
        H, W = self.H // ss, self.W // ss
        pre = col * alpha[..., None]
        pre = pre.reshape(H, ss, W, ss, 3).mean(axis=(1, 3))
        a = alpha.reshape(H, ss, W, ss).mean(axis=(1, 3))
        out = np.zeros((H, W, 4), np.uint8)
        safe = np.maximum(a, 1e-6)[..., None]
        out[..., :3] = np.clip(np.round(pre / safe), 0, 255).astype(np.uint8)
        out[..., 3] = np.clip(np.round(a * 255.0), 0, 255).astype(np.uint8)
        out[a <= 0.0] = 0

        # Rim mask (half resolution): L = edges facing +x, A = edges facing -x.
        body = inside & filled
        reach = max(1, int(round(rim * unit)))
        right = body & ~_shift(body, reach, -reach // 3, fill=False)
        left = body & ~_shift(body, -reach, -reach // 3, fill=False)
        h2, w2 = self.H // (ss * 2), self.W // (ss * 2)
        crop_h, crop_w = h2 * ss * 2, w2 * ss * 2

        def down(m):
            return m[:crop_h, :crop_w].reshape(h2, ss * 2, w2, ss * 2).mean(axis=(1, 3))

        mask = np.zeros((h2, w2, 2), np.uint8)
        mask[..., 0] = np.clip(down(right.astype(np.float32)) * 255, 0, 255).astype(np.uint8)
        mask[..., 1] = np.clip(down(left.astype(np.float32)) * 255, 0, 255).astype(np.uint8)
        return out, mask

    def to_output(self, x, y):
        """Logical point -> output pixel coordinates."""
        return ((x - self.x0) * self.s / self.ss, (y - self.y0) * self.s / self.ss)

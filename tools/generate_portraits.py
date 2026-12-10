"""Bake the 5x4 20-fighter transparent portrait atlas (assets/roster_portraits.png).

Preserves the original 4 portraits from assets/portraits.png in tiles 0..3 and
renders high-detail 120x120 (2x scaled to 240x240) 4-tone cel-shaded arcade
pixel-art busts for fighters 4..19.
"""
import math
from pathlib import Path

from pixel_figure import BODY, BUILD, FACE, PALETTES, png
from preview_sheet import load as load_png
from roster_expansion import LOOKS, ROSTER_ORDER

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
COLS, ROWS = 5, 4
TILE = 240
PIXEL_GRID = 120  # 120x120 refined pixel clusters upscaled 2x -> 240x240


def _downsample_region(src_w, src_h, src_px, rx, ry, rw, rh, dst_size):
    out = bytearray(dst_size * dst_size * 4)
    for dy in range(dst_size):
        sy0 = ry + dy * rh / dst_size
        sy1 = ry + (dy + 1) * rh / dst_size
        iy0 = max(0, int(sy0))
        iy1 = min(src_h, max(iy0 + 1, int(math.ceil(sy1))))
        for dx in range(dst_size):
            sx0 = rx + dx * rw / dst_size
            sx1 = rx + (dx + 1) * rw / dst_size
            ix0 = max(0, int(sx0))
            ix1 = min(src_w, max(ix0 + 1, int(math.ceil(sx1))))
            r = g = b = a = count = 0
            for y in range(iy0, iy1):
                row = y * src_w
                for x in range(ix0, ix1):
                    idx = (row + x) * 4
                    alpha = src_px[idx + 3]
                    if alpha > 0:
                        r += src_px[idx] * alpha
                        g += src_px[idx + 1] * alpha
                        b += src_px[idx + 2] * alpha
                    a += alpha
                    count += 1
            di = (dy * dst_size + dx) * 4
            if count > 0 and a > 0:
                avg_a = a // count
                out[di] = min(255, r // a)
                out[di + 1] = min(255, g // a)
                out[di + 2] = min(255, b // a)
                out[di + 3] = 255 if avg_a >= 110 else 0
    return out


def _render_bust(ch):
    """Render a refined 120x120 3/4 fighting portrait bust, 2x nearest to 240x240."""
    W = H = PIXEL_GRID
    buf = [[0, 0, 0, 0] for _ in range(W * H)]
    pal = PALETTES[ch]
    if ch in LOOKS:
        body, _, _, _, outfit, hair_style = LOOKS[ch]
    else:
        body, outfit, hair_style = BODY[ch], "lapel", ch
    mass = body[1]

    def put(x, y, col):
        ix, iy = int(x), int(y)
        if 4 <= ix < W - 4 and 4 <= iy < H - 4:
            buf[iy * W + ix] = [col[0], col[1], col[2], 255]

    def fill_ellipse(cx, cy, rx, ry, col, hi=None, dark=None, deep=None):
        x0 = max(4, int(cx - rx - 1))
        x1 = min(W - 5, int(cx + rx + 1))
        y0 = max(4, int(cy - ry - 1))
        y1 = min(H - 5, int(cy + ry + 1))
        inv_rx2 = 1.0 / (rx * rx or 1.0)
        inv_ry2 = 1.0 / (ry * ry or 1.0)
        for y in range(y0, y1 + 1):
            dy = y - cy
            for x in range(x0, x1 + 1):
                dx = x - cx
                d = dx * dx * inv_rx2 + dy * dy * inv_ry2
                if d <= 1.0:
                    shade_v = dx * 0.62 - dy * 0.78
                    c = col
                    if hi is not None and shade_v > rx * 0.28:
                        c = hi
                    elif deep is not None and shade_v < -rx * 0.45:
                        c = deep
                    elif dark is not None and shade_v < -rx * 0.16:
                        c = dark
                    buf[y * W + x] = [c[0], c[1], c[2], 255]

    def fill_poly(pts, col, hi=None, dark=None):
        edges = list(zip(pts, pts[1:] + pts[:1]))
        edges = [(a, b) if a[1] < b[1] else (b, a) for a, b in edges]
        y0 = max(4, int(math.ceil(min(p[1] for p in pts))))
        y1 = min(H - 5, int(math.floor(max(p[1] for p in pts))))
        mx = sum(p[0] for p in pts) / len(pts)
        my = sum(p[1] for p in pts) / len(pts)
        for y in range(y0, y1 + 1):
            xs = sorted(ax + (y - ay) * (bx - ax) / (by - ay)
                        for (ax, ay), (bx, by) in edges if ay <= y < by)
            for l, r in zip(xs[::2], xs[1::2]):
                for x in range(max(4, int(math.ceil(l))), min(W - 5, int(math.floor(r))) + 1):
                    c = col
                    if hi is not None and (x - mx) * 0.65 - (y - my) * 0.75 > 5.5:
                        c = hi
                    elif dark is not None and (x - mx) * 0.65 - (y - my) * 0.75 < -5.5:
                        c = dark
                    buf[y * W + x] = [c[0], c[1], c[2], 255]

    def thick_line(a, b, rad, col):
        ax, ay = a
        bx, by = b
        dx, dy = bx - ax, by - ay
        seg2 = dx * dx + dy * dy or 1.0
        x0 = max(4, int(min(ax, bx) - rad - 1))
        x1 = min(W - 5, int(max(ax, bx) + rad + 1))
        y0 = max(4, int(min(ay, by) - rad - 1))
        y1 = min(H - 5, int(max(ay, by) + rad + 1))
        r2 = rad * rad
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                t = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / seg2))
                px = ax + dx * t
                py = ay + dy * t
                if (x - px) ** 2 + (y - py) ** 2 <= r2:
                    buf[y * W + x] = [col[0], col[1], col[2], 255]

    skin = pal["skin"]
    skin_dark = pal["skin_dark"]
    skin_deep = tuple(max(0, int(c * 0.72)) for c in skin_dark)
    skin_hi = pal["skin_hi"]
    top = pal["top"]
    top_dark = pal["top_dark"]
    top_deep = tuple(max(0, int(c * 0.68)) for c in top_dark)
    top_hi = pal["top_hi"]
    hair = pal["hair"]
    hair_hi = pal["hair_hi"]
    hair_dark = tuple(max(0, int(c * 0.65)) for c in hair)
    trim = pal["trim"]
    accent = pal["accent"]
    accent2 = pal["accent2"]
    glove = pal["glove"]
    glove_hi = pal["glove_hi"]

    # v1.2: all fighters are unarmed, so no back weapon silhouettes are drawn.
    face_kit = FACE[ch]
    female = BUILD[ch][5] > 0.05

    # Dynamic 3/4 shoulders, trapezius & chest.
    sh_w = min(44, int(31 * (0.85 + 0.25 * mass)))
    bare_chest = outfit == "wrap" or ch in ("dae", "amadou")
    t_main = skin if bare_chest else top
    t_sh = skin_dark if bare_chest else top_dark
    t_dp = skin_deep if bare_chest else top_deep
    t_lt = skin_hi if bare_chest else top_hi
    fill_poly([(60 - sh_w, 115), (60 - sh_w + 5, 76), (60 + sh_w - 3, 74), (60 + sh_w + 3, 115)], t_main, t_lt, t_sh)
    fill_ellipse(60 - sh_w + 10, 84, 13, 11, t_main, t_lt, t_sh, t_dp)
    fill_ellipse(60 + sh_w - 9, 82, 13, 11, t_main, t_lt, t_sh, t_dp)
    if bare_chest:
        thick_line((44, 92), (76, 92), 1.6, skin_dark)
        thick_line((60, 82), (60, 108), 1.4, skin_dark)

    # Costume folds & collar styling.
    if outfit == "lapel":
        thick_line((47, 72), (72, 112), 5.0, trim)
        thick_line((76, 72), (55, 110), 4.2, top_hi)
        thick_line((51, 75), (72, 108), 1.6, top_dark)
    elif outfit == "sash":
        fill_poly([(36, 78), (49, 75), (82, 115), (66, 115)], accent2, trim, top_dark)
        thick_line((41, 77), (74, 114), 1.8, trim)
    elif outfit == "pad":
        fill_poly([(37, 79), (84, 79), (80, 109), (41, 109)], top_hi, trim, top)
        thick_line((39, 91), (82, 91), 3.0, trim)
        thick_line((41, 95), (80, 95), 1.5, top_dark)
    elif outfit == "stripe":
        thick_line((72, 77), (76, 114), 4.2, accent2)
        thick_line((43, 78), (40, 114), 3.6, trim)
    elif outfit == "belt":
        thick_line((32, 104), (88, 104), 5.8, accent2)
        thick_line((66, 101), (75, 113), 3.4, trim)
    elif outfit == "wrap":
        thick_line((40, 81), (74, 110), 3.4, accent)
        thick_line((32, 105), (88, 105), 5.2, accent2)
    elif outfit == "vest":
        fill_poly([(40, 78), (81, 78), (78, 115), (43, 115)], top, top_hi, top_dark)
        thick_line((46, 78), (49, 114), 2.8, trim)
        thick_line((74, 78), (71, 114), 2.8, trim)
    elif outfit == "mask":
        thick_line((38, 80), (82, 112), 4.2, accent2)
        thick_line((82, 80), (38, 112), 4.2, trim)

    # Neck, sternocleidomastoid shadows & collarbones.
    fill_poly([(50, 62), (70, 62), (72, 83), (48, 83)], skin_dark, skin, skin_deep)
    thick_line((46, 82), (56, 85), 1.6, skin_hi)
    thick_line((74, 82), (64, 85), 1.6, skin_hi)

    # Sculpted 3/4 head, ear, jawline & cheekbones.
    fill_ellipse(41, 49, 4.5, 6.0, skin_dark, skin, skin_deep)
    jaw_w = {"pointed": 0.88, "round": 1.0, "square": 1.04, "heavy": 1.12}[face_kit[3]]
    fill_ellipse(60, 46, 20.5 * (0.94 if female else 1.0), 23.0, skin, skin_hi, skin_dark, skin_deep)
    chin_y = 74 if face_kit[3] == "pointed" else (73 if face_kit[3] == "heavy" else 71)
    fill_poly([(60 - 11 * jaw_w, 60), (60 + 14 * jaw_w, 59), (60 + 10 * jaw_w, 71), (57, chin_y)], skin, skin_hi, skin_dark)
    fill_poly([(43, 55), (50, 68), (58, 70), (49, 53)], skin_dark, skin, skin_deep)
    beard_kind = face_kit[4]
    if beard_kind == "stubble":
        fill_poly([(47, 60), (75, 59), (71, 72), (57, 73), (46, 66)], skin_dark, skin, skin_deep)
    elif beard_kind == "goatee":
        fill_poly([(58, 64), (69, 64), (67, 73), (60, 73)], hair, hair_hi, hair_dark)
    elif beard_kind == "mustache":
        thick_line((55, 58), (73, 57), 2.0, hair)
        thick_line((55, 58), (52, 64), 1.6, hair)

    # Per-character signature headgear first; generic hair styles as fallback.
    custom_hair = True
    if ch == "suri":
        fill_poly([(40, 41), (40, 22), (50, 14), (58, 21), (66, 13), (79, 27), (77, 36), (51, 36)], hair, hair_hi, hair_dark)
        thick_line((39, 33), (80, 33), 3.6, accent2)
        thick_line((39, 34), (24, 46), 2.6, accent)
    elif ch == "ren":
        fill_poly([(38, 38), (40, 20), (62, 16), (80, 24), (80, 36)], top, top_hi, top_dark)
        thick_line((60, 35), (94, 34), 3.0, (34, 34, 44))
        fill_ellipse(66, 27, 3.0, 3.0, trim)
    elif ch == "ayu":
        fill_poly([(34, 50), (38, 22), (62, 17), (84, 30), (78, 48), (66, 44), (56, 34), (44, 42)], hair, hair_hi, hair_dark)
        thick_line((48, 26), (78, 34), 2.0, accent)
    elif ch == "rafa":
        fill_poly([(40, 38), (38, 12), (46, 4), (52, 14), (58, 2), (64, 13), (71, 4), (78, 20), (79, 36)], accent2, trim, hair)
    elif ch == "dae":
        fill_poly([(52, 26), (58, 18), (66, 19), (70, 27), (62, 30)], hair, hair_hi, hair_dark)
    elif ch == "celine":
        fill_poly([(36, 56), (38, 24), (60, 18), (82, 28), (80, 40), (62, 37), (46, 44), (44, 58)], hair, hair_hi, hair_dark)
    elif ch == "tariq":
        fill_poly([(38, 40), (40, 20), (62, 15), (82, 26), (80, 37)], accent2, accent, top_dark)
        thick_line((38, 33), (81, 33), 3.0, accent)
        thick_line((39, 34), (22, 46), 2.8, accent2)
        fill_poly([(50, 60), (77, 60), (71, 73), (54, 73)], hair, hair_hi, hair_dark)
    elif ch == "luana":
        for ox, oy, r in ((40, 38, 9), (46, 25, 10), (60, 22, 10), (73, 28, 9), (37, 49, 8.5)):
            fill_ellipse(ox, oy, r, r, hair, hair_hi, hair_dark)
        thick_line((40, 33), (78, 31), 3.0, accent)
    elif ch == "mei":
        fill_ellipse(35, 27, 11.5, 11.5, hair, hair_hi, hair_dark)
        fill_poly([(40, 41), (43, 24), (62, 20), (79, 28), (77, 37), (53, 36)], hair, hair_hi, hair_dark)
        thick_line((30, 18), (44, 32), 2.4, accent)
        thick_line((34, 30), (16, 46), 2.8, top_hi)
        thick_line((34, 32), (20, 56), 2.4, trim)
    elif ch == "ember":
        # Boss EMBER flaming sovereign crown hair + golden circlet
        fill_poly([(36, 40), (35, 16), (44, 6), (51, 18), (60, 4), (68, 17), (76, 8), (82, 22), (80, 38), (58, 34)], hair, hair_hi, accent2)
        thick_line((38, 33), (81, 33), 3.4, trim)
        thick_line((48, 22), (46, 10), 2.0, hair_hi)
        thick_line((60, 20), (60, 7), 2.2, hair_hi)
        thick_line((72, 22), (74, 11), 2.0, hair_hi)
    else:
        custom_hair = False
    if custom_hair:
        pass
    elif hair_style == "mask":
        fill_ellipse(60, 45, 21.5, 23.8, top, top_hi, top_dark, top_deep)
        fill_poly([(48, 25), (72, 25), (79, 46), (62, 51), (45, 43)], accent2, trim, top_dark)
        thick_line((42, 42), (80, 42), 3.4, trim)
        fill_ellipse(65, 60, 10.0, 6.8, skin, skin_hi, skin_dark)
    else:
        if hair_style == "curls":
            for ox, oy, r in ((40, 38, 9), (46, 25, 10), (60, 22, 10), (73, 28, 9), (37, 49, 8.5)):
                fill_ellipse(ox, oy, r, r, hair, hair_hi, hair_dark)
        elif hair_style == "bun":
            fill_ellipse(35, 31, 11.5, 11.5, hair, hair_hi, hair_dark)
            thick_line((41, 24), (46, 37), 2.8, trim)
            fill_poly([(40, 41), (43, 24), (62, 20), (79, 28), (77, 37), (53, 36)], hair, hair_hi, hair_dark)
        elif hair_style == "braid":
            fill_poly([(39, 44), (42, 24), (62, 20), (79, 29), (76, 37), (52, 37)], hair, hair_hi, hair_dark)
            for ox, oy in ((35, 50), (31, 62), (28, 74)):
                fill_ellipse(ox, oy, 6.4, 7.0, hair, hair_hi, hair_dark)
        elif hair_style == "sweep":
            fill_poly([(37, 44), (43, 21), (67, 19), (86, 33), (68, 36), (49, 41)], hair, hair_hi, hair_dark)
            thick_line((46, 26), (74, 28), 2.4, hair_hi)
            thick_line((52, 31), (78, 32), 1.6, trim)
        elif hair_style == "headband":
            fill_poly([(40, 39), (43, 23), (62, 20), (79, 28), (77, 36), (51, 34)], hair, hair_hi, hair_dark)
            thick_line((39, 34), (80, 34), 4.0, trim)
            thick_line((39, 36), (22, 50), 3.0, trim)
            thick_line((39, 38), (26, 56), 2.2, accent)
        else:
            fill_poly([(40, 41), (42, 23), (62, 20), (79, 28), (77, 36), (51, 36)], hair, hair_hi, hair_dark)
            thick_line((47, 26), (70, 26), 2.2, hair_hi)
            if ch == "tariq":
                fill_poly([(50, 58), (77, 58), (71, 71), (54, 71)], hair, hair_hi, hair_dark)

    # Sharp brows, expressive eyes from the shared face kit, nose & mouth.
    eye_kind, brow_kind, iris_rgb, _jaw, _beard, mouth_kind, mark_kind = face_kit
    brow_col = trim if hair_style == "mask" else (20, 16, 24)
    brow_r = {"thick": 2.6, "angry": 2.3, "thin": 1.4, "arched": 1.5}.get(brow_kind, 2.1)
    tilt = 2 if brow_kind == "angry" else 0
    thick_line((51, 39 - tilt), (62, 41 + tilt), brow_r, brow_col)
    thick_line((69, 41 + tilt), (79, 39 - tilt), brow_r, brow_col)
    if eye_kind == "shades":
        fill_poly([(50, 41), (82, 41), (80, 49), (52, 49)], (26, 20, 32))
        thick_line((54, 43), (60, 43), 1.0, (255, 214, 130))
        thick_line((71, 43), (77, 43), 1.0, (255, 240, 200))
    else:
        rows = (44, 45) if eye_kind in ("narrow", "calm") else ((43, 44, 45, 46, 47) if eye_kind == "round" else (44, 45, 46))
        for ex in (54, 71):
            for dx in range(7):
                put(ex + dx, rows[0] - 1, (18, 16, 24))
                for ry in rows:
                    put(ex + dx, ry, (246, 248, 255))
            for dx in (2, 3, 4):
                for ry in rows:
                    put(ex + dx, ry, iris_rgb)
            put(ex + 3, rows[len(rows) // 2], (14, 12, 22))
            put(ex + 2, rows[0], (255, 255, 255))
            if eye_kind == "lash" or female:
                put(ex + 7, rows[0] - 2, (18, 16, 24))
                put(ex + 6, rows[0] - 1, (18, 16, 24))
                put(ex + 7, rows[0] - 1, (18, 16, 24))
        if eye_kind == "hidden":
            fill_poly([(50, 36), (66, 34), (66, 47), (52, 46)], hair, hair_hi, hair_dark)
    thick_line((65, 46), (68, 53), 1.5, skin_hi)
    thick_line((64, 53), (68, 55), 1.3, skin_dark)
    if mouth_kind == "lips":
        lip = (196, 58, 78) if ch != "bianca" else (210, 132, 150)
        if ch == "ayu":
            lip = (92, 26, 52)
        thick_line((59, 60), (70, 59), 2.2, lip)
        thick_line((61, 59), (66, 59), 0.8, tuple(min(255, c + 50) for c in lip))
    elif mouth_kind == "grin":
        thick_line((57, 60), (72, 58), 2.0, (60, 26, 30))
        thick_line((59, 59), (70, 58), 1.0, (246, 246, 250))
    elif mouth_kind == "smirk":
        thick_line((58, 60), (69, 60), 1.6, (64, 30, 34))
        thick_line((69, 60), (73, 57), 1.4, (64, 30, 34))
    else:
        thick_line((58, 60), (71, 59), 1.7, (64, 30, 34))
    thick_line((50, 69), (68, 70), 1.4, skin_deep)
    if mark_kind == "scar":
        thick_line((47, 46), (54, 58), 1.2, (168, 64, 66))
    elif mark_kind == "earring":
        fill_ellipse(41, 57, 2.4, 2.4, accent, (255, 255, 240), accent)

    # Raised sculpted guard fists near foreground.
    fill_ellipse(35, 97, 11.5, 11.5, glove, glove_hi, top_dark, top_deep)
    fill_ellipse(84, 92, 12.2, 12.0, glove, accent, top_dark, top_deep)
    thick_line((78, 86), (90, 86), 1.8, trim)

    # Crisp accent rim highlight along right edge.
    for y in range(6, H - 6):
        for x in range(W - 7, 5, -1):
            if buf[y * W + x][3] > 0:
                buf[y * W + x] = [accent[0], accent[1], accent[2], 255]
                if x > 6 and buf[y * W + x - 1][3] > 0:
                    buf[y * W + x - 1] = [min(255, (buf[y * W + x - 1][0] + accent[0]) // 2),
                                          min(255, (buf[y * W + x - 1][1] + accent[1]) // 2),
                                          min(255, (buf[y * W + x - 1][2] + accent[2]) // 2), 255]
                break

    # Dark ink outline.
    solid = [1 if p[3] > 0 else 0 for p in buf]
    ink = [16, 15, 24, 255]
    for y in range(3, H - 3):
        for x in range(3, W - 3):
            if solid[y * W + x]:
                continue
            found = False
            for dy in (-1, 0, 1):
                row = (y + dy) * W
                if solid[row + x - 1] or solid[row + x] or solid[row + x + 1]:
                    found = True
                    break
            if found:
                buf[y * W + x] = ink

    # 2x nearest-neighbor upscale to 240x240.
    scale = TILE // PIXEL_GRID
    out = bytearray(TILE * TILE * 4)
    for y in range(H):
        for x in range(W):
            px = bytes(buf[y * W + x])
            for sy in range(scale):
                row = (y * scale + sy) * TILE
                for sx in range(scale):
                    dst = (row + x * scale + sx) * 4
                    out[dst:dst + 4] = px
    return out


def main():
    src_w, src_h, src_px = load_png(ASSETS / "portraits.png")
    quad_w, quad_h = src_w // 2, src_h // 2
    W, H = COLS * TILE, ROWS * TILE
    atlas = bytearray(W * H * 4)

    for index, ch in enumerate(ROSTER_ORDER):
        if index < 4:
            qx = (index % 2) * quad_w + 185
            qy = (index // 2) * quad_h + 14
            tile_bytes = _downsample_region(src_w, src_h, src_px, qx, qy, 355, 355, TILE)
        else:
            tile_bytes = _render_bust(ch)

        tx = (index % COLS) * TILE
        ty = (index // COLS) * TILE
        for y in range(TILE):
            src_start = y * TILE * 4
            dst_start = ((ty + y) * W + tx) * 4
            atlas[dst_start:dst_start + TILE * 4] = tile_bytes[src_start:src_start + TILE * 4]

    png(ASSETS / "roster_portraits.png", W, H, atlas)
    print(f"BAKED roster_portraits.png {W}x{H} ({len(ROSTER_ORDER)} portraits @ {PIXEL_GRID}px grid)")
    boss_bytes = _render_bust("ember")
    png(ASSETS / "boss_portrait.png", TILE, TILE, boss_bytes)
    print(f"BAKED boss_portrait.png {TILE}x{TILE}")


if __name__ == "__main__":
    main()

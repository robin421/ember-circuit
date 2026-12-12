"""Bake HD cel fighter atlases (schema 2) and the portrait sheet.

    PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py               # every fighter
    PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py --only cinder # one fighter
    PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py --check       # self-check only

Frames are cached in builds/cel_cache by a hash of the pose and the renderer
source, so re-bakes only redraw what changed.  The bake fails if a self-check
fails (see check_fighter)."""
import argparse
import hashlib
import json
import multiprocessing
import os
import sys
import time
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from cel_baker import draw, looks, poses  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "fighters"
CACHE = ROOT / "builds" / "cel_cache"
SCALE = 2
SS = 3
PAGE = 4096
PAD = 2
PORTRAIT = 512
PORTRAIT_COLS = 5
ROSTER = ["cinder", "vale", "atlas", "nox", "kofi", "suri", "jin", "mei", "akira", "ren",
          "ayu", "rafa", "dae", "celine", "bianca", "luana", "amadou", "tariq", "olga", "mateo"]
FIGHTERS = ROSTER + ["ember"]
HITBOX_TOLERANCE = 12
VRAM_PER_FIGHTER = 180 * 1024 * 1024
KICKS = {"b", "d", "crouch_b", "crouch_d", "air_b", "air_d"}
PUNCHES = {"a", "c", "crouch_a", "crouch_c", "air_a", "air_c"}
SOURCES = ["canvas.py", "draw.py", "rig.py"]


def source_hash(ch):
    """Renderer source plus this fighter's own look, so a costume tweak only
    redraws that fighter."""
    h = hashlib.sha1(f"{SCALE}/{SS}".encode())
    for name in SOURCES:
        h.update((Path(__file__).parent / name).read_bytes())
    h.update(json.dumps(looks.LOOKS[ch], sort_keys=True).encode())
    return h.hexdigest()[:12]


def frame_key(src, ch, pose):
    blob = json.dumps(pose, sort_keys=True, default=list).encode()
    return hashlib.sha1(src.encode() + ch.encode() + blob).hexdigest()


def _render(task):
    ch, pose_json, key = task
    path = CACHE / f"{key}.npz"
    if path.exists():
        return key
    rgba, mask, (ax, ay0), strikes, head = draw.render(ch, json.loads(pose_json), SCALE, SS)
    meta = json.dumps({"ax": ax, "ay0": ay0, "strikes": strikes, "head": head})
    tmp = path.with_suffix(".tmp.npz")
    np.savez_compressed(tmp, rgba=rgba, mask=mask, meta=np.frombuffer(meta.encode(), np.uint8))
    os.replace(tmp, path)
    return key


def load(key):
    with np.load(CACHE / f"{key}.npz") as data:
        meta = json.loads(bytes(data["meta"]).decode())
        return data["rgba"], data["mask"], meta


# ------------------------------------------------------------------ packing
def trim(rgba, mask):
    alpha = rgba[..., 3] > 0
    if not alpha.any():
        return None
    rows = np.where(alpha.any(axis=1))[0]
    cols = np.where(alpha.any(axis=0))[0]
    h, w = alpha.shape
    x0 = max(0, (cols[0] - PAD) & ~1)
    y0 = max(0, (rows[0] - PAD) & ~1)
    x1 = cols[-1] + 1 + PAD
    y1 = rows[-1] + 1 + PAD
    x1 += x1 & 1
    y1 += y1 & 1
    if x1 > w or y1 > h:
        grown = np.zeros((max(h, y1), max(w, x1), 4), np.uint8)
        grown[:h, :w] = rgba
        rgba = grown
        gm = np.zeros((max(h, y1) // 2 + 1, max(w, x1) // 2 + 1, mask.shape[2]), np.uint8)
        gm[:mask.shape[0], :mask.shape[1]] = mask
        mask = gm
    crop = rgba[y0:y1, x0:x1]
    mcrop = mask[y0 // 2:y1 // 2, x0 // 2:x1 // 2]
    if mcrop.shape[0] < (y1 - y0) // 2 or mcrop.shape[1] < (x1 - x0) // 2:
        full = np.zeros(((y1 - y0) // 2, (x1 - x0) // 2, mask.shape[2]), np.uint8)
        full[:mcrop.shape[0], :mcrop.shape[1]] = mcrop
        mcrop = full
    return crop, mcrop, x0, y0, int(rows[-1]) + 1


def shelf_pack(sizes):
    """sizes: [(w, h)] -> [(page, x, y)], page sizes [(w, h)]."""
    order = sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0]))
    place = [None] * len(sizes)
    pages = []
    page, x, y, shelf_h, used_w = 0, 0, 0, 0, 0
    for i in order:
        w, h = sizes[i]
        if x + w > PAGE:
            x, y = 0, y + shelf_h
            shelf_h = 0
        if y + h > PAGE:
            pages.append((used_w, y))
            page, x, y, shelf_h, used_w = page + 1, 0, 0, 0, 0
        place[i] = (page, x, y)
        x += w
        used_w = max(used_w, x)
        shelf_h = max(shelf_h, h)
    pages.append((used_w, y + shelf_h))
    return place, [((pw + 3) & ~3, (ph + 3) & ~3) for pw, ph in pages]


# ---------------------------------------------------------------- checking
def strike_candidates(ch, name, strikes):
    if name in KICKS or (name in PUNCHES and poses.is_kick(ch, name)):
        keys = ("front_foot", "back_foot", "front_knee", "back_knee")
    elif name in PUNCHES:
        keys = ("front_hand", "back_hand")
    else:
        keys = tuple(strikes)
    return [strikes[k] for k in keys if k in strikes]


def box_distance(box, point):
    bx, by, bw, bh = box
    t = HITBOX_TOLERANCE
    px, py = point
    dx = max(bx - t - px, 0, px - (bx + bw + t))
    dy = max(by - t - py, 0, py - (by + bh + t))
    return (dx * dx + dy * dy) ** 0.5


def check_fighter(ch, summary, data):
    issues = []
    heights = summary["heights"]
    idle_h = heights["idle"]
    if heights["crouch"] > idle_h * 0.72:
        issues.append(f"{ch} crouch height {heights['crouch']} > 72% of idle {idle_h}")
    if heights["low_block"] > idle_h * 0.74:
        issues.append(f"{ch} low_block height {heights['low_block']} > 74% of idle {idle_h}")
    w, h = summary["defeat_last"]
    if w < h * 2:
        issues.append(f"{ch} defeat final pose {w}x{h} is not lying down")
    for name, (sx, sy) in summary["strikes"].items():
        move = data["moves"].get(name)
        if not move or move.get("kind", "strike") != "strike" or "wave" in move:
            continue
        bx, by, bw, bh = move["hitbox"]
        if bw <= 0 or bh <= 0:
            continue
        best = None
        for pt in summary["candidates"][name]:
            dist = box_distance(move["hitbox"], pt)
            best = dist if best is None else min(best, dist)
        if best is None or best > 0:
            issues.append(f"{ch} {name} strike point misses its hitbox by {best:.0f}px")
    if summary["vram"] > VRAM_PER_FIGHTER:
        issues.append(f"{ch} atlas needs {summary['vram'] / 1048576:.0f} MB > {VRAM_PER_FIGHTER / 1048576:.0f} MB")
    if summary["outline"] < 0.9:
        issues.append(f"{ch} outline coverage {summary['outline']:.2f} < 0.90")
    return issues


def outline_coverage(rgba):
    a = rgba[..., 3] > 128
    edge = a & ~(np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1))
    if not edge.any():
        return 0.0
    luma = rgba[..., :3].astype(np.float32) @ np.array([0.3, 0.59, 0.11], np.float32)
    return float((luma[edge] < 90).mean())


# ------------------------------------------------------------------ baking
def bake_fighter(ch, write, move_data):
    clips = poses.build_clips(ch)
    src = source_hash(ch)
    unique = {}
    frames = []
    out_clips, phases, strikes, candidates, heights = {}, {}, {}, {}, {}
    defeat_last = (0, 0)
    outline = []
    clipped = []
    for name, (pose_list, phase) in clips.items():
        ids = []
        for idx, pose in enumerate(pose_list):
            rgba, mask, meta = load(frame_key(src, ch, pose))
            cut = trim(rgba, mask)
            if cut is None:
                raise SystemExit(f"{ch} {name}[{idx}] is empty")
            crop, mcrop, x0, y0, bottom = cut
            alpha = rgba[..., 3] > 0
            if alpha[0].any() or alpha[-1].any() or alpha[:, 0].any() or alpha[:, -1].any():
                clipped.append(f"{ch} {name}[{idx}] touches its render canvas edge (clipped)")
            ax = meta["ax"] - x0
            ay = bottom - y0
            digest = hashlib.sha1(crop.tobytes() + f"{ax:.2f},{ay}".encode()).hexdigest()
            if digest not in unique:
                unique[digest] = len(frames)
                frames.append((crop, mcrop, ax, ay))
            ids.append(unique[digest])
            if idx == 0 and name in ("idle", "crouch", "low_block"):
                heights[name] = int(bottom - np.where((crop[..., 3] > 0).any(axis=1))[0][0] - y0)
            if idx == 0:
                outline.append(outline_coverage(crop))
            if name == "defeat" and idx == len(pose_list) - 1:
                alpha = crop[..., 3] > 0
                ys, xs = np.where(alpha)
                defeat_last = (int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1))
            if phase and idx == phase[0]:
                # Strike points relative to the drawn anchor (bottom pixel), world px, y down.
                bottom_up = (meta["ay0"] - bottom) / SCALE
                pts = []
                for px, py in strike_candidates(ch, name, meta["strikes"]):
                    pts.append((round(px, 1), round(-(py - bottom_up), 1)))
                candidates[name] = pts
                lead = max(pts, key=lambda p: p[0]) if pts else (0.0, 0.0)
                move = (move_data or {}).get("moves", {}).get(name, {})
                if pts and len(move.get("hitbox", [])) == 4:
                    lead = min(pts, key=lambda p: box_distance(move["hitbox"], p))
                strikes[name] = [lead[0], lead[1]]
        out_clips[name] = ids
        if phase:
            phases[name] = list(phase)
    place, page_sizes = shelf_pack([(f[0].shape[1], f[0].shape[0]) for f in frames])
    vram = sum(w * h * 4 + (w // 2) * (h // 2) * 4 for w, h in page_sizes)
    table = []
    for (crop, _m, ax, ay), (page, x, y) in zip(frames, place):
        table.append([page, x, y, crop.shape[1], crop.shape[0], round(float(ax), 2), int(ay)])
    summary = {"heights": heights, "defeat_last": defeat_last, "strikes": strikes, "candidates": candidates,
               "vram": vram, "outline": float(np.mean(outline)), "frames": len(frames), "pages": page_sizes}
    if move_data is not None:
        summary["issues"] = check_fighter(ch, summary, move_data) + clipped
    if write:
        OUT.mkdir(parents=True, exist_ok=True)
        page_names, mask_names = [], []
        for p, (pw, ph) in enumerate(page_sizes):
            colour = np.zeros((ph, pw, 4), np.uint8)
            masks = np.zeros((ph // 2, pw // 2, 3), np.uint8)
            for (crop, mcrop, _ax, _ay), (page, x, y) in zip(frames, place):
                if page != p:
                    continue
                colour[y:y + crop.shape[0], x:x + crop.shape[1]] = crop
                masks[y // 2:y // 2 + mcrop.shape[0], x // 2:x // 2 + mcrop.shape[1], :2] = mcrop
            name = f"{ch}_{p}.png"
            mname = f"{ch}_mask_{p}.png"
            Image.fromarray(colour).save(OUT / name, compress_level=6)
            Image.fromarray(masks).save(OUT / mname, compress_level=6)
            page_names.append(name)
            mask_names.append(mname)
        doc = {
            "schema": 2, "character": ch, "scale": SCALE, "pages": page_names, "mask_pages": mask_names,
            "frames": table, "clips": out_clips, "phases": phases, "strikes": strikes,
            "idle_height": round(heights["idle"] / SCALE, 1),
            "source": "tools/cel_baker (HD cel, %dx, %dx supersampled)" % (SCALE, SS),
        }
        (OUT / f"{ch}.json").write_text(json.dumps(doc, separators=(",", ":")) + "\n")
    return ch, summary, frames[out_clips["idle"][0]][0]


def idle_distinctness(idles):
    masks = {}
    for ch, img in idles.items():
        alpha = Image.fromarray((img[..., 3] > 0).astype(np.uint8) * 255).resize(
            (max(1, img.shape[1] // 4), max(1, img.shape[0] // 4)))
        masks[ch] = np.array(alpha) > 127
    worst = (0.0, "", "")
    names = list(masks)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            ma, mb = masks[a], masks[b]
            h, w = max(ma.shape[0], mb.shape[0]), max(ma.shape[1], mb.shape[1])
            pa = np.zeros((h, w), bool)
            pb = np.zeros((h, w), bool)
            pa[h - ma.shape[0]:, (w - ma.shape[1]) // 2:(w - ma.shape[1]) // 2 + ma.shape[1]] = ma
            pb[h - mb.shape[0]:, (w - mb.shape[1]) // 2:(w - mb.shape[1]) // 2 + mb.shape[1]] = mb
            iou = (pa & pb).sum() / max(1, (pa | pb).sum())
            if iou > worst[0]:
                worst = (float(iou), a, b)
    return worst


def bake_portraits(write):
    tiles = []
    for ch in FIGHTERS:
        # Bust pose: arms lowered so nothing covers the face.
        pose = poses.construct((4, 2, (-72, 24), (-80, 20), (-20, 14), (22, -10)), twist=0.15, expr="calm")
        painter = draw.Painter(ch, pose, 1, 1)
        hx, hy = painter.P(painter.fig.head)
        R = painter.R
        side = R * 4.8
        window = (hx - side * 0.5 + R * 0.25, hy - R * 2.1, side, side)
        scale = PORTRAIT / side
        rgba, _m, _a, _s, _h = draw.render(ch, pose, scale, 2, window=window)
        tile = Image.fromarray(rgba).resize((PORTRAIT, PORTRAIT), Image.LANCZOS)
        tiles.append(tile)
    rows = (len(tiles) + PORTRAIT_COLS - 1) // PORTRAIT_COLS
    sheet = Image.new("RGBA", (PORTRAIT_COLS * PORTRAIT, rows * PORTRAIT), (0, 0, 0, 0))
    for i, tile in enumerate(tiles):
        sheet.alpha_composite(tile, ((i % PORTRAIT_COLS) * PORTRAIT, (i // PORTRAIT_COLS) * PORTRAIT))
    if write:
        OUT.mkdir(parents=True, exist_ok=True)
        sheet.save(OUT / "portraits.png", compress_level=6)
    return sheet


def sync_check():
    """Fast check (no rendering) that committed atlases match the clip definitions."""
    problems = []
    for ch in FIGHTERS:
        path = OUT / f"{ch}.json"
        if not path.exists():
            problems.append(f"{ch}: atlas missing")
            continue
        doc = json.loads(path.read_text())
        clips = poses.build_clips(ch)
        if doc.get("schema") != 2 or list(doc["clips"]) != list(clips):
            problems.append(f"{ch}: clip list differs from tools/cel_baker/poses.py")
            continue
        for name, (pose_list, phase) in clips.items():
            if len(doc["clips"][name]) != len(pose_list):
                problems.append(f"{ch} {name}: {len(doc['clips'][name])} frames baked, {len(pose_list)} defined")
            if phase and doc["phases"].get(name) != list(phase):
                problems.append(f"{ch} {name}: phases {doc['phases'].get(name)} != {list(phase)}")
        for page in doc["pages"] + doc["mask_pages"]:
            if not (OUT / page).exists():
                problems.append(f"{ch}: page {page} missing")
    if not (OUT / "portraits.png").exists():
        problems.append("portraits.png missing")
    for problem in problems:
        print("  ", problem)
    print(f"CEL_SYNC fighters={len(FIGHTERS)} problems={len(problems)}")
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) - 1))
    ap.add_argument("--check", action="store_true", help="verify without writing assets")
    ap.add_argument("--no-portraits", action="store_true")
    ap.add_argument("--sync-check", action="store_true", help="compare committed atlases with poses.py, no rendering")
    args = ap.parse_args()
    if args.sync_check:
        return sync_check()
    targets = [c for c in args.only.split(",") if c] or FIGHTERS
    CACHE.mkdir(parents=True, exist_ok=True)
    tasks, seen = [], set()
    for ch in targets:
        src = source_hash(ch)
        for _name, (pose_list, _ph) in poses.build_clips(ch).items():
            for pose in pose_list:
                key = frame_key(src, ch, pose)
                if key not in seen and not (CACHE / f"{key}.npz").exists():
                    seen.add(key)
                    tasks.append((ch, json.dumps(pose, default=list), key))
    t0 = time.time()
    if tasks:
        with multiprocessing.get_context("spawn").Pool(args.jobs) as pool:
            for done, _ in enumerate(pool.imap_unordered(_render, tasks, chunksize=4), 1):
                if done % 200 == 0:
                    print(f"  rendered {done}/{len(tasks)} frames ({time.time() - t0:.0f}s)", flush=True)
    print(f"RENDER frames={len(tasks)} seconds={time.time() - t0:.0f}")
    issues = []
    idles = {}
    for ch in targets:
        move_data = json.loads((ROOT / "characters" / f"{ch}.json").read_text())
        _, summary, idle = bake_fighter(ch, not args.check, move_data)
        idles[ch] = idle
        issues.extend(summary["issues"])
        pages = "+".join(f"{w}x{h}" for w, h in summary["pages"])
        print(f"{ch:7s} frames={summary['frames']:3d} pages={pages} vram={summary['vram'] / 1048576:.0f}MB "
              f"outline={summary['outline']:.2f}")
    if len(targets) > 1:
        worst = idle_distinctness({k: v for k, v in idles.items() if k != "ember"})
        print(f"IDLE_DISTINCTNESS max_iou={worst[0]:.3f} ({worst[1]} vs {worst[2]})")
        if worst[0] >= 0.80:
            issues.append(f"idle silhouettes too similar: {worst[1]} vs {worst[2]} IoU {worst[0]:.3f}")
    if not args.no_portraits and set(targets) == set(FIGHTERS):
        bake_portraits(not args.check)
        print("PORTRAITS", len(FIGHTERS))
    for issue in issues:
        print("  ISSUE", issue)
    print(f"CEL_BAKE fighters={len(targets)} issues={len(issues)}")
    return 1 if issues else 0


if __name__ == "__main__":
    sys.exit(main())

"""v2 frame-data finalizer: world scale, frame-advantage bands, chains and the linter.

The authored tables in create_data.py / roster_expansion.py / roster_lore.py keep
their v1 numbers (startup, active, recovery, damage, reach in the old 960-wide
stage). finalize() turns one authored definition into the shipped v2 move list:

* geometry is scaled to the 1280-wide world where hurtboxes match the ~180 px art;
* hitstun / blockstun are *solved* from frame-advantage bands instead of authored;
* chains follow strict light -> heavy -> special -> super tiers (acyclic);
* flurry_repeats become explicit multi-hit lists, supers / climaxes come from
  tools/supers.py templates.

Engine timing (core/combat.gd): a hit on active tick k (1-based) leaves the
attacker able to act after (A + R + 1 - k) ticks and the defender after (HS + 1)
ticks, so advantage = HS - A - R + k  =>  HS = adv + A + R - k.
"""
import copy

import supers

# --- world scale (must mirror the constants at the top of core/combat.gd) ---
H = 1.6            # horizontal geometry: offsets, widths, travel, push
V = 1.9            # vertical geometry: hurtbox heights, hitbox y / height
WALK = 1.35        # walk speed
JUMP = 1.42        # jump velocity (apex roughly doubles to ~165 px)
STAGE_LEFT = 4000
STAGE_RIGHT = 124000
CROUCH_HEIGHT = 100
PUSHBOX = 7000     # minimum grounded centre distance (1/100 px)

# --- hitstop / meter (mirrored in combat.gd for the engine) ---
HITSTOP = {"light": 8, "heavy": 11, "special": 11, "super": 4, "super_final": 16, "air_light": 8, "air_heavy": 11}

SPECIALS = ["special", "special_alt", "special_3"]
SUPERS = ["super", "climax"]
LIGHTS = ["a", "b", "crouch_a", "crouch_b"]
HEAVIES = ["c", "crouch_c"]

# Frame-advantage targets (on a first-active-frame contact): (on hit, on block).
# Bands enforced by lint(): lights +2..+4 / 0..-2, heavies +3..+6 / -4..-8, ...
BANDS = {
    "light": ((2, 4), (-2, 0)),
    "heavy": ((3, 6), (-8, -4)),
    "overhead": ((1, 3), (-6, -4)),
    "sweep": (None, (-14, -10)),
    "special": (None, (-14, -6)),
    "launcher": (None, (-24, -16)),
    "super": (None, (-32, -24)),
    "climax": (None, (-40, -30)),
}
ROLE_TARGETS = {
    #            light hit/block, heavy hit/block, special block
    "RUSHDOWN": ((4, 0), (4, -5), -8),
    "BALANCED": ((3, -1), (4, -6), -10),
    "COUNTER": ((3, -1), (5, -6), -10),
    "HYBRID": ((3, -1), (4, -6), -10),
    "ZONER": ((2, -2), (3, -7), -12),
    "GRAPPLER": ((2, -2), (3, -7), -10),
    "BOSS": ((3, -1), (5, -5), -9),
}
TOTAL_LIMIT = {"super": 100, "climax": 100}


def _scale_box(box):
    x, y, w, h = box
    return [round(x * H), round(y * V), round(w * H), round(h * V)]


def _solve(adv, active, recovery, k=1):
    return max(6, adv + active + recovery - k)


def move_class(key, move):
    if key in LIGHTS:
        return "light"
    if key in HEAVIES:
        return "heavy"
    if key == "d":
        return "overhead"
    if key == "crouch_d":
        return "sweep"
    if key in ("air_a", "air_b"):
        return "air_light"
    if key in ("air_c", "air_d"):
        return "air_heavy"
    if key in SPECIALS:
        if move.get("kind") == "command_throw":
            return "command_throw"
        if "launch" in move or "self_lift" in move:
            return "launcher"
        return "special"
    if key in SUPERS:
        return key
    return key


def _cancels_for(key, moves):
    present = lambda names: [n for n in names if n in moves]
    if key in ("a", "crouch_a"):
        return present(["b", "crouch_b", "c", "crouch_c", "crouch_d"] + SPECIALS + SUPERS)
    if key in ("b", "crouch_b"):
        return present(["c", "crouch_c", "crouch_d"] + SPECIALS + SUPERS)
    if key in HEAVIES:
        return present(SPECIALS + SUPERS)
    if key in SPECIALS:
        return present(SUPERS)
    return []


def _multi_hit(move, repeats):
    """Spread `repeats` hits over the active window and keep total damage ~constant."""
    active = int(move["active"])
    if active < repeats * 3:
        active = repeats * 3 + 2
        move["active"] = active
    step = max(3, active // repeats)
    per_hit = max(10, round(move["damage"] * (0.85 if repeats > 1 else 1.0)))
    hits = [[1 + i * step, per_hit] for i in range(repeats)]
    move["hits"] = hits
    move["damage"] = per_hit
    return move


def _finish_multi(move, adv_hit, adv_block):
    """Solve stun for every hit of a multi-hit move (keeps the victim locked between hits)."""
    hits = move["hits"]
    active, recovery = int(move["active"]), int(move["recovery"])
    gaps = [hits[i + 1][0] - hits[i][0] for i in range(len(hits) - 1)]
    move["hit_stun"] = [g + 8 for g in gaps]
    move["block_stun"] = [g + 6 for g in gaps]
    last = hits[-1][0]
    move["hitstun"] = _solve(adv_hit, active, recovery, last)
    move["blockstun"] = _solve(adv_block, active, recovery, last)
    move["multi_push"] = 150


def finalize(defn):
    """Return the shipped v2 definition for one authored v1-scale definition."""
    d = copy.deepcopy(defn)
    ident = d["id"]
    role = d.get("role", "BALANCED")
    light_t, heavy_t, special_block = ROLE_TARGETS.get(role, ROLE_TARGETS["BALANCED"])
    d["speed"] = round(d["speed"] * WALK)
    d["back_speed"] = round(d["speed"] * 0.8)
    d["jump"] = round(d["jump"] * JUMP)
    d["jump_speed"] = round(d["speed"] * 1.1)
    d["width"] = round(d["width"] * 1.65)
    d["height"] = round(d["height"] * V)
    d["throw_range"] = round(d["throw_range"] * 1.5)
    d["ai_distance"] = round(d["ai_distance"] * H)
    moves = d["moves"]
    # Air LK / HK get their own moves (v1 mapped them to the grounded b / d).
    if "air_b" not in moves:
        moves["air_b"] = dict(moves["b"], name="空中·" + moves["b"]["name"], stance="air", level="overhead",
                              hitbox=[8, -40, moves["b"]["hitbox"][2] + 4, 44], landing=5,
                              cancels=[], cancel_window=[0, 0], ground_only=False)
    if "air_d" not in moves:
        moves["air_d"] = dict(moves["d"], name="空中·" + moves["d"]["name"], stance="air", level="overhead",
                              hitbox=[10, -52, moves["d"]["hitbox"][2] + 6, 60], startup=max(6, moves["d"]["startup"] // 2),
                              landing=9, cancels=[], cancel_window=[0, 0], ground_only=False)
        moves["air_d"].pop("knockdown", None)
    # Standard levels: only crouching kicks are low, standing HK and air attacks are overheads.
    for key in ("a", "b", "c", "crouch_a", "crouch_c"):
        moves[key]["level"] = "mid"
    for key in ("crouch_b", "crouch_d"):
        moves[key]["level"] = "low"
    moves["d"]["level"] = "overhead"
    moves["crouch_d"]["knockdown"] = 40
    for key, m in moves.items():
        for field in ("lock_close",):
            m.pop(field, None)
        if "hitbox" in m:
            m["hitbox"] = _scale_box(m["hitbox"])
        for field in ("travel", "push"):
            if field in m:
                m[field] = round(m[field] * H)
        if "self_lift" in m:
            m["self_lift"] = round(m["self_lift"] * 1.35)
        if "launch" in m:
            m["launch"] = round(m["launch"] * 1.38)
        if "wave" in m:
            m["wave"] = [round(m["wave"][0] * H), m["wave"][1]]
            m["wave_y"] = round(m.get("wave_y", -6000) * V)
        if "throw_script" in m:
            script = m["throw_script"]
            script["end_dx"] = round(script.get("end_dx", 120) * H)
            for stage in script["stages"]:
                for field in ("vic_dx", "atk_dx"):
                    stage[field] = round(stage.get(field, 0) * H)
                for field in ("vic_dy", "atk_dy"):
                    stage[field] = round(stage.get(field, 0) * V)
            m["startup"] = 5
            m["recovery"] = 28
    supers.apply(ident, d)
    for key, m in moves.items():
        cls = move_class(key, m)
        a, r = int(m["active"]), int(m["recovery"])
        if key in LIGHTS:
            m["hitstun"], m["blockstun"] = _solve(light_t[0], a, r), _solve(light_t[1], a, r)
            m["hitstop"] = HITSTOP["light"]
            m["cancel_window"] = [m["startup"] + 1, m["startup"] + a + 8]
        elif key in HEAVIES:
            m["hitstun"], m["blockstun"] = _solve(heavy_t[0], a, r), _solve(heavy_t[1], a, r)
            m["hitstop"] = HITSTOP["heavy"]
            m["cancel_window"] = [m["startup"] + 1, m["startup"] + a + 10]
        elif key == "d":
            m["hitstun"], m["blockstun"] = _solve(2, a, r), _solve(-5, a, r)
            m["hitstop"] = HITSTOP["heavy"]
        elif key == "crouch_d":
            m["hitstun"], m["blockstun"] = _solve(2, a, r), _solve(-12, a, r)
            m["hitstop"] = HITSTOP["heavy"]
        elif cls == "air_light":
            m["hitstun"], m["blockstun"], m["hitstop"] = 18, 14, HITSTOP["air_light"]
        elif cls == "air_heavy":
            m["hitstun"], m["blockstun"], m["hitstop"] = 24, 18, HITSTOP["air_heavy"]
        elif key in SPECIALS and cls != "command_throw":
            block = special_block
            if cls == "launcher":
                block = -18
            elif "wave" in m:
                block = -8
            if "flurry_repeats" in m:
                _multi_hit(m, int(m.pop("flurry_repeats")))
                _finish_multi(m, 2, block)
            else:
                m["hitstun"], m["blockstun"] = _solve(2, a, r), _solve(block, a, r)
            m["hitstop"] = HITSTOP["special"]
            if m.get("kind", "strike") == "strike" and "wave" not in m:
                m["cancel_window"] = [m["startup"] + 1, m["startup"] + int(m["active"]) + 6]
        m.pop("flurry_repeats", None)
        m["cancels"] = _cancels_for(key, moves) if m.get("kind", "strike") == "strike" and "wave" not in m and "cinematic" not in m else []
        if key in SPECIALS and "wave" in m:
            m["cancels"] = []
        if not m["cancels"]:
            m["cancel_window"] = [0, 0]
    d.pop("damage_mult_note", None)
    return d


def lint(defn):
    """Return a list of human-readable problems for one finalized definition."""
    problems = []
    moves = defn["moves"]
    light_t, heavy_t, _ = ROLE_TARGETS.get(defn.get("role", "BALANCED"), ROLE_TARGETS["BALANCED"])
    for key, m in moves.items():
        a, r = int(m["active"]), int(m["recovery"])
        for field in ("startup", "active", "recovery"):
            if int(m[field]) <= 0:
                problems.append(f"{defn['id']}/{key}: {field} must be > 0")
        if m.get("kind", "strike") == "strike" and "wave" not in m and "hits" not in m and "cinematic" not in m:
            on_hit = m["hitstun"] - a - r + 1
            on_block = m["blockstun"] - a - r + 1
            cls = "light" if key in LIGHTS else ("heavy" if key in HEAVIES else ("overhead" if key == "d" else None))
            if key == "crouch_d":
                cls = "sweep"
            if key in SPECIALS:
                cls = "launcher" if ("launch" in m or "self_lift" in m) else "special"
            if cls in BANDS:
                hit_band, block_band = BANDS[cls]
                if hit_band and not hit_band[0] <= on_hit <= hit_band[1]:
                    problems.append(f"{defn['id']}/{key}: {on_hit:+d} on hit outside {hit_band}")
                if not block_band[0] <= on_block <= block_band[1]:
                    problems.append(f"{defn['id']}/{key}: {on_block:+d} on block outside {block_band}")
        for cancel in m.get("cancels", []):
            if cancel not in moves:
                problems.append(f"{defn['id']}/{key}: cancel target {cancel} missing")
        if key in TOTAL_LIMIT:
            total = int(m["startup"]) + a + r
            if "cinematic" in m:
                total = int(m["startup"]) + sum(int(st["frames"]) for st in m["cinematic"]["stages"])
            if total > TOTAL_LIMIT[key]:
                problems.append(f"{defn['id']}/{key}: lasts {total} ticks (> {TOTAL_LIMIT[key]})")
    # acyclic cancel graph
    def cyclic(key, trail):
        if key in trail:
            return True
        return any(cyclic(c, trail | {key}) for c in moves[key].get("cancels", []))
    for key in moves:
        if cyclic(key, set()):
            problems.append(f"{defn['id']}/{key}: cancel cycle")
    return problems

"""Animation clips for the cel baker.

Every clip is a list of pose dicts.  Attack clips are built in phases
(startup, active, recovery) and the atlas records the phase counts, so the
runtime maps combat frames onto art frames without hard-coded tables."""
import json
import math
from functools import lru_cache
from pathlib import Path

from . import draw
from .rig import Figure
from .pose_data import (CELEBRATE, CONTACTS, GAIT, GUARDS, IDLE_SIG, INTRO1, INTRO2, LOCO_FAMILY, MOVE_DYNAMICS,
                        ROLL_SHAPES, STRIDE, TEMPO, VICTORY2, WINDUP)

LIGHT = ("a", "b", "crouch_a", "crouch_b", "air_a", "air_b")
HEAVY = ("c", "d", "crouch_c", "crouch_d", "air_c", "air_d")
SPECIALS = ("special", "special_alt", "special_3")
# startup, active, recovery art frames per move class.
PHASES = {"light": (3, 2, 3), "heavy": (4, 3, 5), "throw": (3, 2, 4), "special": (5, 3, 6),
          "super": (6, 5, 7), "climax": (7, 5, 8)}
SHOUT_MOVES = {"c", "d", "special", "special_alt", "special_3", "super", "climax"}
ATTACKS = LIGHT + HEAVY + ("throw",) + SPECIALS + ("super", "climax")
GRAPPLERS = {"atlas", "ren", "dae", "amadou", "olga"}


def construct(values, **changes):
    lean, crouch, front, rear, leg_front, leg_rear = values
    return {
        "lean": lean, "crouch": crouch, "twist": 0.0, "pitch": 0.0, "yoff": 0.0, "expr": "calm",
        "arms": {"front": (*front, 0), "back": (*rear, 0)},
        "legs": {"front": (*leg_front, 0), "back": (*leg_rear, 0)},
        **changes,
    }


def interpolate(start, finish, amount):
    goal = start | finish
    result = {}
    for key in goal:
        if key in ("arms", "legs"):
            continue
        if isinstance(goal[key], str):
            result[key] = goal[key] if amount >= 0.45 else start.get(key, goal[key])
        else:
            result[key] = start.get(key, 0) + (goal[key] - start.get(key, 0)) * amount
    for limb in ("arms", "legs"):
        result[limb] = {side: tuple(a + (b - a) * amount for a, b in zip(angles, goal[limb][side]))
                        for side, angles in start[limb].items()}
    return result


def ease_out(t):
    return 1.0 - (1.0 - t) ** 2


def ease_in_out(t):
    return t * t * (3.0 - 2.0 * t)


def family_locomotion(ch, guard, base_clips):
    """Idle, walk, run, back, jump, fall and block cycles for one locomotion family."""
    fam = LOCO_FAMILY[ch]
    g = guard | {"hipx": 0, "twist": 0.0, "pitch": 0.0, "yoff": 0.0, "expr": "calm"}
    stride = STRIDE[ch]

    if fam == "brawler":
        b1 = g | {"crouch": g["crouch"] + 5, "lean": g["lean"] + 4, "twist": 0.18,
                  "arms": {"front": (g["arms"]["front"][0] + 6, g["arms"]["front"][1] - 4, 0),
                           "back": (g["arms"]["back"][0] - 4, g["arms"]["back"][1] + 4, 0)}}
        b2 = g | {"crouch": max(2, g["crouch"] - 2), "lean": g["lean"] - 2, "twist": -0.14}
        idle = [g, b1, b2, interpolate(b1, g, 0.5)]
        walk = [
            construct((14, 12, (-46, 114), (-64, 128), (-30, 32), (24, -18))),
            construct((16, 16, (-44, 118), (-62, 130), (-14, 24), (16, -24))),
            construct((15, 11, (-48, 112), (-66, 126), (22, -18), (-24, 20))),
            construct((16, 15, (-44, 116), (-62, 128), (14, -22), (-16, 26))),
            construct((14, 12, (-48, 114), (-64, 128), (-20, 26), (18, -16))),
            construct((15, 14, (-46, 116), (-62, 126), (-8, 20), (10, -20))),
        ]
        run = [
            construct((30, 18, (-28, 108), (-96, 112), (-54, 42), (46, -54)), yoff=2),
            construct((32, 14, (-54, 116), (-52, 118), (-24, 48), (28, -36)), yoff=5),
            construct((28, 16, (-88, 106), (-24, 114), (44, -52), (-52, 40)), yoff=3),
            construct((32, 14, (-52, 118), (-56, 114), (26, -34), (-22, 46)), yoff=5),
            construct((30, 18, (-30, 108), (-92, 112), (-46, 38), (40, -48)), yoff=2),
            construct((31, 15, (-60, 114), (-44, 116), (-12, 36), (14, -30)), yoff=4),
        ]
        jump = [
            construct((14, 20, (-56, 116), (-72, 126), (-58, 92), (34, -68)), yoff=6),
            construct((10, 14, (-62, 118), (-76, 128), (-46, 84), (24, -62)), yoff=10),
            construct((6, 10, (-58, 112), (-70, 122), (-30, 62), (16, -44)), yoff=6),
        ]
        fall = [
            construct((-4, 12, (-48, 104), (-66, 116), (-36, 42), (24, -34))),
            construct((-8, 16, (-40, 96), (-60, 110), (-44, 54), (32, -40))),
        ]
        block = [
            construct((-4, 12, (-58, 134), (-72, 138), (-28, 34), (26, -16))),
            construct((-6, 14, (-60, 136), (-74, 140), (-30, 36), (28, -18))),
        ]

    elif fam == "prowler":
        b1 = g | {"crouch": g["crouch"] + 8, "lean": g["lean"] + 4, "twist": 0.22}
        b2 = g | {"crouch": g["crouch"] + 2, "lean": g["lean"] - 3, "twist": -0.18}
        idle = [g, interpolate(g, b1, 0.55), b1, b2]
        walk = [
            construct((26, 26, (-56, 98), (-118, 48), (-42, 58), (34, -22))),
            construct((28, 30, (-60, 102), (-124, 42), (-20, 48), (22, -32))),
            construct((24, 24, (-54, 94), (-112, 54), (32, -26), (-36, 52))),
            construct((28, 28, (-58, 100), (-122, 44), (18, -30), (-22, 46))),
            construct((26, 26, (-56, 96), (-116, 48), (-34, 54), (28, -24))),
            construct((25, 28, (-58, 100), (-120, 46), (-12, 42), (16, -28))),
        ]
        run = [
            construct((44, 28, (-132, 22), (-146, 14), (-64, 52), (54, -56)), yoff=4),
            construct((46, 24, (-136, 18), (-148, 12), (-32, 60), (36, -42)), yoff=8),
            construct((42, 26, (-128, 24), (-142, 16), (52, -54), (-62, 50)), yoff=5),
            construct((46, 24, (-136, 18), (-148, 12), (34, -40), (-30, 58)), yoff=8),
            construct((44, 28, (-130, 22), (-144, 14), (-56, 48), (48, -50)), yoff=4),
            construct((45, 25, (-134, 20), (-146, 14), (-18, 52), (24, -36)), yoff=7),
        ]
        jump = [
            construct((22, 28, (-118, 38), (-132, 32), (-82, 122), (42, -96)), pitch=20, yoff=10),
            construct((12, 24, (-124, 34), (-136, 28), (-76, 118), (32, -92)), pitch=-14, yoff=14),
            construct((6, 18, (-104, 48), (-120, 42), (-54, 88), (22, -64)), pitch=8, yoff=8),
        ]
        fall = [
            construct((14, 20, (-112, 42), (-126, 36), (-60, 74), (34, -58)), pitch=12),
            construct((20, 26, (-104, 48), (-118, 42), (-68, 86), (40, -64)), pitch=16),
        ]
        block = [
            construct((8, 22, (-46, 124), (-102, 76), (-38, 62), (34, -22))),
            construct((6, 24, (-48, 126), (-106, 72), (-40, 66), (36, -24))),
        ]

    elif fam == "kicker":
        sway = 0.34 if ch == "luana" else 0.14
        b1 = g | {"crouch": g["crouch"] + 5, "yoff": 0, "twist": sway}
        b2 = g | {"crouch": max(2, g["crouch"] - 3), "yoff": 4, "twist": -sway}
        idle = [g, b1, b2, interpolate(g, b1, 0.4)]
        walk = [
            construct((2, 8, (-52, 102), (-78, 116), (-36, 22), (28, -16)), yoff=2),
            construct((4, 12, (-56, 106), (-82, 112), (-16, 18), (18, -22)), yoff=0),
            construct((0, 7, (-48, 98), (-74, 120), (30, -18), (-32, 20)), yoff=3),
            construct((3, 11, (-54, 104), (-80, 114), (16, -20), (-18, 24)), yoff=1),
            construct((2, 8, (-52, 100), (-76, 118), (-28, 20), (24, -18)), yoff=2),
            construct((3, 10, (-54, 104), (-78, 116), (-10, 16), (12, -20)), yoff=1),
        ]
        run = [
            construct((20, 12, (-64, 96), (-108, 72), (-74, 88), (44, -46)), yoff=6),
            construct((22, 10, (-48, 104), (-92, 88), (-36, 62), (34, -36)), yoff=10),
            construct((18, 12, (-96, 82), (-54, 102), (46, -48), (-72, 86)), yoff=7),
            construct((22, 10, (-66, 98), (-88, 86), (32, -34), (-38, 64)), yoff=10),
            construct((20, 12, (-60, 96), (-104, 74), (-64, 80), (40, -42)), yoff=6),
            construct((21, 11, (-72, 92), (-82, 92), (-22, 54), (24, -30)), yoff=9),
        ]
        jump = [
            construct((-6, 12, (-44, 102), (-106, 72), (-94, 116), (44, -26)), pitch=-8, yoff=10),
            construct((-10, 10, (-38, 96), (-114, 62), (-88, 108), (48, -22)), pitch=-12, yoff=14),
            construct((-4, 10, (-48, 106), (-98, 78), (-66, 78), (34, -20)), pitch=-4, yoff=8),
        ]
        fall = [
            construct((-10, 10, (-42, 98), (-102, 74), (-70, 56), (38, -24)), pitch=-6),
            construct((-12, 14, (-36, 92), (-96, 80), (-78, 66), (42, -28)), pitch=-8),
        ]
        block = [
            construct((-8, 10, (-48, 118), (-82, 116), (-46, 56), (26, -14))),
            construct((-10, 12, (-50, 120), (-84, 118), (-48, 60), (28, -16))),
        ]

    elif fam == "striker":
        if ch == "suri":
            b1 = g | {"crouch": g["crouch"] + 3, "lean": g["lean"] + 3,
                      "arms": {"front": (-38, 118, 0), "back": (-52, 132, 0)},
                      "legs": {"front": (-38, 52, 0), "back": (24, 14, 0)}}
            b2 = g | {"crouch": g["crouch"] + 5, "lean": g["lean"] - 2,
                      "arms": {"front": (-48, 108, 0), "back": (-62, 122, 0)}}
        elif ch == "rafa":
            b1 = g | {"lean": -2, "twist": 0.28, "crouch": g["crouch"] + 2,
                      "arms": {"front": (-36, 84, 0), "back": (-98, 86, 0)}}
            b2 = g | {"lean": 8, "twist": -0.18, "crouch": g["crouch"] + 5}
        else:
            b1 = g | {"crouch": g["crouch"] + 5, "twist": 0.16}
            b2 = g | {"crouch": g["crouch"] + 1, "lean": g["lean"] + 3, "twist": -0.12}
        idle = [g, b1, b2, interpolate(g, b1, 0.45)]
        walk = [
            construct((12, 14, (-44, 108), (-84, 124), (-32, 38), (28, -18))),
            construct((14, 18, (-46, 112), (-86, 126), (-18, 32), (20, -24))),
            construct((12, 13, (-42, 104), (-82, 122), (26, -20), (-28, 34))),
            construct((14, 17, (-46, 110), (-86, 124), (16, -24), (-18, 32))),
            construct((12, 14, (-44, 108), (-84, 124), (-26, 36), (22, -20))),
            construct((13, 16, (-45, 110), (-85, 124), (-10, 28), (12, -22))),
        ]
        run = [
            construct((30, 18, (-16, 48), (-102, 122), (-54, 46), (48, -48)), yoff=3),
            construct((32, 16, (-12, 42), (-106, 126), (-26, 52), (30, -34)), yoff=6),
            construct((28, 18, (-20, 54), (-98, 118), (46, -46), (-52, 44)), yoff=4),
            construct((32, 16, (-14, 44), (-104, 124), (28, -32), (-24, 50)), yoff=6),
            construct((30, 18, (-16, 48), (-102, 122), (-46, 42), (42, -44)), yoff=3),
            construct((31, 17, (-15, 46), (-103, 124), (-14, 40), (16, -30)), yoff=5),
        ]
        jump = [
            construct((8, 16, (-46, 104), (-88, 120), (-56, 84), (32, -56)), yoff=8),
            construct((4, 12, (-42, 98), (-94, 118), (-46, 76), (26, -48)), yoff=12),
            construct((0, 10, (-48, 108), (-84, 122), (-30, 56), (18, -36)), yoff=6),
        ]
        fall = [
            construct((-6, 12, (-38, 92), (-86, 112), (-38, 46), (26, -32))),
            construct((-8, 16, (-32, 86), (-80, 108), (-46, 58), (34, -38))),
        ]
        block = [
            construct((-6, 12, (-38, 122), (-88, 126), (-32, 42), (28, -18))),
            construct((-8, 14, (-40, 124), (-90, 128), (-34, 44), (30, -20))),
        ]

    elif fam == "heavy":
        b1 = g | {"crouch": g["crouch"] + 6, "lean": g["lean"] + 5,
                  "arms": {"front": (-32, 56, 0), "back": (-42, 78, 0)}}
        b2 = g | {"crouch": g["crouch"] - 2, "lean": g["lean"] - 3,
                  "arms": {"front": (-40, 68, 0), "back": (-52, 90, 0)}}
        idle = [g, b1, b2, interpolate(b1, g, 0.5)]
        walk = [
            construct((18, 22, (-32, 58), (-54, 82), (-46, 64), (36, -18))),
            construct((14, 18, (-36, 62), (-48, 86), (-22, 46), (24, -22))),
            construct((18, 22, (-42, 66), (-44, 78), (34, -20), (-42, 60))),
            construct((14, 18, (-34, 60), (-52, 84), (22, -22), (-22, 48))),
            construct((17, 21, (-32, 58), (-54, 82), (-38, 56), (30, -18))),
            construct((15, 19, (-36, 62), (-48, 86), (-14, 40), (16, -20))),
        ]
        run = [
            construct((36, 26, (-46, 38), (-118, 42), (-56, 62), (46, -42)), yoff=2),
            construct((38, 22, (-38, 46), (-112, 48), (-28, 56), (30, -34)), yoff=4),
            construct((34, 26, (-52, 34), (-124, 38), (44, -40), (-54, 58)), yoff=2),
            construct((38, 22, (-40, 44), (-114, 46), (28, -32), (-26, 54)), yoff=4),
            construct((36, 26, (-46, 38), (-118, 42), (-48, 56), (40, -38)), yoff=2),
            construct((37, 24, (-42, 42), (-116, 44), (-16, 46), (20, -28)), yoff=3),
        ]
        jump = [
            construct((18, 28, (-22, 54), (-78, 66), (-66, 104), (42, -74)), yoff=6),
            construct((12, 24, (-16, 46), (-86, 58), (-56, 94), (34, -66)), yoff=10),
            construct((8, 20, (-26, 58), (-72, 70), (-42, 74), (26, -50)), yoff=6),
        ]
        fall = [
            construct((-4, 22, (-14, 44), (-82, 56), (-50, 68), (34, -46))),
            construct((-8, 26, (-8, 38), (-76, 50), (-58, 78), (40, -52))),
        ]
        block = [
            construct((-2, 20, (-42, 108), (-56, 114), (-38, 58), (36, -20))),
            construct((-4, 22, (-44, 110), (-58, 116), (-40, 60), (38, -22))),
        ]

    else:  # poised
        tw = 0.32 if ch == "bianca" else 0.14
        b1 = g | {"lean": g["lean"] - 2, "crouch": g["crouch"] + 2, "twist": tw}
        b2 = g | {"lean": g["lean"] + 2, "crouch": g["crouch"] + 4, "twist": tw * 0.5}
        idle = [g, b1, b2, interpolate(g, b1, 0.45)]
        walk = [
            construct((-2, 8, (-24, 54), (-104, 88), (-34, 26), (28, -14)), twist=tw),
            construct((0, 10, (-26, 56), (-108, 84), (-16, 20), (18, -18)), twist=tw),
            construct((-4, 7, (-22, 52), (-100, 92), (28, -16), (-30, 24)), twist=tw),
            construct((-1, 9, (-25, 55), (-106, 86), (16, -18), (-18, 22)), twist=tw),
            construct((-2, 8, (-24, 54), (-104, 88), (-26, 24), (22, -16)), twist=tw),
            construct((-1, 9, (-25, 55), (-106, 86), (-10, 18), (12, -16)), twist=tw),
        ]
        run = [
            construct((24, 14, (-10, 16), (-138, 34), (-52, 42), (48, -36)), twist=0.35, yoff=3),
            construct((26, 12, (-8, 12), (-142, 30), (-26, 46), (32, -26)), twist=0.38, yoff=6),
            construct((22, 14, (-14, 20), (-134, 38), (46, -34), (-50, 40)), twist=0.32, yoff=4),
            construct((26, 12, (-10, 14), (-140, 32), (28, -24), (-24, 44)), twist=0.36, yoff=6),
            construct((24, 14, (-10, 16), (-138, 34), (-44, 38), (42, -32)), twist=0.35, yoff=3),
            construct((25, 13, (-9, 14), (-140, 32), (-14, 34), (18, -24)), twist=0.36, yoff=5),
        ]
        jump = [
            construct((-8, 10, (-18, 38), (-118, 64), (-64, 86), (34, -22)), twist=0.25, yoff=8),
            construct((-12, 8, (-14, 32), (-124, 56), (-54, 78), (38, -18)), twist=0.28, yoff=12),
            construct((-6, 8, (-22, 42), (-112, 68), (-36, 56), (26, -16)), twist=0.20, yoff=6),
        ]
        fall = [
            construct((-10, 10, (-16, 34), (-120, 60), (-44, 44), (32, -20)), twist=0.24),
            construct((-12, 12, (-12, 30), (-124, 54), (-52, 52), (36, -24)), twist=0.26),
        ]
        block = [
            construct((-10, 8, (32, 68), (-106, 88), (-30, 30), (28, -16)), twist=0.28),
            construct((-12, 10, (34, 70), (-110, 84), (-32, 32), (30, -18)), twist=0.30),
        ]
    walk_blended = [interpolate(g, p, min(0.88, 0.56 + stride * 0.36)) for p in walk]
    run_blended = [interpolate(g, p, min(0.95, 0.72 + stride * 0.28)) for p in run]
    back_blended = [interpolate(g, p | {"lean": g["lean"] - 14}, min(0.84, 0.50 + stride * 0.34)) for p in reversed(walk)]
    jump_blended = [interpolate(g, p, 0.78) for p in jump]
    fall_blended = [interpolate(g, p, 0.76) for p in fall]
    block_blended = [interpolate(g, p, 0.80) for p in block]
    return idle, walk_blended, run_blended, back_blended, jump_blended, fall_blended, block_blended


def _sig_pose(entry):
    values, extras = entry
    return construct(values, **extras)


def _knee_dip(pose, amount):
    legs = {side: (thigh - amount, bend + amount * 2.0, extra) for side, (thigh, bend, extra) in pose["legs"].items()}
    return pose | {"legs": legs}


def _apply_delta(pose, delta):
    out = pose | {"arms": dict(pose["arms"]), "legs": dict(pose["legs"])}
    for key, value in delta.items():
        if key == "arms_front":
            out["arms"]["front"] = (*value, 0)
        elif key == "arms_back":
            out["arms"]["back"] = (*value, 0)
        elif key == "legs_front":
            out["legs"]["front"] = (*value, 0)
        elif key == "yoff":
            out = _knee_dip(out, value * 1.6)
        elif key == "crouch":
            out = _knee_dip(out | {"crouch": out.get("crouch", 0) + value}, value)
        else:
            out[key] = out.get(key, 0) + value
    return out


def signature_clips(ch, walk_c, back_c):
    """Per-character idle loop, gait overlay, victory finale and intro."""
    stance = _sig_pose((IDLE_SIG[ch][0], IDLE_SIG[ch][1]))
    breathe = _apply_delta(stance, IDLE_SIG[ch][2])
    idle = [stance, interpolate(stance, breathe, 0.35), interpolate(stance, breathe, 0.75), breathe,
            interpolate(breathe, stance, 0.35), interpolate(breathe, stance, 0.75)]
    bounce, sway, lean_add, keep = GAIT[ch]

    def gait(frames):
        out = []
        for i, pose in enumerate(frames):
            phase = math.pi * i / 3.0
            arms = {side: tuple(pv + (sv - pv) * keep for pv, sv in zip(pose["arms"][side], stance["arms"][side]))
                    for side in pose["arms"]}
            moved = pose | {"arms": arms, "twist": pose.get("twist", 0.0) + sway * math.sin(phase),
                            "lean": pose["lean"] + lean_add}
            out.append(_knee_dip(moved, bounce * 1.6 * abs(math.sin(phase))))
        return out

    cheer = construct(CELEBRATE[ch], expr="shout")
    finale = _sig_pose(VICTORY2[ch])
    victory = [stance, interpolate(stance, cheer, 0.5), cheer, interpolate(cheer, finale, 0.5), finale,
               interpolate(finale, cheer, 0.15)]
    first, second = _sig_pose(INTRO1[ch]), _sig_pose(INTRO2[ch])
    intro = [first, interpolate(first, second, 0.5), second, interpolate(second, stance, 0.5), stance]
    return idle, gait(walk_c), gait(back_c), victory, intro


def _v13(ch, guard):
    fam = LOCO_FAMILY[ch]
    bd_specs = {
        "prowler": ((-22, 22, (-74, 108), (-96, 84), (-64, 108), (44, -68)), dict(pitch=-24, yoff=20, hipx=-12)),
        "kicker":   ((-18, 16, (-62, 114), (-88, 96), (-56, 86), (48, -44)), dict(pitch=-14, yoff=16, hipx=-10)),
        "heavy": ((-12, 20, (-44, 88), (-62, 98), (-42, 64), (36, -24)), dict(pitch=-6, yoff=6, hipx=-8)),
        "brawler":  ((-18, 14, (-48, 128), (-72, 134), (-44, 62), (40, -32)), dict(pitch=-10, yoff=12, hipx=-10)),
        "striker":  ((-16, 14, (-52, 112), (-84, 120), (-46, 66), (42, -36)), dict(pitch=-12, yoff=14, hipx=-10)),
        "poised":   ((-22, 10, (-28, 72), (-118, 78), (-38, 48), (44, -30)), dict(pitch=-10, yoff=10, hipx=-12)),
    }
    bd_mid = construct(bd_specs[fam][0], **bd_specs[fam][1])
    backdash = [interpolate(guard, bd_mid, 0.55), bd_mid, interpolate(bd_mid, guard, 0.58)]
    if ch == "kofi":
        st_keys = [
            construct((24, 22, (-8, 22), (-16, 32), (-42, 62), (36, -24)), expr="shout"),
            construct((12, 26, (-20, 48), (-28, 54), (-48, 72), (38, -28)), expr="shout"),
            construct((-16, 10, (82, 16), (72, 24), (-36, 44), (34, -22)), yoff=6, expr="shout"),
            construct((8, 22, (24, 56), (14, 62), (-44, 66), (36, -26)), expr="shout"),
            construct((-20, 8, (92, 10), (84, 18), (-34, 40), (34, -20)), yoff=8, expr="shout"),
            construct((10, 24, (20, 52), (10, 58), (-46, 68), (38, -28)), expr="shout"),
            construct((-24, 6, (98, 6), (90, 14), (-32, 38), (36, -22)), yoff=10, expr="shout"),
            construct((48, 36, (-54, 12), (-44, 20), (-58, 86), (44, -34)), hipx=12, expr="shout"),
        ]
    elif ch == "ren":
        st_keys = [
            construct((28, 24, (14, 42), (4, 48), (-46, 66), (38, -28)), expr="shout"),
            construct((36, 42, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=55, floor=0.8, expr="shout"),
            construct((36, 44, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=155, floor=0.9, expr="shout"),
            construct((36, 44, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=255, floor=0.9, expr="shout"),
            construct((36, 44, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=330, floor=0.8, expr="shout"),
            construct((18, 28, (34, 44), (24, 50), (-48, 70), (40, -30)), expr="shout"),
            construct((-38, 18, (80, 16), (72, 24), (-44, 58), (38, -24)), pitch=-26, yoff=12, expr="shout"),
            construct((-52, 26, (92, 10), (84, 18), (-54, 72), (42, -30)), pitch=-34, yoff=8, expr="shout"),
        ]
    elif ch == "dae":
        st_keys = [
            construct((24, 28, (12, 34), (4, 42), (-48, 72), (42, -28)), expr="shout"),
            construct((-22, 16, (88, 14), (80, 22), (-46, 64), (40, -24)), expr="shout"),
            construct((-44, 34, (118, 18), (108, 24), (-52, 74), (46, -30)), hipx=-12, expr="shout"),
            construct((-18, 14, (90, 12), (82, 20), (-44, 62), (40, -24)), expr="shout"),
            construct((48, 36, (-52, 14), (-44, 22), (-56, 82), (46, -32)), hipx=14, expr="shout"),
            construct((-20, 14, (92, 10), (84, 18), (-46, 64), (42, -26)), expr="shout"),
            construct((-48, 36, (124, 14), (114, 20), (-54, 78), (48, -32)), hipx=-14, expr="shout"),
            construct((-16, 18, (76, 26), (68, 34), (-44, 60), (42, -26)), expr="shout"),
        ]
    elif ch == "mateo":
        st_keys = [
            construct((18, 28, (64, 42), (56, 48), (-64, 104), (48, -76)), yoff=16, expr="shout"),
            construct((28, 36, (78, 36), (-64, 118), (-76, 120), (-36, 112)), yoff=18, expr="shout"),
            construct((32, 38, (-46, 18), (74, 42), (-78, 122), (-36, 114)), yoff=18, expr="shout"),
            construct((28, 36, (82, 30), (-58, 114), (-76, 120), (-36, 112)), yoff=20, expr="shout"),
            construct((34, 40, (-52, 14), (78, 36), (-78, 124), (-36, 114)), yoff=18, expr="shout"),
            construct((30, 38, (86, 26), (-54, 110), (-76, 120), (-36, 112)), yoff=20, expr="shout"),
            construct((36, 42, (-56, 10), (-48, 18), (-80, 126), (-36, 116)), yoff=18, expr="shout"),
            construct((-26, 18, (84, 24), (-96, 62), (-106, 18), (46, -54)), pitch=-22, yoff=18, expr="shout"),
        ]
    else:
        st_grab = construct((24, 22, (12, 28), (4, 36), (-44, 64), (38, -26)), expr="shout")
        st_lift = construct((-18, 14, (84, 16), (74, 24), (-40, 54), (36, -24)), yoff=8, expr="shout")
        st_mid = construct((30, 20, (-12, 14), (-86, 94), (-52, 72), (42, -30)), twist=0.55, expr="shout")
        st_peak = construct((-32, 16, (94, 10), (82, 20), (-46, 62), (40, -26)), pitch=-18, yoff=12, expr="shout")
        st_slam = construct((48, 36, (-56, 12), (-46, 20), (-58, 86), (46, -34)), hipx=14, pitch=14, expr="shout")
        st_keys = [
            st_grab, interpolate(st_grab, st_lift, 0.6), st_lift, st_mid,
            st_peak, interpolate(st_peak, st_slam, 0.5), st_slam, interpolate(st_slam, guard, 0.35),
        ]
    if ch in ("cinder", "mei", "ayu", "kofi", "luana", "mateo"):
        s3_w = construct((-14, 22, (-88, 114), (-96, 120), (-48, 68), (42, 22)), hipx=-10, expr="shout")
        s3_a = construct((52, 24, (-12, 8), (-116, 76), (-64, 82), (52, -38)), hipx=18, pitch=18, yoff=14 if ch in ("kofi", "luana", "mateo") else 8, expr="shout")
        s3_b = s3_a | {"lean": 56, "hipx": 20}
    elif ch in ("vale", "celine", "olga", "tariq", "jin", "rafa"):
        s3_w = construct((18, 30, (-64, 118), (-78, 124), (-52, 82), (42, 24)), hipx=-6, expr="shout")
        s3_a = construct((-28, 14, (78, 16), (-114, 62), (-124, 14) if ch in ("jin", "celine", "olga", "rafa") else (-68, 96), (42, -52)), hipx=10, pitch=-26, yoff=24, expr="shout")
        s3_b = s3_a | {"pitch": -32, "yoff": 26}
    elif ch in ("nox", "bianca"):
        s3_w = construct((-12, 12, (-70, 128), (-82, 132), (-32, 42), (32, -20)), expr="shout")
        s3_a = construct((-6, 10, (16, 22), (-16, 28), (-36, 48), (38, -24)), hipx=8, twist=0.4, expr="shout")
        s3_b = s3_a | {"twist": -0.35}
    elif ch in ("amadou", "ember"):
        s3_w = construct((24, 26, (-74, 114), (-92, 102), (-52, 74), (44, 22)), hipx=-8)
        s3_a = construct((44, 28, (-96, 84), (-110, 74), (-66, 92), (50, -34)), hipx=18, pitch=14, yoff=10)
        s3_b = s3_a | {"hipx": 20, "lean": 48}
    else:
        s3_w = construct((16, 26, (-62, 110), (-74, 118), (-48, 72), (42, 24)), hipx=-8, expr="shout")
        s3_a = construct((36, 20, (54, 22), (-68, 118), (-56, 76), (48, -32)), hipx=14, pitch=-10 if ch in ("atlas", "ren", "akira") else 10, yoff=14, expr="shout")
        s3_b = s3_a | {"twist": 0.55}
    special_3 = [
        interpolate(guard, s3_w, 0.55), s3_w, interpolate(s3_w, s3_a, 0.5), s3_a, s3_b,
        interpolate(s3_b, guard, 0.35), interpolate(s3_b, guard, 0.68), guard,
    ]
    return backdash, st_keys, special_3


CHARACTERS = Path(__file__).resolve().parents[2] / "characters"
# Silhouettes for big moves by what the move does in combat.
TEMPLATES = {
    "rising": ((-10, 4, (72, 8), (-96, 74), (-24, 64), (24, -8)), dict(pitch=-8)),
    "wave": ((22, 18, (-2, 6), (-10, 16), (-44, 58), (40, -14)), dict(twist=0.2)),
    "grab": ((26, 22, (-6, 28), (-16, 36), (-42, 60), (38, -20)), dict()),
    "rising_kick": ((-22, 2, (-40, 84), (64, 30), (-150, 8), (20, -6)), dict(pitch=-12)),
}
KICK_WORDS = ("踢", "腿", "膝", "蹴", "踹")


@lru_cache(maxsize=None)
def move_data(ch):
    return json.loads((CHARACTERS / f"{ch}.json").read_text(encoding="utf-8"))["moves"]


def template_for(ch, name):
    """Which generic silhouette (if any) a big move should use."""
    if name not in ("special", "special_alt", "special_3", "super"):
        return None
    move = move_data(ch).get(name, {})
    if move.get("kind") == "command_throw" and name == "super":
        return "grab"
    if "wave" in move and name == "super":
        return "wave"
    if move.get("self_lift", 0) >= 400 and move.get("launch", 0) > 0 and move.get("travel", 0) < 300:
        return "rising_kick" if any(w in move.get("name", "") for w in KICK_WORDS) else "rising"
    return None


def is_kick(ch, name):
    """Kick-driven moves strike with the feet (judged by slot and move name)."""
    if name in ("b", "d", "crouch_b", "crouch_d", "air_b", "air_d"):
        return True
    return any(w in move_data(ch).get(name, {}).get("name", "") for w in KICK_WORDS)


def _unit(v):
    n = math.hypot(v[0], v[1]) or 1.0
    return (v[0] / n, v[1] / n)


def _foot(fig, side):
    """Flexed-foot axes exactly as draw.Painter.foot lays them out."""
    _hp, kn, an = fig.joints[side + "leg"]
    su = _unit((an[0] - kn[0], an[1] - kn[1]))
    fwd = (-su[1], su[0])
    if fwd[0] < -0.2:
        fwd = (-fwd[0], -fwd[1])
    return an, su, fwd, fig.boot * draw.FOOT_SCALE


def strike_tip(ch, fig, kick):
    """Where the renderer reports the striking limb's contact point."""
    if kick:
        an, _su, fwd, boot = _foot(fig, "front")
        return (an[0] + fwd[0] * 14.0 * boot, an[1] + fwd[1] * 14.0 * boot)
    _sh, el, wr = fig.joints["frontarm"]
    u = _unit((wr[0] - el[0], wr[1] - el[1]))
    k = draw.HAND_SCALE * fig.mass ** 0.35
    look = draw.LOOKS[ch]
    reach = 12.0 if look.get("hands") == "boxing" else (9.0 if ch in draw.OPEN_HANDS and look.get("hands", "bare") in ("bare", "glove") else 9.5)
    return (wr[0] + u[0] * reach * k, wr[1] + u[1] * reach * k)


def lowest_point(fig, spin):
    low = None
    for side in ("front", "back"):
        an, su, fwd, boot = _foot(fig, side)
        for along in (-4.5, 12.5):
            pt = spin((an[0] + fwd[0] * along * boot + su[0] * 3.4 * boot, an[1] + fwd[1] * along * boot + su[1] * 3.4 * boot))
            low = pt[1] if low is None else min(low, pt[1])
    return low - 1.6 * 1.18 - 1.2


def aim(ch, name, pose):
    """Rotate the striking limb until its contact point lands inside the
    move's hitbox (hitboxes are relative to the art's lowest pixel)."""
    move = move_data(ch).get(name, {})
    box = move.get("hitbox", [])
    if move.get("kind", "strike") != "strike" or "wave" in move or len(box) != 4 or box[2] <= 0 or box[3] <= 0:
        return pose
    kick = is_kick(ch, name)
    bx, by, bw, bh = box
    inset_x, inset_y = min(10.0, bw * 0.25), min(10.0, bh * 0.25)
    out = pose | {"arms": dict(pose["arms"]), "legs": dict(pose["legs"])}
    if name in SPECIALS + ("super", "climax"):
        # Big moves strike with whichever limb is already nearer the box.
        fig = Figure(ch, out)
        centre = (bx + bw * 0.5, -(by + bh * 0.5))

        def gap(tip):
            return math.hypot(tip[0] - centre[0], tip[1] - centre[1])
        kick = gap(strike_tip(ch, fig, True)) < gap(strike_tip(ch, fig, False))
    for _ in range(8):
        fig = Figure(ch, out)
        rot = -math.radians(out.get("roll_angle", 0) + out.get("pitch", 0))
        cr, sr = math.cos(rot), math.sin(rot)
        hx, hy = fig.hip

        def spin(pt, sign=1.0):
            x, y = pt[0] - hx, pt[1] - hy
            return (hx + x * cr - y * sr * sign, hy + x * sr * sign + y * cr)

        bottom = lowest_point(fig, spin)
        tip = spin(strike_tip(ch, fig, kick))
        ex, ey = tip[0], -(tip[1] - bottom)
        if bx + inset_x <= ex <= bx + bw - inset_x and by + inset_y <= ey <= by + bh - inset_y:
            break
        tx = min(max(ex, bx + inset_x + 2.0), bx + bw - inset_x - 2.0)
        ty = min(max(ey, by + inset_y + 2.0), by + bh - inset_y - 2.0)
        root = spin(fig.joints["frontleg" if kick else "frontarm"][0])
        want = math.atan2(tx - root[0], -((bottom - ty) - root[1]))
        have = math.atan2(tip[0] - root[0], -(tip[1] - root[1]))
        delta = math.degrees(want - have)
        delta = (delta + 180.0) % 360.0 - 180.0
        if ex < bx + inset_x and abs(delta) < 3.0:
            # Fully extended but short: step the whole body in.
            out["hipx"] = out.get("hipx", 0) + min(24.0, bx + inset_x + 2.0 - ex)
            continue
        if kick:
            thigh, bend, extra = out["legs"]["front"]
            out["legs"]["front"] = (thigh - delta, max(4.0, bend * 0.5), extra)
        else:
            upper, bend, extra = out["arms"]["front"]
            out["arms"]["front"] = (upper + delta, max(4.0, bend * 0.5), extra)
    return out


def move_class(name):
    if name in LIGHT:
        return "light"
    if name in HEAVY:
        return "heavy"
    if name in SPECIALS:
        return "special"
    return name


def contact_pose(ch, name, ready, special_3):
    """Key poses for one attack: wind-up, contact and follow-through."""
    wind_back, step_back, step_in, load = TEMPO[ch]
    base = name.split("_", 1)[1] if name.startswith("air_") and name[4:] in ("b", "d") else name
    if name == "special_3":
        wind_key, hit_key, follow_key = special_3[1], special_3[3], special_3[4]
        return wind_key, hit_key, follow_key
    key = name if name in CONTACTS[ch] else base
    dyn_twist, dyn_pitch, _ = MOVE_DYNAMICS.get(key, (0.25 if key in ("c", "d") else 0.0, 0.0, 0.0))
    is_light = move_class(name) == "light"
    big = name in ("special", "special_alt", "super", "climax")
    hit = construct(CONTACTS[ch][key], hipx=step_in + (7 if name == "climax" else (4 if name == "super" else 0)),
                    twist=dyn_twist, pitch=dyn_pitch * (0.65 if ch not in GRAPPLERS else 0.5),
                    expr="shout" if name in SHOUT_MOVES else "calm")
    template = template_for(ch, name)
    if template:
        values, extras = TEMPLATES[template]
        hit = construct(values, hipx=step_in, expr="shout", **extras)
        hit["lean"] += (TEMPO[ch][3] - 9) * 0.6
    if name in ("air_b", "air_d"):
        # Air kicks drive down and forward with the other leg tucked.
        thigh = -62.0 if name == "air_d" else -74.0
        hit = hit | {"crouch": ready["crouch"], "legs": {"front": (thigh, 8.0, 0), "back": ready["legs"]["back"]},
                     "lean": hit["lean"] * 0.4}
    if name in ("air_a", "air_c"):
        hit = hit | {"arms": {"front": (-38.0 if name == "air_c" else -28.0, 8.0, 0), "back": hit["arms"]["back"]}}
    hit = aim(ch, name, hit)
    coil = 12 if big else (4 if not is_light else 0)
    wind = ready | {
        "lean": ready["lean"] - wind_back - (10 if big else 0) + WINDUP[ch][2],
        "crouch": max(52, ready["crouch"]) if name.startswith("crouch_") else ready["crouch"] + (load // 2 if is_light else load + coil),
        "hipx": step_back // 2 if is_light else step_back - (4 if big else 0),
        "twist": -dyn_twist * 0.85,
        "pitch": -hit["pitch"] * 0.35,
        "expr": "shout" if name in ("super", "climax") else "calm",
        "arms": {"front": WINDUP[ch][0] + (0,), "back": WINDUP[ch][1] + (0,)},
    }
    if name.startswith("air_"):
        wind = wind | {"crouch": ready["crouch"], "legs": ready["legs"]}
    if base in ("b", "d") or name in ("crouch_b", "crouch_d"):
        # Kicks chamber the leg instead of the arms.
        wind["arms"] = dict(ready["arms"])
        if name in ("crouch_b", "crouch_d"):
            wind["crouch"] = 56
            wind["legs"] = {"front": (-94, 140, 0), "back": (-36, 124, 0)}
        elif base == "d":
            wind["lean"] = ready["lean"] - 12
            wind["legs"] = {"front": (-88, 118, 0), "back": ready["legs"]["back"] if name.startswith("air_") else (24, 18, 0)}
        else:
            wind["legs"] = {"front": (-62, 98, 0), "back": ready["legs"]["back"] if name.startswith("air_") else (22, 16, 0)}
    follow = hit | {"lean": hit["lean"] + 6, "hipx": hit.get("hipx", 0) + 4, "twist": hit["twist"] * 1.12}
    return wind, hit, follow


def attack_clip(ch, name, ready, special_3):
    """Phased attack: anticipation, burst, contact, overshoot, real recovery."""
    n_s, n_a, n_r = PHASES[move_class(name)]
    wind, hit, follow = contact_pose(ch, name, ready, special_3)
    frames = []
    for i in range(n_s):
        t = (i + 1) / n_s
        if i < n_s - 1:
            frames.append(interpolate(ready, wind, ease_out(min(1.0, t / max(0.01, (n_s - 1) / n_s)))))
        else:
            # Burst frame: most of the way to contact with extra stretch.
            burst = interpolate(wind, hit, 0.62)
            frames.append(burst | {"lean": burst["lean"] + 3})
    over = interpolate(hit, follow, 1.0)
    for i in range(n_a):
        t = i / max(1, n_a - 1)
        frames.append(interpolate(hit, over, t * 0.85))
    settle = interpolate(follow, ready, 0.55) | {"crouch": ready["crouch"] + 4, "expr": "calm"}
    for i in range(n_r):
        t = (i + 1) / n_r
        if t <= 0.5:
            frames.append(interpolate(over, settle, ease_in_out(t * 2.0)))
        else:
            frames.append(interpolate(settle, ready, ease_in_out((t - 0.5) * 2.0)))
    return frames, (n_s, n_a, n_r)


def climax_hold(ch, guard, special_3):
    """Eight cinematic keys indexed by the climax script's atk_frame."""
    _, c_hit, c_follow = contact_pose(ch, "climax", guard, special_3)
    _, s_hit, _ = contact_pose(ch, "special", guard, special_3)
    _, a_hit, _ = contact_pose(ch, "special_alt", guard, special_3)
    wind, u_hit, u_follow = contact_pose(ch, "super", guard, special_3)
    finale = construct(CELEBRATE[ch], expr="shout")
    return [wind, c_hit, c_follow, s_hit, a_hit, u_hit, u_follow | {"lean": u_follow["lean"] + 6},
            interpolate(c_follow, finale, 0.6)]


def build_clips(ch):
    """Ordered {clip: (poses, phases or None)} for one fighter."""
    guard = construct(GUARDS[ch])
    stride = STRIDE[ch]
    base_crouch = construct((42, 74, (-44, 102), (-52, 114), (-104, 152), (-28, 124)))
    idle_f, walk_c, run_c, back_c, jump_c, fall_c, block_c = family_locomotion(ch, guard, {})
    idle_c, walk_c, back_c, victory_c, intro_c = signature_clips(ch, walk_c, back_c)
    backdash, st_keys, special_3 = _v13(ch, guard)
    duck = interpolate(guard, base_crouch, 0.96)
    aerial = jump_c[1]
    clips = {}

    def put(name, poses, phases=None):
        clips[name] = (poses, phases)

    put("idle", idle_c)
    put("walk", walk_c)
    put("back", back_c)
    put("run", run_c)
    put("crouch", [duck, duck | {"crouch": duck["crouch"] + 3, "lean": duck["lean"] + 2}])
    put("prejump", [interpolate(guard, duck, w) for w in (0.27, 0.50, 0.78, 1.0)])
    put("jump", [interpolate(duck, aerial, 0.42), aerial, jump_c[2]])
    put("fall", fall_c)
    put("land", [interpolate(duck, guard, w) for w in (0.17, 0.52, 0.84)])
    put("block", [block_c[0], block_c[1], interpolate(block_c[1], guard, 0.35)])
    low = [p | {"lean": 34, "crouch": 80, "arms": {"front": (-46, 114, 0), "back": (-56, 124, 0)}, "legs": duck["legs"]}
           for p in block_c]
    put("low_block", [low[0], low[1], interpolate(low[1], duck, 0.35)])
    raw_hit = [
        construct((-24, 6, (46, 26), (38, 34), (-20, 26), (22, 14))),
        construct((-34, 10, (62, 16), (50, 22), (-30, 34), (28, 18))),
        construct((-28, 9, (54, 22), (44, 28), (-26, 30), (25, 16))),
        construct((-18, 8, (40, 40), (34, 44), (-22, 28), (24, 15))),
    ]
    hit = [interpolate(guard, p, 0.52 + stride / 3) | {"expr": "pain"} for p in raw_hit]
    put("hit", hit)
    put("air_hit", [p | {"legs": aerial["legs"], "expr": "pain"} for p in hit[:3]])
    thrown = construct((-48, 11, (31, 21), (55, -23), (-71, 87), (56, -40)), expr="pain")
    vault = construct((-109, 31, (88, 22), (65, 36), (-123, 54), (85, -29)), expr="pain")
    put("thrown", [interpolate(thrown, vault, w) for w in (0.0, 0.5, 1.0)])
    fall = construct((-58, 53, (67, 29), (100, -10), (-52, 59), (23, -35)), floor=0.2, expr="pain")
    impact = construct((-83, 87, (11, 34), (149, 21), (-89, 11), (-66, -24)), floor=0.8, expr="pain")
    prone = construct((-92, 94, (-11, 13), (177, 7), (-88, -2), (-76, -19)), floor=1.0, xoff=9, expr="pain")
    put("down", [fall, interpolate(fall, impact, 0.55), impact, prone, prone | {"lean": -96, "crouch": 95}])
    kneel = construct((-35, 69, (-44, 113), (-46, 130), (-71, 115), (53, -22)), floor=0.45)
    put("rise", [kneel, interpolate(kneel, guard, 0.45), interpolate(kneel, guard, 0.8)])
    roll_pose, angles = ROLL_SHAPES[ch]
    tuck = construct(roll_pose, floor=1.0)
    put("evade", [interpolate(guard, tuck, 0.43), *(tuck | {"roll_angle": a} for a in angles),
                  interpolate(tuck, guard, 0.54), guard])
    put("backdash", backdash)
    for name in ATTACKS:
        ready = duck if name.startswith("crouch_") else aerial if name.startswith("air_") else guard
        poses, phases = attack_clip(ch, name, ready, special_3)
        put(name, poses, phases)
    put("throw_hold", st_keys)
    put("climax_hold", climax_hold(ch, guard, special_3))
    put("victory", victory_c)
    put("intro", intro_c)
    exhausted = guard | {"lean": 23, "crouch": 44, "expr": "pain", "arms": {"front": (-75, 26, 0), "back": (-84, 20, 0)}}
    put("defeat", [interpolate(guard, exhausted, 0.45), exhausted, impact, prone, prone | {"lean": -96, "crouch": 95}])
    put("timeout_loss", [guard, interpolate(guard, exhausted, 0.53), exhausted])
    return clips

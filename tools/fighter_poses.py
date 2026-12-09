"""Character-specific animation direction for the Ember Circuit sprite baker."""

from style_poses import CONTACTS, ROLL_SHAPES, TEMPO

# Each tuple sets lean, crouch, lead/rear upper arm and bend, then leading/rear legs.
GUARDS = {
    "cinder": (10, 8, (-43, 128), (-53, 141), (-24, 32), (26, -14)),
    "vale": (29, 23, (-58, 116), (-61, 150), (-39, 72), (40, -44)),
    "atlas": (14, 18, (-20, 45), (-31, 85), (-35, 56), (41, -49)),
    "nox": (-8, 4, (-12, 60), (-56, 147), (-23, 20), (23, -19)),
}

CELEBRATE = {
    "cinder": (1, 2, (83, 38), (-62, 135), (-16, 10), (19, -14)),
    "vale": (-10, 6, (40, 82), (110, 37), (-27, 32), (24, -17)),
    "atlas": (-9, 8, (77, 36), (107, -39), (-37, 42), (32, -26)),
    "nox": (-12, 7, (-17, 131), (-137, 38), (-19, 17), (29, -21)),
}

def construct(values, **changes):
    lean, crouch, front, rear, leg_front, leg_rear = values
    return {
        "lean": lean, "crouch": crouch,
        "arms": {"front": (*front, 0), "back": (*rear, 0)},
        "legs": {"front": (*leg_front, 0), "back": (*leg_rear, 0)},
        **changes,
    }


def interpolate(start, finish, amount):
    def blend(left, right):
        return left + (right - left) * amount

    goal = start | finish
    result = {key: blend(start.get(key, 0), goal[key]) for key in goal if key not in ("arms", "legs")}
    for limb in ("arms", "legs"):
        result[limb] = {
            side: tuple(blend(left, right) for left, right in zip(angles, goal[limb][side]))
            for side, angles in start[limb].items()
        }
    return result


def style_attack(ch, name, ready, start, active, total):
    ready = ready | {"hipx": ready.get("hipx", 0)}
    wind_back, step_back, step_in, load = TEMPO[ch]
    hit = construct(CONTACTS[ch][name], hipx=step_in)
    is_light = name in ("a", "b", "crouch_a", "air_a")
    wind = ready | {
        "lean": ready["lean"] - wind_back,
        "crouch": ready["crouch"] + (load // 2 if is_light else load),
        "hipx": step_back // 2 if is_light else step_back,
        "arms": {
            "front": (64, 32, 0) if ch == "atlas" and not is_light
                     else (-83, 151, 0) if ch == "vale"
                     else (-57, 134, 0),
            "back": ready["arms"]["back"],
        },
    }
    if name == "special_alt" and ch == "cinder":
        wind["arms"]["back"] = (22, 78, 0)
    if name == "super" and ch == "atlas":
        wind["arms"] = {"front": (72, 22, 0), "back": (67, 29, 0)}
    if name == "d" and ch in ("atlas", "cinder"):
        wind["arms"]["front"] = (85, 8, 0)
    if name == "special" and ch == "vale":
        intermediate = hit | {"lean": 7, "hipx": 2, "arms": wind["arms"]}
        contact = [hit, intermediate]
    else:
        contact = [hit, hit | {"lean": hit["lean"] + 4, "hipx": hit["hipx"] + 3},
                   interpolate(hit, ready, 0.18)][:active]
    preparation = [interpolate(ready, wind, (i + 1) / start) for i in range(start)]
    recovery = total - start - active
    finish = [interpolate(hit, ready, (i + 1) / recovery) for i in range(recovery)]
    return preparation + contact + finish


def animate_character(ch, clips):
    clips = dict(clips)
    guard = construct(GUARDS[ch])
    breathe = guard | {"crouch": guard["crouch"] + (7 if ch == "vale" else 3), "lean": guard["lean"] - 3}
    clips["idle"] = [guard, interpolate(guard, breathe, 0.5), breathe, interpolate(guard, breathe, 0.4)]
    stride = {"cinder": 0.53, "vale": 0.82, "atlas": 0.43, "nox": 0.61}[ch]
    for name in ("walk", "run"):
        amount = min(stride + 0.18, 0.98) if name == "run" else stride
        clips[name] = [interpolate(guard, pose, amount) for pose in clips[name]]
    clips["back"] = [interpolate(guard, pose | {"lean": guard["lean"] - 13}, stride)
                     for pose in reversed(clips["walk"])]

    duck = interpolate(guard, clips["crouch"][0], 0.75)
    clips["crouch"] = [duck, duck | {"crouch": duck["crouch"] + 3}]
    aerial = interpolate(guard, clips["jump"][1], stride)
    clips["jump"] = [interpolate(duck, aerial, 0.38), aerial, interpolate(aerial, guard, 0.35)]
    clips["fall"] = [interpolate(aerial, pose, 0.55) for pose in clips["fall"]]
    spans = {
        "a": (2, 2, 5), "b": (2, 2, 5), "c": (2, 3, 6), "d": (2, 3, 6),
        "crouch_a": (2, 2, 5), "crouch_c": (2, 3, 6), "air_a": (2, 2, 5), "air_c": (2, 3, 6),
        "special": (3, 2, 8), "special_alt": (3, 2, 8), "super": (4, 3, 8), "throw": (2, 2, 6),
    }
    for name, (start, active, total) in spans.items():
        ready = duck if name.startswith("crouch_") else aerial if name.startswith("air_") else guard
        clips[name] = style_attack(ch, name, ready, start, active, total)
    for name in ("b", "d", "special", "super"):
        clips["air_" + name] = [pose | {"legs": aerial["legs"], "crouch": aerial["crouch"]}
                               for pose in clips[name]]
    clips["prejump"] = [interpolate(guard, duck, weight) for weight in (0.27, 0.50, 0.78, 1.0)]
    clips["land"] = [interpolate(duck, guard, weight) for weight in (0.17, 0.52, 0.84)]
    clips["low_block"] = [pose | {"lean": -14, "crouch": 38,
                                "legs": duck["legs"]} for pose in clips["block"]]
    clips["block"] = [interpolate(guard, pose, stride) for pose in clips["block"]]
    clips["hit"] = [interpolate(guard, pose, 0.52 + stride / 3) for pose in clips["hit"]]
    clips["air_hit"] = [pose | {"legs": aerial["legs"]} for pose in clips["hit"]]
    thrown = construct((-48, 11, (31, 21), (55, -23), (-71, 87), (56, -40)))
    vault = construct((-109, 31, (88, 22), (65, 36), (-123, 54), (85, -29)))
    clips["thrown"] = [interpolate(thrown, vault, weight) for weight in (0.0, 0.5, 1.0)]
    fall = construct((-58, 53, (67, 29), (100, -10), (-52, 59), (23, -35)), floor=0.2)
    impact = construct((-83, 87, (11, 34), (149, 21), (-89, 11), (-66, -24)), floor=0.8)
    prone = construct((-92, 94, (-11, 13), (177, 7), (-88, -2), (-76, -19)), floor=1.0, xoff=9)
    clips["down"] = [fall, impact, prone, prone | {"lean": -96, "crouch": 95}]
    kneel = construct((-35, 69, (-44, 113), (-46, 130), (-71, 115), (53, -22)), floor=0.45)
    clips["rise"] = [kneel, interpolate(kneel, guard | {"floor": 0.0}, 0.74)]
    roll_pose, angles = ROLL_SHAPES[ch]
    tuck = construct(roll_pose, floor=1.0)
    clips["evade"] = [
        interpolate(guard, tuck, 0.43), *(tuck | {"roll_angle": angle} for angle in angles),
        interpolate(tuck, guard, 0.54), guard,
    ]
    celebration = construct(CELEBRATE[ch])
    clips["victory"] = [guard, interpolate(guard, celebration, 0.54), celebration,
                        interpolate(celebration, guard, 0.14)]
    exhausted = guard | {"lean": 23, "crouch": 44, "arms": {"front": (-75, 26, 0), "back": (-84, 20, 0)}}
    clips["defeat"] = [interpolate(guard, exhausted, 0.45), exhausted, *clips["down"][1:]]
    clips["timeout_loss"] = [guard, interpolate(guard, exhausted, 0.53), exhausted]
    return clips.items()

"""Character-specific animation direction for the Ember Circuit sprite baker."""

# Each tuple sets lean, crouch, lead/rear upper arm and bend, then leading/rear legs.
GUARDS = {
    "cinder": (10, 8, (-43, 128), (-53, 141), (-24, 32), (26, -14)),
    "vale": (29, 23, (-58, 116), (-61, 150), (-39, 72), (40, -44)),
    "atlas": (14, 18, (-20, 45), (-31, 85), (-35, 56), (41, -49)),
    "nox": (-8, 4, (-12, 60), (-56, 147), (-23, 20), (23, -19)),
}

# The fully extended silhouettes differ before colour and motion effects are applied.
FINISH = {
    "cinder": (31, 24, (-40, 22), (-45, 130), (-40, 64), (44, -32)),
    "vale": (45, 37, (-32, 4), (-115, 46), (-58, 89), (54, -42)),
    "atlas": (25, 32, (-27, 24), (-37, 22), (-45, 70), (37, -27)),
    "nox": (48, 19, (-25, 1), (-123, 21), (-38, 43), (61, -13)),
}

CELEBRATE = {
    "cinder": (1, 2, (83, 38), (-62, 135), (-16, 10), (19, -14)),
    "vale": (-10, 6, (40, 82), (110, 37), (-27, 32), (24, -17)),
    "atlas": (-9, 8, (77, 36), (107, -39), (-37, 42), (32, -26)),
    "nox": (-12, 7, (-17, 131), (-137, 38), (-19, 17), (29, -21)),
}

HEAVY = {
    "cinder": (34, 23, (-27, 30), (-35, 100), (-28, 43), (28, -30)),
    "atlas": (45, 35, (-33, 20), (-75, 151), (-36, 50), (40, -32)),
    "nox": (26, 13, (-19, 3), (-127, 60), (-27, 31), (52, -43)),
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


def animate_character(ch, clips):
    clips = dict(clips)
    guard = construct(GUARDS[ch])
    breathe = interpolate(guard, guard | {"crouch": guard["crouch"] + 4, "lean": guard["lean"] - 3}, 1)
    clips["idle"] = [guard, interpolate(guard, breathe, 0.5), breathe, interpolate(guard, breathe, 0.4)]
    for name in ("walk", "run"):
        clips[name] = [interpolate(guard, pose, 0.77 if name == "run" else 0.57) for pose in clips[name]]
    clips["back"] = [interpolate(guard, pose | {"lean": guard["lean"] - 13}, 0.70)
                     for pose in reversed(clips["walk"])]
    for name in ("a", "b", "c", "d", "throw", "special", "super"):
        clips[name][0] = interpolate(guard, clips[name][0], 0.39)
        clips[name][-1] = interpolate(guard, clips[name][-1], 0.51)

    # Leg poses use a knee chamber, extension and recoil around the active window.
    for name, chamber, contact in (
        ("b", (-40, 74, 0), (-53, 14, 0)),
        ("c", (-69, 72, 0), (-98 if ch == "vale" else -87, 5, 0)),
        ("d", (-98, 55, 0), (-109, 7, 0)),
    ):
        for index, pose in enumerate(clips[name]):
            if index == 1:
                pose["legs"] = pose["legs"] | {"front": chamber}
            if 2 <= index < len(clips[name]) - 1:
                pose["legs"] = {"front": contact, "back": (27, -32, 0)}
    if ch in HEAVY:
        heavy = construct(HEAVY[ch])
        clips["c"][1] = interpolate(guard, heavy | {"hipx": -14, "lean": -12}, 0.83)
        clips["c"][2:5] = [
            interpolate(heavy, guard, 0.16),
            heavy,
            interpolate(heavy, guard, 0.38),
        ]

    strike = construct(FINISH[ch])
    release = strike | {"lean": strike["lean"] + 8, "hipx": 12}
    coil = guard | {"lean": guard["lean"] - 19, "crouch": guard["crouch"] + 15, "hipx": -10}
    if ch == "atlas":
        release = construct((-63, 22, (69, 8), (83, 32), (-43, 57), (27, -23)))
    elif ch == "vale":
        release = construct((38, 17, (-39, 48), (-106, 58), (-99, 9), (30, -16)), hipx=8)
    elif ch == "nox":
        release = construct((46, 27, (-10, 1), (-141, 48), (-52, 46), (61, -13)), hipx=21)
    elif ch == "cinder":
        release = construct((34, 30, (17, 14), (-51, 119), (-35, 44), (38, -29)), hipx=6)
    clips["special"] = [guard, coil, interpolate(coil, strike, 0.54), strike,
                        interpolate(strike, release, 0.48),
                        interpolate(strike, guard, 0.72), interpolate(strike, guard, 0.90), guard]
    clips["super"] = [guard, interpolate(guard, coil, 0.68), coil,
                      interpolate(coil, strike, 0.66), strike, release,
                      interpolate(release, strike, 0.28), interpolate(release, guard, 0.73)]
    alternate = {
        "cinder": construct((23, 21, (-14, 18), (48, 78), (-31, 46), (34, -27))),
        "vale": construct((59, 52, (-35, 9), (-126, 35), (-83, 9), (34, -51)), hipx=11),
        "atlas": construct((39, 34, (-42, -11), (-32, -6), (-33, 47), (30, -38))),
        "nox": construct((-23, 16, (-13, 9), (-78, 115), (-25, 44), (28, -32)), hipx=-7),
    }[ch]
    brace = {
        "cinder": construct((-4, 19, (-50, 125), (21, 64), (-25, 48), (34, -24))),
        "vale": construct((33, 42, (-56, 108), (-93, 55), (-58, 101), (49, -64))),
        "atlas": construct((-13, 12, (73, 18), (77, 31), (-26, 38), (35, -26))),
        "nox": construct((-24, 9, (3, 99), (-74, 141), (-24, 29), (31, -21))),
    }[ch]
    clips["special_alt"] = [guard, brace, interpolate(brace, alternate, 0.42),
                            alternate, interpolate(alternate, guard, 0.22),
                            interpolate(alternate, guard, 0.56), interpolate(alternate, guard, 0.83), guard]

    # Air attacks get their own lower body and attack angles.
    for name in ("a", "b", "c", "d", "special", "super"):
        air = []
        for index, pose in enumerate(clips[name]):
            legs = pose["legs"]
            if name in ("a", "special", "super"):
                legs = {"front": (-50, 84, 0), "back": (26, 75, 0)}
            elif index == 1:
                legs = {"front": (-83, 125, 0), "back": (18, 70, 0)}
            else:
                legs = {"front": legs["front"], "back": (44, -96, 0)}
            air.append(pose | {"legs": legs, "hipx": 0, "lean": pose["lean"] + 9})
        clips["air_" + name] = air

    duck = clips["crouch"][0]
    low_guard = construct((32, 40, (-44, 112), (-72, 144), (-60, 101), (45, -92)))
    low_jab = construct((42, 45, (-17, 13), (-65, 139), (-63, 101), (48, -98)), hipx=6)
    low_windup = construct((-8, 47, (-142, 25), (-56, 131), (-57, 110), (56, -91)), hipx=-10)
    low_heavy = construct((42, 38, (5, 12), (-82, 112), (-66, 109), (52, -88)), hipx=12)
    clips["crouch_a"] = [low_guard, interpolate(low_guard, low_jab, 0.27), low_jab,
                           interpolate(low_jab, low_guard, 0.24), low_guard]
    clips["crouch_c"] = [low_guard, low_windup, interpolate(low_windup, low_heavy, 0.87),
                           low_heavy, interpolate(low_heavy, low_guard, 0.36), low_guard]
    air_guard = construct((11, 25, (-55, 118), (-73, 144), (-66, 103), (33, -99)))
    air_jab = construct((25, 29, (-17, 6), (-62, 134), (-71, 115), (43, -92)))
    air_coil = construct((-17, 24, (66, 35), (-59, 115), (-69, 122), (58, -113)))
    air_heavy = construct((49, 23, (-59, -7), (-117, 32), (-52, 53), (58, -99)), hipx=5)
    clips["air_a"] = [air_guard, interpolate(air_guard, air_jab, 0.38), air_jab,
                       interpolate(air_jab, air_guard, 0.28), air_guard]
    clips["air_c"] = [air_guard, air_coil, interpolate(air_coil, air_heavy, 0.82),
                       air_heavy, interpolate(air_heavy, air_guard, 0.40), air_guard]
    clips["prejump"] = [interpolate(guard, duck, weight) for weight in (0.27, 0.50, 0.78, 1.0)]
    clips["land"] = [interpolate(duck, guard, weight) for weight in (0.17, 0.52, 0.84)]
    clips["low_block"] = [pose | {"lean": -14, "crouch": 38,
                                "legs": duck["legs"]} for pose in clips["block"]]
    clips["air_hit"] = [pose | {"legs": {"front": (-47, 78, 0), "back": (54, -105, 0)}}
                        for pose in clips["hit"]]
    thrown = construct((-48, 11, (31, 21), (55, -23), (-71, 87), (56, -40)))
    vault = construct((-109, 31, (88, 22), (65, 36), (-123, 54), (85, -29)))
    clips["thrown"] = [interpolate(thrown, vault, weight) for weight in (0.0, 0.5, 1.0)]
    fall = construct((-58, 53, (67, 29), (100, -10), (-52, 59), (23, -35)), floor=0.2)
    impact = construct((-83, 87, (11, 34), (149, 21), (-89, 11), (-66, -24)), floor=0.8)
    prone = construct((-92, 94, (-11, 13), (177, 7), (-88, -2), (-76, -19)), floor=1.0, xoff=9)
    clips["down"] = [fall, impact, prone, prone | {"lean": -96, "crouch": 95}]
    kneel = construct((-35, 69, (-44, 113), (-46, 130), (-71, 115), (53, -22)), floor=0.45)
    clips["rise"] = [kneel, interpolate(kneel, guard | {"floor": 0.0}, 0.74)]
    tuck = construct((26, 41, (-56, 130), (-46, 127), (-96, 142), (-81, 126)), floor=1.0)
    clips["evade"] = [
        interpolate(guard, tuck, 0.43), tuck | {"roll_angle": 56},
        tuck | {"roll_angle": 119}, tuck | {"roll_angle": 184},
        tuck | {"roll_angle": 252}, tuck | {"roll_angle": 314},
        interpolate(tuck, guard, 0.54), guard,
    ]
    celebration = construct(CELEBRATE[ch])
    clips["victory"] = [guard, interpolate(guard, celebration, 0.54), celebration,
                        interpolate(celebration, guard, 0.14)]
    exhausted = guard | {"lean": 23, "crouch": 44, "arms": {"front": (-75, 26, 0), "back": (-84, 20, 0)}}
    clips["defeat"] = [interpolate(guard, exhausted, 0.45), exhausted, *clips["down"][1:]]
    clips["timeout_loss"] = [guard, interpolate(guard, exhausted, 0.53), exhausted]
    return clips.items()

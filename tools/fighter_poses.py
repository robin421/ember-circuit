"""Character-specific animation direction for the Ember Circuit sprite baker (v1.2 signature rig)."""

import math

from style_poses import CONTACTS, MOVE_DYNAMICS, ROLL_SHAPES, TEMPO

# Each tuple sets lean, crouch, lead/rear upper arm and bend, then leading/rear legs.
GUARDS = {
    "cinder": (10, 8, (-52, 108), (-66, 122), (-24, 32), (24, 14)),
    "vale": (26, 20, (-64, 104), (-74, 128), (-39, 72), (34, 22)),
    "atlas": (14, 16, (-38, 62), (-48, 86), (-35, 56), (34, 24)),
    "nox": (-8, 4, (-26, 56), (-68, 126), (-23, 20), (22, 14)),
    "kofi": (13, 10, (-48, 108), (-62, 124), (-26, 36), (26, 16)),
    "suri": (9, 7, (-44, 112), (-58, 126), (-22, 30), (24, 14)),
    "jin": (-2, 6, (-56, 98), (-74, 118), (-32, 24), (28, 16)),
    "mei": (16, 12, (-50, 106), (-66, 122), (-30, 42), (30, 18)),
    "akira": (8, 10, (-48, 102), (-86, 124), (-30, 38), (28, 18)),
    "ren": (12, 14, (-36, 72), (-50, 94), (-32, 46), (30, 20)),
    "ayu": (22, 22, (-54, 96), (-82, 112), (-42, 74), (36, 24)),
    "rafa": (18, 14, (-44, 86), (-76, 108), (-34, 48), (32, 20)),
    "dae": (15, 18, (-36, 60), (-48, 84), (-38, 60), (34, 24)),
    "celine": (2, 7, (-52, 104), (-72, 120), (-30, 26), (28, 16)),
    "bianca": (4, 8, (-28, 50), (-110, 72), (-34, 34), (34, 18)),
    "luana": (20, 16, (-58, 92), (-98, 84), (-38, 58), (34, 22)),
    "amadou": (16, 16, (-38, 66), (-52, 90), (-36, 54), (34, 24)),
    "tariq": (-4, 6, (-28, 62), (-74, 118), (-26, 26), (26, 16)),
    "olga": (14, 14, (-44, 88), (-58, 110), (-34, 48), (32, 22)),
    "mateo": (22, 18, (-56, 94), (-88, 96), (-40, 62), (36, 24)),
    "ember": (-6, 5, (-24, 62), (-74, 122), (-26, 22), (26, 16)),
}

CELEBRATE = {
    "cinder": (1, 2, (83, 38), (-62, 135), (-16, 10), (19, -14)),
    "vale": (-10, 6, (40, 82), (110, 37), (-27, 32), (24, -17)),
    "atlas": (-9, 8, (77, 36), (107, -39), (-37, 42), (32, -26)),
    "nox": (-12, 7, (-17, 131), (-137, 38), (-19, 17), (29, -21)),
    "kofi": (-6, 4, (86, 28), (74, 42), (-22, 18), (24, -16)),
    "suri": (2, 4, (54, 72), (-44, 138), (-20, 16), (22, -14)),
    "jin": (-8, 2, (-32, 118), (-118, 62), (-18, 12), (26, -18)),
    "mei": (-4, 5, (68, 44), (-52, 126), (-24, 22), (26, -18)),
    "akira": (0, 6, (-12, 124), (-96, 132), (-26, 28), (28, -20)),
    "ren": (-4, 8, (48, 62), (-36, 108), (-28, 32), (30, -22)),
    "ayu": (-8, 10, (56, 76), (-104, 88), (-30, 36), (28, -22)),
    "rafa": (-6, 6, (72, 34), (-116, 54), (-26, 24), (28, -20)),
    "dae": (-10, 10, (82, 24), (94, -28), (-36, 44), (34, -26)),
    "celine": (-10, 4, (24, 96), (-112, 74), (-22, 16), (28, -20)),
    "bianca": (-6, 4, (64, 18), (-132, 42), (-24, 18), (30, -22)),
    "luana": (-12, 8, (92, 26), (-124, 48), (-32, 36), (28, -22)),
    "amadou": (-8, 9, (84, 30), (98, -24), (-34, 40), (34, -26)),
    "tariq": (-10, 6, (44, 46), (-128, 52), (-22, 20), (28, -20)),
    "olga": (-5, 7, (70, 38), (-42, 116), (-28, 30), (30, -22)),
    "mateo": (-12, 6, (96, 18), (108, -22), (-30, 32), (30, -24)),
    "ember": (-14, 6, (54, 46), (-118, 62), (-24, 22), (30, -20)),
}

STRIDE = {
    "cinder": 0.53, "vale": 0.82, "atlas": 0.43, "nox": 0.61,
    "kofi": 0.66, "suri": 0.60, "jin": 0.72, "mei": 0.68,
    "akira": 0.57, "ren": 0.49, "ayu": 0.78, "rafa": 0.76,
    "dae": 0.44, "celine": 0.70, "bianca": 0.69, "luana": 0.80,
    "amadou": 0.46, "tariq": 0.59, "olga": 0.54, "mateo": 0.84, "ember": 0.62,
}

# 6 completely distinct KOF locomotion & neutral families.
LOCO_FAMILY = {
    "cinder": "brawler", "kofi": "brawler", "amadou": "brawler",
    "vale": "kunoichi", "mei": "kunoichi", "ayu": "kunoichi", "mateo": "kunoichi",
    "jin": "kicker", "celine": "kicker", "luana": "kicker",
    "akira": "martial", "suri": "martial", "rafa": "martial",
    "atlas": "colossus", "ren": "colossus", "dae": "colossus", "olga": "colossus",
    "nox": "weapon", "bianca": "weapon", "tariq": "weapon", "ember": "weapon",
}

SHOUT_MOVES = {"c", "d", "combo_ender", "special", "special_alt", "super", "super_2", "climax", "climax_2", "climax_3"}

# v1.2 signature idle: base stance tuple, extras, and the breathing/bounce delta for the second key.
IDLE_SIG = {
    "cinder": ((12, 8, (-14, 70), (-68, 140), (-36, 44), (34, 20)), {}, {"crouch": 9, "lean": 3, "yoff": 4}),
    "vale":   ((24, 22, (-58, 104), (-72, 128), (-40, 70), (34, 22)), {}, {"crouch": 2, "lean": 1}),
    "atlas":  ((16, 18, (-20, 50), (-30, 70), (-40, 60), (38, 26)), {}, {"twist": 0.25, "lean": -3}),
    "nox":    ((-6, 4, (0, 40), (-130, 90), (-22, 18), (24, 12)), {}, {"arms_front": (10, 64)}),
    "kofi":   ((18, 14, (-28, 150), (-40, 150), (-28, 36), (28, 16)), {}, {"twist": 0.35, "lean": 6, "crouch": 5}),
    "suri":   ((4, 6, (-30, 130), (-46, 140), (-20, 26), (22, 12)), {}, {"legs_front": (-58, 88)}),
    "jin":    ((-6, 4, (-60, 96), (-78, 116), (-66, 96), (22, 10)), {}, {"legs_front": (-80, 112), "yoff": 2}),
    "mei":    ((14, 10, (60, 40), (-60, 120), (-30, 40), (30, 18)), {"twist": 0.1}, {"twist": 0.3, "lean": -4}),
    "akira":  ((6, 8, (-70, 40), (-100, 120), (-28, 34), (28, 18)), {}, {"arms_front": (-60, 52), "lean": 3}),
    "ren":    ((14, 10, (-30, 40), (-34, 46), (-34, 46), (34, 22)), {}, {"crouch": 4, "twist": -0.2}),
    "ayu":    ((22, 10, (-92, 12), (-100, 18), (-24, 26), (24, 14)), {}, {"lean": 4, "crouch": 2}),
    "rafa":   ((-4, 4, (-80, 40), (-112, 82), (-24, 22), (22, 12)), {}, {"twist": 0.2, "lean": -2}),
    "dae":    ((-6, 20, (-30, 80), (-40, 90), (-44, 54), (44, 30)), {}, {"crouch": 5, "twist": 0.25}),
    "celine": ((0, 6, (-30, 140), (-44, 148), (-26, 22), (26, 12)), {"yoff": 2}, {"yoff": 3}),
    "bianca": ((2, 6, (-6, 10), (-60, 130), (-30, 30), (30, 16)), {}, {"lean": 1}),
    "luana":  ((12, 22, (-80, 60), (40, 30), (-50, 70), (46, 20)), {"twist": -0.2}, {"twist": 0.6, "arms_front": (40, 30), "arms_back": (-80, 60)}),
    "amadou": ((16, 8, (-56, 100), (-100, 30), (-24, 26), (24, 14)), {}, {"lean": 3, "crouch": 2}),
    "tariq":  ((14, 16, (-40, 90), (30, 60), (-48, 60), (30, 20)), {}, {"crouch": 4, "lean": 2}),
    "olga":   ((-4, 6, (-110, 80), (-112, 82), (-18, 14), (22, 10)), {"twist": 0.3}, {"twist": 0.2, "lean": -2}),
    "mateo":  ((10, 14, (70, 40), (60, 50), (-36, 50), (34, 22)), {}, {"yoff": 5, "crouch": -4}),
    "ember":  ((-10, 4, (-18, 46), (-124, 88), (-24, 18), (26, 12)), {}, {"lean": -3, "arms_front": (-6, 56)}),
}

# Walk gait: vertical bounce, torso sway, lean bias and how much of the idle arm pose is kept while walking.
GAIT = {
    "cinder": (4, 0.18, 2, 0.55), "vale": (1, 0.05, 4, 0.75), "atlas": (2, 0.30, 0, 0.60), "nox": (1, 0.04, -4, 0.90),
    "kofi": (3, 0.30, 4, 0.75), "suri": (5, 0.12, 0, 0.55), "jin": (5, 0.08, -2, 0.45), "mei": (3, 0.40, 0, 0.70),
    "akira": (2, 0.15, -2, 0.85), "ren": (1, 0.22, 4, 0.65), "ayu": (1, 0.10, 6, 0.95), "rafa": (2, 0.30, -4, 0.90),
    "dae": (2, 0.40, -2, 0.55), "celine": (4, 0.10, -2, 0.70), "bianca": (0, 0.03, 0, 0.90), "luana": (3, 0.55, 2, 0.60),
    "amadou": (2, 0.25, 4, 0.90), "tariq": (2, 0.10, 0, 0.60), "olga": (2, 0.45, -2, 0.90), "mateo": (6, 0.20, 2, 0.60),
    "ember": (1, 0.06, -4, 0.92),
}

# Per-character attack preparation: lead arm, rear arm and extra wind-up lean.
WINDUP = {
    "cinder": ((-60, 140), (-80, 150), 0), "vale": ((-90, 150), (-40, 120), -4), "atlas": ((60, 30), (50, 40), -6),
    "nox": ((10, 10), (-120, 80), -6), "kofi": ((-30, 150), (-40, 150), 4), "suri": ((-20, 150), (-50, 140), 0),
    "jin": ((-60, 96), (-90, 110), -8), "mei": ((40, 60), (-70, 120), -4), "akira": ((-110, 90), (-60, 130), -8),
    "ren": ((30, 50), (20, 60), 6), "ayu": ((-110, 40), (-120, 30), 8), "rafa": ((-70, 150), (-100, 80), -6),
    "dae": ((50, 40), (40, 50), -10), "celine": ((-40, 150), (-50, 150), -2), "bianca": ((-20, 20), (-70, 130), -4),
    "luana": ((-90, 60), (50, 40), 6), "amadou": ((-80, 150), (-100, 30), -6), "tariq": ((20, 100), (-60, 120), -6),
    "olga": ((-60, 120), (-110, 80), -4), "mateo": ((80, 40), (70, 40), -6),
    "ember": ((18, 16), (-124, 78), -8),
}

# Win finale (second key after CELEBRATE) and intro keys: (pose tuple, extras).
VICTORY2 = {
    "cinder": ((-6, 2, (98, 4), (-60, 132), (-16, 10), (20, -14)), {"yoff": 6}),
    "vale":   ((-4, 4, (70, 120), (-90, 20), (-22, 20), (22, -14)), {}),
    "atlas":  ((-2, 6, (-60, -110), (-70, -100), (-34, 40), (32, -24)), {}),
    "nox":    ((-18, 4, (60, 30), (80, 20), (-20, 16), (28, -20)), {"expr": "shout"}),
    "kofi":   ((-4, 4, (40, 110), (-80, 30), (-20, 16), (24, -16)), {}),
    "suri":   ((10, 10, (-40, 160), (-44, 158), (-22, 20), (22, -14)), {}),
    "jin":    ((-6, 2, (92, 0), (-90, 20), (-20, 14), (24, -16)), {}),
    "mei":    ((-8, 4, (80, 60), (-110, 80), (-24, 20), (26, -18)), {"twist": 0.5}),
    "akira":  ((-10, 4, (40, 120), (-100, 80), (-24, 24), (26, -18)), {"twist": -0.6}),
    "ren":    ((-6, 8, (60, 110), (50, 116), (-30, 34), (30, -22)), {}),
    "ayu":    ((-26, 6, (70, 70), (60, 80), (-24, 26), (24, -16)), {"expr": "shout", "pitch": -8}),
    "rafa":   ((-8, 4, (100, 70), (-112, 82), (-22, 18), (24, -16)), {}),
    "dae":    ((-12, 10, (-40, 110), (-50, 110), (-36, 44), (34, -26)), {"expr": "shout"}),
    "celine": ((-4, 4, (90, 80), (-110, 80), (-20, 14), (26, -18)), {}),
    "bianca": ((14, 6, (-30, 150), (-40, 150), (-20, 16), (24, -14)), {}),
    "luana":  ((-20, 20, (110, 10), (100, 20), (-60, 90), (50, -10)), {"yoff": 10}),
    "amadou": ((-6, 6, (90, 100), (-100, 30), (-24, 20), (26, -18)), {}),
    "tariq":  ((-8, 4, (0, 10), (-100, 40), (-20, 18), (24, -16)), {"expr": "shout"}),
    "olga":   ((-6, 4, (40, 130), (-112, 82), (-18, 14), (24, -16)), {"twist": 0.7}),
    "mateo":  ((-10, 8, (60, 120), (50, 126), (-30, 32), (30, -24)), {"expr": "shout", "yoff": 4}),
    "ember":  ((-18, 12, (-74, 118), (-82, 124), (-28, 32), (28, -20)), {"expr": "shout"}),
}
INTRO1 = {
    "cinder": ((-8, 4, (70, 110), (-90, 20), (-16, 12), (20, -10)), {}),
    "vale":   ((0, 2, (-90, 10), (-92, 12), (-12, 8), (14, -6)), {}),
    "atlas":  ((-10, 10, (-70, -110), (-80, -100), (-30, 36), (30, -20)), {}),
    "nox":    ((-14, 2, (-130, 90), (-132, 92), (-14, 10), (16, -8)), {}),
    "kofi":   ((20, 18, (-20, 150), (-30, 150), (-28, 36), (28, 16)), {"twist": 0.6}),
    "suri":   ((30, 30, (40, 110), (36, 114), (-40, 120), (40, 30)), {}),
    "jin":    ((0, 4, (-90, 10), (-90, 10), (-14, 10), (16, -8)), {}),
    "mei":    ((-10, 6, (100, 30), (-100, 60), (-20, 18), (24, -14)), {"twist": 0.6}),
    "akira":  ((-6, 4, (-100, 120), (-100, 20), (-16, 12), (18, -10)), {"twist": -0.4}),
    "ren":    ((-4, 6, (60, 110), (-90, 10), (-20, 16), (22, -14)), {}),
    "ayu":    ((34, 18, (-100, 10), (-104, 12), (-20, 22), (22, 14)), {}),
    "rafa":   ((-6, 4, (100, 70), (-112, 82), (-18, 14), (20, -10)), {}),
    "dae":    ((-10, 14, (40, 100), (30, 110), (-40, 50), (40, 28)), {}),
    "celine": ((-4, 4, (90, 80), (-90, 10), (-16, 12), (20, -10)), {}),
    "bianca": ((10, 4, (-30, 150), (-40, 150), (-16, 12), (18, -8)), {}),
    "luana":  ((-30, 26, (110, 10), (100, 20), (-50, 80), (50, -6)), {"yoff": 14, "pitch": -30}),
    "amadou": ((10, 6, (-100, 30), (-102, 32), (-18, 14), (20, -10)), {}),
    "tariq":  ((-6, 6, (60, 100), (-60, 120), (-20, 18), (24, -14)), {}),
    "olga":   ((-6, 6, (-110, 80), (60, 120), (-18, 14), (22, -12)), {"twist": 0.5}),
    "mateo":  ((-20, 20, (110, 20), (100, 30), (-50, 70), (40, -8)), {"yoff": 18}),
    "ember":  ((-16, 4, (-84, 116), (-90, 120), (-18, 14), (20, -10)), {}),
}
INTRO2 = {
    "cinder": ((-10, 2, (96, 6), (-60, 132), (-16, 10), (20, -14)), {"expr": "shout"}),
    "vale":   ((24, 22, (-58, 104), (-72, 128), (-40, 70), (34, 22)), {"expr": "shout"}),
    "atlas":  ((20, 22, (-10, 40), (-20, 60), (-44, 64), (40, 28)), {"expr": "shout"}),
    "nox":    ((-20, 2, (40, 40), (60, 30), (-20, 14), (24, -14)), {"expr": "shout"}),
    "kofi":   ((10, 8, (60, 80), (-40, 150), (-24, 28), (26, 14)), {"expr": "shout"}),
    "suri":   ((6, 6, (-30, 130), (-46, 140), (-60, 90), (22, 12)), {"expr": "shout"}),
    "jin":    ((-14, 4, (-60, 96), (-90, 20), (-120, 10), (22, 10)), {"expr": "shout"}),
    "mei":    ((20, 12, (70, 30), (-60, 120), (-30, 40), (30, 18)), {"expr": "shout", "twist": 0.3}),
    "akira":  ((10, 10, (-20, 20), (-100, 120), (-30, 36), (28, 18)), {"expr": "shout"}),
    "ren":    ((-4, 6, (60, 110), (50, 116), (-26, 30), (28, -18)), {"expr": "shout"}),
    "ayu":    ((-24, 8, (70, 70), (-104, 18), (-22, 24), (24, 14)), {"expr": "shout"}),
    "rafa":   ((-4, 4, (20, 60), (-112, 82), (-22, 18), (22, 12)), {"expr": "shout"}),
    "dae":    ((-14, 22, (-40, 110), (-50, 110), (-46, 56), (46, 32)), {"expr": "shout"}),
    "celine": ((0, 6, (-30, 140), (-44, 148), (-70, 100), (26, 12)), {"expr": "shout"}),
    "bianca": ((2, 6, (-6, 10), (-60, 130), (-30, 30), (30, 16)), {}),
    "luana":  ((12, 26, (-80, 60), (40, 30), (-56, 80), (50, 24)), {"expr": "shout"}),
    "amadou": ((16, 8, (20, 30), (-100, 30), (-24, 26), (24, 14)), {"expr": "shout"}),
    "tariq":  ((18, 20, (-40, 90), (40, 50), (-52, 66), (32, 22)), {"expr": "shout"}),
    "olga":   ((-4, 6, (30, 120), (-112, 82), (-18, 14), (22, 10)), {"twist": 0.4}),
    "mateo":  ((6, 16, (80, 40), (70, 46), (-40, 56), (36, 24)), {"expr": "shout"}),
    "ember":  ((-20, 4, (64, 24), (78, 18), (-22, 16), (26, -14)), {"expr": "shout"}),
}
AERIAL_YOFF_CASTERS = {"mateo", "jin", "suri", "luana", "cinder", "kofi", "mei", "vale", "celine", "ayu", "nox", "rafa", "akira", "ember"}
PITCH_CASTERS = {"luana", "mateo", "jin", "celine", "ren", "olga", "atlas", "dae", "amadou", "vale", "suri", "mei", "ayu", "nox", "rafa", "cinder", "akira", "kofi", "ember"}
KICK_FLURRY_CASTERS = {"jin", "celine", "luana", "mateo", "suri", "mei", "vale"}
ACROBAT_CASTERS = {"luana", "mateo", "jin", "celine", "vale", "ayu", "mei", "suri"}
GRAPPLER_CASTERS = {"atlas", "ren", "dae", "amadou", "olga"}

# Signature KOF extreme silhouette overrides per (fighter, move):
# Keys may set pitch, yoff, lean, crouch, hipx, twist, smear.
KOF_POSE_OVERRIDES = {
    # Terry (cinder): Rising Tackle, Ground Power Geyser, Buster Wolf torpedo
    ("cinder", "special"): dict(pitch=-24, yoff=34, smear="arc_slash"),
    ("cinder", "super"): dict(lean=56, crouch=46, pitch=12, yoff=0, hipx=12, smear="arc_slash"),
    ("cinder", "climax_3"): dict(lean=54, pitch=16, yoff=10, hipx=18, smear="flurry_fist"),
    # Leona (vale): Moon Slasher arc, high V-Slasher diagonal dive
    ("vale", "special"): dict(pitch=-26, yoff=24, smear="arc_slash"),
    ("vale", "climax_3"): dict(pitch=46, yoff=36, hipx=16, smear="arc_slash"),
    # Daimon (atlas): Jirai Shin ground-slam kneel
    ("atlas", "special_alt"): dict(lean=58, crouch=48, pitch=12, yoff=0, smear="arc_slash"),
    # Rugal (nox): Genocide Cutter backflip crescent kick, Kaiser Wave poise
    ("nox", "special_alt"): dict(pitch=-52, yoff=38, smear="arc_hi"),
    ("nox", "super"): dict(lean=-10, pitch=-6, yoff=4, smear="arc_slash"),
    # Ralf (kofi): Vulcan Punch barrage, Galactica Phantom nuclear dash-punch
    ("kofi", "special"): dict(pitch=6, yoff=6, smear="flurry_fist"),
    ("kofi", "climax_3"): dict(lean=56, pitch=18, yoff=16, hipx=20, smear="flurry_fist"),
    # Joe (suri): Hurricane Upper sweep, Screw Upper high jump
    ("suri", "special"): dict(pitch=-14, yoff=14, smear="arc_slash"),
    ("suri", "climax_3"): dict(pitch=-32, yoff=36, smear="arc_hi"),
    # Kim (jin): Hienzan vertical drill kick, Hou'ou Kyaku airborne dance
    ("jin", "special_alt"): dict(pitch=-58, yoff=40, smear="arc_hi"),
    ("jin", "climax_2"): dict(pitch=-40, yoff=34, smear="quad_kick"),
    ("jin", "climax_3"): dict(pitch=-46, yoff=38, smear="quad_kick"),
    # Mai (mei): Ryu En Bu spinning fan flame, Shinobi Bachi horizontal fire torpedo
    ("mei", "special_alt"): dict(pitch=14, yoff=12, smear="tatsumaki_spin"),
    ("mei", "climax_3"): dict(pitch=54, yoff=30, hipx=16, smear="flurry_fist"),
    # Kyo (akira): Oniyaki dragon uppercut, Mushiki blazing finisher
    ("akira", "special_alt"): dict(pitch=-30, yoff=36, smear="arc_slash"),
    ("akira", "climax_3"): dict(pitch=16, yoff=14, hipx=16, smear="flurry_fist"),
    # Iori (ayu): Aoi Hana claw rush, Ya Otome demonic claw flurry & pillar
    ("ayu", "special_alt"): dict(pitch=18, yoff=8, smear="flurry_claw"),
    ("ayu", "climax_2"): dict(pitch=16, yoff=10, smear="flurry_claw"),
    ("ayu", "climax_3"): dict(pitch=24, yoff=14, smear="flurry_claw"),
    # Benimaru (rafa): Shinkuu Katategoma INVERTED HANDSTAND SPIN! + Raikoken discharge
    ("rafa", "special_alt"): dict(pitch=142, yoff=28, smear="tatsumaki_spin"),
    ("rafa", "climax_3"): dict(pitch=-10, yoff=14, smear="flurry_fist"),
    # Chang (dae): Ground earthquake slam & horizontal Dai Bousou belly press
    ("dae", "special_alt"): dict(lean=54, crouch=44, pitch=10, yoff=0, smear="arc_slash"),
    ("dae", "climax_3"): dict(pitch=52, yoff=32, hipx=16, smear="arc_slash"),
    # King (celine): Tornado Kick & Illusion Dance rose barrage
    ("celine", "special_alt"): dict(pitch=-44, yoff=34, smear="quad_kick"),
    ("celine", "climax_3"): dict(pitch=-38, yoff=36, smear="quad_kick"),
    # Chizuru (bianca): Mirror Clone thrust & Sacred Seal raised blade
    ("bianca", "special"): dict(pitch=10, yoff=10, smear="arc_slash"),
    ("bianca", "climax_3"): dict(pitch=-14, yoff=18, smear="arc_slash"),
    # Robert (luana): Genei Kyaku 4-leg barrage & Ryuu Ko Ranbu sky finish
    ("luana", "special"): dict(pitch=-12, yoff=14, smear="quad_kick"),
    ("luana", "climax_3"): dict(pitch=-50, yoff=38, smear="quad_kick"),
    # K' (amadou): Heat Drive / Chain Drive fiery slide punch
    ("amadou", "super"): dict(lean=52, pitch=18, yoff=10, hipx=16, smear="flurry_fist"),
    ("amadou", "climax_3"): dict(lean=54, pitch=20, yoff=14, hipx=18, smear="flurry_fist"),
    # Billy (tariq): Fire Wheel spinning staff cyclone
    ("tariq", "special_alt"): dict(pitch=-14, yoff=18, smear="tatsumaki_spin"),
    ("tariq", "climax_3"): dict(pitch=-16, yoff=20, smear="tatsumaki_spin"),
    # Shermie (olga): Spiral Dash tackle & Thunder Carnival suplex arch
    ("olga", "special"): dict(pitch=26, yoff=12, smear="arc_slash"),
    ("olga", "climax_3"): dict(pitch=-44, yoff=32, smear="arc_slash"),
    # Athena/Tizoc (mateo): Shining Crystal Phoenix Bomb meteor dive
    ("mateo", "climax_3"): dict(pitch=56, yoff=36, hipx=16, smear="tatsumaki_spin"),
    # Boss Ember: throne slam & flaming apex
    ("ember", "special"): dict(lean=54, crouch=44, pitch=12, yoff=0, smear="arc_slash"),
    ("ember", "super"): dict(lean=-14, pitch=-12, yoff=16, smear="arc_slash"),
    ("ember", "climax_3"): dict(lean=48, pitch=18, yoff=14, hipx=16, smear="flurry_fist"),
}


def construct(values, **changes):
    lean, crouch, front, rear, leg_front, leg_rear = values
    return {
        "lean": lean, "crouch": crouch, "twist": 0.0, "pitch": 0.0, "yoff": 0.0, "expr": "calm",
        "arms": {"front": (*front, 0), "back": (*rear, 0)},
        "legs": {"front": (*leg_front, 0), "back": (*leg_rear, 0)},
        **changes,
    }


def interpolate(start, finish, amount):
    def blend(left, right):
        return left + (right - left) * amount

    goal = start | finish
    result = {}
    for key in goal:
        if key in ("arms", "legs"):
            continue
        if isinstance(goal[key], str):
            result[key] = goal[key] if amount >= 0.45 else start.get(key, goal[key])
        else:
            result[key] = blend(start.get(key, 0), goal[key])
    for limb in ("arms", "legs"):
        result[limb] = {
            side: tuple(blend(left, right) for left, right in zip(angles, goal[limb][side]))
            for side, angles in start[limb].items()
        }
    return result


def family_locomotion(ch, guard, base_clips):
    """Build 6 distinctly styled idle/walk/run/back/jump/fall/block cycles per KOF family."""
    fam = LOCO_FAMILY[ch]
    g = guard | {"hipx": 0, "twist": 0.0, "pitch": 0.0, "yoff": 0.0, "expr": "calm", "smear": ""}
    stride = STRIDE[ch]

    if fam == "brawler":
        # Boxer/street-fighter rhythmic shoulder bob & tight high-guard sprint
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

    elif fam == "kunoichi":
        # Low agile shinobi prowl + iconic arms-swept-back KOF ninja sprint + somersault jump!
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
        # Upright elastic Taekwondo/Savate/Capoeira bounce + high-knee flying crane jump!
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

    elif fam == "martial":
        # Karate/Muay Thai/Benimaru sharp martial poise + outstretched lead-hand Kyo dash!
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

    elif fam == "colossus":
        # Heavy stomping sumo/Daimon/Chang march + open-arm bull-charge dash!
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

    else:  # weapon (nox, bianca, tariq)
        # Aristocratic poised Rugal/fencer/staff glide with minimal head bob!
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

    # Blend modestly with character's signature guard so each fighter inside a family still keeps its own silhouette.
    walk_blended = [interpolate(g, p, min(0.88, 0.56 + stride * 0.36)) for p in walk]
    run_blended = [interpolate(g, p, min(0.95, 0.72 + stride * 0.28)) for p in run]
    back_blended = [interpolate(g, p | {"lean": g["lean"] - 14}, min(0.84, 0.50 + stride * 0.34)) for p in reversed(walk)]
    jump_blended = [interpolate(g, p, 0.78) for p in jump]
    fall_blended = [interpolate(g, p, 0.76) for p in fall]
    block_blended = [interpolate(g, p, 0.80) for p in block]
    return idle, walk_blended, run_blended, back_blended, jump_blended, fall_blended, block_blended


def style_attack(ch, name, ready, start, active, total):
    ready = ready | {"hipx": ready.get("hipx", 0), "twist": 0.0, "pitch": 0.0, "yoff": 0.0, "expr": "calm", "smear": ""}
    wind_back, step_back, step_in, load = TEMPO[ch]
    dyn_twist, dyn_pitch, dyn_yoff = MOVE_DYNAMICS.get(name, (0.25 if name in ("c", "d") else 0.0, 0.0, 0.0))
    if ch in ACROBAT_CASTERS:
        if name in ("special_alt", "climax_2"):
            dyn_pitch = -54 if ch in ("luana", "jin", "celine", "mateo") else -34
            dyn_yoff = 32 if ch in ("luana", "jin", "celine", "mateo") else 24
        elif name in ("super_2", "climax_3", "combo_ender"):
            dyn_pitch = 40 if ch in ("mateo", "vale", "suri") else -44
            dyn_yoff = 34 if name.startswith(("super", "climax")) else 24
    elif ch in GRAPPLER_CASTERS:
        if name in ("super", "climax_2"):
            dyn_pitch = -38
            dyn_yoff = 22
        elif name in ("super_2", "climax_3", "combo_ender"):
            dyn_pitch = 26
            dyn_yoff = 18
    else:
        if name in ("special", "super_2", "climax_2"):
            dyn_pitch = -18 if ch in ("cinder", "kofi", "akira") else 18
            dyn_yoff = 26 if ch in ("cinder", "kofi") else 14
        elif name in ("climax_3", "combo_ender"):
            dyn_pitch = 22
            dyn_yoff = 22 if ch in ("cinder", "kofi") else 12
    if ch not in PITCH_CASTERS:
        dyn_pitch *= 0.65
    if ch not in AERIAL_YOFF_CASTERS:
        dyn_yoff *= 0.55
    hit_expr = "shout" if name in SHOUT_MOVES else "calm"
    smear = ""
    if name in ("combo_bridge", "super", "climax", "climax_2"):
        smear = "flurry_kick" if ch in KICK_FLURRY_CASTERS else "flurry_fist"
    elif name == "d":
        smear = "arc_hi"
    elif name in ("b", "crouch_b", "crouch_d"):
        smear = "arc_low"
    elif name in ("c", "crouch_c", "air_c", "combo_ender", "special", "special_alt", "super_2", "climax_3"):
        smear = "arc_slash"

    hit_kw = dict(
        hipx=step_in + (7 if name.startswith("climax") else (4 if name.startswith("super") else 0)),
        twist=dyn_twist,
        pitch=dyn_pitch,
        yoff=dyn_yoff,
        expr=hit_expr,
        smear=smear,
    )
    kof_ov = KOF_POSE_OVERRIDES.get((ch, name))
    if kof_ov:
        hit_kw.update(kof_ov)
        dyn_pitch = float(hit_kw.get("pitch", dyn_pitch))
        dyn_twist = float(hit_kw.get("twist", dyn_twist))
        smear = str(hit_kw.get("smear", smear))

    hit = construct(CONTACTS[ch][name], **hit_kw)
    is_light = name in ("a", "b", "crouch_a", "crouch_b", "air_a")
    is_flashy = name in ("combo_ender", "special", "special_alt", "super", "super_2", "climax", "climax_2", "climax_3")
    heavy_grappler = ch in ("atlas", "dae", "amadou", "olga")
    agile_striker = ch in ("vale", "ayu", "luana", "mateo", "rafa")
    coil_extra = 12 if is_flashy else (4 if not is_light else 0)
    wind_pitch = -dyn_pitch * 0.35 if abs(dyn_pitch) < 90 else 28.0
    wind = ready | {
        "lean": ready["lean"] - wind_back - (10 if is_flashy else 0),
        "crouch": max(52, ready["crouch"]) if name.startswith("crouch_") else ready["crouch"] + (load // 2 if is_light else load + coil_extra),
        "hipx": step_back // 2 if is_light else step_back - (4 if is_flashy else 0),
        "twist": -dyn_twist * 0.85,
        "pitch": wind_pitch,
        "expr": "shout" if name.startswith(("super", "climax")) else "calm",
        "smear": "",
        "arms": {
            "front": WINDUP[ch][0] + (0,),
            "back": WINDUP[ch][1] + (0,),
        },
    }
    wind["lean"] += WINDUP[ch][2]
    if name == "special_alt" and ch in ("cinder", "kofi", "akira", "suri", "ayu", "bianca"):
        wind["arms"]["back"] = (22, 78, 0)
    if name in ("super", "climax_3") and ch in ("atlas", "dae", "amadou", "ren", "olga"):
        wind["arms"] = {"front": (72, 22, 0), "back": (67, 29, 0)}
    if name == "d":
        wind["lean"] = ready["lean"] - 12
        wind["legs"] = {"front": (-88, 118, 0), "back": (24, 18, 0)}
        wind["arms"] = {"front": ready["arms"]["front"], "back": ready["arms"]["back"]}
    elif name == "b":
        wind["legs"] = {"front": (-62, 98, 0), "back": (22, 16, 0)}
        wind["arms"] = {"front": ready["arms"]["front"], "back": ready["arms"]["back"]}
    elif name in ("crouch_b", "crouch_d"):
        wind["crouch"] = 56
        wind["legs"] = {"front": (-94, 140, 0), "back": (-36, 124, 0)}
        wind["arms"] = {"front": ready["arms"]["front"], "back": ready["arms"]["back"]}

    if (name == "special" and ch in ("vale", "luana")) or (name == "special_alt" and ch in ("rafa", "luana")):
        inter_pitch = 166 if (ch == "rafa" and name == "special_alt") else dyn_pitch
        intermediate = hit | {"lean": 7, "hipx": 2, "twist": -dyn_twist, "pitch": inter_pitch, "arms": wind["arms"], "smear": smear or "arc_slash"}
        contact = [hit, intermediate]
    else:
        follow = hit | {"lean": hit["lean"] + 8, "hipx": hit["hipx"] + 6, "twist": dyn_twist * 1.15, "smear": smear}
        tail = interpolate(follow, ready, 0.24) | {"smear": ""}
        contact = [hit, follow, tail][:active]
    preparation = [
        interpolate(ready, wind, 0.82 + 0.18 * (i / max(1, start - 1))) | {"smear": ""}
        for i in range(start)
    ]
    recovery = total - start - active
    finish = [interpolate(hit, ready, (i + 1) / recovery) | {"smear": ""} for i in range(recovery)]
    return preparation + contact + finish


def _build_clip(ready, wind, contacts, total):
    start = 2
    active = len(contacts)
    prep = [
        interpolate(ready, wind, 0.82 + 0.18 * (i / max(1, start - 1))) | {"smear": ""}
        for i in range(start)
    ]
    rec = max(1, total - start - active)
    finish = [interpolate(contacts[-1], ready, (i + 1) / rec) | {"smear": ""} for i in range(rec)]
    return prep + contacts + finish


def iconic_clips(ch, guard):
    """Per-family SF/KOF dash rush combos and O/P/L secret techniques."""
    r = guard | {"hipx": 0, "twist": 0.0, "pitch": 0.0, "yoff": 0.0, "expr": "calm", "smear": ""}
    fam = LOCO_FAMILY[ch]

    # 1. 前前+手 (family-differentiated 3-hit dash rush: Aragami / Shinobi Slash / Colossus Palm-Ram / Fencer Flèche)
    if fam == "colossus":
        rf1_w = construct((-8, 26, (56, 36), (44, 52), (-48, 66), (40, 24)), hipx=-8, expr="shout")
        rf1_a = construct((44, 24, (-18, 10), (-42, 34), (-58, 74), (48, 22)), hipx=14, twist=0.50, expr="shout", smear="arc_slash")
        rf1_b = rf1_a | {"lean": 50, "hipx": 18, "smear": "flurry_fist"}
        rf2_w = construct((20, 24, (-52, 92), (48, 28), (-50, 68), (44, 24)), hipx=-4, twist=-0.55, expr="shout")
        rf2_a = construct((48, 22, (-38, 12), (-22, 16), (-62, 76), (52, 22)), hipx=16, twist=0.70, expr="shout", smear="flurry_fist")
        rf2_b = rf2_a | {"lean": 54, "hipx": 20, "smear": "arc_slash"}
        rf3_w = construct((-26, 26, (78, 20), (68, 30), (-48, 62), (42, 24)), hipx=-8, pitch=-16, expr="shout")
        rf3_a = construct((58, 34, (-58, -6), (-48, 2), (-68, 86), (54, 22)), hipx=18, twist=0.80, pitch=20, yoff=14, expr="shout", smear="arc_slash")
        rf3_b = rf3_a | {"lean": 62, "hipx": 22, "pitch": 24}
        rf3_c = interpolate(rf3_b, r, 0.25) | {"smear": ""}
    elif fam in ("kunoichi", "weapon"):
        rf1_w = construct((24, 28, (-74, 96), (-124, 34), (-52, 68), (44, 22)), hipx=-6, expr="shout")
        rf1_a = construct((46, 24, (-8, -4), (-148, 20), (-64, 72), (56, 18)), hipx=16, twist=0.68, expr="shout", smear="arc_slash")
        rf1_b = rf1_a | {"lean": 50, "hipx": 20, "smear": "flurry_claw" if fam == "kunoichi" else "arc_slash"}
        rf2_w = construct((18, 22, (36, 18), (-118, 48), (-54, 66), (48, 20)), hipx=-4, twist=-0.65, expr="shout")
        rf2_a = construct((42, 18, (-28, 4), (-144, 24), (-66, 70), (58, 18)), hipx=16, twist=0.85, expr="shout", smear="arc_slash")
        rf2_b = rf2_a | {"lean": 48, "hipx": 20, "smear": "flurry_fist"}
        rf3_w = construct((-14, 24, (64, 18), (-122, 46), (-46, 62), (40, 22)), hipx=-8, pitch=-18, expr="shout")
        rf3_a = construct((50, 18, (-44, -18), (-154, 16), (-70, 74), (60, 18)), hipx=18, twist=0.90, pitch=24, yoff=20, expr="shout", smear="arc_slash")
        rf3_b = rf3_a | {"lean": 54, "hipx": 22, "pitch": 28}
        rf3_c = interpolate(rf3_b, r, 0.25) | {"smear": ""}
    else:
        rf1_w = construct((8, 22, (-76, 138), (-90, 128), (-44, 62), (38, 22)), hipx=-6, expr="shout")
        rf1_a = construct((38, 18, (4, 2), (-106, 118), (-54, 68), (44, 20)), hipx=12, twist=0.55, expr="shout", smear="arc_slash")
        rf1_b = rf1_a | {"lean": 44, "hipx": 16, "smear": "flurry_fist"}
        rf2_w = construct((16, 18, (-64, 122), (24, 34), (-46, 58), (40, 22)), hipx=-4, twist=-0.5, expr="shout")
        rf2_a = construct((36, 14, (-24, 18), (10, 6), (-56, 66), (48, 18)), hipx=14, twist=0.75, expr="shout", smear="flurry_fist")
        rf2_b = rf2_a | {"lean": 42, "hipx": 18, "smear": "arc_slash"}
        rf3_w = construct((-16, 22, (74, 28), (62, 42), (-40, 56), (34, 24)), hipx=-8, pitch=-12, expr="shout")
        rf3_a = construct((46, 20, (-48, -14), (-38, -8), (-62, 74), (52, 20)), hipx=16, twist=0.85, pitch=18, yoff=14, expr="shout", smear="arc_slash")
        rf3_b = rf3_a | {"lean": 52, "hipx": 20, "pitch": 22}
        rf3_c = interpolate(rf3_b, r, 0.25) | {"smear": ""}

    # 2. 隆式龙卷旋风脚 (rush_kick / cheat_o): airborne horizontal 360° spinning kick
    k_lift = 30 if fam in ("kicker", "kunoichi") else (18 if fam == "colossus" else 24)
    tat_w = construct((16, 36, (-52, 118), (-66, 124), (-78, 112), (32, 26)), hipx=-4, expr="shout")
    tat_a = construct((-4, 14, (-62, 126), (-74, 128), (-94, 4), (36, 118)), hipx=8, twist=0.95, yoff=k_lift, expr="shout", smear="tatsumaki_spin")
    tat_b = construct((4, 14, (-78, 124), (-58, 126), (86, 10), (-58, 118)), hipx=12, twist=-0.95, yoff=k_lift + 4, expr="shout", smear="tatsumaki_spin")
    tat_c = construct((-6, 14, (-60, 124), (-76, 126), (-98, 2), (38, 116)), hipx=14, twist=0.90, yoff=k_lift, expr="shout", smear="tatsumaki_spin")

    # 3. 罗伯特幻影百裂脚 (rush_kick_2 / cheat_o_2 / cheat_o_3): 4-leg fanned kick barrage
    gen_pitch = -14 if fam == "kicker" else 0
    gen_w = construct((-10, 16, (-56, 112), (-84, 118), (-84, 118), (22, 16)), hipx=-4, expr="shout")
    gen_a = construct((-20, 10, (-48, 114), (-96, 106), (-106, 6), (22, 16)), hipx=10, twist=0.65, pitch=gen_pitch, expr="shout", smear="quad_kick")
    gen_b = construct((-24, 10, (-52, 110), (-102, 98), (-122, 4), (20, 16)), hipx=12, twist=0.80, pitch=gen_pitch, expr="shout", smear="quad_kick")
    gen_c = construct((-18, 12, (-46, 116), (-92, 110), (-92, 8), (24, 18)), hipx=10, twist=0.55, pitch=gen_pitch, expr="shout", smear="quad_kick")

    # 4. 飞燕龙神劈 (rush_kick_3 / cheat_o_4): soaring flash-kick finisher
    hien_w = construct((18, 34, (-54, 112), (-74, 122), (-82, 118), (34, 24)), hipx=-6, expr="shout")
    hien_a = construct((-28, 12, (46, 42), (-122, 58), (-132, 6), (48, 86)), hipx=12, pitch=-46, yoff=32, expr="shout", smear="arc_hi")
    hien_b = hien_a | {"pitch": -56, "yoff": 38, "hipx": 16}
    hien_c = interpolate(hien_b, r, 0.25) | {"smear": ""}

    # 5. 草薙京 荒咬聚火 -> 里百八式·大蛇薙 (cheat_p / cheat_p_2)
    cp1_w = construct((-8, 20, (54, 48), (-82, 128), (-38, 52), (34, 22)), hipx=-8, expr="shout")
    cp1_a = construct((26, 14, (68, 22), (-96, 114), (-50, 62), (42, 20)), hipx=10, twist=0.60, expr="shout", smear="flurry_fist")
    cp1_b = cp1_a | {"lean": 30, "hipx": 12, "smear": "arc_slash"}

    cp2_w = construct((-18, 26, (72, 28), (-118, 64), (-44, 62), (40, 22)), hipx=-12, twist=-0.80, expr="shout")
    cp2_a = construct((44, 22, (-8, 2), (-134, 44), (-66, 78), (56, 18)), hipx=18, twist=0.95, pitch=12, expr="shout", smear="arc_slash")
    cp2_b = cp2_a | {"lean": 48, "hipx": 22, "pitch": 16}
    cp2_c = interpolate(cp2_b, r, 0.20) | {"smear": ""}

    # 6. 八神庵 禁式·八稚女三段 (cheat_l / cheat_l_2 / cheat_l_3)
    cl1_w = construct((38, 40, (-124, 34), (-136, 26), (-74, 108), (48, 26)), hipx=-8, expr="shout")
    cl1_a = construct((54, 38, (-136, 18), (-148, 12), (-80, 96), (56, 24)), hipx=18, pitch=14, expr="shout", smear="flurry_claw")
    cl1_b = cl1_a | {"lean": 58, "hipx": 22}

    cl2_w = construct((24, 22, (48, 34), (-114, 72), (-52, 68), (44, 22)), hipx=-4, twist=-0.75, expr="shout")
    cl2_a = construct((34, 20, (-22, 8), (34, 26), (-58, 72), (46, 22)), hipx=12, twist=0.85, expr="shout", smear="flurry_claw")
    cl2_b = construct((38, 18, (46, 22), (-26, 6), (-62, 74), (48, 20)), hipx=14, twist=-0.85, expr="shout", smear="flurry_claw")
    cl2_c = construct((42, 20, (-34, 12), (42, 18), (-64, 76), (50, 22)), hipx=16, twist=0.90, expr="shout", smear="flurry_claw")

    cl3_w = construct((-24, 18, (78, 18), (68, 28), (-44, 58), (38, 22)), hipx=-6, pitch=-18, yoff=16, expr="shout")
    cl3_a = construct((52, 46, (-56, 16), (-46, 24), (-78, 118), (42, 28)), hipx=16, pitch=20, expr="shout", smear="flurry_claw")
    cl3_b = cl3_a | {"lean": 56, "crouch": 50, "pitch": 24, "smear": "arc_slash"}
    cl3_c = interpolate(cl3_b, r, 0.22) | {"smear": ""}

    return {
        "rush_fist": _build_clip(r, rf1_w, [rf1_a, rf1_b], 5),
        "rush_fist_2": _build_clip(r, rf2_w, [rf2_a, rf2_b], 5),
        "rush_fist_3": _build_clip(r, rf3_w, [rf3_a, rf3_b, rf3_c], 6),
        "rush_kick": _build_clip(r, tat_w, [tat_a, tat_b, tat_c], 6),
        "rush_kick_2": _build_clip(r, gen_w, [gen_a, gen_b, gen_c], 6),
        "rush_kick_3": _build_clip(r, hien_w, [hien_a, hien_b, hien_c], 6),
        "cheat_p": _build_clip(r, cp1_w, [cp1_a, cp1_b], 5),
        "cheat_p_2": _build_clip(r, cp2_w, [cp2_a, cp2_b, cp2_c], 6),
        "cheat_l": _build_clip(r, cl1_w, [cl1_a, cl1_b], 5),
        "cheat_l_2": _build_clip(r, cl2_w, [cl2_a, cl2_b, cl2_c], 6),
        "cheat_l_3": _build_clip(r, cl3_w, [cl3_a, cl3_b, cl3_c], 6),
    }


def _sig_pose(entry):
    values, extras = entry
    return construct(values, **extras)


def _knee_dip(pose, amount):
    """Bend both knees by `amount` degrees so bounce reads after foot-anchored rendering."""
    legs = {}
    for side, (thigh, bend, extra) in pose["legs"].items():
        legs[side] = (thigh - amount, bend + amount * 2.0, extra)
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


def animate_character(ch, clips):
    clips = dict(clips)
    guard = construct(GUARDS[ch])
    stride = STRIDE[ch]
    idle_c, walk_c, run_c, back_c, jump_c, fall_c, block_c = family_locomotion(ch, guard, clips)
    idle_c, walk_c, back_c, victory_c, intro_c = signature_clips(ch, walk_c, back_c)
    clips["idle"] = idle_c
    clips["walk"] = walk_c
    clips["run"] = run_c
    clips["back"] = back_c

    duck = interpolate(guard, clips["crouch"][0], 0.96)
    clips["crouch"] = [duck, duck | {"crouch": duck["crouch"] + 3, "lean": duck["lean"] + 2}]
    aerial = jump_c[1]
    clips["jump"] = [interpolate(duck, aerial, 0.42), aerial, jump_c[2]]
    clips["fall"] = fall_c
    spans = {
        "a": (2, 2, 5), "b": (2, 2, 5), "c": (2, 3, 6), "d": (2, 3, 6),
        "crouch_a": (2, 2, 5), "crouch_b": (2, 2, 5), "crouch_c": (2, 3, 6), "crouch_d": (2, 3, 6),
        "air_a": (2, 2, 5), "air_c": (2, 3, 6),
        "special": (3, 2, 8), "special_alt": (3, 2, 8), "super": (4, 3, 8), "throw": (2, 2, 6),
        "combo_bridge": (2, 2, 5), "combo_ender": (2, 3, 6), "super_2": (2, 3, 6),
        "climax": (3, 2, 8), "climax_2": (2, 2, 6), "climax_3": (3, 3, 8),
    }
    for name, (start, active, total) in spans.items():
        ready = duck if name.startswith("crouch_") else aerial if name.startswith("air_") else guard
        clips[name] = style_attack(ch, name, ready, start, active, total)
    clips.update(iconic_clips(ch, guard))
    for name in ("b", "d", "special", "super"):
        clips["air_" + name] = [pose | {"legs": aerial["legs"], "crouch": aerial["crouch"]}
                                for pose in clips[name]]
    clips["prejump"] = [interpolate(guard, duck, weight) for weight in (0.27, 0.50, 0.78, 1.0)]
    clips["land"] = [interpolate(duck, guard, weight) for weight in (0.17, 0.52, 0.84)]
    clips["low_block"] = [pose | {"lean": 28, "crouch": 66,
                                  "arms": {"front": (-46, 114, 0), "back": (-56, 124, 0)},
                                  "legs": duck["legs"]} for pose in clips["block"]]
    clips["block"] = block_c
    clips["hit"] = [interpolate(guard, pose, 0.52 + stride / 3) | {"expr": "pain"} for pose in clips["hit"]]
    clips["air_hit"] = [pose | {"legs": aerial["legs"], "expr": "pain"} for pose in clips["hit"]]
    thrown = construct((-48, 11, (31, 21), (55, -23), (-71, 87), (56, -40)), expr="pain")
    vault = construct((-109, 31, (88, 22), (65, 36), (-123, 54), (85, -29)), expr="pain")
    clips["thrown"] = [interpolate(thrown, vault, weight) for weight in (0.0, 0.5, 1.0)]
    fall = construct((-58, 53, (67, 29), (100, -10), (-52, 59), (23, -35)), floor=0.2, expr="pain")
    impact = construct((-83, 87, (11, 34), (149, 21), (-89, 11), (-66, -24)), floor=0.8, expr="pain")
    prone = construct((-92, 94, (-11, 13), (177, 7), (-88, -2), (-76, -19)), floor=1.0, xoff=9, expr="pain")
    clips["down"] = [fall, impact, prone, prone | {"lean": -96, "crouch": 95}]
    kneel = construct((-35, 69, (-44, 113), (-46, 130), (-71, 115), (53, -22)), floor=0.45)
    clips["rise"] = [kneel, interpolate(kneel, guard | {"floor": 0.0}, 0.74)]
    roll_pose, angles = ROLL_SHAPES[ch]
    tuck = construct(roll_pose, floor=1.0)
    clips["evade"] = [
        interpolate(guard, tuck, 0.43), *(tuck | {"roll_angle": angle} for angle in angles),
        interpolate(tuck, guard, 0.54), guard,
    ]
    clips["victory"] = victory_c
    clips["intro"] = intro_c
    clips.update(v13_clips(ch, guard, duck))
    exhausted = guard | {"lean": 23, "crouch": 44, "expr": "pain", "arms": {"front": (-75, 26, 0), "back": (-84, 20, 0)}}
    clips["defeat"] = [interpolate(guard, exhausted, 0.45), exhausted, *clips["down"][1:]]
    clips["timeout_loss"] = [guard, interpolate(guard, exhausted, 0.53), exhausted]
    return clips.items()


def v13_clips(ch, guard, duck):
    """v1.3 bespoke clips: backdash (3f), ranged (8f), sig_throw (8f), taunt (6f), special_3 (8f)."""
    fam = LOCO_FAMILY[ch]
    # 1. Backdash (3f) differentiated by locomotion family
    bd_specs = {
        "kunoichi": ((-22, 22, (-74, 108), (-96, 84), (-64, 108), (44, -68)), dict(pitch=-24, yoff=20, hipx=-12)),
        "kicker":   ((-18, 16, (-62, 114), (-88, 96), (-56, 86), (48, -44)), dict(pitch=-14, yoff=16, hipx=-10)),
        "colossus": ((-12, 20, (-44, 88), (-62, 98), (-42, 64), (36, -24)), dict(pitch=-6, yoff=6, hipx=-8)),
        "brawler":  ((-18, 14, (-48, 128), (-72, 134), (-44, 62), (40, -32)), dict(pitch=-10, yoff=12, hipx=-10)),
        "martial":  ((-16, 14, (-52, 112), (-84, 120), (-46, 66), (42, -36)), dict(pitch=-12, yoff=14, hipx=-10)),
        "weapon":   ((-22, 10, (-28, 72), (-118, 78), (-38, 48), (44, -30)), dict(pitch=-10, yoff=10, hipx=-12)),
    }
    bd_mid = construct(bd_specs[fam][0], **bd_specs[fam][1])
    backdash = [interpolate(guard, bd_mid, 0.55), bd_mid, interpolate(bd_mid, guard, 0.58)]

    # 2. Ranged move (8f) tailored by archetype (ground wave / beam / fan / orb / rush / lunge grab)
    if ch in ("cinder", "atlas", "ayu"):
        r_w = construct((8, 14, (74, 42), (-74, 124), (-38, 52), (34, 20)), hipx=-8, expr="shout")
        r_a = construct((52, 44, (-58, 12), (-68, 114), (-66, 98), (42, 22)), hipx=12, pitch=10, expr="shout", smear="arc_slash")
        r_b = r_a | {"lean": 56, "crouch": 46}
    elif ch in ("dae", "kofi", "jin"):
        r_w = construct((-14, 20, (-80, 110), (-92, 118), (-46, 64), (42, 22)), hipx=-10, expr="shout")
        r_a = construct((46, 22, (-14, 12), (-106, 86), (-74, 16) if ch == "jin" else (-56, 78), (48, -36)), hipx=16, pitch=14, yoff=12 if ch == "jin" else 6, expr="shout", smear="flurry_fist" if ch == "kofi" else "arc_slash")
        r_b = r_a | {"lean": 50, "hipx": 18}
    elif ch in ("ren", "olga"):
        r_w = construct((-8, 22, (-54, 96), (-68, 104), (-44, 62), (38, 20)), hipx=-8, expr="shout")
        r_a = construct((44, 26, (8, 16), (-4, 24), (-60, 82), (50, -34)), hipx=16, pitch=16, yoff=10, expr="shout", smear="arc_slash")
        r_b = r_a | {"lean": 48, "hipx": 18}
    elif ch in ("celine", "luana"):
        r_w = construct((-10, 14, (-56, 110), (-92, 92), (-40, 56), (34, 18)), hipx=-8, expr="shout")
        r_a = construct((-16, 12, (-64, 106), (-118, 66), (-118, 12), (28, 18)), hipx=12, yoff=10, expr="shout", smear="arc_hi")
        r_b = r_a | {"lean": -12, "hipx": 14}
    else:
        r_w = construct((-12, 16, (-86, 118), (-104, 104), (-38, 52), (36, 18)), hipx=-10, twist=-0.45, expr="shout")
        r_a = construct((26, 16, (-4, 4), (4, 12), (-46, 62), (40, -28)), hipx=14, twist=0.55, expr="shout", smear="arc_slash")
        r_b = r_a | {"lean": 30, "hipx": 16}
    ranged = [
        interpolate(guard, r_w, 0.55), r_w, interpolate(r_w, r_a, 0.5), r_a, r_b,
        interpolate(r_b, guard, 0.35), interpolate(r_b, guard, 0.68), guard,
    ]

    # 3. Signature multi-stage throw (8f): frames 0..7 indexed by throw_script stages
    if ch == "kofi":
        st_keys = [
            construct((24, 22, (-8, 22), (-16, 32), (-42, 62), (36, -24)), expr="shout"),
            construct((12, 26, (-20, 48), (-28, 54), (-48, 72), (38, -28)), expr="shout"),
            construct((-16, 10, (82, 16), (72, 24), (-36, 44), (34, -22)), yoff=6, expr="shout", smear="arc_hi"),
            construct((8, 22, (24, 56), (14, 62), (-44, 66), (36, -26)), expr="shout"),
            construct((-20, 8, (92, 10), (84, 18), (-34, 40), (34, -20)), yoff=8, expr="shout", smear="arc_hi"),
            construct((10, 24, (20, 52), (10, 58), (-46, 68), (38, -28)), expr="shout"),
            construct((-24, 6, (98, 6), (90, 14), (-32, 38), (36, -22)), yoff=10, expr="shout", smear="arc_hi"),
            construct((48, 36, (-54, 12), (-44, 20), (-58, 86), (44, -34)), hipx=12, expr="shout", smear="arc_slash"),
        ]
    elif ch == "ren":
        st_keys = [
            construct((28, 24, (14, 42), (4, 48), (-46, 66), (38, -28)), expr="shout"),
            construct((36, 42, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=55, floor=0.8, expr="shout"),
            construct((36, 44, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=155, floor=0.9, expr="shout"),
            construct((36, 44, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=255, floor=0.9, expr="shout"),
            construct((36, 44, (-46, 118), (-40, 112), (-88, 134), (-78, 126)), roll_angle=330, floor=0.8, expr="shout"),
            construct((18, 28, (34, 44), (24, 50), (-48, 70), (40, -30)), expr="shout"),
            construct((-38, 18, (80, 16), (72, 24), (-44, 58), (38, -24)), pitch=-26, yoff=12, expr="shout", smear="arc_hi"),
            construct((-52, 26, (92, 10), (84, 18), (-54, 72), (42, -30)), pitch=-34, yoff=8, expr="shout", smear="arc_slash"),
        ]
    elif ch == "dae":
        st_keys = [
            construct((24, 28, (12, 34), (4, 42), (-48, 72), (42, -28)), expr="shout"),
            construct((-22, 16, (88, 14), (80, 22), (-46, 64), (40, -24)), expr="shout"),
            construct((-44, 34, (118, 18), (108, 24), (-52, 74), (46, -30)), hipx=-12, expr="shout", smear="arc_slash"),
            construct((-18, 14, (90, 12), (82, 20), (-44, 62), (40, -24)), expr="shout"),
            construct((48, 36, (-52, 14), (-44, 22), (-56, 82), (46, -32)), hipx=14, expr="shout", smear="arc_slash"),
            construct((-20, 14, (92, 10), (84, 18), (-46, 64), (42, -26)), expr="shout"),
            construct((-48, 36, (124, 14), (114, 20), (-54, 78), (48, -32)), hipx=-14, expr="shout", smear="arc_slash"),
            construct((-16, 18, (76, 26), (68, 34), (-44, 60), (42, -26)), expr="shout"),
        ]
    elif ch == "mateo":
        st_keys = [
            construct((18, 28, (64, 42), (56, 48), (-64, 104), (48, -76)), yoff=16, expr="shout"),
            construct((28, 36, (78, 36), (-64, 118), (-76, 120), (-36, 112)), yoff=18, expr="shout", smear="flurry_fist"),
            construct((32, 38, (-46, 18), (74, 42), (-78, 122), (-36, 114)), yoff=18, expr="shout", smear="flurry_fist"),
            construct((28, 36, (82, 30), (-58, 114), (-76, 120), (-36, 112)), yoff=20, expr="shout", smear="flurry_fist"),
            construct((34, 40, (-52, 14), (78, 36), (-78, 124), (-36, 114)), yoff=18, expr="shout", smear="flurry_fist"),
            construct((30, 38, (86, 26), (-54, 110), (-76, 120), (-36, 112)), yoff=20, expr="shout", smear="flurry_fist"),
            construct((36, 42, (-56, 10), (-48, 18), (-80, 126), (-36, 116)), yoff=18, expr="shout", smear="arc_slash"),
            construct((-26, 18, (84, 24), (-96, 62), (-106, 18), (46, -54)), pitch=-22, yoff=18, expr="shout", smear="arc_hi"),
        ]
    else:
        st_grab = construct((24, 22, (12, 28), (4, 36), (-44, 64), (38, -26)), expr="shout")
        st_lift = construct((-18, 14, (84, 16), (74, 24), (-40, 54), (36, -24)), yoff=8, expr="shout")
        st_mid = construct((30, 20, (-12, 14), (-86, 94), (-52, 72), (42, -30)), twist=0.55, expr="shout", smear="arc_slash")
        st_peak = construct((-32, 16, (94, 10), (82, 20), (-46, 62), (40, -26)), pitch=-18, yoff=12, expr="shout", smear="arc_hi")
        st_slam = construct((48, 36, (-56, 12), (-46, 20), (-58, 86), (46, -34)), hipx=14, pitch=14, expr="shout", smear="arc_slash")
        st_keys = [
            st_grab, interpolate(st_grab, st_lift, 0.6), st_lift, st_mid,
            st_peak, interpolate(st_peak, st_slam, 0.5), st_slam, interpolate(st_slam, guard, 0.35),
        ]

    # 4. Taunt (6f) per-character prototype gesture
    taunt_poses = {
        "cinder": ((-6, 4, (58, 86), (-74, 124), (-22, 18), (24, -14)), {"twist": 0.2, "expr": "shout"}),
        "vale":   ((-4, 4, (74, 112), (-90, 24), (-18, 14), (20, -12)), {}),
        "atlas":  ((6, 10, (-34, 92), (-42, 96), (-36, 46), (34, -22)), {}),
        "nox":    ((-14, 4, (32, 76), (-128, 78), (-20, 16), (26, -18)), {"expr": "shout"}),
        "kofi":   ((-6, 6, (82, 108), (-66, 128), (-24, 22), (26, -16)), {"expr": "shout"}),
        "suri":   ((18, 12, (-88, 104), (-96, 110), (-26, 26), (26, -16)), {"twist": -0.5, "expr": "shout"}),
        "jin":    ((-8, 2, (94, 4), (-86, 36), (-18, 12), (22, -14)), {"expr": "shout"}),
        "mei":    ((-4, 6, (76, 52), (-68, 118), (-26, 24), (26, -18)), {"yoff": 6, "twist": 0.45}),
        "akira":  ((-6, 6, (44, 96), (-98, 92), (-24, 22), (26, -16)), {"expr": "shout"}),
        "ren":    ((-4, 8, (76, 104), (-84, 34), (-26, 28), (28, -18)), {}),
        "ayu":    ((24, 14, (-84, 44), (-94, 52), (-26, 30), (26, -16)), {"expr": "shout"}),
        "rafa":   ((-10, 4, (104, 64), (-110, 82), (-20, 16), (24, -16)), {"twist": 0.3}),
        "dae":    ((-12, 12, (-46, 118), (-54, 116), (-40, 48), (38, -26)), {"expr": "shout"}),
        "celine": ((-8, 4, (44, 88), (-106, 72), (-20, 16), (24, -16)), {"twist": 0.25}),
        "bianca": ((16, 8, (-34, 142), (-42, 144), (-20, 18), (24, -14)), {}),
        "luana":  ((10, 18, (-76, 62), (48, 36), (-46, 64), (42, 18)), {"twist": 0.55, "expr": "shout"}),
        "amadou": ((-4, 6, (48, 92), (-100, 34), (-22, 20), (24, -16)), {}),
        "tariq":  ((-8, 4, (8, 6), (-96, 54), (-22, 18), (24, -16)), {"expr": "shout"}),
        "olga":   ((-6, 4, (54, 124), (-110, 82), (-20, 16), (24, -16)), {"twist": 0.5}),
        "mateo":  ((-10, 8, (64, 118), (56, 124), (-32, 34), (32, -24)), {"expr": "shout", "yoff": 4}),
        "ember":  ((-14, 4, (-80, 118), (-88, 122), (-22, 16), (26, -16)), {"expr": "shout"}),
    }
    t_peak = _sig_pose(taunt_poses[ch])
    t_alt = t_peak | {"lean": t_peak["lean"] + 4, "twist": t_peak.get("twist", 0.0) - 0.15}
    taunt = [
        interpolate(guard, t_peak, 0.5), t_peak, t_alt, t_peak, t_alt, interpolate(t_peak, guard, 0.55),
    ]

    # 5. Third Special (8f, qcb+punch)
    if ch in ("cinder", "mei", "ayu", "kofi", "luana", "mateo"):
        s3_w = construct((-14, 22, (-88, 114), (-96, 120), (-48, 68), (42, 22)), hipx=-10, expr="shout")
        s3_a = construct((52, 24, (-12, 8), (-116, 76), (-64, 82), (52, -38)), hipx=18, pitch=18, yoff=14 if ch in ("kofi", "luana", "mateo") else 8, expr="shout", smear="flurry_fist" if ch in ("cinder", "ayu") else "tatsumaki_spin")
        s3_b = s3_a | {"lean": 56, "hipx": 20}
    elif ch in ("vale", "celine", "olga", "tariq", "jin", "rafa"):
        s3_w = construct((18, 30, (-64, 118), (-78, 124), (-52, 82), (42, 24)), hipx=-6, expr="shout")
        s3_a = construct((-28, 14, (78, 16), (-114, 62), (-124, 14) if ch in ("jin", "celine", "olga", "rafa") else (-68, 96), (42, -52)), hipx=10, pitch=-26, yoff=24, expr="shout", smear="arc_hi")
        s3_b = s3_a | {"pitch": -32, "yoff": 26}
    elif ch in ("nox", "bianca"):
        s3_w = construct((-12, 12, (-70, 128), (-82, 132), (-32, 42), (32, -20)), expr="shout")
        s3_a = construct((-6, 10, (16, 22), (-16, 28), (-36, 48), (38, -24)), hipx=8, twist=0.4, expr="shout", smear="arc_slash")
        s3_b = s3_a | {"twist": -0.35}
    elif ch in ("amadou", "ember"):
        s3_w = construct((24, 26, (-74, 114), (-92, 102), (-52, 74), (44, 22)), hipx=-8)
        s3_a = construct((44, 28, (-96, 84), (-110, 74), (-66, 92), (50, -34)), hipx=18, pitch=14, yoff=10, smear="arc_slash")
        s3_b = s3_a | {"hipx": 20, "lean": 48}
    else:  # atlas, ren, suri, akira, dae
        s3_w = construct((16, 26, (-62, 110), (-74, 118), (-48, 72), (42, 24)), hipx=-8, expr="shout")
        s3_a = construct((36, 20, (54, 22), (-68, 118), (-56, 76), (48, -32)), hipx=14, pitch=-10 if ch in ("atlas", "ren", "akira") else 10, yoff=14, expr="shout", smear="flurry_fist" if ch in ("suri", "dae") else "arc_slash")
        s3_b = s3_a | {"twist": 0.55}
    special_3 = [
        interpolate(guard, s3_w, 0.55), s3_w, interpolate(s3_w, s3_a, 0.5), s3_a, s3_b,
        interpolate(s3_b, guard, 0.35), interpolate(s3_b, guard, 0.68), guard,
    ]

    return {
        "backdash": backdash,
        "ranged": ranged,
        "sig_throw": st_keys,
        "taunt": taunt,
        "special_3": special_3,
    }

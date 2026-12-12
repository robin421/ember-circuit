"""Two-bone skeleton shared by every fighter.

Local space: origin at the feet, +y up, +x towards the opponent.  A pose is a
dict with lean, crouch, twist, pitch, yoff, hipx and per-limb angle tuples
(see poses.construct)."""
import math

# Shoulder spread, body mass, leg length, torso length, arm reach, foot size.
BODY = {
    "cinder": (10, 1.05, 1.00, 0.96, 1.00, 1.03),
    "vale": (7, 0.83, 0.97, 0.90, 0.96, 0.84),
    "atlas": (18, 1.52, 0.98, 1.08, 1.08, 1.31),
    "nox": (9, 0.89, 1.08, 1.04, 1.10, 0.79),
    "kofi": (12, 1.08, 1.0, 1.0, 1.03, 0.96),
    "suri": (10, 0.99, 1.01, 0.96, 0.98, 0.9),
    "jin": (9, 0.88, 1.1, 0.93, 0.92, 0.92),
    "mei": (10, 0.88, 1.0, 0.95, 1.0, 0.89),
    "akira": (10, 0.99, 0.99, 0.98, 1.02, 1.0),
    "ren": (15, 1.23, 0.97, 1.03, 1.04, 1.05),
    "ayu": (7, 0.83, 0.92, 0.93, 0.96, 0.86),
    "rafa": (11, 1.04, 1.01, 0.96, 1.04, 0.89),
    "dae": (15, 1.39, 0.95, 1.03, 1.02, 1.17),
    "celine": (9, 0.86, 1.09, 1.0, 0.96, 0.97),
    "bianca": (8, 0.84, 1.04, 0.96, 1.04, 0.79),
    "luana": (8, 0.93, 1.04, 0.94, 0.97, 0.86),
    "amadou": (17, 1.46, 1.02, 1.05, 1.1, 1.09),
    "tariq": (10, 0.96, 1.07, 1.02, 1.09, 0.91),
    "olga": (12, 1.12, 0.98, 1.01, 1.01, 1.02),
    "mateo": (10, 0.94, 1.06, 0.96, 1.02, 0.92),
    "ember": (15, 1.24, 1.02, 1.04, 1.06, 1.10),
}

# Height, head, shoulder, waist, hip, bust, belly, limb thickness.
BUILD = {
    "cinder": (1.00, 1.00, 1.08, 1.00, 1.00, 0.00, 0.00, 1.02),
    "vale": (1.01, 0.97, 0.92, 0.74, 1.04, 0.45, 0.00, 0.90),
    "atlas": (0.98, 1.04, 1.18, 1.12, 1.06, 0.00, 0.45, 1.06),
    "nox": (1.08, 0.92, 1.04, 0.82, 0.92, 0.00, 0.00, 0.92),
    "kofi": (0.97, 1.02, 1.12, 1.04, 1.02, 0.00, 0.00, 1.06),
    "suri": (0.95, 0.98, 0.90, 0.70, 1.06, 0.50, 0.00, 0.90),
    "jin": (1.04, 0.96, 1.00, 0.86, 0.96, 0.00, 0.00, 0.96),
    "mei": (0.95, 1.00, 0.84, 0.62, 1.12, 0.85, 0.00, 0.86),
    "akira": (1.00, 0.98, 1.02, 0.90, 0.98, 0.00, 0.00, 0.98),
    "ren": (1.02, 1.00, 1.20, 1.08, 1.04, 0.00, 0.15, 1.08),
    "ayu": (1.05, 0.94, 0.88, 0.66, 1.02, 0.40, 0.00, 0.86),
    "rafa": (1.06, 0.94, 1.00, 0.82, 0.94, 0.00, 0.00, 0.94),
    "dae": (0.92, 1.06, 1.22, 1.50, 1.30, 0.00, 1.00, 1.04),
    "celine": (1.06, 0.94, 0.90, 0.68, 1.04, 0.45, 0.00, 0.88),
    "bianca": (1.00, 0.96, 0.86, 0.64, 1.06, 0.60, 0.00, 0.84),
    "luana": (0.99, 0.98, 0.92, 0.72, 1.12, 0.60, 0.00, 0.94),
    "amadou": (1.04, 1.00, 1.16, 0.96, 1.00, 0.00, 0.00, 1.06),
    "tariq": (1.07, 0.96, 1.02, 0.86, 0.94, 0.00, 0.00, 0.94),
    "olga": (0.98, 0.98, 0.98, 0.76, 1.10, 0.75, 0.00, 0.96),
    "mateo": (0.97, 1.02, 1.10, 0.98, 1.02, 0.00, 0.10, 1.02),
    "ember": (1.09, 0.95, 1.16, 0.92, 1.00, 0.00, 0.00, 1.02),
}


def direction(angle):
    a = math.radians(angle)
    return (math.sin(a), -math.cos(a))


def add(p, v, s=1.0):
    return (p[0] + v[0] * s, p[1] + v[1] * s)


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


class Figure:
    """Joint positions for one pose."""

    def __init__(self, ch, pose):
        spread, mass, leg, torso, reach, boot = BODY[ch]
        build = BUILD[ch]
        height = build[0]
        leg *= height
        torso *= height
        reach *= 0.5 + 0.5 * height
        spread *= build[2]
        self.build = build
        self.mass = mass
        self.boot = boot
        lean = pose.get("lean", 0)
        crouch = pose.get("crouch", 0)
        self.twist = float(pose.get("twist", 0.0))
        coil = min(0.32, max(0.0, (crouch - 20.0) * 0.008))
        eff_torso = torso * (1.0 - coil)
        self.hip = (pose.get("hipx", 0), (104 - crouch) * leg)
        spine = (math.sin(math.radians(lean)), math.cos(math.radians(lean)))
        self.spine = spine
        self.waist = add(self.hip, spine, 16 * eff_torso)
        self.chest = add(self.hip, spine, 44 * eff_torso)
        self.shoulder = add(self.chest, spine, 8 * (1.0 - coil * 0.5))
        self.neck = add(self.shoulder, spine, 7)
        self.head = add(self.neck, spine, 14 * torso)
        eff_spread = spread * (1.0 - abs(self.twist) * 0.25)
        self.joints = {}
        for side, sign in (("back", -1), ("front", 1)):
            upper, bend = pose["arms"][side][:2]
            sh = (self.shoulder[0] + sign * eff_spread + self.twist * 4.5 * sign,
                  self.shoulder[1] - 2 - sign * 3)
            elbow = add(sh, direction(90 + upper), 27 * reach)
            wrist = add(elbow, direction(90 + upper + bend), 25 * reach)
            self.joints[side + "arm"] = (sh, elbow, wrist)
        for side, sign in (("back", -1), ("front", 1)):
            thigh, bend = pose["legs"][side][:2]
            hp = (self.hip[0] + sign * (5.5 + spread / 4.2), self.hip[1] + 2)
            knee = add(hp, direction(-thigh), 45 * leg)
            ankle = add(knee, direction(-thigh - bend), 43 * leg)
            self.joints[side + "leg"] = (hp, knee, ankle)

    def points(self):
        pts = [self.hip, self.waist, self.chest, self.shoulder, self.neck, self.head]
        for chain in self.joints.values():
            pts.extend(chain)
        return pts

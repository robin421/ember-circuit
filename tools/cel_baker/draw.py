"""Draws one fighter pose onto a cel canvas.

Everything is built from generic parts named in looks.py.  Local space is
the rig's (origin at the feet, +y up, +x forward); `P` projects to screen
space (y down) with pitch/roll applied about the hip.
"""
import math

from .canvas import Canvas, mix, rgb, shade
from .looks import LOOKS
from .rig import Figure, add, lerp

HEAD_SCALE = 1.06
HAND_SCALE = 1.28
FOOT_SCALE = 1.18
BACK_DEPTH = 0.80
OPEN_HANDS = {"atlas", "ren", "dae", "amadou", "olga", "bianca", "ayu"}
SLEEVE = {
    "bare": 0.0, "tank": 0.0, "crop": 0.0, "gi_sleeveless": 0.0, "open_shirt": 0.55, "shirt": 1.05,
    "gi": 1.55, "dobok": 2.0, "kurtka": 1.0, "longsleeve": 2.0, "waistcoat": 2.0, "coat": 2.0,
}
WIDE_SLEEVE = {"gi", "dobok", "kurtka", "open_shirt"}
EYE = (250, 250, 255)
INK_DARK = (22, 17, 28)


def _unit(v):
    n = math.hypot(v[0], v[1]) or 1.0
    return (v[0] / n, v[1] / n)


def _wind(pose):
    return max(-14.0, min(26.0, -pose.get("hipx", 0) * 0.5 + pose.get("lean", 0) * 0.35 + pose.get("pitch", 0) * 0.28))


class Painter:
    def __init__(self, ch, pose, scale, ss, look=None, window=None):
        self.ch = ch
        self.pose = pose
        self.look = look or LOOKS[ch]
        self.fig = Figure(ch, pose)
        self.wind = _wind(pose)
        rot = -math.radians(pose.get("roll_angle", 0) + pose.get("pitch", 0))
        self.cr, self.sr = math.cos(rot), math.sin(rot)
        self.xoff = pose.get("xoff", 0)
        pts = [self.P(p) for p in self.fig.points()]
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        margin = 86
        if window is None:
            window = (min(xs) - margin, min(ys) - margin, max(xs) - min(xs) + margin * 2, max(ys) - min(ys) + margin * 2)
        self.cv = Canvas(window[0], window[1], window[2], window[3], scale * ss, ss)
        m = self.fig.mass
        self.R = (14.5 + m * 0.95) * self.fig.build[1] * HEAD_SCALE
        self.strike = {}

    # ----------------------------------------------------------- helpers
    def P(self, pt):
        hx, hy = self.fig.hip
        x, y = pt[0] - hx, pt[1] - hy
        x, y = hx + x * self.cr - y * self.sr, hy + x * self.sr + y * self.cr
        return (x + self.xoff, -y)

    def cap(self, a, b, r0, r1, col, depth=1.0, gloss=0, mode="solid", glow=False):
        self.cv.capsule(self.P(a), self.P(b), r0, r1, col, mode=mode, depth=depth, gloss=gloss, glow=glow)

    def ell(self, c, rx, ry, col, toward=None, depth=1.0, gloss=0, mode="solid", glow=False):
        """Ellipse whose rx axis points along local vector `toward`."""
        ang = 0.0
        if toward is not None:
            a = self.P((0.0, 0.0))
            b = self.P(toward)
            ang = math.atan2(b[1] - a[1], b[0] - a[0])
        self.cv.ellipse(self.P(c), rx, ry, col, angle=ang, mode=mode, depth=depth, gloss=gloss, glow=glow)

    def poly(self, pts, col, depth=1.0, gloss=0, mode="solid", normal=None, glow=False):
        self.cv.polygon([self.P(p) for p in pts], col, mode=mode, depth=depth, gloss=gloss, normal=normal, glow=glow)

    def ink(self, pts, w0, w1, col=INK_DARK, glow=False):
        self.cv.stroke([self.P(p) for p in pts], w0, w1, col, mode="ink", glow=glow)

    def H(self, dx, dy):
        """Head-local point in 15.5-unit head space."""
        k = self.R / 15.5
        return add(self.fig.head, (dx * k, dy * k))

    def c(self, key, fallback="ffffff"):
        value = self.look.get(key)
        return rgb(value if value is not None else (fallback if fallback is not None else "ffffff"))

    def has(self, extra):
        return extra in self.look.get("extras", [])

    # ------------------------------------------------------------- draw
    def draw(self):
        self.behind()
        self.arm("back", BACK_DEPTH)
        self.leg("back", BACK_DEPTH)
        self.torso()
        self.leg("front", 1.0)
        self.head()
        self.arm("front", 1.0)
        return self.cv

    # ------------------------------------------------------- back layer
    def behind(self):
        L = self.look
        style = L["hair_style"]
        w = self.wind
        hair = self.c("hair")
        self.cv.layer()
        if style == "low_tail":
            nape = self.H(-12, -6)
            tail = [nape, add(nape, (-6 - w * 0.3, -14)), add(nape, (-9 - w * 0.6, -30)), add(nape, (-8 - w * 0.9, -44))]
            for i in range(3):
                self.cap(tail[i], tail[i + 1], 5.0 - i * 1.0, 4.0 - i * 1.0, hair, gloss=2)
        elif style == "braid":
            nape = self.H(-12, -5)
            prev = nape
            for i in range(6):
                cur = add(nape, (-3 - i * 1.6 - w * 0.12 * i, -6 - i * 7.0))
                self.ell(lerp(prev, cur, 0.5), 4.2 - i * 0.25, 3.3 - i * 0.2, hair, toward=(cur[0] - prev[0], cur[1] - prev[1]), gloss=2)
                prev = cur
            self.ell(prev, 2.2, 2.2, self.c("trim"))
        elif style in ("bob", "bob_undercut", "curls", "perm"):
            # Volume behind the neck so the hair reads as one mass.
            r = 15.0 if style == "curls" else 11.5
            self.ell(self.H(-7, -2), r * self.R / 15.5, r * 0.95 * self.R / 15.5, hair, gloss=1)
        if self.look["top"] == "coat":
            self.coat_tail()
        if self.has("silk_ribbon"):
            _, _, wr = self.fig.joints["backarm"]
            pts = [wr]
            for i in range(1, 7):
                pts.append(add(wr, (-i * 7.5 - w * 0.4 * i, math.sin(i * 1.1 + w * 0.05) * 6 - i * 2.0)))
            self.cv.layer()
            for i in range(len(pts) - 1):
                self.cap(pts[i], pts[i + 1], 2.6, 2.2, "ff4a48", gloss=1)
        if self.has("neck_scarf"):
            n = self.fig.neck
            self.cv.layer()
            self.poly([add(n, (-3, 1)), add(n, (-16 - w * 0.6, -6)), add(n, (-22 - w * 0.8, -12)), add(n, (-12 - w * 0.5, -3)), add(n, (-2, -3))],
                      self.c("trim"))

    def coat_tail(self):
        f = self.fig
        w = self.wind
        top = f.waist
        hem_y = max(8.0, min(f.joints["frontleg"][1][1], f.joints["backleg"][1][1]) - 6)
        col = self.c("top_col")
        self.poly([add(top, (6, 4)), add(top, (-10, 6)), (top[0] - 26 - w * 0.8, hem_y + 4), (top[0] - 6 - w * 0.4, hem_y - 4),
                   (top[0] + 8, hem_y + 2)], col, normal=(-0.3, 0.2, 1.0))
        self.ink([add(top, (-6, 2)), (top[0] - 22 - w * 0.7, hem_y + 4)], 0.9, 0.6, self.c("trim"), glow=True)

    # -------------------------------------------------------------- arms
    def arm(self, side, depth):
        f = self.fig
        L = self.look
        sh, el, wr = f.joints[side + "arm"]
        m = f.mass
        limb = f.build[7]
        r_up, r_el, r_wr = 7.2 * m * limb, 5.7 * m * limb, 4.3 * m ** 0.7 * limb
        skin = self.c("skin")
        top = L["top"]
        sleeve_len = SLEEVE.get(top, 0.0)
        sleeve_col = self.c("under_col") if top == "waistcoat" else self.c("top_col")
        if top == "waistcoat":
            sleeve_col = self.c("top_col")
        if top == "coat":
            sleeve_col = self.c("top_col")
        self.cv.layer()
        # Bare arm with a bicep bulge and forearm taper.
        mid = lerp(sh, el, 0.45)
        u = _unit((el[0] - sh[0], el[1] - sh[1]))
        n = (-u[1], u[0])
        self.ell(sh, r_up * 1.12, r_up * 1.02, skin, toward=u, depth=depth)
        self.cap(sh, el, r_up * 1.05, r_el, skin, depth=depth)
        self.ell(add(mid, n, r_up * 0.25), r_up * 0.95, r_up * 0.82, skin, toward=u, depth=depth)
        fu = _unit((wr[0] - el[0], wr[1] - el[1]))
        self.cap(el, lerp(el, wr, 0.4), r_el * 1.02, r_el * 1.06, skin, depth=depth)
        self.cap(lerp(el, wr, 0.4), wr, r_el * 1.06, r_wr, skin, depth=depth)
        if sleeve_len > 0:
            wide = 1.28 if top in WIDE_SLEEVE else 1.1
            self.ell(sh, r_up * 1.32, r_up * 1.2, sleeve_col, toward=u, depth=depth)
            if sleeve_len <= 1.0:
                end = lerp(sh, el, sleeve_len)
                self.cap(sh, end, r_up * 1.16, r_up * wide * (1.0 if sleeve_len < 1 else 0.9), sleeve_col, depth=depth)
                if top in ("shirt", "kurtka"):
                    self.cap(lerp(sh, el, sleeve_len * 0.86), end, r_up * wide * 0.98, r_up * wide * 0.98,
                             shade(sleeve_col, 0.94), depth=depth)
            else:
                self.cap(sh, el, r_up * 1.16, r_el * wide * 1.06, sleeve_col, depth=depth)
                end = lerp(el, wr, min(1.0, sleeve_len - 1.0))
                cuff_r = r_wr * (1.55 if top in WIDE_SLEEVE else 1.18)
                self.cap(el, end, r_el * wide * 1.06, cuff_r, sleeve_col, depth=depth)
                if top in ("longsleeve", "waistcoat", "coat") and sleeve_len >= 2.0:
                    cuff = self.c("trim") if top != "waistcoat" else sleeve_col
                    self.cap(lerp(el, wr, 0.86), wr, r_wr * 1.25, r_wr * 1.2, cuff, depth=depth)
            if self.has("breton"):
                for t in (0.2, 0.45, 0.7, 0.95, 1.2, 1.45, 1.7):
                    if t > sleeve_len:
                        break
                    p = lerp(sh, el, t) if t <= 1 else lerp(el, wr, t - 1)
                    d = u if t <= 1 else fu
                    nn = (-d[1], d[0])
                    rr = r_up * 1.3 if t <= 1 else r_el * 1.2
                    self.cap(add(p, nn, rr), add(p, nn, -rr), 1.2, 1.2, self.c("stripe_col"), mode="paint")
        if top == "gi_sleeveless":
            # Frayed armhole edge.
            self.ell(sh, r_up * 1.3, r_up * 1.05, self.c("top_col"), toward=u, depth=depth)
        if self.has("armbands"):
            p = lerp(sh, el, 0.42)
            self.cap(add(p, n, r_up * 1.1), add(p, n, -r_up * 1.1), 2.0, 2.0, self.c("trim"), depth=depth)
            self.cap(add(p, n, r_up * 1.0), add(p, (-6 - self.wind * 0.3, -9)), 1.6, 1.0, "d23a30", depth=depth)
        if self.has("amulets"):
            p = lerp(sh, el, 0.5)
            self.cap(add(p, n, r_up * 1.06), add(p, n, -r_up * 1.06), 1.5, 1.5, "3a2a1e", depth=depth)
            self.ell(add(p, n, -r_up * 0.9), 2.6, 3.4, self.c("trim"), toward=n, depth=depth)
        if self.has("wristband") or (self.has("stopwatch") and side == "front"):
            col = self.c("trim") if self.has("wristband") else "2a2f38"
            self.cap(lerp(el, wr, 0.78), lerp(el, wr, 0.94), r_wr * 1.3, r_wr * 1.3, col, depth=depth)
            if self.has("stopwatch"):
                self.ell(lerp(el, wr, 0.86), 2.4, 2.4, "9ff0f4", depth=depth, gloss=2)
        if self.has("work_glove") and side == "front":
            self.cap(lerp(el, wr, 0.2), wr, r_el * 1.16, r_wr * 1.32, self.c("hand_col"), depth=depth, gloss=1)
        self.hand(side, el, wr, r_wr, depth)

    def hand(self, side, el, wr, r_wr, depth):
        L = self.look
        style = L.get("hands", "bare")
        skin = self.c("skin")
        glove = self.c("hand_col", L.get("skin"))
        u = _unit((wr[0] - el[0], wr[1] - el[1]))
        n = (-u[1], u[0])
        k = HAND_SCALE * self.fig.mass ** 0.35
        if self.has("work_glove") and side == "front":
            style, glove = "glove", self.c("hand_col")
        if self.ch in OPEN_HANDS and style in ("bare", "glove"):
            col = glove if style == "glove" else skin
            tip = add(wr, u, 9.5 * k)
            self.cap(add(wr, u, 1.0), tip, 4.4 * k, 3.4 * k, col, depth=depth)
            self.cap(add(wr, u, 2.0), add(add(wr, u, 5.0), n, 4.2 * k), 1.8 * k, 1.5 * k, col, depth=depth)
            self.ink([add(add(wr, u, 6.0), n, -1.0 * k), add(tip, n, -1.2 * k)], 0.35, 0.3, shade(col, 0.55))
            self.strike[side + "_hand"] = add(wr, u, 9.0 * k)
            return
        center = add(wr, u, 4.0 * k)
        if style == "boxing":
            self.cap(add(wr, u, -2.5), add(wr, u, 1.2), r_wr * 1.5, r_wr * 1.5, self.c("trim"), depth=depth)
            self.ell(add(wr, u, 5.4 * k), 8.6 * k, 7.6 * k, glove, toward=u, depth=depth, gloss=2)
            self.ell(add(add(wr, u, 4.0 * k), n, 4.6 * k), 3.0 * k, 2.4 * k, glove, toward=u, depth=depth, gloss=2)
            self.strike[side + "_hand"] = add(wr, u, 12.0 * k)
            return
        fist_col = skin
        if style in ("glove", "gauntlet", "fingerless"):
            fist_col = glove
        self.ell(center, 6.2 * k, 5.2 * k, fist_col, toward=u, depth=depth,
                 gloss=2 if style == "gauntlet" else 0)
        if style == "fingerless":
            self.ell(add(center, u, 3.4 * k), 3.0 * k, 4.6 * k, skin, toward=u, depth=depth)
        if style == "tape":
            for t in (-1.4, 1.2):
                self.cap(add(add(center, u, t * k), n, 5.0 * k), add(add(center, u, t * k), n, -5.0 * k), 1.5 * k, 1.5 * k,
                         glove, mode="paint")
            self.cap(add(wr, u, -2.0), add(wr, u, 1.0), r_wr * 1.18, r_wr * 1.18, glove, depth=depth)
        if style == "gauntlet":
            self.ink([add(add(center, u, 4.0 * k), n, 3.6 * k), add(add(center, u, 4.6 * k), n, -3.6 * k)], 0.9, 0.9,
                     self.c("trim"), glow=True)
        # Knuckle crease.
        self.ink([add(add(center, u, 2.6 * k), n, 3.4 * k), add(add(center, u, 3.4 * k), n, -2.4 * k)], 0.38, 0.3,
                 shade(fist_col, 0.5))
        self.ell(add(add(center, u, -0.5 * k), n, 4.4 * k), 2.6 * k, 1.8 * k, fist_col, toward=u, depth=depth)
        self.strike[side + "_hand"] = add(wr, u, 9.5 * k)

    # -------------------------------------------------------------- legs
    def leg(self, side, depth):
        f = self.fig
        L = self.look
        hp, kn, an = f.joints[side + "leg"]
        m = f.mass
        limb = f.build[7]
        r_th, r_kn, r_an = 9.8 * m * limb, 6.9 * m * limb, 4.6 * m ** 0.8 * limb
        skin = self.c("skin")
        bottom = L["bottom"]
        col = self.c("bottom_col", L.get("skin"))
        self.cv.layer()
        tu = _unit((kn[0] - hp[0], kn[1] - hp[1]))
        su = _unit((an[0] - kn[0], an[1] - kn[1]))
        # Skin leg: thigh (its round top tucked into the pelvis), knee, calf, shin.
        top = lerp(hp, kn, 0.16)
        self.cap(top, kn, r_th * 1.04, r_kn, skin, depth=depth)
        calf = lerp(kn, an, 0.36)
        self.cap(kn, calf, r_kn * 1.02, r_kn * 1.1, skin, depth=depth)
        self.cap(calf, an, r_kn * 1.1, r_an, skin, depth=depth)
        full = {"pants": 1.12, "track": 1.12, "abada": 1.14, "tights": 1.03, "wide": 1.32, "hakama": 1.3, "rolled": 1.18}
        short = {"shorts": (0.55, 1.12, 1.08), "muay": (0.46, 1.16, 1.36), "trunks": (0.6, 1.14, 1.2), "loin_wrap": (0.4, 1.12, 1.1)}
        if bottom in full:
            g = full[bottom]
            wide = bottom in ("wide", "hakama")
            grow = 1.14 if wide else 1.0
            end_t = 0.72 if bottom == "rolled" else 1.0
            mid = lerp(kn, an, 0.4)
            end = lerp(kn, an, end_t)
            flare = {"wide": 1.4, "hakama": 1.5, "abada": 1.22}.get(bottom, 1.0)
            self.cap(top, kn, r_th * g, r_kn * g * grow, col, depth=depth)
            self.cap(kn, mid, r_kn * g * grow, r_kn * g * grow * 1.05, col, depth=depth)
            self.cap(mid, end, r_kn * g * grow * 1.05, r_an * g * flare, col, depth=depth)
            if bottom == "hakama":
                fold = shade(col, 0.62)
                nn = (-su[1], su[0])
                for off in (-0.45, 0.35):
                    self.ink([add(lerp(top, kn, 0.3), nn, r_th * off), add(lerp(kn, an, 0.9), nn, r_an * g * flare * off)], 0.5, 0.4, fold)
            if bottom == "rolled":
                self.cap(lerp(kn, an, 0.62), end, r_an * g * 1.4, r_an * g * 1.4, shade(col, 0.92), depth=depth)
            if bottom == "track" or self.has("hivis"):
                stripe = "f2f2f2" if bottom == "track" else self.c("trim")
                if self.has("hivis"):
                    for t in (0.55, 0.75):
                        p = lerp(kn, an, t)
                        nn = (-su[1], su[0])
                        self.cap(add(p, nn, r_kn * 1.3), add(p, nn, -r_kn * 1.3), 1.6, 1.6, stripe, mode="paint")
                else:
                    off = (-tu[1] * r_th * 0.2, tu[0] * r_th * 0.2)
                    self.cap(add(top, off), add(kn, off), 1.3, 1.1, stripe, mode="paint")
                    self.cap(add(kn, off), add(an, off), 1.1, 1.0, stripe, mode="paint")
        else:
            reach, g0, g1 = short[bottom]
            end = lerp(hp, kn, reach)
            self.cap(top, end, r_th * g0, r_th * g1, col, depth=depth)
            if bottom in ("muay", "trunks"):
                nn = (-tu[1], tu[0])
                hem = lerp(hp, kn, reach * 0.92)
                self.cap(add(hem, nn, r_th * g1 * 0.98), add(hem, nn, -r_th * g1 * 0.98), 1.5, 1.5, self.c("trim"), mode="paint")
            if self.has("kente"):
                for t, c2 in ((0.24, "f2c14e"), (0.36, "c8402f"), (0.48, "f2c14e")):
                    p = lerp(hp, kn, t)
                    nn = (-tu[1], tu[0])
                    self.cap(add(p, nn, r_th * 1.3), add(p, nn, -r_th * 1.3), 1.2, 1.2, c2, mode="paint")
        if self.has("kneepads"):
            self.ell(add(kn, (2, 0)), r_kn * 1.4, r_kn * 1.3, "1d232c", toward=su, depth=depth, gloss=1)
        if self.has("satba") and side == "front":
            p = lerp(hp, kn, 0.3)
            nn = (-tu[1], tu[0])
            self.cap(add(p, nn, r_th * 1.35), add(p, nn, -r_th * 1.35), 2.6, 2.6, self.c("trim"), depth=depth)
        if bottom == "tights" and self.has("chili_flames"):
            for i in range(3):
                p = lerp(hp, an, 0.2 + i * 0.28)
                self.poly([add(p, (-4, 4)), add(p, (5, 10)), add(p, (2, 1)), add(p, (6, -5)), add(p, (-3, -3))],
                          self.c("trim", "d94848"), mode="paint")
        self.foot(side, kn, an, r_an, depth)

    def foot(self, side, kn, an, r_an, depth):
        L = self.look
        style = L.get("feet", "bare")
        col = self.c("feet_col", L.get("skin"))
        skin = self.c("skin")
        boot = self.fig.boot * FOOT_SCALE
        su = _unit((an[0] - kn[0], an[1] - kn[1]))
        fwd = (-su[1], su[0])  # rotate shin direction a quarter turn towards +x
        if fwd[0] < -0.2:
            fwd = (-fwd[0], -fwd[1])
        heel = add(an, fwd, -4.5 * boot)
        toe = add(an, fwd, 12.5 * boot)
        sole_side = (su[0], su[1])
        shaft = {"boot": 0.28, "work_boot": 0.22, "boxing_boot": 0.42, "wrestling": 0.46, "rubber": 0.5,
                 "hightop": 0.16}.get(style, 0.0)
        if style in ("bare", "wrap"):
            self.cap(heel, add(toe, fwd, -1.5), 4.4 * boot, 3.0 * boot, skin, depth=depth)
            self.ell(add(toe, fwd, -2.0), 3.6 * boot, 2.9 * boot, skin, toward=fwd, depth=depth)
            if style == "wrap":
                self.cap(add(an, su, -5.0), add(an, su, 2.0), r_an * 1.3, r_an * 1.25, col, depth=depth)
                self.cap(add(an, fwd, 2.0), add(an, fwd, 6.0), 4.2 * boot, 4.0 * boot, col, mode="paint")
        else:
            if shaft:
                top = lerp(an, kn, shaft)
                self.cap(top, an, r_an * 1.42, r_an * 1.4, col, depth=depth, gloss=1 if style == "rubber" else 0)
                if style in ("boxing_boot", "wrestling"):
                    for t in (0.25, 0.55, 0.85):
                        p = lerp(an, top, t)
                        self.cap(add(p, fwd, r_an * 0.9), add(p, fwd, r_an * 1.3), 0.9, 0.9,
                                 self.c("trim") if style == "boxing_boot" else "2a9d78", mode="paint")
            low = 4.8 if style in ("dress", "savate") else 5.6
            self.cap(heel, toe, low * boot, (3.9 if style in ("dress", "savate") else 4.6) * boot, col, depth=depth,
                     gloss=2 if style in ("dress", "savate", "rubber") else 1)
            sole = "f2f0ea" if style in ("hightop", "savate", "sneaker") else ("3a2c24" if style == "work_boot" else shade(col, 0.6))
            self.cap(add(heel, sole_side, 3.4 * boot), add(toe, sole_side, 3.0 * boot), 1.6 * boot, 1.4 * boot, sole, depth=depth)
            if style in ("sneaker", "hightop"):
                self.cap(add(an, fwd, 3.0), add(an, fwd, 8.0), 1.0, 1.0, "f2f2f2" if style == "hightop" else self.c("trim"), mode="paint")
        self.strike[side + "_foot"] = add(toe, fwd, 1.5)
        self.strike[side + "_knee"] = kn

    # ------------------------------------------------------------- torso
    def torso(self):
        f = self.fig
        L = self.look
        m = f.mass
        _h, _hd, b_sh, b_waist, b_hip, b_bust, b_belly, _ = f.build
        hip, waist, chest, neck = f.hip, f.waist, f.chest, f.neck
        skin = self.c("skin")
        top = L["top"]
        bottom = L["bottom"]
        top_col = self.c("top_col") if top not in ("bare",) else skin
        under = self.c("under_col", L.get("top_col"))
        spine = f.spine
        fwd = (spine[1], -spine[0])  # body front normal (+x when upright)
        self.cv.layer()
        body_col = top_col
        if top in ("crop",):
            body_col = skin
        if top == "open_shirt":
            body_col = top_col
        if top == "coat":
            body_col = under
        pelvis_col = self.c("bottom_col", L.get("skin")) if bottom not in ("hakama",) else self.c("bottom_col")
        if top == "overalls" or L.get("outer") == "overalls":
            pelvis_col = self.c("outer_col")
        r_hip = 12.2 * m * (0.5 * b_hip + 0.5 * b_waist)
        r_waist = 12.6 * m * b_waist
        r_chest = 17.0 * m * (0.55 + 0.45 * b_sh)
        # Pelvis in the bottom garment colour.
        self.cap(add(hip, (0, -3)), lerp(hip, waist, 0.7), r_hip * 1.14, r_waist * 1.02, pelvis_col)
        # Abdomen and ribcage.
        self.cap(lerp(hip, waist, 0.7), waist, r_waist, r_waist * 1.02, body_col)
        self.cap(waist, chest, r_waist * 1.02, r_chest, body_col)
        self.ell(add(chest, fwd, 3.0 * m), r_chest * 0.82, r_chest * 0.74, body_col, toward=fwd)
        sh_b = f.joints["backarm"][0]
        sh_f = f.joints["frontarm"][0]
        self.cap(sh_b, sh_f, 7.4 * m * b_sh, 7.4 * m * b_sh, body_col if top not in ("tank", "crop", "bare", "gi_sleeveless") else skin)
        if b_belly > 0.05:
            self.ell(add(waist, fwd, 6.0 * m), (9.0 + 9.0 * b_belly) * m, (8.0 + 7.0 * b_belly) * m, body_col, toward=fwd)
        if b_bust > 0.05:
            bc = add(add(chest, fwd, (7.0 + 3.0 * b_bust) * m), spine, -4.0)
            self.ell(bc, (6.5 + 3.4 * b_bust) * m, (6.0 + 3.0 * b_bust) * m, skin if top == "bare" else top_col, toward=fwd)
        # Garment-specific details.
        if top == "crop":
            lo = lerp(waist, chest, 0.42)
            self.cap(lo, chest, r_chest * 0.86, r_chest * 0.98, top_col)
            if b_bust > 0.05:
                self.ell(add(add(chest, fwd, (7.0 + 3.0 * b_bust) * m), spine, -4.0), (6.8 + 3.4 * b_bust) * m,
                         (6.2 + 3.0 * b_bust) * m, top_col, toward=fwd)
            self.cap(add(lo, fwd, -r_chest * 0.8), add(lo, fwd, r_chest * 0.8), 1.4, 1.4, self.c("trim"), mode="paint")
        if top in ("tank",):
            # Neckline scoop and straps.
            self.poly([add(neck, (-2, -2)), add(neck, fwd, 9.0), add(lerp(chest, neck, 0.2), fwd, 8.0),
                       add(lerp(chest, neck, 0.35), fwd, -2.0)], skin, mode="paint")
        if top == "bare":
            self.muscle_lines(chest, waist, fwd, spine, r_chest)
        if top in ("gi", "dobok", "kurtka", "gi_sleeveless"):
            lap = self.c("lapel_col", L.get("top_col"))
            self.poly([add(neck, fwd, -1.0), add(neck, fwd, 6.5), add(lerp(waist, chest, 0.1), fwd, r_waist * 0.9),
                       add(lerp(waist, chest, 0.2), fwd, r_waist * 0.6)], skin if top != "dobok" else top_col, mode="paint")
            self.cap(add(neck, fwd, 0.5), add(lerp(waist, chest, 0.15), fwd, r_waist * 0.75), 2.2, 2.0, lap, mode="paint")
            self.cap(add(neck, fwd, 6.0), add(lerp(waist, chest, 0.45), fwd, r_chest * 0.82), 2.0, 1.8, lap, mode="paint")
            if self.has("embroidery"):
                for t in (0.2, 0.5, 0.8):
                    p = lerp(add(neck, fwd, 6.0), add(lerp(waist, chest, 0.45), fwd, r_chest * 0.82), t)
                    self.ell(p, 1.2, 1.2, self.c("trim"), mode="ink")
        if top == "shirt":
            self.poly([add(neck, fwd, -2.0), add(neck, fwd, 7.5), add(lerp(chest, neck, 0.3), fwd, 6.0)], shade(top_col, 0.9))
            for t in (0.25, 0.5, 0.75):
                self.ell(add(lerp(waist, chest, t), fwd, r_chest * 0.75), 0.9, 0.9, "b8bcc4", mode="ink")
            if self.has("tie"):
                tie = self.c("tie_col")
                knot = add(neck, fwd, 5.0)
                self.ell(knot, 2.4, 2.0, tie)
                end = add(lerp(waist, chest, 0.55), fwd, r_chest * 0.7)
                self.poly([add(knot, (1.5, -1)), add(knot, (-1.0, -1)), add(end, (-2.6 - self.wind * 0.1, 0)), add(end, (0.5, -4)),
                           add(end, (2.4, 0))], tie)
        if top == "waistcoat":
            vest = self.c("vest_col")
            self.poly([add(neck, fwd, 2.0), add(sh_f, (0, -3)), add(lerp(hip, waist, 0.4), fwd, r_waist * 0.9),
                       add(lerp(hip, waist, 0.3), fwd, -r_waist * 0.9), add(sh_b, (0, -4)), add(lerp(chest, neck, 0.5), fwd, -4)], vest)
            self.poly([add(neck, fwd, 3.0), add(neck, fwd, 9.0), add(lerp(waist, chest, 0.5), fwd, r_chest * 0.82)],
                      self.c("top_col"), mode="paint")
            for t in (0.15, 0.35, 0.55):
                self.ell(add(lerp(waist, chest, t), fwd, r_chest * 0.8), 1.1, 1.1, self.c("trim"), mode="ink")
            if self.has("cravat"):
                self.ell(add(neck, fwd, 5.5), 3.4, 2.6, "16121c", toward=fwd)
                self.poly([add(neck, fwd, 4.0), add(neck, fwd, 7.5), add(add(neck, fwd, 6.0), spine, -9.0)], "16121c")
        if top == "open_shirt":
            # Open front shows the undershirt.
            self.poly([add(neck, fwd, 1.0), add(neck, fwd, 9.0), add(lerp(hip, waist, 0.8), fwd, r_waist * 0.95),
                       add(lerp(hip, waist, 0.8), fwd, r_waist * 0.25)], under, mode="paint")
            self.cap(add(neck, fwd, 1.0), add(lerp(hip, waist, 0.8), fwd, r_waist * 0.3), 1.8, 1.6, shade(top_col, 0.85), mode="paint")
            if self.has("jeepney_stripes"):
                for t in (0.3, 0.55):
                    p = lerp(waist, chest, t)
                    self.cap(add(p, fwd, -r_chest * 0.9), add(p, fwd, r_chest * 0.2), 1.4, 1.4, self.c("trim"), mode="paint")
                    self.cap(add(p, (0, -2.6)), add(add(p, (0, -2.6)), fwd, -r_chest * 0.9), 1.0, 1.0, "3a7ae0", mode="paint")
        if top == "coat":
            coat = self.c("top_col")
            self.poly([add(neck, fwd, -2), add(sh_f, (2, 2)), add(lerp(chest, waist, 0.4), fwd, r_chest * 0.5),
                       add(lerp(hip, waist, 0.3), fwd, r_waist * 0.3), add(lerp(hip, waist, 0.3), fwd, -r_waist * 1.0),
                       add(sh_b, (-2, 2))], coat)
            self.ink([add(neck, fwd, 1.0), add(lerp(chest, waist, 0.4), fwd, r_chest * 0.45), add(lerp(hip, waist, 0.3), fwd, r_waist * 0.3)],
                     0.9, 0.8, self.c("trim"), glow=True)
            self.ell(add(neck, fwd, -3.0), 9.0, 5.0, coat, toward=fwd)
        if L.get("outer") == "overalls":
            oc = self.c("outer_col")
            bib_top = lerp(waist, chest, 0.72)
            self.poly([add(lerp(hip, waist, 0.4), fwd, -r_waist), add(lerp(hip, waist, 0.4), fwd, r_waist * 1.02),
                       add(bib_top, fwd, r_chest * 0.9), add(bib_top, fwd, -r_chest * 0.1)], oc)
            self.cap(add(bib_top, fwd, r_chest * 0.1), add(sh_b, (1, 1)), 2.2, 2.0, oc)
            self.cap(add(bib_top, fwd, r_chest * 0.8), add(sh_f, (0, 1)), 2.2, 2.0, oc)
            self.ell(add(bib_top, fwd, r_chest * 0.78), 1.6, 1.6, self.c("trim"), mode="ink")
            self.cap(add(lerp(waist, chest, 0.35), fwd, r_chest * 0.1), add(lerp(waist, chest, 0.35), fwd, r_chest * 0.6), 2.6, 2.6,
                     shade(oc, 0.86), mode="paint")
        if self.has("side_panels"):
            self.cap(add(lerp(hip, waist, 0.5), fwd, -r_waist * 0.3), add(chest, fwd, -r_chest * 0.35), 2.2, 2.8, self.c("panel_col"), mode="paint")
        if self.has("breton"):
            for t in (0.05, 0.25, 0.45, 0.65, 0.85):
                p = lerp(waist, chest, t)
                self.cap(add(p, fwd, -r_chest), add(p, fwd, r_chest * 1.1), 1.3, 1.3, self.c("stripe_col"), mode="paint")
        if self.has("embroidery") and top == "kurtka":
            self.cap(add(lerp(hip, waist, 0.85), fwd, -r_waist), add(lerp(hip, waist, 0.85), fwd, r_waist), 1.3, 1.3, self.c("lapel_col"), mode="paint")
        self.waist_items(hip, waist, fwd, spine, r_waist, r_hip)
        if self.has("tied_jacket"):
            jc = "2f9c95"
            knot = add(lerp(hip, waist, 0.75), fwd, r_waist * 0.9)
            self.cv.layer()
            self.cap(add(lerp(hip, waist, 0.75), fwd, -r_waist * 1.05), knot, 3.4, 3.0, jc)
            self.poly([add(lerp(hip, waist, 0.7), fwd, -r_waist), add(lerp(hip, waist, 0.7), fwd, -r_waist * 0.2),
                       add(hip, (-12 - self.wind * 0.6, -22)), add(hip, (-20 - self.wind * 0.6, -14))], jc)
            self.poly([add(knot, (-1, 1)), add(knot, (3, 0)), add(knot, (4 + self.wind * 0.1, -14)), add(knot, (0, -13))], jc)
            self.ink([add(hip, (-14 - self.wind * 0.6, -17)), add(hip, (-6, -4))], 0.8, 0.6, "f2f2f2")
        if self.has("apron"):
            self.cv.layer()
            ap = self.c("trim")
            band = lerp(hip, waist, 0.75)
            th_f = self.fig.joints["frontleg"][1]
            self.poly([add(band, fwd, -r_waist * 0.6), add(band, fwd, r_waist * 1.05), add(lerp(hip, th_f, 0.7), (6, 0)),
                       add(lerp(hip, th_f, 0.72), (-8, -2))], ap, gloss=1)
            self.cap(add(band, fwd, -r_waist * 1.05), add(band, fwd, r_waist * 1.08), 1.6, 1.6, shade(ap, 0.7))
        self.neckwear(neck, chest, fwd, spine)

    def muscle_lines(self, chest, waist, fwd, spine, r_chest):
        skin = self.c("skin")
        lc = shade(skin, 0.62)
        pec = add(chest, spine, -6.0)
        self.ink([add(pec, fwd, r_chest * 0.15), add(add(pec, fwd, r_chest * 0.7), spine, -1.5), add(add(pec, fwd, r_chest * 0.95), spine, 2.5)],
                 0.55, 0.4, lc)
        for i in range(3):
            p = lerp(waist, chest, 0.12 + i * 0.16)
            self.ink([add(p, fwd, r_chest * 0.45), add(p, fwd, r_chest * 0.72)], 0.42, 0.34, lc)
        self.ink([add(lerp(waist, chest, 0.05), fwd, r_chest * 0.6), add(lerp(waist, chest, 0.55), fwd, r_chest * 0.66)], 0.38, 0.3, lc)

    def waist_items(self, hip, waist, fwd, spine, r_waist, r_hip):
        L = self.look
        w = self.wind
        belt_at = lerp(hip, waist, 0.72)
        obi = None
        for key, col in (("obi_black", "1b1b20"), ("obi_brown", "6b4a2e"), ("obi_blue", "1f3f80")):
            if self.has(key):
                obi = col
        if L["top"] == "gi":
            obi = None
        if obi or self.has("rope_belt"):
            col = obi or self.c("trim")
            self.cv.layer()
            self.cap(add(belt_at, fwd, -r_waist * 1.08), add(belt_at, fwd, r_waist * 1.1), 2.6, 2.6, col)
            knot = add(belt_at, fwd, r_waist * 0.75)
            self.ell(knot, 2.6, 2.2, col)
            self.cap(knot, add(knot, (2.0 + w * 0.08, -10)), 1.6, 1.4, col)
            self.cap(knot, add(knot, (-2.5 + w * 0.05, -11)), 1.6, 1.4, col)
        if self.has("waist_sash") or self.has("batik_wrap") or self.has("cord_belt"):
            self.cv.layer()
            if self.has("batik_wrap"):
                col = "6a3d8c"
                lo = lerp(hip, self.fig.joints["frontleg"][1], 0.35)
                self.poly([add(belt_at, fwd, -r_waist * 1.15), add(belt_at, fwd, r_waist * 1.15), add(lo, (8, 0)),
                           add(lo, (-14 - w * 0.3, 2))], col)
                for i in range(3):
                    p = lerp(belt_at, lo, 0.25 + i * 0.25)
                    self.ell(add(p, (-2, 0)), 1.6, 1.6, "f0c050", mode="ink")
                self.cap(add(belt_at, fwd, -r_waist * 1.1), add(belt_at, fwd, r_waist * 1.12), 1.8, 1.8, "f0c050")
            elif self.has("cord_belt"):
                col = self.c("trim")
                self.cap(add(belt_at, fwd, -r_waist * 1.08), add(belt_at, fwd, r_waist * 1.1), 1.5, 1.5, col)
                self.cap(add(belt_at, fwd, r_waist * 0.8), add(belt_at, (6 + w * 0.1, -14)), 1.1, 0.9, col)
                self.ell(add(belt_at, (6 + w * 0.1, -14)), 1.8, 1.8, col)
            else:
                col = self.c("trim")
                self.cap(add(belt_at, fwd, -r_waist * 1.12), add(belt_at, fwd, r_waist * 1.14), 3.4, 3.2, col)
                self.cap(add(belt_at, fwd, -r_waist * 0.9), add(belt_at, (-14 - w * 0.6, -16)), 2.6, 1.6, col)
                self.cap(add(belt_at, fwd, -r_waist * 1.1), add(belt_at, fwd, r_waist * 1.1), 0.9, 0.9, "e8c050", mode="paint")
        if self.has("satba"):
            self.cv.layer()
            self.cap(add(belt_at, fwd, -r_waist * 1.12), add(belt_at, fwd, r_waist * 1.15), 3.0, 3.0, self.c("trim"))
        if self.has("amulets"):
            self.cv.layer()
            self.cap(add(belt_at, fwd, -r_waist * 1.08), add(belt_at, fwd, r_waist * 1.1), 1.4, 1.4, "3a2a1e")
            for t in (-0.6, 0.1, 0.8):
                self.ell(add(add(belt_at, fwd, r_waist * t), spine, -3.0), 2.0, 2.8, self.c("trim"))
        if L["bottom"] == "loin_wrap":
            self.cv.layer()
            col = self.c("bottom_col")
            lo = lerp(hip, self.fig.joints["frontleg"][1], 0.4)
            self.poly([add(belt_at, fwd, r_waist * 0.2), add(belt_at, fwd, r_waist * 1.05), add(lo, (6, -2)), add(lo, (-4, -4))], col)
            self.cap(add(lo, (-3, -3)), add(lo, (5, -2)), 1.0, 1.0, self.c("pattern_col"), mode="paint")
            self.cap(add(belt_at, fwd, -r_waist * 1.12), add(belt_at, fwd, r_waist * 1.14), 2.6, 2.6, self.c("pattern_col"))

    def neckwear(self, neck, chest, fwd, spine):
        if self.has("whistle"):
            self.cv.layer()
            low = add(lerp(chest, neck, 0.3), fwd, 7.0)
            self.ink([add(neck, fwd, -3.0), add(lerp(neck, low, 0.5), fwd, 2.0), low], 0.6, 0.6, "d23c3c")
            self.ell(add(low, (0.5, -1.5)), 2.6, 1.7, "c8ccd4", toward=(1, 0.2), gloss=2)
        if self.has("shells") or self.has("cowries"):
            self.cv.layer()
            for i in range(5):
                t = i / 4.0
                p = add(add(neck, fwd, 1.0 + 6.0 * t), spine, -3.0 - 4.0 * math.sin(t * math.pi))
                self.ell(p, 1.7, 1.3, "f2ece0", gloss=1)
        if self.has("neck_scarf"):
            self.cv.layer()
            col = self.c("trim")
            self.cap(add(neck, fwd, -4.0), add(neck, fwd, 6.0), 3.4, 3.2, col)
            self.ell(add(neck, fwd, 5.5), 2.6, 2.2, col)

    # -------------------------------------------------------------- head
    def head(self):
        f = self.fig
        L = self.look
        skin = self.c("skin")
        face = L.get("face", {})
        R = self.R
        k = R / 15.5
        self.cv.layer()
        self.cap(f.neck, self.H(-1, -6), 5.6 * f.mass ** 0.5 * 1.05, 5.4 * f.mass ** 0.5, skin)
        self.cv.layer()
        if face.get("mask"):
            self.mask_head(face)
            return
        self.hair_back()
        # Cranium + jaw.
        self.ell(self.H(-2.0, 1.0), R * 0.98, R * 1.02, skin)
        jaw = {
            "square": [(-2, 10), (10.5, 10.5), (16.5, 3.0), (17.2, -1.0), (14.5, -3.2), (13.6, -10.5), (5.0, -14.2), (-5.0, -8.0)],
            "pointed": [(-2, 10), (10.5, 10.5), (16.0, 3.0), (16.6, -1.0), (14.0, -3.2), (12.2, -9.6), (7.4, -15.0), (-4.0, -8.6)],
            "round": [(-2, 10), (10.5, 10.5), (16.5, 3.0), (17.0, -1.0), (15.0, -4.0), (13.8, -9.4), (6.0, -13.6), (-5.0, -7.2)],
            "heavy": [(-2, 10), (10.5, 10.5), (17.0, 3.0), (18.0, -1.0), (15.6, -3.2), (15.2, -11.6), (4.0, -15.6), (-6.0, -8.4)],
        }[face.get("jaw", "square")]
        self.poly([self.H(x, y) for x, y in jaw], skin)
        # Ear.
        self.ell(self.H(-3.5, -0.5), 3.0 * k, 4.0 * k, skin)
        self.ink([self.H(-3.2, 1.6), self.H(-4.2, -1.0), self.H(-3.0, -2.4)], 0.45 * k, 0.4 * k, shade(skin, 0.6))
        self.face(face)
        self.hair_front()

    def face(self, face):
        L = self.look
        k = self.R / 15.5
        skin = self.c("skin")
        expr = self.pose.get("expr", "calm")
        brow = L.get("brows", "thick")
        beard = face.get("beard", "")
        hair = self.c("hair")
        if beard == "stubble":
            self.poly([self.H(x, y) for x, y in [(-2, -3.5), (14.2, -3.5), (13.2, -9.8), (5.2, -13.6), (-3.2, -8.0)]],
                      mix(skin, hair, 0.28), mode="paint")
        elif beard == "full":
            self.poly([self.H(x, y) for x, y in [(-2.5, 2.0), (0.0, -4.0), (15.0, -3.0), (15.5, -10.0), (8.0, -18.5), (-1.0, -14.0), (-4.0, -4.0)]],
                      hair, gloss=1)
        elif beard == "trim":
            self.poly([self.H(x, y) for x, y in [(-1.5, 0.0), (1.0, -5.0), (14.6, -4.0), (14.0, -10.0), (6.0, -14.6), (-2.5, -8.0)]],
                      mix(hair, skin, 0.15), mode="paint")
        elif beard == "goatee_short":
            self.poly([self.H(x, y) for x, y in [(6.0, -9.5), (12.0, -9.5), (11.0, -14.6), (7.0, -14.6)]], hair, mode="paint")
        # Eyes (3/4 view: near eye full, far eye partial).
        eye_y = 2.6
        open_r = 2.4 * k
        glow = face.get("glow_eyes", False)
        iris = self.c("eyes")
        if expr == "pain":
            self.ink([self.H(5.0, 3.2), self.H(8.0, 1.6), self.H(11.0, 3.0)], 0.7 * k, 0.6 * k)
        else:
            self.cv.capsule(self.P(self.H(5.2, eye_y)), self.P(self.H(10.8, eye_y - 0.1)), open_r, open_r * 0.85,
                            EYE, mode="ink")
            self.cv.ellipse(self.P(self.H(8.9, eye_y - 0.1)), 1.9 * k, 2.2 * k, iris, mode="ink", glow=glow)
            self.cv.ellipse(self.P(self.H(9.3, eye_y - 0.2)), 0.9 * k, 1.1 * k, (16, 12, 22) if not glow else (255, 246, 210), mode="ink", glow=glow)
            self.cv.ellipse(self.P(self.H(8.2, eye_y + 0.9)), 0.6 * k, 0.6 * k, (255, 255, 255), mode="ink")
            lid = 0.95 * k if brow in ("arched", "thin") else 0.8 * k
            self.ink([self.H(4.6, eye_y + 2.0), self.H(8.0, eye_y + 2.6), self.H(11.6, eye_y + 1.8)], lid, lid * 0.8)
            if brow in ("arched", "thin") and L.get("face", {}).get("mouth") == "lips":
                self.ink([self.H(11.2, eye_y + 1.9), self.H(13.0, eye_y + 3.2)], 0.6 * k, 0.4 * k)
            self.cv.capsule(self.P(self.H(14.2, eye_y + 0.2)), self.P(self.H(15.4, eye_y + 0.1)), 1.3 * k, 1.0 * k, EYE, mode="ink")
            self.cv.ellipse(self.P(self.H(15.0, eye_y + 0.1)), 0.7 * k, 1.0 * k, iris if glow else (20, 18, 28), mode="ink", glow=glow)
        if face.get("dark_circles"):
            self.ink([self.H(5.6, eye_y - 2.6), self.H(10.4, eye_y - 2.8)], 0.7 * k, 0.5 * k, mix(skin, (90, 60, 110), 0.5))
        # Brows.
        tilt = 1.6 if expr == "shout" else (-1.0 if expr == "pain" else 0.6)
        if brow == "angry":
            tilt += 1.2
        bw = {"thick": 1.35, "heavy": 1.6, "angry": 1.25, "thin": 0.75, "arched": 0.8}.get(brow, 1.1) * k
        if brow == "arched":
            self.ink([self.H(3.8, 7.0), self.H(8.2, 8.8), self.H(12.8, 7.4)], bw, bw * 0.7, shade(hair, 0.7))
        else:
            self.ink([self.H(3.4, 7.6 + tilt * 0.4), self.H(12.6, 6.8 - tilt * 0.5)], bw, bw * 0.75, shade(hair, 0.7))
        if face.get("glasses"):
            frame = (28, 30, 40)
            self.cv.capsule(self.P(self.H(4.0, 4.4)), self.P(self.H(12.0, 4.2)), 0.55 * k, 0.55 * k, frame, mode="ink")
            self.cv.capsule(self.P(self.H(4.0, 0.4)), self.P(self.H(12.0, 0.2)), 0.5 * k, 0.5 * k, frame, mode="ink")
            self.cv.capsule(self.P(self.H(4.0, 0.4)), self.P(self.H(4.0, 4.4)), 0.5 * k, 0.5 * k, frame, mode="ink")
            self.cv.capsule(self.P(self.H(12.0, 0.2)), self.P(self.H(12.0, 4.2)), 0.5 * k, 0.5 * k, frame, mode="ink")
            self.cv.capsule(self.P(self.H(12.0, 3.0)), self.P(self.H(15.0, 3.0)), 0.45 * k, 0.45 * k, frame, mode="ink")
            self.cv.capsule(self.P(self.H(4.0, 3.0)), self.P(self.H(-3.0, 2.0)), 0.45 * k, 0.45 * k, frame, mode="ink")
            self.cv.capsule(self.P(self.H(6.0, 3.6)), self.P(self.H(7.6, 1.4)), 0.35 * k, 0.35 * k, (220, 236, 255), mode="ink")
        # Nose shadow and mouth.
        self.ink([self.H(14.8, 1.0), self.H(16.2, -2.0), self.H(14.2, -2.6)], 0.5 * k, 0.4 * k, shade(skin, 0.6))
        mouth = face.get("mouth", "flat")
        lips = rgb(face.get("lips", "7a3a3a"))
        if beard == "mustache":
            self.ink([self.H(6.0, -5.0), self.H(12.6, -4.8)], 1.5 * k, 1.3 * k, hair)
            self.ink([self.H(6.0, -5.0), self.H(4.6, -8.4)], 1.2 * k, 0.9 * k, hair)
        if expr == "shout":
            self.cv.ellipse(self.P(self.H(9.2, -7.6)), 3.0 * k, 2.4 * k, (92, 24, 32), mode="ink")
            self.cv.capsule(self.P(self.H(7.2, -5.9)), self.P(self.H(11.2, -5.9)), 0.8 * k, 0.8 * k, EYE, mode="ink")
        elif expr == "pain":
            self.cv.capsule(self.P(self.H(6.0, -7.4)), self.P(self.H(11.6, -6.8)), 1.5 * k, 1.3 * k, (40, 24, 30), mode="ink")
            self.cv.capsule(self.P(self.H(6.6, -7.2)), self.P(self.H(11.0, -6.8)), 0.8 * k, 0.7 * k, EYE, mode="ink")
        elif mouth == "lips":
            self.cv.capsule(self.P(self.H(7.0, -7.1)), self.P(self.H(11.2, -6.9)), 1.3 * k, 1.1 * k, lips, mode="ink")
        elif mouth == "grin":
            self.cv.capsule(self.P(self.H(6.2, -7.4)), self.P(self.H(11.6, -6.4)), 1.5 * k, 1.3 * k, (60, 26, 30), mode="ink")
            self.cv.capsule(self.P(self.H(6.8, -7.0)), self.P(self.H(11.0, -6.2)), 0.8 * k, 0.7 * k, EYE, mode="ink")
        elif mouth == "smirk":
            self.ink([self.H(6.4, -7.6), self.H(10.6, -7.2), self.H(12.0, -5.8)], 0.8 * k, 0.6 * k, (70, 34, 36))
        else:
            self.ink([self.H(6.4, -7.2), self.H(11.2, -7.0)], 0.75 * k, 0.65 * k, (60, 40, 44))

    # -------------------------------------------------------------- hair
    def hair_back(self):
        L = self.look
        style = L["hair_style"]
        hair = self.c("hair")
        if style in ("bob", "bob_undercut", "low_bun", "curls", "perm", "braid_crown"):
            k = self.R / 15.5
            r = {"curls": 21.0, "perm": 18.5}.get(style, 16.4)
            self.ell(self.H(-4.0, 1.5), r * k, r * 1.02 * k, hair, gloss=1)
            if style == "low_bun":
                self.ell(self.H(-15.0, -6.0), 5.6 * k, 5.0 * k, hair, gloss=1)

    def hair_front(self):
        L = self.look
        style = L["hair_style"]
        hair = self.c("hair")
        tip = self.c("hair_tip", L["hair"])
        k = self.R / 15.5
        w = self.wind
        H = self.H
        self.cv.layer()

        def cap_poly(points, col=hair, gloss=2, glow=False):
            self.poly([H(x, y) for x, y in points], col, gloss=gloss, glow=glow)

        if style == "crop":
            cap_poly([(11.0, 8.5), (12.2, 12.0), (9.0, 16.2), (2.0, 18.4), (-6.0, 17.6), (-12.5, 13.6), (-16.4, 6.0), (-16.6, -2.0),
                      (-12.4, -1.0), (-9.0, 4.4), (-4.0, 7.6), (1.0, 8.8), (5.0, 7.2), (8.0, 9.6)])
            cap_poly([(-9.0, 4.0), (-6.4, 4.0), (-5.6, -2.4), (-8.0, -2.0)])
        elif style == "buzz":
            cap_poly([(11.0, 9.4), (9.6, 15.0), (2.0, 17.0), (-7.0, 16.0), (-13.6, 11.0), (-16.0, 3.0), (-14.6, -2.6), (-11.0, -1.0),
                      (-8.6, 5.0), (-3.0, 9.6), (4.0, 10.6)], gloss=1)
        elif style == "fade":
            cap_poly([(11.4, 9.0), (10.6, 15.4), (3.0, 17.8), (-6.0, 17.0), (-13.0, 12.0), (-15.6, 4.0), (-14.6, -2.0), (-11.0, -0.4),
                      (-8.0, 5.6), (-2.0, 9.6), (4.0, 10.4)], gloss=1)
            self.ink([H(-11.0, 6.0), H(-6.0, 9.0)], 0.5 * k, 0.5 * k, self.c("skin"))
        elif style == "bob_undercut":
            cap_poly([(14.4, 6.0), (12.0, 13.0), (5.0, 17.8), (-5.0, 18.6), (-13.0, 14.0), (-17.4, 4.0), (-16.0, -8.0), (-10.0, -10.0),
                      (-8.0, -2.0), (-4.0, 6.0), (2.0, 9.0), (8.0, 9.6), (11.0, 5.0)])
            cap_poly([(13.6, 8.0), (16.0, 4.0), (13.2, 2.4), (9.0, 7.4)], gloss=2)
        elif style == "topknot":
            cap_poly([(10.4, 10.0), (8.0, 15.0), (0.0, 17.6), (-8.0, 16.4), (-14.4, 11.0), (-16.4, 3.0), (-14.0, -2.0), (-10.0, 2.0),
                      (-5.0, 8.4), (2.0, 10.6)], gloss=2)
            self.ell(H(-6.0, 19.6), 5.0 * k, 4.2 * k, hair, gloss=2)
            self.cap(H(-6.4, 16.0), H(-6.0, 17.6), 2.2 * k, 2.2 * k, self.c("trim"))
            for i in range(3):
                self.ink([H(-1.0 - i * 4.0, 15.6 - i), H(-5.0 - i * 4.0, 9.0 - i * 2.0)], 0.4 * k, 0.3 * k, shade(hair, 0.7))
        elif style == "low_tail":
            cap_poly([(12.0, 9.0), (9.4, 14.8), (1.0, 17.6), (-8.0, 16.6), (-14.6, 11.0), (-16.6, 2.0), (-14.0, -6.0), (-11.0, -2.0),
                      (-7.0, 6.0), (0.0, 9.8), (6.0, 10.0)])
            self.ell(H(-13.6, -5.4), 3.0 * k, 2.2 * k, self.c("trim"))
            self.poly([H(-13.0, -5.0), H(-19.0 - w * 0.2, -2.0), H(-18.0 - w * 0.2, -9.0)], self.c("trim"))
        elif style == "high_bun":
            cap_poly([(12.0, 8.6), (10.0, 14.6), (2.0, 17.8), (-7.0, 16.8), (-13.6, 12.0), (-16.2, 3.0), (-14.2, -4.0), (-10.0, -1.0),
                      (-6.0, 6.0), (1.0, 9.4), (7.0, 9.6)])
            self.ell(H(-7.0, 20.4), 6.0 * k, 5.4 * k, hair, gloss=2)
            self.cap(H(-5.6, 16.4), H(-4.0, 17.6), 2.0 * k, 2.0 * k, "d23a30")
        elif style == "side_part":
            cap_poly([(14.0, 7.4), (12.8, 13.6), (5.0, 18.4), (-5.0, 18.6), (-13.0, 14.0), (-16.6, 5.0), (-15.0, -2.0), (-11.0, 0.0),
                      (-7.0, 7.0), (0.0, 10.2), (7.0, 10.0), (11.0, 6.0)])
            cap_poly([(14.4, 7.6), (17.0, 4.6), (12.0, 5.0)], col=tip)
            cap_poly([(10.0, 14.4), (14.0, 12.0), (12.8, 9.4)], col=tip)
        elif style == "perm":
            for x, y, r in ((10.0, 12.0, 4.6), (4.0, 16.0, 5.2), (-3.0, 17.6, 5.4), (-10.0, 15.0, 5.2), (-15.0, 9.0, 5.0),
                            (-17.0, 2.0, 4.8), (-15.0, -4.0, 4.4), (12.6, 7.0, 3.8)):
                self.ell(H(x, y), r * k, r * 0.92 * k, hair, gloss=1)
        elif style == "tousled":
            cap_poly([(12.4, 9.0), (15.0, 12.4), (10.6, 13.0), (11.6, 17.6), (5.4, 15.8), (2.0, 20.4), (-1.6, 16.6), (-6.6, 19.4),
                      (-8.0, 15.2), (-14.0, 15.8), (-13.0, 11.0), (-18.0, 7.0), (-15.6, 2.0), (-16.2, -3.0), (-11.0, -0.6), (-6.0, 6.4),
                      (0.0, 9.2), (6.0, 8.4)])
        elif style == "neat":
            cap_poly([(12.0, 9.6), (11.0, 14.6), (3.0, 17.8), (-6.0, 17.2), (-13.0, 12.6), (-16.0, 4.0), (-15.0, -2.0), (-11.6, 0.0),
                      (-8.0, 6.8), (-1.0, 10.4), (6.0, 11.0)])
            self.ink([H(2.0, 17.4), H(-2.0, 12.0)], 0.45 * k, 0.35 * k, shade(hair, 1.8, 10))
        elif style == "braid":
            cap_poly([(12.4, 8.6), (10.4, 14.6), (2.0, 17.8), (-7.0, 16.8), (-13.6, 12.0), (-16.2, 3.0), (-14.2, -4.0), (-10.0, -1.0),
                      (-6.0, 6.0), (1.0, 9.4), (7.0, 9.6)])
            if self.has("cat_clips"):
                for x0 in (-2.0, 5.0):
                    self.poly([H(x0, 16.8), H(x0 + 2.4, 21.4), H(x0 + 4.6, 16.6)], self.c("trim"))
        elif style == "undercut":
            cap_poly([(13.6, 10.4), (15.6, 14.0), (8.0, 19.0), (-2.0, 20.0), (-11.0, 17.6), (-14.0, 13.0), (-9.0, 11.0), (-3.0, 10.6),
                      (4.0, 11.0)])
            cap_poly([(10.0, 17.6), (3.0, 19.4), (8.0, 15.0)], col=tip)
            self.poly([H(x, y) for x, y in [(-9.0, 11.0), (-14.0, 12.6), (-16.0, 3.0), (-14.0, -2.0), (-11.0, 0.0), (-8.0, 6.0)]],
                      mix(self.c("skin"), hair, 0.45), mode="paint")
        elif style == "bob":
            cap_poly([(15.0, 6.6), (13.0, 13.4), (5.0, 18.6), (-5.0, 19.0), (-13.0, 14.6), (-17.6, 4.0), (-17.0, -9.0), (-11.0, -11.0),
                      (-9.0, -2.0), (-4.0, 7.0), (2.0, 9.4), (8.0, 9.0), (11.6, 5.2)])
        elif style == "low_bun":
            cap_poly([(13.0, 8.0), (11.0, 14.0), (3.0, 18.0), (-6.0, 17.8), (-13.0, 13.0), (-16.6, 4.0), (-15.0, -4.0), (-10.0, -2.0),
                      (-6.0, 6.0), (1.0, 9.6), (8.0, 9.2)], gloss=1)
            self.cap(H(12.0, 7.0), H(15.0, 2.0), 1.6 * k, 1.0 * k, hair)
        elif style == "curls":
            for x, y, r in ((11.0, 12.0, 5.2), (5.0, 17.6, 6.2), (-3.0, 19.4, 6.4), (-11.0, 17.0, 6.4), (-17.0, 10.0, 6.0),
                            (-19.0, 2.0, 5.8), (-17.0, -6.0, 5.4), (-12.0, -11.0, 4.6)):
                self.ell(H(x, y), r * k, r * 0.92 * k, hair, gloss=1)
        elif style == "wave":
            cap_poly([(12.0, 9.0), (12.6, 13.0), (8.0, 16.4), (3.0, 16.6), (0.0, 18.4), (-6.0, 17.0), (-12.0, 14.6), (-16.0, 6.0),
                      (-15.6, -2.0), (-11.6, 0.0), (-8.0, 6.6), (-1.0, 10.0), (6.0, 10.0)])
        elif style == "braid_crown":
            cap_poly([(12.6, 8.4), (10.0, 14.6), (2.0, 17.2), (-7.0, 16.4), (-13.6, 11.6), (-16.0, 3.0), (-14.0, -4.0), (-10.0, -1.0),
                      (-6.0, 6.0), (1.0, 9.0), (7.0, 9.4)], gloss=1)
            for i in range(9):
                a = math.radians(160 - i * 19)
                p = H(-2.0 + math.cos(a) * 15.5, 5.0 + math.sin(a) * 14.2)
                self.ell(p, 3.0 * k, 2.4 * k, shade(hair, 1.05), toward=(math.cos(a + 1.57), math.sin(a + 1.57)), gloss=2)
        elif style == "swept":
            cap_poly([(12.0, 9.6), (14.0, 15.0), (6.0, 16.4), (2.0, 22.0), (-4.0, 17.4), (-10.0, 22.6 + w * 0.1), (-12.0, 16.4),
                      (-21.0, 16.0 + w * 0.2), (-16.0, 9.0), (-22.0, 4.0), (-15.4, 0.0), (-14.0, -4.0), (-10.0, 1.0), (-5.0, 8.0),
                      (2.0, 10.4)], gloss=2)
            for pts in ([(2.0, 22.0), (-1.0, 18.6), (4.0, 17.4)], [(-10.0, 22.6), (-11.0, 18.0), (-7.0, 18.6)],
                        [(-21.0, 16.0), (-15.0, 13.0), (-17.0, 16.6)]):
                cap_poly(pts, col=tip, gloss=0, glow=True)
        if style not in ("buzz", "fade", "mask", "perm", "curls", "undercut"):
            strand = shade(hair, 0.62) if sum(hair) > 200 else shade(hair, 1.9, 18)
            for x0, y0, x1, y1 in ((2.0, 16.6, 9.0, 11.0), (-4.0, 17.0, -6.0, 10.0), (-10.0, 14.0, -13.6, 5.0)):
                self.ink([H(x0, y0), H((x0 + x1) * 0.5 + 0.8, (y0 + y1) * 0.5), H(x1, y1)], 0.42 * k, 0.24 * k, strand)
        # Head accessories.
        if self.has("beret"):
            self.ell(H(0.0, 17.4), 13.0 * k, 4.6 * k, self.c("trim"), toward=(1.0, 0.18), gloss=1)
            self.ell(H(1.0, 21.0), 1.6 * k, 1.6 * k, self.c("trim"))
        if self.has("goggles"):
            self.cv.layer()
            self.cap(H(-15.0, 9.0), H(13.0, 13.6), 1.6 * k, 1.6 * k, "3a2a22")
            for x in (3.0, 10.0):
                self.ell(H(x, 13.6), 3.4 * k, 3.0 * k, "c9a050", gloss=2)
                self.ell(H(x + 0.4, 13.6), 2.2 * k, 1.9 * k, "7fd0f0", mode="ink")
        if self.has("headwrap"):
            self.cv.layer()
            self.cap(H(-17.0, 6.0), H(13.6, 11.2), 3.0 * k, 3.0 * k, "2e9c5a")
            self.cap(H(-17.0, 6.0), H(13.6, 11.2), 1.0 * k, 1.0 * k, self.c("trim"), mode="paint")
            self.poly([H(-17.0, 6.0), H(-24.0 - w * 0.3, 2.0), H(-21.0 - w * 0.3, -2.0)], "2e9c5a")

    def mask_head(self, face):
        k = self.R / 15.5
        mask = rgb(face["mask"])
        trim = rgb(face["mask_trim"])
        skin = self.c("skin")
        self.ell(self.H(-2.0, 1.0), self.R * 0.99, self.R * 1.03, mask, gloss=2)
        self.poly([self.H(x, y) for x, y in [(-2, 10), (10.5, 10.5), (16.5, 3.0), (17.2, -1.0), (14.5, -3.2), (13.6, -10.5),
                                              (5.0, -14.2), (-5.0, -8.0)]], mask, gloss=2)
        # Mouth and chin opening.
        self.poly([self.H(x, y) for x, y in [(4.0, -4.6), (14.6, -3.2), (13.6, -10.5), (5.0, -14.2), (2.0, -9.0)]], skin, mode="paint")
        # Chili-flame trim around the eye.
        self.poly([self.H(x, y) for x, y in [(3.0, 7.6), (8.0, 9.6), (13.0, 8.4), (16.0, 4.6), (14.4, -1.0), (9.0, -1.6), (3.6, 1.0),
                                              (1.0, 5.0)]], trim, mode="paint")
        for pts in ([(-2.0, 12.0), (-8.0, 17.0), (-4.0, 11.0), (-12.0, 12.0), (-6.0, 7.0)],
                    [(0.0, 15.0), (2.0, 19.6), (4.0, 14.0)]):
            self.poly([self.H(x, y) for x, y in pts], trim, mode="paint")
        self.cv.capsule(self.P(self.H(5.6, 2.6)), self.P(self.H(11.0, 2.5)), 2.6 * k, 2.2 * k, EYE, mode="ink")
        self.cv.ellipse(self.P(self.H(9.0, 2.5)), 1.8 * k, 2.1 * k, self.c("eyes"), mode="ink")
        self.cv.ellipse(self.P(self.H(9.4, 2.4)), 0.9 * k, 1.0 * k, (16, 12, 22), mode="ink")
        self.cv.capsule(self.P(self.H(14.2, 2.8)), self.P(self.H(15.4, 2.7)), 1.3 * k, 1.0 * k, EYE, mode="ink")
        # Lace line at the back.
        self.ink([self.H(-14.0, 6.0), self.H(-16.0, -2.0)], 0.6 * k, 0.6 * k, trim)
        expr = self.pose.get("expr", "calm")
        if expr == "shout":
            self.cv.ellipse(self.P(self.H(9.2, -7.6)), 3.0 * k, 2.4 * k, (92, 24, 32), mode="ink")
        else:
            self.cv.capsule(self.P(self.H(6.2, -7.4)), self.P(self.H(11.6, -6.4)), 1.5 * k, 1.3 * k, (60, 26, 30), mode="ink")
            self.cv.capsule(self.P(self.H(6.8, -7.0)), self.P(self.H(11.0, -6.2)), 0.8 * k, 0.7 * k, EYE, mode="ink")


def render(ch, pose, scale=2, ss=3, look=None, window=None):
    """Render one pose.  Returns (rgba, mask, origin, strikes, head) at
    `scale` output px per logical px.  origin is the output pixel of the root
    (local 0, 0); strikes and head are logical points (x, y-up) relative to it."""
    painter = Painter(ch, pose, scale, ss, look, window)
    cv = painter.draw()
    k = scale / 2.0
    rgba, mask = cv.finish(outline=1.25 * k, inner=0.62 * k, detail=0.42 * k, rim=1.6 * k)
    ax, ay0 = cv.to_output(painter.xoff, 0.0)
    strikes = {}
    for key, pt in painter.strike.items():
        sx, sy = painter.P(pt)
        strikes[key] = (sx - painter.xoff, -sy)
    hx, hy = painter.P(painter.fig.head)
    return rgba, mask, (ax, ay0), strikes, (hx - painter.xoff, -hy, painter.R)

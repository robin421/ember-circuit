"""Per-character 1-bar supers and 2-bar climaxes (v2 world scale, 1/100 px units).

Supers come from four templates so every archetype plays differently:
  rush    invulnerable start, dashing 5-hit barrage, knockdown
  rising  invulnerable anti-air, rising 5-hit column, launches
  wave    large projectile (power 2, beats normal projectiles)
  grab    fast command throw
Climaxes are an invulnerable strike that, on hit, plays a cinematic stage script
(the same machinery as scripted throws). Each lasts <= 100 ticks without hitstop.
"""

SUPER_TEMPLATE = {
    "cinder": "rising", "suri": "rising", "mateo": "rising", "ember": "rising",
    "vale": "rush", "kofi": "rush", "jin": "rush", "mei": "rush", "ayu": "rush", "rafa": "rush",
    "celine": "rush", "bianca": "rush", "luana": "rush", "amadou": "rush",
    "nox": "wave", "akira": "wave", "tariq": "wave",
    "atlas": "grab", "ren": "grab", "dae": "grab", "olga": "grab",
}
CLIMAX_TEMPLATE = {
    "atlas": "slam", "ren": "slam", "dae": "slam", "olga": "slam", "amadou": "slam", "mateo": "slam",
    "cinder": "pillar", "akira": "pillar", "nox": "pillar", "ember": "pillar", "tariq": "pillar", "ayu": "pillar",
}


def _stage(frames, damage, atk_frame, vic_dx, vic_dy, vic_rot, vfx, shake=8, hitstop=4, atk_dx=0, atk_dy=0):
    return dict(frames=frames, damage=damage, atk_frame=atk_frame, atk_dx=atk_dx, atk_dy=atk_dy,
                vic_dx=vic_dx, vic_dy=vic_dy, vic_rot=vic_rot, vic_pose="hit", hitstop=hitstop, shake=shake, vfx=vfx)


def _cinematic(kind, vfx):
    if kind == "slam":
        stages = [
            _stage(12, 60, 2, 70, -150, 120, vfx, 9),
            _stage(14, 80, 4, 110, -10, 180, vfx, 14, 6),
            _stage(12, 60, 5, 60, -190, 300, vfx, 9),
            _stage(18, 140, 7, 140, -8, 190, vfx, 18, 10),
        ]
        return dict(stages=stages, end_dx=210, end_swap=False, knockdown=40)
    if kind == "pillar":
        stages = [_stage(8, 40, 1 + (i % 3), 95, -20 - i * 14, 0, vfx, 7) for i in range(4)]
        stages.append(_stage(20, 180, 6, 110, -260, 140, vfx, 18, 10))
        return dict(stages=stages, end_dx=230, end_swap=False, knockdown=40)
    stages = [_stage(8, 40, 1 + (i % 4), 92, -10, 0, vfx, 7, atk_dx=180) for i in range(5)]
    stages.append(_stage(16, 140, 7, 150, -170, 120, vfx, 18, 10))
    return dict(stages=stages, end_dx=230, end_swap=False, knockdown=40)


def _solve(adv, active, recovery, k=1):
    return max(6, adv + active + recovery - k)


def _multi(move, hits, final_hit_adv, final_block_adv):
    move["hits"] = hits
    move["damage"] = hits[0][1]
    gaps = [hits[i + 1][0] - hits[i][0] for i in range(len(hits) - 1)]
    move["hit_stun"] = [g + 8 for g in gaps]
    move["block_stun"] = [g + 6 for g in gaps]
    last = hits[-1][0]
    move["hitstun"] = _solve(final_hit_adv, move["active"], move["recovery"], last)
    move["blockstun"] = _solve(final_block_adv, move["active"], move["recovery"], last)
    move["multi_push"] = 120
    return move


def apply(ident, defn):
    moves = defn["moves"]
    old = moves["super"]
    name, vfx = old["name"], old.get("vfx", "pillar")
    kind = SUPER_TEMPLATE[ident]
    base = dict(name=name, vfx=vfx, cost=1000, level="mid", kind="strike", ground_only=True,
                cancels=[], cancel_window=[0, 0], push=1600, no_meter_gain=True)
    if kind == "rush":
        sp = dict(base, startup=8, active=26, recovery=30, travel=760, invuln=[1, 8],
                  hitbox=[20, -170, 150, 150], hitstop=4, final_hitstop=16, knockdown=40)
        _multi(sp, [[1, 48], [6, 48], [11, 48], [16, 48], [22, 70]], 2, -28)
    elif kind == "rising":
        sp = dict(base, startup=4, active=22, recovery=34, invuln=[1, 12], self_lift=1150,
                  hitbox=[10, -240, 120, 240], hitstop=4, final_hitstop=16, launch=1250)
        _multi(sp, [[1, 50], [5, 50], [9, 50], [14, 50], [19, 60]], 2, -30)
    elif kind == "wave":
        sp = dict(base, startup=10, active=4, recovery=34, damage=240, hitstun=40, blockstun=22,
                  hitbox=old["hitbox"], wave=old["wave"], wave_style=old.get("wave_style", "wave_cannon"),
                  wave_y=old.get("wave_y", -11400), hitstop=16, knockdown=40)
    else:
        sp = dict(base, startup=2, active=2, recovery=40, damage=270, kind="command_throw", level="throw",
                  hitstun=32, blockstun=0, hitstop=16, hitbox=[0, -152, 130, 152])
    moves["super"] = sp
    climax_old = moves["climax"]
    cvfx = climax_old.get("vfx", vfx)
    climax = dict(name=climax_old["name"], vfx=cvfx, cost=2000, level="mid", kind="strike", ground_only=True,
                  cancels=[], cancel_window=[0, 0], no_meter_gain=True,
                  startup=10, active=6, recovery=40, invuln=[1, 10], damage=60, push=900,
                  hitbox=[10, -180, 150, 170], hitstop=12,
                  cinematic=_cinematic(CLIMAX_TEMPLATE.get(ident, "barrage"), cvfx))
    climax["hitstun"] = _solve(2, 6, 40)
    climax["blockstun"] = _solve(-34, 6, 40)
    moves["climax"] = climax

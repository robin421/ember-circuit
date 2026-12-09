"""Versioned authored combat definitions. Run from any directory."""
import json
import sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
profiles={
 'cinder': dict(role='BALANCED',health=1000,speed=310,jump=-1050,width=38,height=88,throw_range=62,rows=[(4,3,10,35,48),(6,4,14,48,64),(9,4,21,78,66),(17,5,24,92,83),(9,6,20,115,115),(7,9,32,230,150)]),
 'vale': dict(role='RUSHDOWN',health=920,speed=365,jump=-1120,width=34,height=84,throw_range=58,rows=[(3,2,9,28,42),(5,3,12,39,56),(7,3,18,64,62),(15,4,21,76,74),(7,5,24,98,90),(6,7,34,205,120)]),
 'atlas': dict(role='GRAPPLER',health=1150,speed=235,jump=-970,width=48,height=98,throw_range=78,rows=[(6,3,13,48,54),(9,4,18,62,67),(12,5,27,105,74),(22,6,30,120,92),(6,2,36,175,80),(5,2,44,310,90)]),
 'nox': dict(role='ZONER',health=950,speed=280,jump=-1000,width=36,height=90,throw_range=58,rows=[(5,3,12,32,59),(8,4,17,45,84),(13,4,28,82,120),(21,5,29,88,105),(17,5,32,110,190),(12,7,42,240,250)])}
weapons = {'cinder': ('盾斧',
            '盾反接斧击',
            '盾反怕低段和投技',
            ['垫步斧击', '炉门反击', '熔炉重斩'],
            {'startup': 8,
             'active': 3,
             'recovery': 26,
             'damage': 112,
             'hitbox': [22, -78, 68, 48],
             'travel': 0,
             'guard_window': [3, 5]}),
 'vale': ('双短刃',
          '快速近身压制',
          '距离短，单次伤害低',
          ['疾风双刃', '贴地滑刃', '潮线连斩'],
          {'startup': 12,
           'active': 4,
           'recovery': 30,
           'damage': 72,
           'hitbox': [16, -32, 68, 28],
           'travel': 290,
           'level': 'low'}),
 'atlas': ('码头重锤',
           '近身投和单次重击',
           '起手慢，落空难收招',
           ['吊臂擒拿', '船坞重砸', '龙门翻摔'],
           {'startup': 22,
            'active': 4,
            'recovery': 36,
            'damage': 158,
            'hitbox': [30, -92, 82, 68],
            'travel': 75,
            'kind': 'strike',
            'level': 'overhead'}),
 'nox': ('长柄钩刃',
         '长距离牵制',
         '贴身有空档，收招慢',
         ['银潮横扫', '退潮回钩', '断潮长弧'],
         {'startup': 13,
          'active': 4,
          'recovery': 31,
          'damage': 103,
          'hitbox': [43, -84, 113, 49],
          'travel': -110})}

for ident,p in profiles.items():
    moves={}
    for key,row in zip(['a','b','c','d','special','super'],p.pop('rows')):
        start,active,recovery,damage,reach=row
        level='low' if key=='b' else ('overhead' if key=='d' else 'mid')
        moves[key]=dict(startup=start,active=active,recovery=recovery,damage=damage,hitstun=22 if key in ['a','b'] else 30,blockstun=12,hitstop=7 if key in ['a','b'] else 11,push=900 if key in ['a','b'] else 1600,hitbox=[12,-30,reach,28] if level=='low' else [12,-75,reach,48],cancel_window=[start+1,start+active+9],cancels=['special','super'] if key in ['a','b','c'] else (['super'] if key=='special' else []),cost=1000 if key=='super' else 0,level=level,kind='strike',travel=0)
    if ident=='vale':
        moves['a']['cancels']=['b','c','special','super']
        moves['special']['travel']=520
    if ident=='atlas':
        for key in ['special','super']: moves[key]['kind']='command_throw'
    moves['throw']=dict(startup=3,active=2,recovery=27,damage=145 if ident=='atlas' else 110,hitstun=32,blockstun=0,hitstop=9,push=2600,hitbox=[0,-80,p['throw_range'],80],cancel_window=[0,0],cancels=[],cost=0,level='throw',kind='throw',travel=0)
    weapon, strength, weakness, names, alternate = weapons[ident]
    moves["special"]["name"], moves["super"]["name"] = names[0], names[2]
    moves["special_alt"] = moves["special"] | dict(
        kind="strike", level="mid", cost=0, hitstun=20, blockstun=10, hitstop=8,
        push=1750, cancels=[], cancel_window=[0, 0],
    ) | alternate | dict(name=names[1], ground_only=True)
    if ident == "nox":
        moves["special"]["hitbox"] = [74, -75, 128, 48]
        moves["super"].update(name="断潮刃波", damage=218, wave=[1450, 19], ground_only=True)
    if ident == "cinder":
        moves["special"].update(name="升炉斧", hitbox=[8, -137, 72, 105],
                                launch=950, self_lift=540, ground_only=True)
    if ident == "vale":
        moves["special"].update(name="回潮旋斩", startup=9, active=10, recovery=25, spin=True)
    if ident == "atlas":
        moves["super"]["startup"] = 12
    for command in ("a", "b", "c", "d"):
        cancels = moves[command]["cancels"]
        if "special" in cancels:
            cancels.insert(cancels.index("special") + 1, "special_alt")
    light, heavy = moves["a"], moves["c"]
    moves["crouch_a"] = light | dict(
        name="蹲轻拳", ground_only=True, stance="crouch", hitbox=[8, -54, light["hitbox"][2] + 4, 30],
        damage=light["damage"] - 5, recovery=light["recovery"] + 2,
    )
    moves["crouch_c"] = heavy | dict(
        name="蹲重拳", ground_only=True, stance="crouch", level="low",
        hitbox=[13, -38, heavy["hitbox"][2] + 10, 25],
        startup=heavy["startup"] + 3, recovery=heavy["recovery"] + 4, damage=heavy["damage"] - 8,
    )
    moves["air_a"] = light | dict(
        name="跳轻拳", stance="air", level="overhead", hitbox=[8, -64, light["hitbox"][2] + 3, 62],
        startup=light["startup"] + 1, landing=5, cancels=[], cancel_window=[0, 0],
    )
    moves["air_c"] = heavy | dict(
        name="跳重拳", stance="air", level="overhead", hitbox=[8, -48, heavy["hitbox"][2] + 8, 81],
        active=heavy["active"] + 1, landing=9, cancels=[], cancel_window=[0, 0],
    )
    p.update(id=ident, name=ident.upper(), moves=moves, weapon=weapon, strength=strength, weakness=weakness)
    destination = root / "characters" / f"{ident}.json"
    if "--check" in sys.argv:
        if json.loads(destination.read_text()) != p:
            sys.exit(f"{destination.name}: authored data differs from JSON")
    else:
        destination.write_text(json.dumps(p, ensure_ascii=False, indent=2) + "\n")

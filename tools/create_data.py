"""Versioned authored combat definitions. Run from any directory."""
import json
import sys
from pathlib import Path
from roster_expansion import FIGHTERS, apply_signature_kit, boss_definition, definition
from roster_lore import RIVAL_INTROS
root=Path(__file__).resolve().parents[1]
profiles={
 'cinder': dict(role='BALANCED',health=1000,speed=310,jump=-1050,width=38,height=88,throw_range=62,ai_distance=6500,ai_profile='counter',rows=[(4,3,10,35,48),(6,4,14,48,64),(9,4,21,78,66),(17,5,24,92,83),(9,6,20,115,115),(7,9,32,230,150)]),
 'vale': dict(role='RUSHDOWN',health=920,speed=365,jump=-1120,width=34,height=84,throw_range=58,ai_distance=4900,ai_profile='rush',rows=[(3,2,9,28,42),(5,3,12,39,56),(7,3,18,64,62),(15,4,21,76,74),(7,5,24,98,90),(6,7,34,205,120)]),
 'atlas': dict(role='GRAPPLER',health=1150,speed=235,jump=-970,width=48,height=98,throw_range=78,ai_distance=5200,ai_profile='grappler',rows=[(6,3,13,48,54),(9,4,18,62,67),(12,5,27,105,74),(22,6,30,120,92),(6,2,36,175,80),(5,2,44,310,90)]),
 'nox': dict(role='ZONER',health=950,speed=280,jump=-1000,width=36,height=90,throw_range=58,ai_distance=13500,ai_profile='zoner',rows=[(5,3,12,32,59),(8,4,17,45,84),(13,4,28,82,120),(21,5,29,88,105),(17,5,32,110,190),(12,7,42,240,250)])}
weapons = {'cinder': ('露指拳套',
            ['升炉碎石扣', '贴地熔岩冲', '三重怒涛喷泉'],
            {'startup': 8,
             'active': 3,
             'recovery': 26,
             'damage': 112,
             'hitbox': [22, -78, 68, 48],
             'travel': 0,
             'guard_window': [3, 5],
             'vfx': 'ground_fire_surge'}),
 'vale': ('战术护腕',
          ['新月旋光斩', '军刀贴地突', '螺旋爆裂刺'],
          {'startup': 12,
           'active': 4,
           'recovery': 30,
           'damage': 72,
           'hitbox': [16, -32, 68, 28],
           'travel': 290,
           'level': 'low',
           'vfx': 'saber_dash'}),
 'atlas': ('重型护腕',
           ['拔山天地返', '震岳裂地波', '百万重拳压杀'],
           {'startup': 18,
            'active': 5,
            'recovery': 34,
            'damage': 148,
            'hitbox': [18, -38, 175, 38],
            'travel': 40,
            'kind': 'strike',
            'level': 'low',
            'knockdown': 28,
            'vfx': 'jirai_quake'}),
 'nox': ('暗纹手套',
         ['狂蛇远距鞭斩', '死神圆月裁决', '霸王裂空巨波'],
         {'startup': 13,
          'active': 4,
          'recovery': 31,
          'damage': 108,
          'hitbox': [43, -96, 116, 68],
          'travel': -110,
          'vfx': 'genocide_cutter'})}

styles = {
    "cinder": ("街头烈拳", "顶住中段再抢身位", "拳程短，低段能破架", (
        "刺拳短打", "贴身截腿", "抵肩冲撞", "重靴劈腿", "伏身勾拳", "低位扫拳", "跳步护面击", "贴身跳劈", "抱颈擒拿")),
    "vale": ("军体手刀", "轻拳接扫腿、重拳和必杀", "单击轻，需要靠近", (
        "探步手刀", "转胯扫腿", "抬腿回旋", "翻身下劈腿", "矮身贯手", "滑身截脚", "空中反手刀", "翻身飞踢", "绕肩绊摔")),
    "atlas": ("古流柔术", "重拳砸倒，近身能擒摔", "起手慢，落空收招长", (
        "肘击短顶", "重靴踏胫", "压舱重拳", "抬膝重踏", "下潜肘顶", "扫地重拳", "沉身跳顶", "坠身重拳", "抱腰落摔")),
    "nox": ("暗黑体术", "用长手长脚控制中远距离", "长拳贴身有盲区", (
        "收手试探", "踏步截胫", "贯手长刺", "高抬断月踢", "矮架肘顶", "贴地拦路", "空中贯手", "长臂跳斩", "勾身翻落")),
}

def save(ident, p):
    destination = root / "characters" / f"{ident}.json"
    if "--check" in sys.argv:
        if json.loads(destination.read_text()) != p:
            sys.exit(f"{destination.name}: authored data differs from JSON")
    else:
        destination.write_text(json.dumps(p, ensure_ascii=False, indent=2) + "\n")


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
    weapon, names, alternate = weapons[ident]
    moves["special"]["name"], moves["super"]["name"] = names[0], names[2]
    moves["special_alt"] = moves["special"] | dict(
        kind="strike", level="mid", cost=0, hitstun=20, blockstun=10, hitstop=8,
        push=1750, cancels=[], cancel_window=[0, 0],
    ) | alternate | dict(name=names[1], ground_only=True)
    if ident == "nox":
        moves["special"].update(hitbox=[74, -75, 128, 48], vfx="whip_slash")
        moves["super"].update(name="霸王裂空巨波", damage=218, wave=[1450, 19], wave_style="kaiser", ground_only=True, vfx="thrust")
    if ident == "cinder":
        moves["special"].update(name="升炉碎石扣", hitbox=[8, -137, 72, 105],
                                launch=950, self_lift=540, ground_only=True, vfx="power_dunk")
        moves["super"]["vfx"] = "power_geyser"
    if ident == "vale":
        moves["special"].update(name="新月旋光斩", startup=9, active=10, recovery=25, spin=True, vfx="moon_slasher")
        moves["super"]["vfx"] = "revolver_spark"
    if ident == "atlas":
        moves["super"]["startup"] = 12
        moves["super"]["vfx"] = "seismic"
    for command in ("a", "b", "c", "d"):
        cancels = moves[command]["cancels"]
        if "special" in cancels:
            cancels.insert(cancels.index("special") + 1, "special_alt")
    light, low_kick, heavy, high_kick = moves["a"], moves["b"], moves["c"], moves["d"]
    moves["crouch_a"] = light | dict(
        name="蹲轻拳", ground_only=True, stance="crouch", hitbox=[8, -54, light["hitbox"][2] + 4, 30],
        damage=light["damage"] - 5, recovery=light["recovery"] + 2,
    )
    cb_start, cb_active = low_kick["startup"], low_kick["active"]
    moves["crouch_b"] = low_kick | dict(
        name="蹲轻腿", ground_only=True, stance="crouch", level="low",
        hitbox=[10, -28, low_kick["hitbox"][2] + 4, 24],
        damage=max(20, low_kick["damage"] - 4),
        cancel_window=[cb_start + 1, cb_start + cb_active + 7],
        cancels=["crouch_d", "special", "special_alt", "super"],
    )
    moves["crouch_c"] = heavy | dict(
        name="蹲重拳", ground_only=True, stance="crouch", level="low",
        hitbox=[13, -38, heavy["hitbox"][2] + 10, 25],
        startup=heavy["startup"] + 3, recovery=heavy["recovery"] + 4, damage=heavy["damage"] - 8,
    )
    cd_start = max(10, high_kick["startup"] - 5)
    moves["crouch_d"] = high_kick | dict(
        name="扫堂重腿", ground_only=True, stance="crouch", level="low", knockdown=26,
        hitbox=[12, -30, max(low_kick["hitbox"][2], high_kick["hitbox"][2]) + 10, 26],
        startup=cd_start, active=4, recovery=26, damage=max(62, high_kick["damage"] - 6),
        cancel_window=[cd_start + 1, cd_start + 10],
        cancels=["special", "special_alt", "super"],
    )
    moves["air_a"] = light | dict(
        name="跳轻拳", stance="air", level="overhead", hitbox=[8, -64, light["hitbox"][2] + 3, 62],
        startup=light["startup"] + 1, landing=5, cancels=[], cancel_window=[0, 0],
    )
    moves["air_c"] = heavy | dict(
        name="跳重拳", stance="air", level="overhead", hitbox=[8, -48, heavy["hitbox"][2] + 8, 81],
        active=heavy["active"] + 1, landing=9, cancels=[], cancel_window=[0, 0],
    )
    style, advantage, tradeoff, form_names = styles[ident]
    for key, title in zip(("a","b","c","d","crouch_a","crouch_c","air_a","air_c","throw"), form_names):
        moves[key]["name"] = title
    if ident == "cinder":
        moves["c"].update(guard_window=[4, 7], hitbox=[13,-87,66,54])
    elif ident == "vale":
        moves["crouch_a"]["cancels"] = ["crouch_c", "special", "special_alt", "super"]
        moves["crouch_c"].update(startup=8, hitbox=[10,-36,65,25])
        moves["air_c"].update(landing=7, hitbox=[10,-52,73,66])
    elif ident == "atlas":
        moves["c"].update(knockdown=28, recovery=32, hitbox=[22,-92,71,63])
        moves["air_c"].update(landing=13, hitbox=[10,-48,78,87])
    else:
        moves["c"].update(hitbox=[78,-78,91,44], travel=-70)
        moves["b"]["hitbox"] = [26,-37,86,31]
        moves["crouch_c"].update(hitbox=[45,-39,91,27], travel=-60)
        moves["air_c"].update(hitbox=[33,-60,103,79], landing=11)
    p.update(id=ident, name=ident.upper(), moves=moves, weapon=weapon, style=style, strength=advantage, weakness=tradeoff)
    apply_signature_kit(ident, p)
    save(ident, p)

for ident in FIGHTERS:
    save(ident, definition(ident))

save("ember", boss_definition())

rivals_dest = root / "assets" / "lore_rivals.json"
if "--check" in sys.argv:
    if json.loads(rivals_dest.read_text()) != RIVAL_INTROS:
        sys.exit("lore_rivals.json: authored data differs from JSON")
else:
    rivals_dest.write_text(json.dumps(RIVAL_INTROS, ensure_ascii=False, indent=2) + "\n")

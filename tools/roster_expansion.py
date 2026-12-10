"""Original character designs, exclusive 4-beat combos, supers, and 3-stage climax data."""
from roster_lore import LORE, V13_MOVES

ROSTER_ORDER = [
    # Row 0: Dockyard original vanguard + coastal boxing
    "cinder", "vale", "atlas", "nox", "kofi",
    # Row 1: East & Southeast Asian striking / judo
    "suri", "jin", "mei", "akira", "ren",
    # Row 2: Archipelago weapons & Eurasian grappling / kicks / fencing
    "ayu", "rafa", "dae", "celine", "bianca",
    # Row 3: Americas, Africa & Eurasian expedition styles
    "luana", "amadou", "tariq", "olga", "mateo",
]

# Shared exclusive combo & climax metadata for ALL 20 fighters:
# (combo_hint, beat_keys, bridge_name, ender_name, ender_vfx, ender_extra,
#  super2_name, climax_name, c2_name, c3_name, climax_vfx, c3_extra)
SIGNATURE_KITS = {
    "cinder": (
        "U → J → I → I", ["a", "b", "c", "c"], "撞肩碎岩", "贴地熔岩破", "ground_fire_surge", dict(launch=560),
        "三重怒涛喷泉·极", "猛狼破城冲", "零距锁敌轰", "猛狼破城巨炮", "buster_wolf", dict(launch=800),
    ),
    "vale": (
        "U → J → I → K", ["a", "b", "c", "d"], "旋步新月切", "十字手刀裂", "moon_slasher", dict(spin=True),
        "螺旋爆裂刺·引爆", "苍穹V字跃", "赤青交错斩", "苍穹V字裂空斩", "v_slasher", dict(launch=760),
    ),
    "atlas": (
        "U → J → K → K", ["a", "b", "d", "d"], "顶肘撞胸", "震岳重拳落", "jirai_quake", dict(hitstun=34),
        "百万重拳压杀·终", "奈落极乐连环摔", "拔山左右贯", "奈落崩天巨震", "seismic", dict(knockdown=34),
    ),
    "nox": (
        "U → J → K → I", ["a", "b", "d", "c"], "反手蛇鞭挑", "暗影断月划", "whip_slash", dict(hitstun=32),
        "霸王裂空巨波·余芒", "暗黑疾冲锁喉", "狂蛇裂魂撕", "暗黑断头压杀", "dark_pillar", dict(launch=780),
    ),
    "kofi": (
        "U → J → I → I", ["a", "b", "c", "c"], "垫步机炮连", "爆炎碎肋勾", "vulcan_punch", dict(launch=580),
        "骑乘爆裂机炮·终", "银河超蓄力", "爆炎碎甲轰", "银河幻影·核爆拳", "galactica_phantom", dict(launch=820),
    ),
    "suri": (
        "U → J → I → K", ["a", "b", "c", "d"], "箍颈爆裂膝", "飞身虎破踵", "pillar", dict(launch=580),
        "爆裂飓风连膝·终", "狂岚聚风破", "暴风八连膝", "毁灭死亡龙卷风", "screw_upper", dict(launch=820),
    ),
    "jin": (
        "U → J → I → K", ["a", "b", "c", "d"], "垫步半月踢", "飞燕双旋斩", "hienzan", dict(launch=600, spin=True),
        "空翔天舞连脚·终", "疾风贴身闪", "凤凰十连舞", "苍穹凤凰乱舞脚", "phoenix_kick", dict(launch=800, spin=True),
    ),
    "mei": (
        "U → J → I → I", ["a", "b", "c", "c"], "飞扇旋步切", "红莲袖舞踹", "flame_spin", dict(launch=580),
        "水鸟飞扇乱舞·终", "红莲引火诀", "火袖旋风袭", "红莲火凤忍蜂冲", "shinobi_bee", dict(launch=780),
    ),
    "akira": (
        "U → J → I → I", ["a", "b", "c", "c"], "荒步炽炎拳", "炎龙升空掌", "oniyaki", dict(launch=580),
        "霸王翔吼巨炮·余震", "赤炎封阵柱", "天丛云乱打", "最终决战·天丛云", "mushiki", dict(launch=800),
    ),
    "ren": (
        "U → J → I → K", ["a", "b", "c", "d"], "抓襟崩架摔", "顺势猎鹰投", "seismic", dict(launch=560),
        "爆炎高空背摔·压", "飞身锁肩擒", "连环高抛砸", "终极三连折背狂欢", "seismic", dict(knockdown=36),
    ),
    "ayu": (
        "U → J → I → K", ["a", "b", "c", "d"], "暗月穿步爪", "冥火葵花劈", "yaotome_slash", dict(hitstun=32),
        "冥火大蛇紫剃·终", "冥火八酒封", "暗月狂爪撕", "冥火封魂狂爪葬", "yaotome_pillar", dict(launch=760),
    ),
    "rafa": (
        "U → J → I → I", ["a", "b", "c", "c"], "感电连环拳", "真空电光旋", "raijinken", dict(spin=True),
        "幻影电光螺旋·终", "高压雷网锁", "极电连环闪", "极电·天罚雷光拳", "raikoken", dict(launch=780),
    ),
    "dae": (
        "U → J → I → K", ["a", "b", "c", "d"], "扣带铁山靠", "掀山粉碎撞", "jirai_quake", dict(hitstun=34),
        "泰山崩天压杀·震", "狂暴蛮牛冲", "拔山连环撞", "暴走天崩地裂震", "jirai_quake", dict(knockdown=36),
    ),
    "celine": (
        "U → J → I → K", ["a", "b", "c", "d"], "毒蛇弹步踢", "蔷薇二段鞭", "rose_dance", dict(launch=580),
        "双重毒蛇连击·踵", "萨瓦特幻步", "蔷薇八连踢", "幻影惊异蔷薇舞", "rose_dance", dict(launch=780),
    ),
    "bianca": (
        "U → I → I → K", ["a", "c", "c", "d"], "镜影疾风刺", "双生银十字", "mirror_clone", dict(launch=560),
        "三籁幻影掌阵·终", "镜影双生闪", "三籁群像刺", "零技·圣银封印柱", "sacred_seal", dict(launch=760),
    ),
    "luana": (
        "U → J → K → K", ["a", "b", "d", "d"], "侧手幻影腿", "月轮龙斩翔", "genei_kick", dict(spin=True, launch=580),
        "九头龙闪极速·终", "疾风滑步袭", "狂龙乱舞脚", "极限狂龙升天踢", "genei_kick", dict(spin=True, launch=800),
    ),
    "amadou": (
        "U → J → I → I", ["a", "b", "c", "c"], "赤炎踏步膝", "红莲扳机踢", "heat_drive", dict(hitstun=34),
        "赤红热动贯通·爆", "赤炎定身环", "红莲闪现乱", "链星·红莲十字爆", "heat_drive", dict(launch=780),
    ),
    "tariq": (
        "U → J → I → K", ["a", "b", "c", "d"], "转腕火轮拳", "三节旋风劈", "fire_wheel_spin", dict(launch=560),
        "红莲大旋风拳·爆", "火炎三节旋", "烈焰风车阵", "超火炎旋风裂天拳", "fire_wheel_spin", dict(knockdown=34),
    ),
    "olga": (
        "U → J → I → K", ["a", "b", "c", "d"], "滑步锁腿剪", "狂花回旋摔", "thunder_carnival", dict(hitstun=34),
        "极北台风回旋·锁", "狂花锁颈投", "螺旋连环摔", "宿命·荒雷狂欢投", "thunder_carnival", dict(knockdown=36),
    ),
    "mateo": (
        "U → J → I → K", ["a", "b", "c", "d"], "星光跃步踢", "凤凰流星扑", "crystal_phoenix", dict(launch=600, self_lift=380),
        "超裂破流星·爆", "闪光水晶环", "超音速旋空", "闪光水晶鹰神坠", "crystal_phoenix", dict(self_lift=440, knockdown=36),
    ),
    "ember": (
        "U → J → I → K", ["a", "b", "c", "d"], "炎冠破甲肘", "王座崩灭掌", "dark_pillar", dict(launch=640),
        "灰烬天柱·焚世", "万象归烬·始", "灰烬王座连轰", "万象归烬·终焉", "orochinagi", dict(launch=860),
    ),
}

# Country/style, equipment, advantage, weakness, HP, speed, jump, AI distance (px), role, ai_profile.
FIGHTERS = {
    "kofi": ("加纳 · 海岸拳击", "重缠手", "摇闪迎击与上勾挑空", "腿法距离偏短", 1005, 328, -1040, 58, "COUNTER", "counter"),
    "suri": ("泰国 · 泰拳", "缠手", "肘膝抢近身", "手短，进身风险高", 1010, 312, -990, 50, "RUSHDOWN", "rush"),
    "jin": ("韩国 · 跆拳道", "护脚", "长腿拦截跳入", "贴身起手偏慢", 925, 334, -1170, 82, "ZONER", "reach"),
    "mei": ("中国 · 散打", "拳套", "接腿摔和挑空", "落空后容易被追", 990, 330, -1050, 57, "HYBRID", "rush"),
    "akira": ("冲绳 · 空手道", "护腕", "劲拳气浪与止步反击", "气浪收招长，怕强攻贴身", 975, 304, -1020, 92, "BALANCED", "counter"),
    "ren": ("日本 · 柔道", "柔道衣", "短距离抓投威胁", "远处招式较短", 1080, 273, -980, 44, "GRAPPLER", "grappler"),
    "ayu": ("印度尼西亚 · 朋卡克席拉", "护臂", "低身变线和扫腿", "攻击距离短", 920, 347, -1035, 52, "RUSHDOWN", "rush"),
    "rafa": ("菲律宾 · 雷光拳法", "绝缘拳套", "电光快拳与贴身连段", "单击轻，够不到远处", 940, 346, -1060, 59, "RUSHDOWN", "rush"),
    "dae": ("韩国 · 朝鲜族摔跤", "摔跤腰带", "贴身抓握和角落施压", "移动慢，怕长距牵制", 1150, 246, -925, 43, "GRAPPLER", "grappler"),
    "celine": ("法国 · 萨瓦特", "踢击靴", "长踢拦路，收脚可退", "贴身轻拳收益低", 945, 327, -1090, 84, "ZONER", "reach"),
    "bianca": ("意大利 · 神镜掌法", "白丝手套", "长掌截击和弓步进身", "贴身长掌有空档", 900, 321, -1005, 103, "ZONER", "reach"),
    "luana": ("巴西 · 卡波耶拉", "护腕", "回旋与后撤扫腿", "站直时血量偏低", 900, 350, -1140, 73, "RUSHDOWN", "rush"),
    "amadou": ("塞内加尔 · 拉姆摔跤", "护腕", "重压击倒与擒摔", "挥空回架慢", 1130, 260, -970, 52, "GRAPPLER", "grappler"),
    "tariq": ("埃及 · 红莲拳法", "缠布护腕", "火轮拳风与跃劈压制", "贴身起手较慢", 960, 292, -1010, 118, "ZONER", "zoner"),
    "olga": ("乌克兰 · 桑搏", "擒拿短衣", "下潜捞腿与抱胸背摔", "远程牵制手段有限", 1050, 288, -995, 48, "HYBRID", "grappler"),
    "mateo": ("墨西哥 · 自由摔角", "飞身护面", "高跳飞扑与剪腿翻摔", "血量偏低，落空易受罚", 930, 358, -1185, 54, "RUSHDOWN", "rush"),
}

# Character proportions (spread, mass, leg, torso, reach, boot),
# base RGB hex colors (top, skin, hair), outfit feature, hair/head feature.
LOOKS = {
    "kofi": ((12, 1.08, 1.00, 1.00, 1.03, 0.96), "2e8a5c", "6f412e", "1c1a22", "vest", "headband"),
    "suri": ((10, 0.99, 1.01, 0.96, 0.98, 0.90), "c18b39", "a56a4e", "28222d", "wrap", "cropped"),
    "jin": ((9, 0.88, 1.10, 0.93, 0.92, 0.92), "d9dfe6", "d49a75", "222838", "lapel", "short"),
    "mei": ((10, 0.88, 1.00, 0.95, 1.00, 0.89), "dc5e58", "ce9771", "30313a", "pad", "bun"),
    "akira": ((10, 0.99, 0.99, 0.98, 1.02, 1.00), "8d5e94", "cf9a75", "302b3a", "lapel", "headband"),
    "ren": ((15, 1.23, 0.97, 1.03, 1.04, 1.05), "556aab", "c89978", "29262d", "lapel", "short"),
    "ayu": ((7, 0.83, 0.92, 0.93, 0.96, 0.86), "45816f", "b37753", "2c2937", "sash", "braid"),
    "rafa": ((11, 1.04, 1.01, 0.96, 1.04, 0.89), "445eaa", "a57450", "322635", "sash", "braid"),
    "dae": ((15, 1.39, 0.95, 1.03, 1.02, 1.17), "92865a", "cb996c", "272c33", "belt", "short"),
    "celine": ((9, 0.86, 1.09, 1.00, 0.96, 0.97), "9f3d65", "e3ad91", "9b483c", "stripe", "cropped"),
    "bianca": ((8, 0.84, 1.04, 0.96, 1.04, 0.79), "9abde0", "e3ab8d", "c0bec8", "pad", "sweep"),
    "luana": ((8, 0.93, 1.04, 0.94, 0.97, 0.86), "e8b243", "875139", "302031", "stripe", "curls"),
    "amadou": ((17, 1.46, 1.02, 1.05, 1.10, 1.09), "bd5840", "7d4933", "261f2a", "belt", "cropped"),
    "tariq": ((10, 0.96, 1.07, 1.02, 1.09, 0.91), "355084", "ad744e", "241e28", "sash", "cropped"),
    "olga": ((12, 1.12, 0.98, 1.01, 1.01, 1.02), "b2384b", "dfb095", "8f603a", "belt", "braid"),
    "mateo": ((10, 0.94, 1.06, 0.96, 1.02, 0.92), "2a9d78", "c48562", "d94848", "mask", "mask"),
}

# A, B, C, D: startup, active, recovery, damage, height band (0=mid, 1=low, 2=overhead) and reach.
NORMALS = {
    "kofi": [(4, 3, 9, 34, 0, 54), (7, 4, 14, 48, 1, 56), (9, 4, 20, 86, 0, 68), (16, 4, 24, 96, 2, 64)],
    "suri": [(4, 3, 10, 39, 0, 47), (8, 4, 15, 64, 1, 61), (9, 4, 19, 89, 0, 59), (15, 4, 23, 105, 2, 57)],
    "jin": [(5, 3, 11, 29, 0, 49), (7, 4, 19, 42, 1, 83), (10, 4, 25, 79, 0, 109), (16, 6, 29, 87, 2, 108)],
    "mei": [(4, 3, 11, 34, 0, 51), (7, 4, 14, 49, 1, 65), (9, 4, 21, 78, 0, 71), (17, 5, 25, 89, 2, 77)],
    "akira": [(4, 3, 10, 36, 0, 53), (8, 3, 17, 51, 1, 65), (10, 4, 23, 95, 0, 85), (18, 4, 28, 98, 2, 71)],
    "ren": [(4, 3, 11, 35, 0, 39), (7, 4, 15, 48, 1, 51), (10, 3, 24, 76, 0, 59), (20, 4, 27, 85, 2, 58)],
    "ayu": [(3, 3, 10, 28, 0, 44), (6, 4, 15, 46, 1, 58), (9, 4, 22, 71, 0, 64), (16, 4, 23, 75, 2, 67)],
    "rafa": [(3, 3, 9, 31, 0, 47), (5, 3, 12, 42, 1, 57), (8, 4, 18, 64, 0, 67), (16, 5, 23, 79, 2, 76)],
    "dae": [(5, 3, 12, 43, 0, 45), (9, 4, 20, 63, 1, 61), (11, 5, 25, 95, 0, 67), (22, 5, 29, 111, 2, 73)],
    "celine": [(5, 3, 12, 29, 0, 47), (8, 4, 18, 49, 1, 85), (12, 4, 24, 83, 0, 104), (20, 5, 28, 88, 2, 91)],
    "bianca": [(4, 3, 12, 30, 0, 51), (8, 3, 21, 44, 1, 82), (11, 3, 27, 80, 0, 99), (19, 4, 28, 91, 2, 88)],
    "luana": [(5, 4, 12, 32, 0, 55), (9, 4, 18, 48, 1, 73), (12, 6, 23, 79, 0, 85), (19, 5, 28, 92, 2, 79)],
    "amadou": [(6, 3, 14, 49, 0, 55), (9, 4, 19, 60, 1, 62), (12, 4, 31, 109, 0, 76), (21, 5, 31, 118, 2, 78)],
    "tariq": [(5, 3, 12, 32, 0, 58), (8, 4, 18, 46, 1, 84), (12, 4, 26, 84, 0, 112), (19, 5, 28, 94, 2, 96)],
    "olga": [(5, 3, 11, 38, 0, 48), (8, 4, 16, 54, 1, 60), (11, 4, 24, 92, 0, 66), (19, 5, 27, 102, 2, 68)],
    "mateo": [(4, 3, 10, 31, 0, 50), (6, 4, 14, 45, 1, 64), (9, 4, 21, 74, 0, 72), (15, 5, 24, 86, 2, 74)],
}

# special, special_alt, super_name, optional super overrides.
SPECIALS = {
    "kofi": (
        ("爆炎机炮连拳", 7, 4, 22, 54, [12, -96, 86, 68], dict(travel=140, flurry_repeats=3, lock_close=True, vfx="vulcan_punch")),
        ("铁壁急降迎击", 10, 4, 25, 118, [14, -84, 72, 54], dict(travel=-90, guard_window=[3, 6], vfx="thrust")),
        "骑乘爆裂机炮",
        dict(startup=8, active=6, recovery=28, damage=115, hitbox=[12, -96, 118, 66], travel=260, vfx="vulcan_punch"),
    ),
    "suri": (
        ("暴风龙卷波", 11, 4, 26, 98, [22, -92, 86, 60], dict(wave=[1240, 24], wave_style="tornado")),
        ("黄金虎破膝", 10, 5, 25, 124, [10, -102, 74, 68], dict(travel=240, launch=640, self_lift=320, guard_window=[3, 5], vfx="pillar")),
        "爆裂飓风连膝",
        dict(startup=8, active=6, recovery=28, damage=118, hitbox=[12, -98, 112, 72], travel=280, vfx="screw_upper"),
    ),
    "jin": (
        ("半月裂空斩", 11, 5, 26, 110, [36, -96, 92, 68], dict(travel=210, vfx="moon_slasher")),
        ("飞燕冲天斩", 11, 6, 27, 124, [16, -134, 84, 92], dict(launch=720, self_lift=440, vfx="hienzan")),
        "空翔天舞连脚",
        dict(startup=9, active=6, recovery=30, damage=115, hitbox=[18, -118, 124, 82], travel=220, vfx="phoenix_kick"),
    ),
    "mei": (
        ("炽焰蝶扇舞", 10, 4, 25, 94, [20, -82, 84, 48], dict(wave=[1400, 23], wave_style="flame_fan")),
        ("红莲龙炎舞", 9, 6, 24, 116, [-16, -98, 108, 70], dict(spin=True, launch=620, vfx="flame_spin")),
        "水鸟飞扇乱舞",
        dict(startup=8, active=6, recovery=28, damage=114, hitbox=[14, -102, 114, 70], travel=240, vfx="flame_spin"),
    ),
    "akira": (
        ("虎煌烈气弹", 11, 4, 27, 96, [21, -82, 84, 50], dict(wave=[1350, 21], wave_style="haoh_orb")),
        ("百式·炎龙腾空", 9, 5, 26, 124, [14, -124, 82, 86], dict(guard_window=[2, 5], launch=680, self_lift=360, vfx="oniyaki")),
        "霸王翔吼巨炮",
        dict(startup=9, active=6, recovery=34, damage=224, hitbox=[21, -82, 110, 54], wave=[1620, 25], wave_style="haoh"),
    ),
    "ren": (
        ("极速折背高投", 6, 2, 37, 166, [0, -80, 68, 80], dict(kind="command_throw")),
        ("猎鹰滑步剪投", 10, 5, 28, 114, [14, -49, 72, 40], dict(travel=210, level="low", knockdown=26, vfx="saber_dash")),
        "爆炎高空背摔",
        dict(startup=9, active=2, recovery=40, damage=276, hitbox=[0, -80, 80, 80], kind="command_throw"),
    ),
    "ayu": (
        ("暗影贴地紫炎", 10, 4, 25, 94, [18, -44, 78, 34], dict(wave=[1340, 23], wave_style="ground_violet")),
        ("三段暗月葵花", 7, 4, 24, 52, [12, -88, 76, 58], dict(travel=185, flurry_repeats=3, lock_close=True, knockdown=24, vfx="yaotome_slash")),
        "冥火大蛇紫剃",
        dict(startup=7, active=6, recovery=28, damage=110, hitbox=[14, -84, 122, 64], travel=260, vfx="yaotome_slash"),
    ),
    "rafa": (
        ("高压雷韧电球", 7, 7, 21, 104, [16, -98, 88, 68], dict(travel=160, vfx="raijinken")),
        ("真空单手雷陀螺", 9, 6, 25, 54, [-22, -74, 114, 58], dict(spin=True, flurry_repeats=3, lock_close=True, vfx="spin")),
        "幻影电光螺旋",
        dict(startup=7, active=7, recovery=28, damage=112, hitbox=[12, -96, 116, 70], travel=280, spin=True, vfx="raijinken"),
    ),
    "dae": (
        ("盘山扣带巨投", 7, 3, 37, 174, [0, -80, 70, 80], dict(kind="command_throw")),
        ("蛮牛粉碎冲撞", 12, 5, 31, 128, [12, -84, 84, 64], dict(travel=270, guard_window=[3, 7], knockdown=28, vfx="seismic")),
        "泰山崩天压杀",
        dict(startup=10, active=3, recovery=41, damage=286, hitbox=[0, -80, 82, 80], kind="command_throw"),
    ),
    "celine": (
        ("毒蛇破空腿波", 10, 4, 25, 96, [26, -78, 86, 50], dict(wave=[1450, 22], wave_style="venom")),
        ("旋风落星高踢", 13, 5, 28, 118, [26, -112, 94, 72], dict(travel=-175, level="overhead", spin=True, vfx="moon_slasher")),
        "双重毒蛇连击波",
        dict(startup=9, active=6, recovery=30, damage=115, hitbox=[20, -98, 128, 72], travel=190, vfx="rose_dance"),
    ),
    "bianca": (
        ("神速幻影分身刺", 10, 5, 26, 108, [54, -82, 118, 50], dict(travel=150, vfx="mirror_clone")),
        ("镜花撤步封掌", 11, 4, 27, 114, [36, -86, 92, 52], dict(travel=-185, guard_window=[3, 6], vfx="mirror_clone")),
        "三籁幻影掌阵",
        dict(startup=8, active=6, recovery=30, damage=112, hitbox=[20, -84, 152, 56], travel=300, vfx="mirror_clone"),
    ),
    "luana": (
        ("倒立旋风连环脚", 9, 5, 25, 62, [18, -44, 98, 36], dict(level="low", travel=170, spin=True, flurry_repeats=2, lock_close=True, vfx="genei_kick")),
        ("飞燕月轮俯冲", 13, 6, 26, 116, [18, -108, 94, 72], dict(travel=210, self_lift=320, level="overhead", spin=True, vfx="tatsumaki")),
        "九头龙闪极速踢",
        dict(startup=8, active=7, recovery=29, damage=112, hitbox=[16, -98, 122, 72], travel=220, spin=True, vfx="genei_kick"),
    ),
    "amadou": (
        ("赤炎扳机二段踢", 11, 5, 28, 136, [18, -92, 92, 62], dict(travel=250, knockdown=26, vfx="heat_drive")),
        ("乌鸦咬·爆炎摔", 8, 2, 38, 172, [0, -80, 76, 80], dict(kind="command_throw")),
        "赤红热动贯通闪",
        dict(kind="strike", startup=9, active=7, recovery=30, damage=118, hitbox=[14, -96, 152, 68], travel=420, vfx="heat_drive"),
    ),
    "tariq": (
        ("旋风火轮拳波", 12, 4, 28, 98, [40, -80, 100, 48], dict(wave=[1280, 22], wave_style="fire_wheel")),
        ("撑地强袭飞劈", 14, 5, 28, 128, [26, -108, 112, 76], dict(travel=220, level="overhead", knockdown=26, vfx="fire_wheel_spin")),
        "红莲大旋风拳",
        dict(startup=10, active=7, recovery=36, damage=228, hitbox=[40, -82, 132, 56], wave=[1580, 26], wave_style="fire_wheel_super"),
    ),
    "olga": (
        ("疾风贴地锁腿剪", 10, 5, 27, 106, [14, -40, 80, 32], dict(level="low", travel=220, knockdown=26, vfx="saber_dash")),
        ("狂花螺旋过肩投", 7, 2, 37, 166, [0, -80, 74, 80], dict(kind="command_throw")),
        "极北台风回旋摔",
        dict(startup=9, active=2, recovery=40, damage=268, hitbox=[0, -80, 82, 80], kind="command_throw"),
    ),
    "mateo": (
        ("流星空袭凤凰箭", 10, 6, 25, 112, [14, -96, 82, 68], dict(level="overhead", travel=270, self_lift=460, vfx="crystal_phoenix")),
        ("神鹰回旋剪颈摔", 8, 2, 36, 152, [0, -80, 70, 80], dict(kind="command_throw")),
        "超裂破流星火轮",
        dict(startup=9, active=6, recovery=30, damage=116, hitbox=[14, -104, 112, 74], level="overhead", travel=290, self_lift=420, vfx="crystal_phoenix"),
    ),
}

NORMAL_NAMES = {
    "kofi": ("刺步直拳", "低位垫踢", "踏进重摆", "腾步下劈腿", "近身抱摔"),
    "suri": ("前手截击", "贴地扫腿", "短肘切入", "飞膝冲顶", "箍颈膝摔"),
    "jin": ("近身短掌", "横脚拦路", "侧身长踢", "高抬下劈腿", "旋步绊摔"),
    "mei": ("短步直拳", "截腿扫击", "进步组合", "挑步高劈腿", "抄腿靠摔"),
    "akira": ("定步前拳", "截足低踢", "踏进正拳", "踵落重劈腿", "引身投落"),
    "ren": ("前手搭架", "足拂低扫", "进肩压迫", "高抬车轮踢", "大外刈"),
    "ayu": ("低架截腕", "划足扫步", "换肩短打", "旋身落踵踢", "锁肘别摔"),
    "rafa": ("前手抢拍", "踏步截腿", "双拳交击", "腾步飞鞭腿", "夹臂反摔"),
    "dae": ("搭手试探", "勾足低扫", "顶肩进身", "提膝重踏", "提腰翻摔"),
    "celine": ("前手点打", "低位弹踢", "直线推踢", "落步高鞭腿", "扣肩扫落"),
    "bianca": ("近身掌击", "滑步截胫", "直线长掌", "高线鞭踢", "勾腕别摔"),
    "luana": ("摆身点打", "回身低扫", "跨身弧踢", "翻步大车轮", "剪步掀翻"),
    "amadou": ("压步直拳", "外侧扫胫", "进身摆拳", "高抬重踏踢", "抱腰压摔"),
    "tariq": ("肘尖短点", "踏步低踢", "平步长拳", "旋身重鞭腿", "横臂别摔"),
    "olga": ("前手试探", "内侧扫脚", "重摆压身", "高抬重劈腿", "切腰摔落"),
    "mateo": ("垫步轻拳", "滑步低踢", "转身飞踢", "腾空落踵踢", "旋身剪摔"),
}


def move(startup, active, recovery, damage, box, **options):
    return dict(
        startup=startup, active=active, recovery=recovery, damage=damage,
        hitstun=23, blockstun=11, hitstop=8, push=1200, hitbox=box,
        cancel_window=[0, 0], cancels=[], level="mid", kind="strike",
        travel=0, cost=0,
    ) | options


def apply_signature_kit(ident, profile_dict):
    """Attach each fighter's exclusive 4-beat combo, 2-stage super, and 3-stage climax."""
    (
        combo_hint, beat_keys, bridge_name, ender_name, ender_vfx, ender_extra,
        super2_name, climax_name, c2_name, c3_name, climax_vfx, c3_extra,
    ) = SIGNATURE_KITS[ident]
    moves = profile_dict["moves"]

    # Ensure every cancel-capable move can cancel into climax as well as super.
    for key, m in moves.items():
        if "super" in m["cancels"] and "climax" not in m["cancels"]:
            m["cancels"].append("climax")

    # Beat 1 -> Beat 2
    if "b" not in moves["a"]["cancels"]:
        moves["a"]["cancels"].insert(0, "b")
    if beat_keys[1] != "b":
        moves["a"]["chain_map"] = {beat_keys[1]: "b"}

    # Beat 2 -> Beat 3 (combo_bridge)
    if "combo_bridge" not in moves["b"]["cancels"]:
        moves["b"]["cancels"].insert(0, "combo_bridge")
    moves["b"]["chain_map"] = {beat_keys[2]: "combo_bridge"}

    # Beat 3: combo_bridge
    moves["combo_bridge"] = move(
        8, 4, 18, 56, [10, -84, 86, 58],
        name=bridge_name, hitstun=26, blockstun=12, hitstop=8, push=700, travel=150,
        cancel_window=[9, 20],
        cancels=["combo_ender", "special", "special_alt", "super", "climax"],
        chain_map={beat_keys[3]: "combo_ender"},
        ground_only=True, vfx=ender_vfx,
    )

    # Beat 4: combo_ender
    ender_opts = dict(
        name=ender_name, hitstun=32, blockstun=13, hitstop=11, push=1250, travel=220,
        cancel_window=[10, 22],
        cancels=["special", "special_alt", "super", "climax"],
        ground_only=True, vfx=ender_vfx,
    ) | ender_extra
    moves["combo_ender"] = move(9, 5, 23, 84, [10, -96, 102, 70], **ender_opts)

    # 1-bar Super Stage 2 (multi-hit extended flurry + auto_chain for all strike supers)
    sp = moves["super"]
    sp.setdefault("vfx", climax_vfx)
    if sp.get("kind", "strike") == "strike" and "wave" not in sp:
        sp["auto_chain"] = "super_2"
        sp["flurry_repeats"] = 3
        sp["lock_close"] = True
        sp["hitstun"] = 32
        sp["hitstop"] = 7
        sp["push"] = 220
        sp["damage"] = 64
    moves["super_2"] = move(
        7, 9, 32, 108, [10, -106, 128, 80],
        name=super2_name, hitstun=34, blockstun=13, hitstop=14, push=1650, travel=200,
        ground_only=True, no_meter_gain=True, vfx=sp.get("vfx", climax_vfx), launch=700,
    )

    # 2-bar Climax Ultimate (~3.6s 7-hit hit-confirmed cinematic flurry)
    moves["climax"] = move(
        9, 7, 30, 110, [12, -94, 124, 68],
        name=climax_name, hitstun=34, blockstun=14, hitstop=10, push=280, travel=300,
        cost=2000, auto_chain="climax_2", lock_close=True, ground_only=True, vfx=climax_vfx,
    )
    moves["climax_2"] = move(
        3, 5, 24, 58, [10, -106, 122, 76],
        name=c2_name, hitstun=34, blockstun=12, hitstop=6, push=160, travel=110,
        cost=0, no_meter_gain=True, flurry_repeats=4, lock_close=True,
        auto_chain="climax_3", ground_only=True, vfx=climax_vfx,
    )
    moves["climax_3"] = move(
        7, 9, 36, 130, [10, -112, 138, 86],
        name=c3_name, hitstun=38, blockstun=14, hitstop=14, push=1800, travel=150,
        cost=0, no_meter_gain=True, flurry_repeats=2, lock_close=True,
        ground_only=True, vfx=climax_vfx, **c3_extra,
    )

    # Dash Rush Hand Combo (前前 + 手: 荒咬式突进三连拳)
    moves["rush_fist"] = move(
        6, 4, 18, 48, [10, -86, 92, 58],
        name="疾步荒咬拳", hitstun=26, blockstun=11, hitstop=8, push=500, travel=440,
        cancel_window=[7, 16], cancels=["rush_fist_2", "special", "special_alt", "super", "climax"],
        auto_chain="rush_fist_2", ground_only=True, vfx="slash",
    )
    moves["rush_fist_2"] = move(
        5, 4, 18, 54, [10, -90, 96, 62],
        name="九伤连环摆", hitstun=28, blockstun=11, hitstop=9, push=500, travel=240,
        cancel_window=[6, 15], cancels=["rush_fist_3", "special", "special_alt", "super", "climax"],
        auto_chain="rush_fist_3", grounded_chain=True, lock_close=True, ground_only=True, vfx="slash",
    )
    moves["rush_fist_3"] = move(
        6, 5, 22, 76, [12, -98, 108, 72],
        name="七濑破甲劈", hitstun=32, blockstun=12, hitstop=12, push=1450, travel=200,
        knockdown=26, grounded_chain=True, ground_only=True, vfx="pillar",
    )

    # Dash Rush Kick Combo (前前 + 脚: 龙卷旋风踢 + 罗伯特幻影脚三连腿)
    moves["rush_kick"] = move(
        6, 7, 20, 52, [-24, -96, 128, 70],
        name="龙卷旋风突", hitstun=30, blockstun=12, hitstop=8, push=450, travel=420,
        self_lift=210, spin=True, cancel_window=[7, 18], cancels=["rush_kick_2", "super", "climax"],
        auto_chain="rush_kick_2", ground_only=True, vfx="tatsumaki",
    )
    moves["rush_kick_2"] = move(
        4, 6, 18, 58, [8, -98, 112, 74],
        name="幻影百裂脚", hitstun=28, blockstun=12, hitstop=9, push=450, travel=140,
        auto_chain="rush_kick_3", grounded_chain=True, lock_close=True, ground_only=True, vfx="genei_kick",
    )
    moves["rush_kick_3"] = move(
        5, 5, 23, 78, [10, -118, 114, 88],
        name="飞燕龙神劈", hitstun=32, blockstun=12, hitstop=12, push=1500, travel=180,
        launch=660, self_lift=320, grounded_chain=True, ground_only=True, vfx="pillar",
    )

    # Cheat O: 龙卷幻影破 (~3.9s up to 12-hit Ryu Tatsumaki x4 + Robert Genei Kyaku x7 + Hien launcher)
    moves["cheat_o"] = move(
        6, 8, 22, 46, [-36, -102, 156, 78],
        name="龙卷旋风脚", hitstun=36, blockstun=12, hitstop=6, push=220, travel=210,
        self_lift=190, spin=True, cost=1000, no_meter_gain=True,
        flurry_repeats=4, always_flurry=True, auto_chain="cheat_o_2", ground_only=True, vfx="tatsumaki",
    )
    moves["cheat_o_2"] = move(
        3, 5, 20, 48, [8, -104, 128, 78],
        name="罗伯特幻影脚·壹", hitstun=34, blockstun=12, hitstop=5, push=150, travel=80,
        cost=0, no_meter_gain=True, flurry_repeats=4, auto_chain="cheat_o_3",
        grounded_chain=True, lock_close=True, ground_only=True, vfx="genei_kick",
    )
    moves["cheat_o_3"] = move(
        3, 5, 20, 52, [8, -108, 130, 82],
        name="罗伯特幻影脚·贰", hitstun=36, blockstun=12, hitstop=5, push=150, travel=80,
        cost=0, no_meter_gain=True, flurry_repeats=3, auto_chain="cheat_o_4",
        grounded_chain=True, lock_close=True, ground_only=True, vfx="genei_kick",
    )
    moves["cheat_o_4"] = move(
        7, 10, 34, 140, [10, -130, 138, 98],
        name="飞燕凤翼翔", hitstun=38, blockstun=14, hitstop=16, push=1750, travel=190,
        launch=840, self_lift=390, cost=0, no_meter_gain=True,
        grounded_chain=True, lock_close=True, ground_only=True, vfx="pillar",
    )

    # Cheat P: 里百八式·大蛇薙 (~3.8s 7-hit Kyo Aragami x2 -> 5-wave Giant Orochinagi Roaring Flame Wall)
    moves["cheat_p"] = move(
        9, 8, 20, 68, [10, -104, 136, 78],
        name="荒咬·聚火", hitstun=38, blockstun=14, hitstop=8, push=220, travel=220,
        cost=2000, no_meter_gain=True, flurry_repeats=2, always_flurry=True,
        auto_chain="cheat_p_2", always_chain=True, ground_only=True, vfx="orochinagi_charge",
    )
    moves["cheat_p_2"] = move(
        9, 11, 38, 118, [6, -195, 310, 195],
        name="里百八式·大蛇薙", hitstun=38, blockstun=16, hitstop=7, push=340, travel=65,
        launch=860, cost=0, no_meter_gain=True, flurry_repeats=5, always_flurry=True,
        grounded_chain=True, ground_only=True, vfx="orochinagi",
    )

    # Cheat L: 禁式·八稚女 (~4.1s 12-hit Iori Shadow Dash -> 8-Claw Lock-In Frenzy -> 3-Wave Purple Pillar)
    moves["cheat_l"] = move(
        6, 8, 22, 85, [8, -88, 152, 68],
        name="八稚女·暗影疾冲", hitstun=38, blockstun=13, hitstop=10, push=160, travel=780,
        cost=2000, no_meter_gain=True, auto_chain="cheat_l_2",
        ground_only=True, vfx="yaotome_dash",
    )
    moves["cheat_l_2"] = move(
        2, 5, 22, 48, [6, -106, 134, 82],
        name="八稚女·狂爪八连", hitstun=36, blockstun=14, hitstop=5, push=100, travel=45,
        cost=0, no_meter_gain=True, flurry_repeats=8, auto_chain="cheat_l_3",
        grounded_chain=True, lock_close=True, ground_only=True, vfx="yaotome_slash",
    )
    moves["cheat_l_3"] = move(
        11, 10, 38, 115, [-24, -220, 200, 220],
        name="八稚女·紫炎终爆", hitstun=40, blockstun=16, hitstop=11, push=1850, travel=30,
        launch=880, cost=0, no_meter_gain=True, flurry_repeats=3,
        grounded_chain=True, lock_close=True, ground_only=True, vfx="yaotome_pillar",
    )

    profile_dict["combo_hint"] = combo_hint
    profile_dict["combo_keys"] = beat_keys
    profile_dict["climax_name"] = climax_name

    # v1.3 signature throws (Y), ranged moves (H), 3rd specials (qcb+punch), taunt (T), and lore
    v13 = V13_MOVES[ident]
    lore = LORE[ident]
    moves["sig_throw"] = v13["sig_throw"]
    moves["ranged"] = move(10, 4, 24, 90, [20, -82, 84, 50]) | v13["ranged"]
    sp3_data = dict(v13["special_3"])
    if sp3_data.get("kind", "strike") == "strike" and sp3_data.get("damage", 0) > 0:
        s3 = int(sp3_data.get("startup", 10))
        a3 = int(sp3_data.get("active", 5))
        sp3_data.setdefault("cancel_window", [s3 + 1, s3 + a3 + 6])
        sp3_data.setdefault("cancels", ["super", "climax"])
    moves["special_3"] = move(10, 5, 24, 110, [14, -90, 90, 62]) | sp3_data
    moves["taunt"] = move(
        1, 39, 1, 0, [0, 0, 0, 0],
        name="挑衅", kind="taunt", level="mid", ground_only=True,
        taunt_line=lore["taunt_line"],
    )
    for key, m in moves.items():
        if "special_alt" in m.get("cancels", []) and "special_3" not in m["cancels"]:
            m["cancels"].insert(m["cancels"].index("special_alt") + 1, "special_3")
    profile_dict["ranged_move"] = "ranged"
    profile_dict["country"] = lore["country"]
    profile_dict["tagline"] = lore["tagline"]
    profile_dict["bio"] = lore["bio"]
    profile_dict["win_quotes"] = lore["win_quotes"]
    profile_dict["ending"] = lore["ending"]
    profile_dict["taunt_line"] = lore["taunt_line"]
    return profile_dict


def boss_definition():
    """Original final boss EMBER (kept outside Combat.ROSTER so 20x20 regressions stay intact)."""
    moves = {}
    boss_normals = [
        ("a", "烬火刺拳", (5, 3, 11, 44, 0, 62)),
        ("b", "焚地低扫", (8, 4, 15, 58, 1, 72)),
        ("c", "王座重轰", (11, 5, 24, 98, 0, 88)),
        ("d", "炎冠裂空踢", (18, 5, 26, 110, 2, 92)),
    ]
    for command, name, (s, a, r, d, band, reach) in boss_normals:
        box = [10, -34, reach, 30] if band == 1 else [10, -98 if band == 2 else -82, reach, 64 if band == 2 else 56]
        moves[command] = move(s, a, r, d, box, name=name, level=["mid", "low", "overhead"][band])
    for command in ("a", "b", "c"):
        moves[command].update(
            cancel_window=[moves[command]["startup"] + 1, moves[command]["startup"] + moves[command]["active"] + 8],
            cancels=["special", "special_alt", "super", "climax"],
        )
    moves["c"]["knockdown"] = 24
    light, low_kick, heavy, high_kick = moves["a"], moves["b"], moves["c"], moves["d"]
    heavy_base = {k: v for k, v in heavy.items() if k != "knockdown"}
    moves["crouch_a"] = light | dict(name="低架·烬拳", stance="crouch", ground_only=True, hitbox=[8, -54, 65, 30], damage=38)
    moves["crouch_b"] = low_kick | dict(
        name="低蹲·焚地扫", stance="crouch", ground_only=True, level="low",
        hitbox=[10, -28, 76, 24], damage=52,
        cancel_window=[9, 19], cancels=["crouch_d", "special", "special_alt", "super", "climax"],
    )
    moves["crouch_c"] = heavy_base | dict(
        name="低架·王座重击", stance="crouch", ground_only=True, level="low",
        hitbox=[12, -39, 92, 28], startup=13, recovery=28, damage=88,
        cancel_window=[14, 24],
    )
    moves["crouch_d"] = high_kick | dict(
        name="扫堂炎腿", stance="crouch", ground_only=True, level="low", knockdown=28,
        hitbox=[12, -30, 102, 26], startup=12, active=4, recovery=26, damage=96,
        cancel_window=[13, 22], cancels=["special", "special_alt", "super", "climax"],
    )
    moves["air_a"] = light | dict(name="空中·烬拳", stance="air", level="overhead", hitbox=[8, -64, 66, 64], landing=5, cancels=[], cancel_window=[0, 0])
    moves["air_c"] = heavy_base | dict(name="空中·王座劈", stance="air", level="overhead", hitbox=[12, -48, 94, 82], landing=10, cancels=[], cancel_window=[0, 0])
    moves["special"] = move(
        13, 5, 27, 104, [24, -36, 94, 34],
        name="烬王裂地", wave=[1460, 26], wave_style="earth_quake", wave_y=-1000,
        level="low", knockdown=26, ground_only=True, vfx="jirai_quake",
    )
    moves["special_alt"] = move(
        7, 3, 34, 165, [0, -80, 82, 80],
        name="王座抓投", kind="command_throw", level="throw", ground_only=True, vfx="dark_pillar",
    )
    moves["super"] = move(
        8, 6, 30, 118, [14, -104, 134, 78],
        name="灰烬天柱", cost=1000, travel=280, hitstop=13, hitstun=32,
        ground_only=True, vfx="dark_pillar",
    )
    moves["throw"] = move(
        3, 2, 27, 140, [0, -80, 76, 80],
        name="王座压掷", kind="throw", level="throw", hitstun=32, blockstun=0, push=2600,
    )
    return apply_signature_kit("ember", dict(
        id="ember", name="烬王 EMBER", is_boss=True, role="BOSS",
        style="灰烬王座 · 霸体炎拳", weapon="不灭炎冠",
        strength="全屏低段震地波、瞬移换边与半血二阶段霸体",
        weakness="震地波需蹲防反击，王座抓投近身起跳可反打",
        health=1400, damage_mult=110, speed=315, jump=-1040,
        width=44, height=98, throw_range=76, ai_distance=8400, ai_profile="boss",
        moves=moves,
    ))


def definition(key):
    style, gear, strength, weakness, hp, speed, jump, distance, role, profile = FIGHTERS[key]
    a_name, b_name, c_name, d_name, throw_name = NORMAL_NAMES[key]
    moves = {}
    for command, name, (s, a, r, d, band, reach) in zip("abcd", (a_name, b_name, c_name, d_name), NORMALS[key]):
        offset = 50 if command == "c" and key in ("bianca", "jin", "celine") else (32 if command == "c" and key == "tariq" else 9)
        box = [offset, -34, reach, 30] if band == 1 else [offset, -95 if band == 2 else -78, reach, 62 if band == 2 else 55]
        moves[command] = move(s, a, r, d, box, name=name, level=["mid", "low", "overhead"][band])
    for command in ("a", "b", "c"):
        moves[command].update(
            cancel_window=[moves[command]["startup"] + 1, moves[command]["startup"] + moves[command]["active"] + 7],
            cancels=["special", "special_alt", "super", "climax"],
        )
    if key in ("rafa", "mei"):
        moves["a"]["cancels"] = ["b", "c", "special", "special_alt", "super", "climax"]
    elif key in ("kofi", "mateo"):
        moves["a"]["cancels"] = ["b", "special", "special_alt", "super", "climax"]
    if key in ("amadou", "dae", "olga"):
        moves["c"]["knockdown"] = 24

    light = moves["a"]
    low_kick = moves["b"]
    high_kick = moves["d"]
    heavy_base = {k: v for k, v in moves["c"].items() if k != "knockdown"}
    cc_startup = heavy_base["startup"] + 2
    cc_active = heavy_base["active"]
    moves["crouch_a"] = light | dict(
        name="低架·" + light["name"], stance="crouch", ground_only=True,
        hitbox=[8, -52, light["hitbox"][2] + 3, 29], damage=light["damage"] - 5,
    )
    cb_start, cb_active = low_kick["startup"], low_kick["active"]
    moves["crouch_b"] = low_kick | dict(
        name="低蹲·" + low_kick["name"], stance="crouch", ground_only=True, level="low",
        hitbox=[10, -28, low_kick["hitbox"][2] + 4, 24],
        damage=max(20, low_kick["damage"] - 4),
        cancel_window=[cb_start + 1, cb_start + cb_active + 7],
        cancels=["crouch_d", "special", "special_alt", "super", "climax"],
    )
    moves["crouch_c"] = heavy_base | dict(
        name="低架·" + heavy_base["name"], stance="crouch", ground_only=True, level="low",
        hitbox=[12, -39, heavy_base["hitbox"][2] + 5, 27],
        startup=cc_startup, recovery=heavy_base["recovery"] + 4, damage=heavy_base["damage"] - 8,
        cancel_window=[cc_startup + 1, cc_startup + cc_active + 7],
    )
    cd_start = max(10, high_kick["startup"] - 5)
    moves["crouch_d"] = high_kick | dict(
        name="扫堂重腿", stance="crouch", ground_only=True, level="low", knockdown=26,
        hitbox=[12, -30, max(low_kick["hitbox"][2], high_kick["hitbox"][2]) + 10, 26],
        startup=cd_start, active=4, recovery=26, damage=max(62, high_kick["damage"] - 6),
        cancel_window=[cd_start + 1, cd_start + 10],
        cancels=["special", "special_alt", "super", "climax"],
    )
    if key in ("ayu", "rafa"):
        moves["crouch_a"]["cancels"] = ["crouch_c", "special", "special_alt", "super", "climax"]
    moves["air_a"] = light | dict(
        name="空中·" + light["name"], stance="air", level="overhead",
        hitbox=[8, -63, light["hitbox"][2] + 4, 64], landing=5, cancels=[], cancel_window=[0, 0],
    )
    moves["air_c"] = heavy_base | dict(
        name="空中·" + heavy_base["name"], stance="air", level="overhead",
        hitbox=[12, -48, heavy_base["hitbox"][2] + 5, 81], landing=8 if speed > 330 else 11,
        cancels=[], cancel_window=[0, 0],
    )

    first, second, super_name, super_overrides = SPECIALS[key]
    for command, (name, s, a, r, d, box, options) in zip(("special", "special_alt"), (first, second)):
        extra = dict(options)
        if command == "special" and extra.get("kind", "strike") == "strike" and "wave" not in extra:
            extra.setdefault("cancel_window", [s + 1, s + a + 6])
            extra.setdefault("cancels", ["super", "climax"])
        moves[command] = move(s, a, r, d, box, name=name, ground_only=True, **extra)

    base_super = next(
        (m for m in (moves["special"], moves["special_alt"]) if m["kind"] == "command_throw"),
        moves["special"],
    )
    super_clean = {k: v for k, v in base_super.items() if k not in ("wave", "wave_style", "spin", "launch", "self_lift", "knockdown", "guard_window", "flurry_repeats", "lock_close", "vfx")}
    moves["super"] = super_clean | dict(
        name=super_name,
        hitstop=13, hitstun=31, cost=1000, cancel_window=[0, 0], cancels=[], ground_only=True,
    ) | super_overrides

    throws = key in ("ren", "dae", "amadou", "olga")
    reach = 74 if throws else 59
    moves["throw"] = move(
        3, 2, 27, 139 if throws else 108, [0, -80, reach, 80],
        name=throw_name, kind="throw", level="throw", hitstun=32, blockstun=0, push=2400,
    )
    return apply_signature_kit(key, dict(
        id=key, name=key.upper(), role=role, style=style, weapon=gear,
        strength=strength, weakness=weakness,
        health=hp, speed=speed, jump=jump, width=44 if throws else 37, height=88,
        throw_range=reach, ai_distance=distance * 100, ai_profile=profile, moves=moves,
    ))

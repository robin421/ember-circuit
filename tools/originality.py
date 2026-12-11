"""Originality guard for EMBER CIRCUIT.

All fighters, moves, lines and effects must be original. v1.x borrowed move
names, quotes and internal effect ids from existing fighting games; v2 renamed
them. This script keeps it that way:

  python3 tools/originality.py --check     fail if any banned term is tracked
  python3 tools/originality.py --migrate   one-time rename of legacy effect ids

Run from any directory. Only git-tracked text files are scanned.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Legacy internal effect / projectile ids (romanized move names) -> original ids.
IDENTIFIER_RENAMES = {
    "buster_wolf": "harbor_cannon",
    "power_geyser": "furnace_pillar",
    "power_dunk": "furnace_uppercut",
    "orochinagi_charge": "flame_wall_charge",
    "orochinagi": "flame_wall",
    "yaotome_dash": "claw_dash",
    "yaotome_slash": "claw_frenzy",
    "yaotome_pillar": "violet_pillar",
    "tatsumaki": "whirlwind_kick",
    "genei_kick": "flurry_kicks",
    "hienzan": "crescent_launch",
    "phoenix_kick": "sky_kicks",
    "oniyaki": "flame_uppercut",
    "mushiki": "flame_column",
    "raijinken": "volt_orb",
    "raikoken": "volt_storm",
    "shinobi_bee": "flame_dash",
    "moon_slasher": "spin_blade",
    "v_slasher": "cross_dive",
    "revolver_spark": "volt_thrust",
    "genocide_cutter": "shadow_flip",
    "jirai_quake": "ground_quake",
    "galactica_phantom": "megaton_punch",
    "vulcan_punch": "drum_jabs",
    "screw_upper": "cyclone_upper",
    "heat_drive": "sand_dash",
    "thunder_carnival": "storm_suplex",
    "crystal_phoenix": "star_dive",
    "kaiser": "dark_tide",
    "haoh_orb": "wave_orb",
    "haoh": "wave_cannon",
    "venom": "kick_blade",
    "flame_fan": "fire_ribbon",
}
AUDIO_RENAMES = {
    "genei-flurry": "flurry-rush",
    "orochinagi-pulse": "flame-pulse",
}

# Names of characters and moves from existing games. Plain words such as
# 龙卷风 (tornado) or 背负投 (a real judo technique) are fine; the
# specific borrowed terms below are not.
BANNED = [
    # Franchise / series names
    r"\bKOF\b", r"拳皇", r"街霸", r"街头霸王", r"King of Fighters", r"Street Fighter", r"NeoGeo", r"CPS2", r"SNK", r"Capcom",
    r"Super Combo",
    # Characters (Chinese)
    r"草薙", r"八神", r"特瑞", r"拉尔夫", r"克拉克", r"卢卡尔", r"东丈", r"金家藩", r"不知火", r"坂崎",
    r"红丸", r"陈国汉", r"千鹤", r"罗伯特", r"马克西马", r"夏尔美", r"雅典娜", r"狮鹫", r"七枷社", r"莉安娜",
    r"神乐", r"南镇", r"大门型", r"比利型", r"琼型", r"玛丽型", r"山崎龙二", r"伊丽莎白",
    # Characters (latin)
    r"\bTerry\b", r"\bKyo\b", r"\bIori\b", r"\bRalf\b", r"\bRugal\b", r"\bBenimaru\b", r"\bLeona\b",
    r"\bChizuru\b", r"\bAthena\b", r"\bDaimon\b", r"\bYamazaki\b", r"\bShermie\b", r"\bMaxima\b", r"\bGriffon\b",
    # Moves (Chinese / Japanese)
    r"大蛇薙", r"八稚女", r"鬼烧", r"鬼焼", r"荒咬", r"九伤", r"七濑", r"龙卷旋风", r"竜巻", r"旋風脚", r"幻影脚",
    r"百裂脚", r"飞燕", r"飛燕", r"霸王翔吼", r"虎煌", r"天丛云", r"葵花", r"屑风", r"天地返", r"地狱极乐",
    r"雷光拳", r"雷韧", r"真空片手", r"机炮", r"银河幻影", r"毒蛇", r"三重怒涛", r"猛狼", r"破城炮", r"狂蛇",
    r"死神圆月", r"霸王裂空", r"霸王小波", r"暗黑断头", r"死亡龙卷", r"暴风龙卷", r"花蝶", r"龙炎舞", r"忍蜂",
    r"乌鸦咬", r"黑影闪", r"三节棍", r"超火炎旋风", r"荒雷", r"闪光水晶", r"圣银封印", r"零技", r"上帝之压",
    r"新月斩", r"新月旋光", r"V字", r"螺旋爆裂", r"震岳", r"奈落", r"冥火", r"暗拂", r"琴月", r"居合蹴", r"雀落",
    r"垂直箭", r"里百八式", r"禁式", r"百式", r"七十五式", r"一刹", r"大蛇", r"波动拳", r"升龙拳",
    r"波罗的海光柱", r"八酒", r"九头龙", r"赤红热动", r"链星", r"人体大回转", r"陷阱射击", r"拉尔夫飞踢",
    # Legacy romanized ids
    *[rf"\b{re.escape(old)}\b" for old in IDENTIFIER_RENAMES],
    *[re.escape(old) for old in AUDIO_RENAMES],
    r"KOF_POSE", r"kof-", r"_kof_", r"yaotome", r"orochinagi", r"tatsumaki", r"genei", r"raijin",
]

# Files deleted later in the v2 overhaul (legacy sprite baker); never add to this list.
TRANSITIONAL_ALLOW = {
    "tools/pixel_figure.py", "tools/fighter_poses.py", "tools/style_poses.py",
    "tools/generate_portraits.py", "tools/preview_sheet.py",
    "tools/originality.py",
}
TEXT_SUFFIXES = (".gd", ".py", ".md", ".json", ".sh", ".tscn", ".godot", ".txt", ".cfg")


def tracked_text_files():
    out = subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True)
    for rel in out.splitlines():
        if rel.endswith(TEXT_SUFFIXES) and (ROOT / rel).is_file():
            yield rel


def check() -> int:
    patterns = [re.compile(p) for p in BANNED]
    problems = []
    for rel in tracked_text_files():
        if rel in TRANSITIONAL_ALLOW:
            continue
        text = (ROOT / rel).read_text(encoding="utf-8", errors="replace")
        for number, line in enumerate(text.splitlines(), 1):
            for pattern in patterns:
                if pattern.search(line):
                    problems.append(f"{rel}:{number}: '{pattern.pattern}' in: {line.strip()[:120]}")
    for problem in problems:
        print(problem)
    print(f"ORIGINALITY_QA problems={len(problems)}")
    return 1 if problems else 0


def migrate() -> None:
    targets = [
        "tools/create_data.py", "tools/roster_expansion.py", "tools/roster_lore.py", "tools/weapon_audio.py",
        "ui/main.gd", "ui/fighter_art.gd", "ui/combat_fx.gd", "ui/front_end.gd",
    ]
    for rel in targets:
        path = ROOT / rel
        text = path.read_text(encoding="utf-8")
        for old, new in AUDIO_RENAMES.items():
            text = text.replace(old, new)
        for old, new in IDENTIFIER_RENAMES.items():
            text = re.sub(rf"\b{re.escape(old)}\b", new, text)
        path.write_text(text, encoding="utf-8")
        print("migrated", rel)


if __name__ == "__main__":
    if "--migrate" in sys.argv:
        migrate()
    sys.exit(check() if "--check" in sys.argv else 0)

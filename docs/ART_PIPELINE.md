# 美术资产流程

## 原则
- 所有角色、服装、动作与特效必须原创，不参考、不临摹现有游戏的角色造型或招式画面。
- 动画进度只读取权威 `state` / `move_frame`，禁止用动画回调触发伤害。
- 图像生成工具产出的素材（背景、头像）必须保存提示词到 `assets/source/`，并经人工检查后才能入库。

## 当前（v1 遗留，v2 M5 替换）
- 角色图集：`tools/pixel_figure.py` 读取 `tools/fighter_poses.py`、`tools/style_poses.py` 的骨架姿势，程序化栅格化为 `assets/<id>.png` + `assets/<id>.json`（每格 280×264、12 列、333 格、66 个动作片段），自带越格、蹲姿高度、剪影唯一性等自检。
- 头像：`assets/portraits.png`（4 张图像生成头像）、`assets/roster_portraits.png`（`tools/generate_portraits.py` 程序化）与 `assets/boss_portrait.png`。
- 背景：`assets/harbor-night.png`，提示词见 `assets/source/harbor-night.md`。
- 已知问题：单采样栅格无抗锯齿、只有外轮廓、收招只有一帧、像素密度与插画背景不符、启动时加载全部 21 张图集。

## v2 目标（M5 高清赛璐璐烘焙器）
- 2× 显示分辨率、3× 超采样抗锯齿；外描边加部件 / 深度交界的内轮廓线；每种材质 3 阶赛璐璐明暗，暗部偏冷色；运行时按擂台光色上边缘光。
- 格斗游戏比例：更大的拳、脚与头部；每招都有预备、伸展、拖影、接触、过冲与至少 3 帧真实收招。
- 裁边打包的多页图集（单页 ≤ 4096²），JSON schema 2 记录每帧区域、锚点与打击点；对局只加载双方图集。
- 自检新增“判定与画面一致”：首个有效帧的打击点必须落在判定框内。

## 重烘焙命令
```sh
PYTHONDONTWRITEBYTECODE=1 python3 tools/weapon_audio.py            # 音效（确定性）
PYTHONDONTWRITEBYTECODE=1 python3 tools/arcade_voice_sfx.py announcer   # 播音员口令（macOS say）
PYTHONDONTWRITEBYTECODE=1 python3 tools/arcade_voice_sfx.py --tighten vo-   # 战吼压缩到时长预算
```
`tools/generate_art.py` 是 v0.1 占位脚本，会覆盖现有素材，不要运行。

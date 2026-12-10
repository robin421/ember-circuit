# QA 验证记录

## v1.3 拳皇全员原型、Y 投 H 波、拉距、复盘、故事、最终 Boss 与彩蛋乱斗

- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check`：全 21 份角色 JSON（20 人 + Boss `ember`，每人 39 招 + 国家梗故事文案）与 `assets/lore_rivals.json` 一致性通过。
- `tools/pixel_figure.py` 与 `tools/generate_portraits.py`：重烘 20 × 333 + Boss 333 = **6,993 格**（3360×7392）与 `assets/boss_portrait.png`（240×240），一次性自检通过：`IDLE_DISTINCTNESS max_iou=0.774 (atlas vs ren) height_spread=1.302`、`ALL 20 FIGHTERS BAKED AND PASSED SELF-CHECK`。
- `sh tools/test.sh` 全部 **8 组测试套件 0 失败通过**（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准 294,447 μs。
  - `test_fighter_art.gd`：`fighters=20 failures=0`（新增 `ranged`/`special_3`/`sig_throw`/`taunt`/`backdash` 全部验证）。
  - `test_weapon_tutorial.gd`：`failures=0`（新增 P1 `Y/H/T`、P2 `KP_3/6/0` 锁存与旧 8 键配置自动迁移至 11 键）。
  - `test_roll_stances.gd`：`failures=0`。
  - `test_styles.gd`：`failures=0`（覆盖 20 人 `Y` 招牌投段数/伤害/换边/远距投空/7f 拆投/中途快照恢复、20 人 `H` 远程招、ATLAS 低段地裂蹲防、20 人 `↓↙←+拳` 第三必杀、NOX 消波、AMADOU 换边、BIANCA 镜反、挑衅扣气与打断、`←←` 后撤、×1.6 防御推开、版边反推）。
  - `test_boss.gd`：`failures=0`（Boss 1400 HP、半血二阶段觉醒、二阶段 1 次霸体不打断出招、快照确定性、Boss vs 全 20 人 20/20 全部终结）。
  - `test_chaos_easter.gd`：`failures=0`（确定性非零种子与中途快照一致、5 种擂台异变、4 种天降空投、重击拼招 `CLASH!`、对波与大招波碾压 `WAVE CLASH!`、暴击 `CRITICAL!`、`MatchReview` 统计与前 3 条建议、6 对宿敌/镜像/Boss 对白表）。
  - `test_roster.gd`：`matches=400 failures=0 max_combo=12`。
- `sh tools/run.sh -- --smoke` 全部标记通过（`TUTORIAL_WINDOW_OK` / `MENU_FLOW_OK` / `FOUR_ROSTER_FLOW_OK` / `REPLAY_FILE_OK inputs=240` / `WINDOW_SMOKE_OK tick=240` / `ROUND_ART_OK` / `SUPER_ART_OK`），已人工逐张核验 `builds/v6-select-720.png`、`builds/v6-kofi-toss-720.png`、`builds/v6-ren-roll-720.png`、`builds/v6-dae-swing-720.png`、`builds/v6-mateo-ride-720.png`、`builds/v6-cinder-ranged-720.png`、`builds/v6-backdash-720.png`、`builds/v6-boss-phase2-720.png`、`builds/v6-rival-drop-720.png`、`builds/v6-result-720.png`、`assets/boss_portrait.png`（实测发现并即时修复了选角页背景霓虹牌遮挡、大招波纵向碰撞高度、以及 MATEO 骑头时对手站姿三处细节）。

## v1.2 二十人差异化、全员徒手与真实能量

- `tools/pixel_figure.py` 重烘 20 × 300 = 6,000 格：首次自检拦截 REN 待机过低（蹲姿比例超限）与 CINDER/KOFI 剪影重叠 0.808，各调整一次后通过：`IDLE_DISTINCTNESS max_iou=0.774 height_spread=1.302`、`ALL 20 FIGHTERS BAKED AND PASSED SELF-CHECK`。
- `create_data.py --check` 通过；角色 JSON 中已无斧、盾、锤、钩、剑、棍、杖字样。
- `sh tools/test.sh`：`RESULT 36/36`，`FIGHTER_ART_QA`、`WEAPON_TUTORIAL_QA`、`ROLL_STANCES_QA`、`STYLE_QA`（含新能量用例）均 `failures=0`，`ROSTER_QA matches=400 failures=0 max_combo=16`。
- `sh tools/run.sh -- --smoke` 全部标记通过；人工核验 `builds/v12-roster-idle.png`、`builds/v12-roster-faces.png`、`builds/v12-roster-win.png`、`builds/v12-roster-intro.png`、`builds/v5-select-720.png`、`builds/v5-style-bianca-720.png`：画面无任何武器，UI 显示徒手流派名与 `O(1格)/P(2格)/L(2格)`、`F11 无限气`。

## v1.1 全 20 角色拳皇全流派技能复刻、KOF XIII 级精修立绘与 6 大动作体系

- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check` 校验 20 份角色 JSON（全 20 人拳皇技能体系、9 种 `wave_style` 与 30 套必杀 `vfx`）100% 一致。
- `tools/pixel_figure.py` 重烘焙全部 20 × 291 = **5,820 格** 5 阶赛璐璐 + Rim Light 立绘与 6 大独立动作体系；视觉初检捕获并即时修复 `ayu` 蹲防高度超限 1px 与 `kofi`/`suri` 短裤分支漏画小腿两处问题，二次复烘全 20 人 `ISSUES: []`。
- `sh tools/test.sh` 全部 6 组自动化测试一次性通过（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准 217,363 μs。
  - `test_fighter_art.gd`：`fighters=20 failures=0`（5,820 格零越格、400 握点签名唯一、20 独立站姿、全员深蹲/蹲防硬断言全过）。
  - `test_weapon_tutorial.gd`、`test_roll_stances.gd`、`test_styles.gd`：全部 `failures=0`。
  - `test_roster.gd`：`matches=400 failures=0 max_combo=11`。
- macOS OpenGL 真窗口冒烟 `sh tools/run.sh -- --smoke` 退出码 0（全标记通过，覆盖 **24 项实机展示**），并生成 20 角色高清总览拼图 `builds/v11-roster-showcase.png`，已人工逐张复检 `builds/v11-roster-showcase.png`、`builds/v5-kof-geyser-720.png`、`builds/v5-kof-raikoken-720.png`、`builds/v5-kof-clone-720.png`、`builds/v5-kof-tornado-720.png`、`builds/v5-wave-720.png`、`builds/v5-select-720.png`，确认全 20 人造型清晰辨识、四肢完整、拳皇特写特效零遮挡。

## v1.0 经典街机配音、3.5～4 秒多段超长必杀与零遮挡战场

- `tools/weapon_audio.py` 烘焙 **78 条三层物理音效**（含 `hit.wav` / `block.wav` 升级）；`python3 tools/arcade_voice_sfx.py` 烘焙 **71 条 `edge-tts` 真声街机语音**（`edge-tts=71, say-fallback=0`，零降级通过 `22050Hz` Mono PCM 校验）。
- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check` 校验 20 份角色 JSON（每人 35 招含 `flurry_repeats` 多段配置）全部一致。
- `sh tools/test.sh` 全量通过（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准 211,420 μs。
  - `test_fighter_art.gd`、`test_weapon_tutorial.gd`、`test_roll_stances.gd`：`failures=0`。
  - `test_styles.gd`：验证 1 格多段超必杀（≥3 连）、2 格 7 连满能奥义（≥6 连 ≥330 伤）、`O` 12 连龙卷幻影破（`≥8` 连击且持续 `≥110` 逻辑 tick）、`P` 多波大蛇薙火墙（远距 ≥3 波命中 ≥240 伤）、`L` 8 爪狂撕 + 3 波紫炎雷柱（≥9 连 ≥340 伤）及 `flurry_left` 快照恢复 100% 一致性，全部 `failures=0`。
  - `test_roster.gd`：400 场确定性 AI 全配对回归 `matches=400 failures=0 max_combo=11`。
- macOS OpenGL 真窗口冒烟 `sh tools/run.sh -- --smoke` 退出码 0（全标记通过），已人工逐张核验 `builds/v5-orochinagi-720.png`、`builds/v5-yaotome-720.png`、`builds/v5-tatsumaki-genei-720.png`、`builds/v5-super-720.png`、`builds/v5-climax-720.png`、`builds/v5-fight-720.png`，确认外侧血条下边角徽章不挡人物与招式、大招期间顶部训练栏自动隐藏、无中央挡脸大字。

## v0.9 疾步前前连招、O/P/L 三大金手指与零延迟反馈

- `PYTHONDONTWRITEBYTECODE=1 python3 tools/weapon_audio.py` 与 `tools/pixel_figure.py` 重烘焙 **73 条音效** 与全 20 × 291 = **5,820 格**图集并一次性自检通过（`ALL 20 FIGHTERS BAKED AND PASSED SELF-CHECK`）。
- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check` 校验 20 份角色 JSON（每人 **35 招**）全部一致。
- `sh tools/test.sh` 全量通过（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准 212,221 μs。
  - `test_fighter_art.gd`：20 名角色 5,820 格边界、足底对齐、深蹲/蹲防硬断言、35 招启动/生效/收招帧映射与 400 握点签名全过（`fighters=20 failures=0`）。
  - `test_weapon_tutorial.gd`：新增 `_check_latch_input()` 验证瞬按锁存与 P1 `O/P/L` / P2 `KP_7/8/9` 金手指开关，全过（`failures=0`）。
  - `test_roll_stances.gd`：`failures=0`。
  - `test_styles.gd`：新增 `_check_dash_rush_combos()`（验证 `→→+U` 荒咬 3 连击倒、`→→+J` 龙卷→罗伯特幻影脚→飞燕龙神劈、奔跑中出脚、`[2,6]+U` 快搓波动）与 `_check_opl_cheats()`（验证 `O` 4 段、`P` 大蛇薙远程火墙、`L` 八稚女 3 段及快照恢复 bit-exact 一致性），全过（`failures=0`）。
  - `test_roster.gd`：400 场确定性 AI 全配对回归 `matches=400 failures=0 max_combo=7`。
- macOS OpenGL 真窗口冒烟 `sh tools/run.sh -- --smoke` 退出码 0（全标记通过），已人工核验 `builds/v5-orochinagi-914.png`、`builds/v5-yaotome-914.png`、`builds/v5-tatsumaki-genei-914.png`、`builds/v5-super-914.png`、`builds/v5-select-720.png`，确认直出 960×540 根视口无黑边、大蛇薙四层火墙/八稚女紫炎雷柱/罗伯特四腿幻影脚清晰饱满且 HUD 与选角卡片无遮挡。

## v0.8 街霸 × 拳皇级动作、五大元素全周期特效与动态镜头演出

- `PYTHONDONTWRITEBYTECODE=1 python3 tools/pixel_figure.py` 重烘焙全部 20 × 229 = **4,580 格**（含空翻/升龙/抱摔仰角与烘焙像素 Smear / 百裂幻影拳脚）并一次性通过自检（`ALL 20 FIGHTERS BAKED AND PASSED SELF-CHECK`）。
- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check && sh tools/test.sh` 全量通过（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准 188,613 μs。
  - `test_fighter_art.gd`：20 名角色 4,580 格边界、足底对齐、深蹲 `<=72%` / 蹲防 `<=74%` 硬断言、400 握点签名与选角全过（`fighters=20 failures=0`）。
  - `test_weapon_tutorial.gd`、`test_roll_stances.gd`、`test_styles.gd`（含 20 角色 4 拍连招、双档大招、蹲轻腿与扫堂重腿击倒）均 `failures=0`。
  - `test_roster.gd`：400 场确定性 AI 全配对回归 `matches=400 failures=0 max_combo=10`。
- macOS OpenGL 真窗口冒烟 `sh tools/run.sh -- --smoke` 退出码 0（全标记通过），已人工核验 `builds/v5-climax-720.png`、`builds/v5-super-720.png`、`builds/v5-combo-ender-720.png`、`builds/v5-launcher-720.png`、`builds/v5-wave-720.png`、`builds/v5-heavy-kick-720.png`、`builds/v5-fight-720.png` 及 Smear/空翻特写拼图，确认动态推拉镜头无黑边、逆变换特写横幅不裁切、五大元素特效与六重残影/烟尘/速度线显示饱满清晰。

## v0.7 专属连招、双档能量大招与高清精修动作特效

- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check` 校验 20 份角色 JSON（每人 20 招，含 `crouch_b` 蹲轻腿与 `crouch_d` 扫堂重腿）与数据生成器完全一致。
- `sh tools/test.sh` 全量通过（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准 189,079 μs（约 189 ms）。
  - `test_fighter_art.gd`：20 名角色共 **4,580 格**（每人 229 格）高清图集全部通过边界、足底对齐、全 20 角色深蹲高度硬断言（`crouch <= 72%` / `low_block <= 74%`，实测 62%–70%）、20 个独立站姿剪影、400 个独立接触握点签名、20 宫格头像非空检查，以及 5 列二维选角和按 C 返选断言（`fighters=20 failures=0`）。
  - `test_weapon_tutorial.gd`：十一节教程全通关、`J/K` 轻腿/重腿标签校验、UIJK/WASD 采样及改键迁移通过（`failures=0`）。
  - `test_roll_stances.gd`：翻滚换边与蹲/跳姿态拳回归通过（`failures=0`）。
  - `test_styles.gd`：20 角色 20 招 Schema 检查、`S+J` 蹲轻腿 / `S+K` 扫堂重腿击倒回归、全阵容 20 名角色真实按键 4 拍专属连招回归（全部触发 `combo_ender` 且 `max_combo >= 4`）、双档大招回归（1 格 `I+K` 超必杀 → `super_2`、2 格 `I+K` 满能奥义 → `climax_2` → `climax_3` ≥ 330 伤害、被防止步首段、`236236+K` 经典搓招满能奥义）及全部原有流派测试通过（`failures=0`）。
  - `test_roster.gd`：20 × 20 = 400 场全有序配对确定性 AI 对战覆盖三档难度，全部终结、0 不变量/快照续跑错误、全部 400 招正整数帧数且 `cancels`/`chain_map`/`auto_chain` 取消图无环（`matches=400 failures=0 max_combo=10`）。
- macOS OpenGL 真窗口冒烟 `sh tools/run.sh -- --smoke` 退出码 0（标记 `TUTORIAL_WINDOW_OK`、`MENU_FLOW_OK`、`FOUR_ROSTER_FLOW_OK`、`REPLAY_FILE_OK inputs=240`、`WINDOW_SMOKE_OK tick=240`、`ROUND_ART_OK winner=1`、`SUPER_ART_OK`），已人工逐张核验正前主光高清五官特写拼图及 `builds/v5-tutorial-720.png`、`builds/v5-heavy-kick-720.png`、`builds/v5-crouch-sweep-720.png`、`builds/v5-fight-720.png` 等 960×540 高清实机截图。

## v0.6 二十名斗士扩展与全流程完善

- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check` 校验 20 份角色 JSON 与数据生成器完全一致。
- `sh tools/test.sh` 全量通过（退出码 0）：
  - `test_combat.gd`：36/36 核心断言通过，10,000 tick 基准约 181 ms。
  - `test_fighter_art.gd`：20 名角色共 3,580 格动作全部通过边界、足底对齐、20 个独立站姿剪影、240 个独立接触握点签名、20 宫格头像非空检查，以及 5 列二维选角和按 C 返选断言（`fighters=20 failures=0`）。
  - `test_weapon_tutorial.gd`：十一节教程全通关、UIJK/WASD 采样及改键迁移通过（`failures=0`）。
  - `test_roll_stances.gd`：翻滚换边与蹲/跳姿态拳回归通过（`failures=0`）。
  - `test_styles.gd`：20 角色完整字段与 12 招 Schema 检查，以及原 4 角色与新增流派（AKIRA/TARIQ 气浪、KOFI 护架、OLGA 低段击倒与指令投、MATEO 起跳上段、RAFA 轻攻击连锁、BIANCA 长剑远距）全部通过（`failures=0`）。
  - `test_roster.gd`：20 × 20 = 400 场全有序配对确定性 AI 对战覆盖三档难度，全部终结、0 不变量/快照续跑错误、全部 240 招正整数帧数且取消图无环（`matches=400 failures=0 max_combo=3`）。
- macOS OpenGL 真窗口冒烟 `sh tools/run.sh -- --smoke` 退出码 0，验证教学、20 人二维选角、240 tick 录像回放、双人计分结算及 BIANCA 击剑、TARIQ 杖风气浪等展示，已人工核验 `builds/v5-select-720.png`、`builds/v5-fight-720.png`、`builds/v5-style-bianca-720.png`、`builds/v5-tariq-wave-720.png`、`builds/v5-result-720.png`。

## v0.5 战斗流派

- 四人共 48 套攻击动画的命中姿势逐项比对，与战斗帧分段相符。
- Headless 验证冲肩挡中段且低段可破、VALE 蹲轻转蹲重、ATLAS 击倒及格挡对照、NOX 刃尖量距和贴身盲区。36 项核心断言、十一节教程和四人全配对 48 场 AI 对战通过。
- macOS 窗口以相同的重拳输入展示四种动作，并覆盖选角和回放。截图在 `builds/v5-style-*-720.png`。

## v0.4 翻滚换边与姿态拳

- Headless 检查先后按下轻拳和轻手、左右镜像换边、后滚距离、墙边位置、恢复朝向及翻滚中的快照续跑。
- 检查四名角色共 716 格动作、蹲轻拳受击轮廓、蹲重拳破站防、两种跳拳破蹲防，以及落地取消空中判定和重拳收招。
- 十一节教程与 48 场全配对 AI 对战通过。macOS 720p 窗口验证翻滚、蹲重拳、跳重拳及 240 tick 录像回放，截图为 `builds/v4-*.png`。

## UIJK 键位与进阶教程

- Headless 验证 UIJK 和 WASD 的物理键事件采样、新旧控制配置迁移以及取消改键。
- 九节教程使用同一战斗核心自动通关，包含四种攻击、命中确认、拆投和实战。直接释放必杀不算作连段。
- macOS 窗口验收实时按键栏、九节教学和对战回放。

## v0.3 武器、教程与画面

- `sh tools/test.sh` 执行 36 项核心断言、四套图集的 656 格检查，以及武器与教程回归。教程通过真实方向和攻击输入逐课完成，覆盖换边、已改键提示、跳过、重练和转入街机选角。
- 武器回归检查盾反与低段克制、滑斩被挡后可反击、指令投可跳开及长柄钩刃的近身空档。升炉斧挑空，旋斩每次出手只命中一次，刃波命中或到达最大距离时消失，飞行中的快照恢复可继续确定性步进。
- `python3 tools/create_data.py --check` 验证四份角色数据和生成器一致。`sh tools/run.sh --headless --script res://tests/test_roster.gd` 的 48 场全配对 AI 对战均终结。
- macOS 图形窗口在 1280×720 与 1920×1080 验证六节教学进入街机、本地选角、240 tick 回放、KO 结算及新招式。截图文件名为 `builds/v3-<画面>-<高度>.png`。验收使用脚本走流程，平衡仍待真人对战积累。

## 角色造型与动作重制

- Headless 检查四套图集共 624 格的可见像素、格边界与对齐。检查四名角色站姿的透明轮廓各不相同，并覆盖地面、空中招式的三个时段，以及蹲防、被投、起身、落地和结果姿势。
- 本地双人选角使用四个肖像象限。用实战步进触发跳跃落地和超时，确认落地动画结束后恢复站姿、结算动画在战斗计时停止后继续播放。
- 窗口冒烟在正常战斗规则下运行至结算，并额外保存 `builds/smoke-result.png`。

## 四角色表现与选角

- `sh tools/test.sh` 导入素材后执行 36 项战斗核心断言，并检查四张图集的尺寸、有效像素和逐帧足底锚点。逐帧覆盖四人全部招式的启动、生效和收招范围。
- Headless 选角覆盖 P1 锁定、P2 出招表、Esc 分步返回以及 ATLAS 对 NOX 开局。
- macOS OpenGL 窗口执行相同的双人选角路径，输出 `FOUR_ROSTER_FLOW_OK`，自动对战 240 tick 并从独立测试文件恢复相同的战斗快照。截图分别保存在 `builds/smoke-select.png` 和 `builds/smoke-fight.png`。

## v0.2 增量验收（开发中）
- 核心回归 36/36：小跳/大跳、跑步、回避恢复、爆气、Hitstop 缓冲、投/拆/受身、指令投、训练资源/回血/序列化、同帧互投。
- tests/test_roster.gd 执行四角色全配对 × 三难度 = 48 场 AI 对战；每场至胜负，最长上限9000 tick。全部终结、0 invariant/快照续跑错误。
- 所有对局抽样检查边界、HP/资源范围、JSON 快照续跑。观察最大连击3；最长连续控制受限116 tick。取消图无环。此检测不证明所有人工输入路径不存在无限连。
- P1 非镜像9场：CINDER胜3、VALE胜2、ATLAS胜3、NOX胜5。受 AI 策略和位置偏差影响，只作平衡线索，不宣称竞技平衡。NOX 牵制强，VALE 现 AI 转换不足。
- 真窗口新增 FOUR_ROSTER_FLOW_OK，ATLAS/NOX 对战及录制文件重放通过。表现层火花和提示独立，不影响回放。
- 真手柄、按键设置全流程、玩家主观手感、正式角色资产仍未验收。

## 环境
2026-12-09，macOS / Apple M2 Pro，Godot 4.4.1.stable.official.49a5bc7b6，Compatibility/OpenGL 4.1 Metal。所有测试实际执行，不是仅做静态审查。

## Headless
命令：`sh tools/test.sh`。退出码 0，20/20 通过。覆盖：
1. 舞台边界
2. Startup 不产生命中
3. 首个 Active 帧伤害
4. Hitstop 冻结动作/位置
5. 每招不重复命中
6. 后方向防中段
7. 低段破站防
8. 蹲防低段
9. 同帧互中
10. 跳跃落地
11. 236 指令技
12. 236236 超必杀与能量扣除
13. 命中确认与 Hitstop 期间缓冲取消
14. 硬直结束缓冲出招
15. 换边朝向
16. Pushbox 防穿越
17. 输入重放确定性
18. JSON 快照恢复续跑一致
19. KO 胜者
20. 超时平局

10,000 tick 基准 114,169 μs，约 11.4 μs/tick，仅为本机无渲染核心吞吐，不能代表整机帧耗或输入延迟。

## 真窗口运行
命令：`sh tools/run.sh -- --smoke`，未启用 --headless。
- 真正创建 Godot 窗口并由 Apple M2 Pro OpenGL 渲染。
- 注入 InputEventKey 执行菜单→选角→对战，打印 MENU_FLOW_OK。
- 双方确定性 AI 自动操作 240 ticks。
- 第 180 tick 保存 builds/runtime.png，已人工读取检查：角色、场景、HP、能量、HUD 可见。
- 保存真实录制文件→加载→逐 tick 重放→全状态相等，打印 REPLAY_FILE_OK inputs=240。
- 打印 WINDOW_SMOKE_OK tick=240，进程退出码 0。
- 这不是 OS 级键盘自动化，也不是真人双人手感验收。没有声称窗口测试已验证所有键位或声音听感。

## 已修复问题
JSON parse 统一把数值解析为浮点数，导致恢复后状态序列化与整数算术不同；restore 递归规范化整数后回归通过。
回放文件打开失败曾可能产生空对象访问；已判空，并为宿主不可写用户目录提供工程目录回退。

## 环境限制
宿主不允许创建 ~/Library/Application Support/EmberCircuit，Godot 会记录用户目录及 shader cache 创建错误。显式指定项目内日志避免引擎默认轮转日志崩溃；回放使用 builds 路径回退。没有修改系统权限或规避权限机制。错误属于宿主目录限制，尚未消除，不宣称日志零错误。

## 未验收
Windows 实机/导出、签名分发、不同帧率的真人输入延迟、音频主观听感、全套 UI OS 键盘操作、多人键盘冲突、长时稳定性、完整平衡性、跨平台 bit-exact。专业格斗手感仍需真人迭代。

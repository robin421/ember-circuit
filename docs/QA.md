# QA 验证记录

## 如何验证
| 步骤 | 命令 | 通过标准 |
|---|---|---|
| 角色数据 | `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check` | 退出码 0（21 份 JSON 与生成器一致） |
| 角色图集同步 | `PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py --sync-check` | `CEL_SYNC fighters=21 problems=0`（图集片段、帧数、阶段与 `poses.py` 一致） |
| 角色重烘焙 | `PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py` | `CEL_BAKE fighters=21 issues=0`（全部烘焙自检通过） |
| 原创性 | `PYTHONDONTWRITEBYTECODE=1 python3 tools/originality.py --check` | `ORIGINALITY_QA problems=0` |
| Headless 全量 | `sh tools/test.sh` | 每组打印各自标记并以 `ALL_SUITES_OK` 结束；任何组非零退出、超时（默认 900 秒，`TEST_TIMEOUT` 可调）、`SCRIPT ERROR` 或缺少标记都会立即失败 |
| 真窗口冒烟 | `sh tools/run.sh -- --smoke` | 打印 `TUTORIAL_WINDOW_OK`、`MENU_FLOW_OK`、`FOUR_ROSTER_FLOW_OK`、`REPLAY_FILE_OK inputs=240`、`TEXTURE_MEM_OK mb=N`（≤ 400）、`WINDOW_SMOKE_OK tick=240`、`ROUND_ART_OK`、`SUPER_ART_OK`，截图写入 `builds/v8-*.png` |

各组标记：`RESULT n/n passed`（test_combat）、`FRAME_DATA_QA measured=N failures=0`、`MATCH_FLOW_QA failures=0`、`FIGHTER_ART_QA fighters=21 worst_match_mb=N failures=0`、`WEAPON_TUTORIAL_QA failures=0`、`PRESENTATION_QA failures=0`、`STAGE_QA stages=N failures=0`、`ROLL_STANCES_QA failures=0`、`STYLE_QA failures=0`、`BOSS_QA failures=0`、`ASSET_QA cues=N failures=0`、`AI_QA failures=0`、`ROSTER_QA matches=800 failures=0`。单组日志在 `builds/test-logs/`。

## v2.0-rc M8 文档收尾（2026-12-12）
- 只改文档（README、GDD、ARCHITECTURE、ROADMAP、TASKS、CHANGELOG、QA、CLAUDE_HANDOFF），不涉及代码。
- 收尾时重跑 `sh tools/test.sh`：14 组全部通过，结果与 M7 相同（`STAGE_QA stages=3 failures=0`、`ROSTER_QA matches=800 failures=0 p1=48%`）。

## v2.0-dev M7 擂台（2026-12-12）
- `sh tools/test.sh` 全部 14 组通过，用时约 2 分 40 秒：新增 `STAGE_QA stages=3 failures=0`；`ROSTER_QA matches=800 failures=0 p1=48% mean_ticks=3226 max_combo=11`、`FIGHTER_ART_QA fighters=21 worst_match_mb=108 failures=0`，其余各组与 M6 相同。
- 真窗口冒烟全部标记通过，`TEXTURE_MEM_OK mb=140`。人工查看 `v8-fight-720.png`（码头雨夜，雨在角色前；前景是地面线上的几段矮系缆墩，最多遮住脚底）、`v8-stage-snow_bridge-720.png`（冷色雪桥、粉色边缘光、飘雪）、`v8-stage-foundry-720.png` 与 `v8-boss-phase2-720.png`（熔炉暖红光、火星），前景都没有挡住角色和血条。
- 发现并修复一处问题：选角页的擂台名压在预览角色的脚上，已移到底部提示栏右侧。

## v2.0-dev M6 运行时画面（2026-12-12）
- 加粗描边后全量重烘焙：6198 帧，约 25 分钟，`CEL_BAKE fighters=21 issues=0`；`tools/vfx_baker.py` 生成 16 种特效（`VFX_BAKE effects=16`）。
- `sh tools/test.sh` 全部 13 组通过：新增 `PRESENTATION_QA failures=0`，内容包括特效库、招式特效配方覆盖、画面层不写战斗状态、HUD 拖尾、着色器与字体；训练帧差实测轻拳命中落在 +2~+4。`FIGHTER_ART_QA fighters=21 worst_match_mb=108 failures=0`（S3TC + mipmap）。其余各组与 M5 相同。
- 真窗口冒烟全部标记通过；`TEXTURE_MEM_OK mb=141`（M5 为 388）。逐张查看 30 张截图，确认了新 HUD、斜向切入横幅、精灵火花与飞行道具、暗转去饱和；发现并修复了选角页残留 HUD、切入卡片遮挡血条、火焰过曝三处问题。

## v2.0-dev M5 高清赛璐璐角色（2026-12-12）
- `tools/cel_baker/bake.py` 全量烘焙：6198 帧，约 11 分钟（9 进程）。输出 `CEL_BAKE fighters=21 issues=0`，自检包括判定一致、蹲姿高度、KO 躺平、描边覆盖率 1.00、无裁切和单人纹理 ≤ 165 MB；`IDLE_DISTINCTNESS max_iou=0.707`。
- `sh tools/test.sh` 全部通过：`CEL_SYNC fighters=21 problems=0`、`FIGHTER_ART_QA fighters=21 worst_match_mb=354 failures=0`；其余各组结果与 M4 相同（`ROSTER_QA matches=800 failures=0 p1=48%`）。
- 真窗口冒烟全部标记通过；`TEXTURE_MEM_OK mb=388`（NOX + ATLAS 常驻，旧版启动即加载全部 21 张图集）。逐张查看 30 张 `builds/v8-*.png`：角色描边清晰、无渗色，投技和大招姿势可读。特效仍是旧矢量绘制，M6 替换。

## v2.0-dev M4 AI 与平衡（2026-12-12）
- `sh tools/test.sh` 全部 12 组通过；`ROSTER_QA matches=800 failures=0 p1=48% mean_ticks=3226 max_combo=11`。
- 平衡验收（普通对普通、两条决策流）：P1 胜率 45–55%、每人胜率 35–65%（实测 37–61%）、平均每回合 1800–3600 tick（实测约 54 秒）、最长连段 ≤12 击且 ≤55% 生命、超必杀 0.6–1.5 次 / 回合；结果写入 `builds/roster_report.json`。
- `AI_QA failures=0`：普通难度挡下 68% 中段、对空率 易 0 / 普通 50 / 难 70、困难难度惩罚空扫 14/20、轻攻击命中后接续 43/43、困难对简单 40/40 胜、乱按轻拳对普通仅 1/30 胜。
- 冒烟全部标记通过。

## v2.0-dev M3 手感重做（2026-12-12）
- `sh tools/test.sh` 全部通过：`RESULT 60/60`、`FRAME_DATA_QA measured=310 failures=0`、`MATCH_FLOW_QA failures=0`、`ROSTER_QA matches=400 failures=0 max_combo=13`。
- 冒烟全部标记通过，截图改为 `builds/v8-*.png`；人工查看 `v8-fight-720.png`（镜头平移、雨在角色前）、`v8-climax-720.png`（满能奥义特写连段）。
- AI 平衡基线（M4 处理）：400 场中 P1 胜 149、P2 胜 251，平均每回合 1130 tick；投技型角色胜率偏低（DAE 11%），牵制型偏高（NOX 92%）。

## v2.0-dev M2 原创化（2026-12-12）
- 全部 126 个必杀 / 超必杀 / 奥义 / 投技名、21 份背景故事、6 组宿敌对白改为原创；内部特效 id 由 `tools/originality.py --migrate` 一次性改名。
- 播音员 12 条口令用 `say` 重新合成（新增 Round 2 / Final Round / Draw，`Circuit Break!` 取代旧口令）；战吼由 `--tighten` 压缩到时长预算内。
- `tools/weapon_audio.py` 改用 `zlib.crc32` 固定噪声种子，连续两次烘焙逐字节一致。
- 新增 `tests/test_assets.gd`：125 个可被请求的音效全部存在且能加载、没有孤立 WAV、时长在预算内。

## v2.0-dev M1 删减（2026-12-12）
- 删除金手指、自动连段、疾步自动三段、一键大招、爆气、挑衅、一键远程与整个乱斗模式；招牌投并入近身投。
- `sh tools/test.sh` 全部通过：`RESULT 37/37`、`ROSTER_QA matches=400 failures=0 max_combo=7`。
- 冒烟全部标记通过；人工查看 `builds/v7-kofi-toss-720.png`（近身投播放专属演出）、`builds/v7-result-720.png`（复盘统计为真实数据，修复了冒烟回放后统计为 0 的问题）。

## 人工截图检查清单
- 720p 下角色轮廓、HUD 文字清晰可读，没有被提示栏遮住的战斗区域。
- 出招、命中、防御、投技各有可分辨的姿势与反馈。
- 角色描边粗细一致、没有锯齿或图集渗色；拳脚落点与命中火花位置一致。
- HUD：血条拖尾、胜局菱形、能量格与连击数清晰；超必杀横幅颜色鲜明（暗转时不被去饱和），不遮挡血条。
- 边缘光方向与擂台光源一致（码头左暖右冷、熔炉整体暖红、雪桥冷色配粉色边缘光），受击闪白只持续数帧。
- 擂台前景只占边角，不挡角色和血条；雨、雪、火星在角色前方，闪电不刺眼。
- 选角页、结果页与暂停页的文字没有溢出或重叠。

## 环境
macOS / Apple M2 Pro，Godot 4.4.1.stable.official.49a5bc7b6，Compatibility / OpenGL。所有测试均实际执行。

## 历史
v0.1–v1.3 的逐版验收记录保存在 git 历史中（`c39a9e5` 及之前），其中提到的旧版系统与旧招式名已在 v2 移除。

## 未验收
Windows 实机/导出、真人双人与手柄全流程、不同帧率下的输入延迟、音频主观听感、长时稳定性、完整平衡性。专业格斗手感仍需真人迭代。

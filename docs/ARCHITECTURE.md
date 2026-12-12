# 技术架构 / 协议 v2

冻结协议的条文以 [AGENTS.md](../AGENTS.md) 为准，本文说明模块分工与数据流。

## 模块
| 层 | 文件 | 职责 |
|---|---|---|
| 权威核心 | `core/combat.gd` | 单回合对局：`Combat.new(ids, options)`、`step(inputs)`、碰撞、结算、事件；规则常量集中在文件顶部 |
| | `core/input_buffer.gd` | 按键上升沿、45 tick 方向历史、搓招与双键判定 |
| | `core/match_flow.gd` | 三局两胜包装：回合、胜局、能量跨回合保留、快照与连续录像 |
| 角色 | `characters/*.json` | 21 份角色数据，由 `tools/create_data.py`（含 `roster_expansion.py`、`roster_lore.py`、`supers.py`、`frame_data.py`）生成，禁止手改 |
| | `characters/ai.gd` | 纯函数 AI：读状态返回 `{x,y,buttons}`，“随机”取自状态哈希 |
| 表现 | `ui/main.gd` | 流程、输入采样、60Hz 驱动、录像存取、擂台选择 |
| | `ui/fight_view.gd` | 世界层绘制：擂台、影子、光环、斗士（`shaders/fighter.gdshader`）、特效、前景 |
| | `ui/stage.gd` | 读取 `stages/<id>.json`，绘制视差图层、光晕、天气与闪电，提供擂台光照与调色 |
| | `ui/fighter_art.gd` | 按需加载对局双方的 schema 2 图集，按阶段帧数取帧 |
| | `ui/vfx_library.gd`、`ui/combat_fx.gd` | 精灵特效与命中反馈，只消费 `events` |
| | `ui/fight_camera.gd` | 跟随、推近、震屏 |
| | `ui/hud.gd`、`ui/front_end.gd`、`ui/match_review.gd` | HUD、菜单 / 选角 / 出招表、复盘统计 |
| | `ui/tutorial.gd`、`ui/input_profile.gd`、`ui/audio_director.gd` | 教学课程、键位配置与迁移、音效调度 |
| | `ui/smoke_driver.gd` | `--smoke` 真窗口冒烟与展示截图 |
| 素材 | `assets/`、`stages/` | 由 `tools/cel_baker/`、`tools/vfx_baker.py`、`tools/stage_painter.py`、音频脚本生成 |
| 测试 | `tests/`、`tools/test.sh` | Headless 回归，每组打印 QA 标记 |

## 固定步进
`physics_ticks_per_second=60`，`ui/main.gd` 每次物理回调提交一次双方输入，绘制只读状态。核心没有 delta、SceneTree、Node、物理回调、随机数和墙钟；坐标与速度是 1/100 像素整数，世界宽 1280px，地面线 `FLOOR_Y`=420。渲染帧率不影响招式时序。

## 输入与状态
输入是两个 `{x, y, buttons}` 字典，x / y 取 -1 / 0 / 1（y=-1 跳跃），buttons 是 LP=1 / LK=2 / HP=4 / HK=8 的持有位，核心自行检测上升沿；其他键一律忽略。`state` 是纯 JSON 兼容的 Dictionary；`events` 每 tick 清空，供音效、特效、HUD 和教学消费。

## 步序
输入采样 → 打击停顿早退 → 计时 → 重力 / 硬直 → 出招与取消 → 移动 → 推挤 → 收集双方接触 → 统一结算 → 边界 → KO / 超时。招式帧从 1 开始，active 为 startup+1 .. startup+active；每次出招只命中同一目标一次；同帧互中先采集双方结果再统一结算；换向只在非攻击状态更新。

## 快照与录像
`snapshot()` 深拷贝全部权威状态（含输入缓冲），`restore()` 为新增字段补默认值、按 `LEGACY_*_KEYS` 丢弃旧字段，并把 JSON 浮点转回整数。录像格式为 `{version, flow, initial, inputs}`，`version` 必须等于 `Combat.REPLAY_VERSION`（当前 8）；`flow` 为真时 `initial` 是 MatchFlow 快照。F5 保存、F6 从基线重放。

## 表现层隔离
表现层只通过 `Combat.new` 的 options 和每 tick 的输入影响对局，从不写 `state`；`tests/test_presentation.gd` 检查画面层不改战斗状态。擂台只决定画面与光照，不影响判定和数值。

## 已知技术债
- 录像只校验顶层版本与结构，没有内容哈希；不承诺跨引擎版本或跨平台逐位一致（同引擎快照续跑已测一致）。
- 长时间打击停顿中输入缓冲可能过期。
- `ui/main.gd` 与 `core/combat.gd` 各约 950 行，后续可再拆分。

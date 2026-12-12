# 灰烬擂台 / EMBER CIRCUIT

## 执行与所有权
本轮遵照用户最后的 solo 指令，Director 顺序承担六个专业角色；不存在虚构并行 Agent。未来并行必须独立 Git Worktree，公共协议变更先由 Director 批准，再集成回归。

- Director：project.godot、scenes/、docs/、AGENTS.md 与集成。
- Combat：core/combat.gd。
- Character：characters/、core/input_buffer.gd。
- Art：assets/、tools/cel_baker/、tools/vfx_baker.py、tools/stage_painter.py 与其生成的 stages/*.json（禁止手改）；只读战斗状态。
- UI/UX：ui/；只提交输入，不写战斗状态。
- QA：tests/、docs/QA.md。

## 冻结协议 v2（2026-12 v2.0 起，替代 v1）
战斗为 RefCounted，无 SceneTree、物理回调、随机数或墙钟依赖；需要“随机”的表现或 AI 决策只能从状态哈希派生。
`Combat.new(ids, options)` 创建单回合对局，`step(inputs)` 每次推进一个 60Hz 逻辑 tick。
options 仅限：`training`、`refill_meter`、`initial_meter`、`initial_meter_p1`、`initial_meter_p2`、`spawn`；未知键忽略。
inputs 为两个字典：`{x:-1|0|1, y:-1|0|1, buttons:0..15}`，y=-1 跳跃；buttons 为持有的四键位 LP=1/LK=2/HP=4/HK=8，核心自行检测上升沿。输入中的其他键（v1 的 `cheat`/`macro`）一律忽略。
`state` 是纯 JSON 兼容 Dictionary；坐标单位为 1/100 像素整数。`snapshot()` 深拷贝，`restore(snapshot)` 恢复全部权威状态（含输入缓冲），新增字段必须在 `restore()` 补默认值，旧版字段由 `LEGACY_*_KEYS` 丢弃。
`events` 每 tick 清空，表现层消费但不可写入。
角色数据由 `tools/create_data.py` 生成（禁止手改 JSON），每招 startup/active/recovery/damage/hitstun/blockstun/hitstop/push/hitbox/cancel_window/cancels/cost/level；近身投带 `throw_script`。
招式帧从 1 开始，active 范围 startup+1 .. startup+active。
同时命中先采集双方结果后统一结算；每次出招只命中同一目标一次；换向在非攻击状态更新。
坐标世界宽 1280px（`STAGE_LEFT`..`STAGE_RIGHT`），地面线 `FLOOR_Y`=420；规则常量集中在 `core/combat.gd` 顶部，帧数区间与世界比例在 `tools/frame_data.py`。
三局两胜由 `core/match_flow.gd` 包装单回合 Combat（同样确定性、可快照）；录像格式 `{version, flow, initial, inputs}`，`version` 必须等于 `Combat.REPLAY_VERSION`（当前 8），`flow` 为真时 `initial` 是 MatchFlow 快照。
所有新功能必须附 Headless 测试（`sh tools/test.sh`，每组须打印 QA 标记），窗口运行 `sh tools/run.sh -- --smoke` 是额外验收，不以静态代码替代。

# 灰烬擂台 / EMBER CIRCUIT

## 执行与所有权
本轮遵照用户最后的 solo 指令，Director 顺序承担六个专业角色；不存在虚构并行 Agent。未来并行必须独立 Git Worktree，公共协议变更先由 Director 批准，再集成回归。

- Director：project.godot、scenes/、docs/、AGENTS.md 与集成。
- Combat：core/combat.gd。
- Character：characters/、core/input_buffer.gd。
- Art：assets/、tools/generate_art.py；只读战斗状态。
- UI/UX：ui/；只提交输入，不写战斗状态。
- QA：tests/、docs/QA.md。

## 冻结协议 v1
战斗为 RefCounted，无 SceneTree、物理回调、随机数或墙钟依赖。
`Combat.new(ids)` 创建对局，`step(inputs)` 每次推进一个 60Hz 逻辑 tick。
inputs 为两个字典：`{x:-1|0|1,y:-1|0|1,buttons:0..15}`，y=-1 跳跃；buttons 为持有的四键位 A/B/C/D，核心自行检测上升沿。
`state` 是纯 JSON 兼容 Dictionary；坐标单位为 1/100 像素整数。`snapshot()` 深拷贝，`restore(snapshot)` 恢复全部权威状态（含输入缓冲）；`events` 每 tick 清空，表现层消费但不可写入。
角色数据使用 JSON：属性及 moves，每招 startup/active/recovery/damage/hitstun/blockstun/hitstop/push/hitbox/cancel_window/cancels/cost/level。
招式帧从 1 开始，active 范围 startup+1 .. startup+active。
同时命中先采集双方结果后统一结算；每次出招只命中同一目标一次；换向在非攻击状态更新。
所有新功能必须附 Headless 测试，窗口运行是额外验收，不以静态代码替代。

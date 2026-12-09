# 技术架构 / 协议 v1

## 模块
- core/combat.gd：唯一权威状态、step(inputs)、碰撞和结算。
- core/input_buffer.gd：输入上升沿、30 tick 方向历史、6 tick 出招缓冲。
- characters/*.json：角色属性与招式；characters/ai.gd：纯函数策略。
- ui/main.gd：键盘映射、60Hz 驱动、画面、菜单、音效、录制和回放。
- assets/：原创图集和音效；tools/：可重复资产生成与运行命令。
- tests/：不依赖渲染的真实 Godot 测试。

## 固定步进
Godot physics_ticks_per_second=60，UI _physics_process 每回调提交一次双方输入，_draw 只读。核心没有 delta、SceneTree、Node、物理回调和随机数。坐标/速度为百分之一像素整数。碰撞使用 Rect2 显式检测；矩形值从权威整数派生。渲染刷新率不会改变招式时序。输入是每 tick 采样，不保证操作系统键盘事件时刻确定性；记录后可确定回放。

## 输入与状态
输入：两元素 Array，每项 {x,y,buttons}，x/y 为 -1/0/1，y=-1 向上，buttons 四位。history 保存 tick、相对方向和按键持有；previous_buttons 消除持有重复触发。state 包括 version、tick、time、hitstop、winner、over、fighters。fighters 保存坐标、速度、朝向、HP、能量、状态、招式帧、单次命中标记、确认标记、硬直、连击数、输入及命令。缺省方向/按键为 0。

## 步序和优先级
输入采样→Hitstop 早退→计时→重力/硬直→出招与取消→移动→Pushbox→收集双方接触→统一结算→边界→KO/超时。KO 后不再推进。攻击期间锁朝向，其他状态面向对手。攻击帧 1 开始，Startup 不可命中，Active 从 startup+1 开始。每招只命中一次。双方接触快照在写伤害前收集，因此同帧互中不会被先手更新吞掉。

## 配置
每个 move 必有 startup、active、recovery、damage、hitstun、blockstun、hitstop、push、hitbox、cancel_window、cancels、cost、level。hitbox 为相对足底 [x,y,w,h]，朝向镜像；hurtbox 高度随蹲姿改变。当前无逐帧多段攻击框。

## 快照与回放
snapshot 深拷贝；restore 同步重载角色数据，并递归把 JSON float 转回整数，避免 JSON 还原后的算术类型漂移。输入录制储存初始快照与每 tick 双方输入；F5 保存，F6 从基线重放。回放要求同版本数据，尚未实现内容哈希/迁移验证。暂不承诺跨引擎版本或跨平台 bit-exact；已测同引擎快照续跑一致。

## 表现层隔离
唯一允许 UI 的状态准备为开局训练模式配置，通过 restore 提交，之后 UI 不修改权威状态；未来应改为带配置的正式开局 API。音效、闪光和动画只消费 events/state。AI 根据当前状态返回输入，不写状态。

## 已知技术债
跨边换向 tick 输入的相对方向采样使用本 tick 开始朝向；输入缓冲会在较长 hitstop 中过期。无严格招式 schema 校验；回放加载仅检查顶层版本，对不可信文件还需完整验证。UI 目前集中脚本，后续拆分 View/HUD/Flow。无渲染插值和多线程。

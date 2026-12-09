# QA 验证记录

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

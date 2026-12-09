# EMBER CIRCUIT · 灰烬擂台

原创 Godot 4.4.1 / GDScript 2D 像素街机格斗 **v0.4 开发版**。四名可选角色、各带一种近战武器，包含新手教学、夜港擂台、三站街机挑战、本地双人、自由训练与确定性回放。

## 启动
本机已下载 Godot 到 tools/Godot.app（不纳入版本控制）。在项目目录执行：

```sh
sh tools/run.sh
```

也可用 Godot 4.4.1 导入 project.godot 后 F6/F5 运行。其他 macOS / Windows 安装 Godot 4.4.1 后打开同一工程即可；Windows 尚未实机测试，也未提供独立 EXE。命令行使用自定义引擎：

```sh
GODOT=/path/to/godot sh tools/run.sh
sh tools/test.sh
sh tools/run.sh -- --smoke
```

首次复制到新机器，先用编辑器打开工程导入素材，或运行 `sh tools/run.sh --headless --editor --import`。无网络运行依赖，无外部库。

## 操作
| 功能 | P1 | P2 |
|---|---|---|
| 移动/跳跃/蹲下 | A D / W / S | 左右 / 上 / 下 |
| 轻拳 / 重拳 / 轻手 / 重手 | U / I / J / K | 数字小键盘 1 / 4 / 2 / 5 |
| 防御 | 按住相对后方；低段需蹲后 | 同左 |
| 翻滚 | U + J；按住 A 或 D 指定方向 | 数字小键盘 1 + 2；方向键指定方向 |
| 蹲拳 / 跳拳 | S + U / I；跳起后按 U / I | 蹲下或跳起后按轻拳 / 重拳 |
| 两种必杀 | 下→下前→前 + U 或 I，分别释放不同技能 | 同样方向 + A/C |
| 超必杀 | 下→下前→前两次 + I；至少一格能量 | 同左 |

首次试玩可直接按 Enter 开始新手教学。十一节课从四方向和四键起步，进阶到命中确认、投技拆投、蹲拳跳拳和翻滚换边，最后打一场实战。R 重练，Tab 跳过一课，Esc 返回主菜单。菜单用 W / S 或上下键选择，Enter 确认。选角用 A / D 或左右键切换，F4 查看当前角色的出招表，Esc 返回上一步。本地双人依次确认 P1 和 P2，可选同一名角色。训练模式允许选择木桩，F9 切换木桩防御或 CPU。
翻滚移动阶段可从对手身边穿过去，也可以向后拉开距离。起滚可闪打击和刃波，收招可被反击，贴身仍会被投。蹲重拳打低段，跳拳打上段，跳重拳落地恢复较长。

Esc 暂停/继续，暂停时 Q 返回菜单，R 重赛。
F1 调试显示；F2 暂停；F3 单步（先暂停）；F5 保存输入录制；F6 播放已存录制。
F8 修改 P1 键位，Shift+F8 修改 P2 键位，F10 切换减弱震动和闪光。v0.4 使用独立的 `replay-v4.json`，旧版录像保留。多键同时输入受键盘 rollover 限制。游戏提供基础手柄映射，真实手柄仍待验收。

## 验证
`sh tools/test.sh` 验证战斗核心、图集和武器，以及十一节教程的完整输入路径和 UIJK / WASD 物理键采样。`sh tools/run.sh -- --smoke` 在图形窗口验证教学、选角、普通对战、240 tick 回放、结算与超必杀。截图保存到 `builds/v4-*.png`。另可用 `sh tools/run.sh --headless --script res://tests/test_roster.gd` 运行 48 场 AI 回归。详见 [QA](docs/QA.md)。

## 开发上下文
[协议与职责](AGENTS.md) · [设计](docs/GDD.md) · [架构](docs/ARCHITECTURE.md) · [路线](docs/ROADMAP.md) · [任务](docs/TASKS.md) · [变更](docs/CHANGELOG.md)

## 原创素材
四名角色采用原创选角肖像、各自的拳架和必杀动作。对战图集及足底锚点由 `tools/pixel_figure.py` 与 `tools/fighter_poses.py` 生成，姿势来源与重烘焙命令见 [美术流程](docs/ART_PIPELINE.md)。音效为数学波形合成，夜港由原创背景和运行时天气层组成。Godot 为独立第三方 MIT 引擎，其许可证随本地工具包保留。项目本身的分发许可由项目所有者另行决定。

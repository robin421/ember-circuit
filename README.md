# EMBER CIRCUIT · 灰烬擂台

原创 Godot 4.4.1 / GDScript 2D 像素街机格斗 **v0.1 功能原型**。两名占位角色、一个夜港场景、本地双人、AI、基础训练与确定性回放。不是完整商用品质格斗游戏。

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

首次复制到新机器需先在编辑器打开工程导入素材。无网络运行依赖，无外部库。

## 操作
| 功能 | P1 | P2 |
|---|---|---|
| 移动/跳跃/蹲下 | A D / W / S | 左右 / 上 / 下 |
| A / B / C / D 四攻击 | J / K / U / I | 数字小键盘 1 / 2 / 4 / 5 |
| 防御 | 按住相对后方；低段需蹲后 | 同左 |
| 必杀 | 下→下前→前 + J 或 U | 同样方向 + A/C |
| 超必杀 | 下→下前→前两次 + U；至少一格能量 | 同左 |

菜单上下选择，Enter 确认；选角左右。P2 自动选择另一名角色。
Esc 暂停/继续，暂停时 Q 返回菜单，R 重赛。
F1 调试显示；F2 暂停；F3 单步（先暂停）；F5 保存输入录制；F6 播放已存录制。
训练模式为静止木桩/初始满能量，尚非完整训练工具。
数字键盘与多键同时输入可能受硬件键盘 rollover 限制；手柄/改键后续开发。

## 验证
20 项 Headless 核心测试全部通过；真实 macOS OpenGL 窗口自动运行 240 ticks，菜单路径和录制文件回放断言通过。详见 [QA](docs/QA.md)。当前宿主限制系统 Application Support 目录写入，启动日志有用户目录/Shader 缓存错误，但窗口仍可运行，录制降级保存到 builds/replay.json。正常机器使用 user://replay.json。

## 开发上下文
[协议与职责](AGENTS.md) · [设计](docs/GDD.md) · [架构](docs/ARCHITECTURE.md) · [路线](docs/ROADMAP.md) · [任务](docs/TASKS.md) · [变更](docs/CHANGELOG.md)

## 原创素材
角色 PNG 由 tools/generate_art.py 生成，音效为数学波形合成；场景由代码绘制，不含《拳皇》或其他商业作品素材。Godot 为独立第三方 MIT 引擎，其许可证随本地工具包保留。项目本身的分发许可由项目所有者另行决定。

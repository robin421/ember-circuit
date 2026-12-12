# EMBER CIRCUIT · 灰烬擂台

原创 Godot 4.4.1 / GDScript 2D 街机格斗游戏，**v2.0 候选版**。二十名原创徒手格斗家加最终 Boss「烬王 EMBER」，三座擂台上的经典四键对战：轻拳 / 重拳 / 轻腿 / 重腿 + 搓招必杀 + 两档能量大招，三局两胜。

v2.0 是一次全面重做（分支 `overhaul/v2`，里程碑 M1–M8 已完成）：
- **玩法回归格斗本身**：删除一键金手指大招、自动连段、乱斗随机事件、挑衅扣气等系统；每个大招都要靠搓招与能量换来。帧数按区间重调，三局两胜。
- **原创内容**：所有招式名、背景故事、宿敌台词与播音员口令均为原创，`tools/originality.py --check` 在测试中把关。
- **画面**：高清赛璐璐角色、精灵特效、新 HUD 与后期，三座带视差、天气和擂台光照的擂台。
- **AI**：三档难度的纯函数 AI，800 场全配对平衡验收。进度与细节见 [CHANGELOG](docs/CHANGELOG.md)。

## 启动
本机已下载 Godot 到 tools/Godot.app（不纳入版本控制）。在项目目录执行：

```sh
sh tools/run.sh
```

也可用 Godot 4.4.1 导入 project.godot 后 F5 运行。命令行使用自定义引擎：

```sh
GODOT=/path/to/godot sh tools/run.sh
sh tools/test.sh
sh tools/run.sh -- --smoke
```

首次复制到新机器，先用编辑器打开工程导入素材，或运行 `sh tools/run.sh --headless --editor --import`。无网络运行依赖，无外部库。

## 操作
| 功能 | P1 | P2 |
|---|---|---|
| 移动 / 跳跃 / 蹲下 | A D / W / S | ← → / ↑ / ↓ |
| 轻拳 / 重拳 | U / I | 小键盘 4 / 5 |
| 轻腿 / 重腿 | J / K | 小键盘 1 / 2 |
| 防御 | 按住相对后方；蹲轻腿 / 扫腿是下段需蹲防，站立重腿与跳攻是中段需站防 | 同左 |
| 近身投 | 贴身 → 或 ← + 重拳；被投瞬间按重拳拆投 | 同左 |
| 必杀 | ↓↘→ + 轻拳 / 重拳（两种）；↓↙← + 拳（第三必杀） | 同左 |
| 超必杀（1 格） | ↓↘→↓↘→ + 重拳 | 同左 |
| 满能奥义（2 格） | ↓↘→↓↘→ + 重腿 | 同左 |
| 翻滚 / 后撤步 / 跑步 | 轻拳 + 轻腿 / ←← / →→ | 同左 |

选角页按 `[` / `]` 切换擂台（本地双人与自由训练）。F8 修改 1P 键位（Shift+F8 改 2P，旧版配置自动迁移），F4 出招表，Esc 暂停，F1 调试框，F3 单步，F5/F6 录像存取，F7 难度，F9 训练木桩，F10 减弱特效，F11 训练无限气，Tab 开关训练侧栏。

## 模式
- **新手教学**：从四方向、四键到命中确认、投与拆投、翻滚，最后一场实战考核。
- **单人街机**：5 战（码头与雪桥轮换）+ 第 6 战在熔炉工厂迎战 Boss「烬王」，通关后永久解锁烬王。
- **本地双人**：独立选角并记录局间比分。
- **自由训练**：Tab 开关侧栏，显示招式帧数、实测帧差（命中 / 被防后谁先能动）、伤害与输入履历；木桩可站防、蹲防或交给 AI。

## 阵容
| 行 | 斗士与流派 |
|---|---|
| 第一排 | CINDER（街头烈拳）· VALE（军体手刀）· ATLAS（古流柔术）· NOX（暗黑体术）· KOFI（加纳海岸拳击） |
| 第二排 | SURI（泰拳）· JIN（跆拳道）· MEI（散打）· AKIRA（冲绳空手道）· REN（柔道） |
| 第三排 | AYU（朋卡克席拉）· RAFA（菲律宾电掣拳法）· DAE（朝鲜族摔跤）· CELINE（萨瓦特）· BIANCA（意大利镜影掌法） |
| 第四排 | LUANA（卡波耶拉）· AMADOU（拉姆摔跤）· TARIQ（埃及火轮拳）· OLGA（桑搏）· MATEO（墨西哥自由摔角） |
| 最终 Boss | 烬王 EMBER（1820 HP，半血进入二阶段并获得一次霸体） |

## 验证
- `PYTHONDONTWRITEBYTECODE=1 python3 tools/create_data.py --check`：21 份角色 JSON 与生成器一致（禁止手改 JSON）。
- `PYTHONDONTWRITEBYTECODE=1 python3 tools/originality.py --check`：仓库文本不含任何照搬自现有游戏的名称。
- `sh tools/test.sh`：每组测试都有超时保护并须打印各自的 QA 标记，最后输出 `ALL_SUITES_OK`。
- `sh tools/run.sh -- --smoke`：真实窗口跑完教学、选角、对战、录像回放与展示用例，截图保存到 `builds/v8-*.png`。详见 [QA](docs/QA.md)。

## 开发上下文
[协议与职责](AGENTS.md) · [设计](docs/GDD.md) · [架构](docs/ARCHITECTURE.md) · [路线](docs/ROADMAP.md) · [任务](docs/TASKS.md) · [美术流程](docs/ART_PIPELINE.md) · [变更](docs/CHANGELOG.md)

## 原创素材
角色图集与头像由仓库内的高清赛璐璐烘焙器 `tools/cel_baker/` 生成（21 人原创造型，流程见 [docs/ART_PIPELINE.md](docs/ART_PIPELINE.md)），音效同样由脚本生成；三座擂台的背景原画由图像生成工具绘制（提示词见 `assets/source/stages.md`），前景与擂台数据由 `tools/stage_painter.py` 生成。播音员与战吼语音目前是占位素材，授权说明见 [assets/audio/LICENSES.md](assets/audio/LICENSES.md)。

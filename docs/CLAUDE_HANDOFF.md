# Claude Handoff · EMBER CIRCUIT v2

更新：2026-12-12

## Goal
在分支 `overhaul/v2` 上完成 v2 全面重做，共 M1–M8 八个里程碑，每个里程碑一个本地提交加一个 tag `v2-mN`，不 push。
计划原文：`~/.claude/plans/foamy-sprouting-starfish-of-ca09bde5-4d5f-49cd-81cc-c939abeea10c.md`。

## Current State
- M1–M8 全部提交并打了 tag。`v2-m7` = `520f8d7`（三座擂台）；`v2-m8` 是文档收尾，即本文件所在的提交。
- 工作区干净。版本标为 2.0.0-rc，等真人试玩后再定正式版。
- 分支没有 push，也没有合并到 `main`。

## Decisions
- M8 缩减为文档收尾。计划中的教学扩充（对空、满能奥义、后撤步专课）不做，现有 11 课不变，已记入 `docs/ROADMAP.md` 和 `docs/TASKS.md` 的后续待办。
- 擂台前景由 `tools/stage_painter.py` 程序化绘制，没有走绿幕抠图（`tools/stage_matte.py` 不存在）；第四座擂台（铁路调车场）不做。
- 擂台轮换：街机第 1、3、5 战在码头，第 2、4 战在雪桥；Boss 战固定在熔炉工厂。双人和训练模式在选角页按 `[` / `]` 切换。
- AGENTS.md 所有权：Art 负责 `tools/stage_painter.py`、`tools/vfx_baker.py` 和生成的 `stages/*.json`（禁止手改）。

## Changed Files
- M7（`520f8d7`）：
  - 擂台：`stages/`、`assets/stages/`、`assets/source/stages*`、`tools/stage_painter.py`、`ui/stage.gd`
  - 接入：`ui/main.gd`、`ui/fight_view.gd`、`ui/front_end.gd`、`ui/smoke_driver.gd`
  - 测试：`tests/test_stages.gd`、`tools/test.sh`
  - 文档：`AGENTS.md`、`docs/ART_PIPELINE.md`、`docs/QA.md`
- M8：`README.md`、`docs/ARCHITECTURE.md`、`docs/CHANGELOG.md`、`docs/GDD.md`、`docs/ROADMAP.md`、`docs/TASKS.md`，以及本文件。

## Pending Tasks
1. 真人试玩：双人对战与手柄，确认手感和平衡。这一项需要用户本人来做。
2. 把仓库备份到外置硬盘以外的地方（例如 push 到远程，需用户决定）。
3. 合并 `overhaul/v2` 到 `main`：等用户决定，不要自动做。
4. 更远的待办见 `docs/TASKS.md`：Windows 导出、教学专课、第四座擂台、录像内容哈希。

## Next Step
v2 的开发工作已经结束。下一步取决于用户真人试玩的反馈：改手感或数值时，只改生成器（`tools/create_data.py`、`tools/frame_data.py` 等），重新生成并跑 `--check` 和完整测试。

## Validation
- 最终 `sh tools/test.sh`（2026-12-12，M7 代码加 M8 文档）：14 组全部通过，输出 `ALL_SUITES_OK`。
  - `RESULT 60/60 passed`、`FRAME_DATA_QA measured=310 failures=0`、`STAGE_QA stages=3 failures=0`
  - `FIGHTER_ART_QA fighters=21 worst_match_mb=108 failures=0`
  - `ROSTER_QA matches=800 failures=0 p1=48% mean_ticks=3226 max_combo=11`
  - `CEL_SYNC`、`ORIGINALITY_QA` 均为 0 问题
- 真窗口冒烟 `sh tools/run.sh -- --smoke`：全部标记通过，`TEXTURE_MEM_OK mb=140`。截图 `builds/v8-*.png` 中的选角页、码头、雪桥、熔炉和 Boss 二阶段已逐张查看。

## Risks
- 仓库所在的 T7 Shield 外置硬盘在 2026-12-12 掉线过两次：工作目录消失，Godot 报 `Bus error: 10`。测试出现异常时，先 `ls /Volumes` 检查挂载，再排查代码。提交只存在这块盘上。
- 手感、平衡、手柄和 Windows 都还没有经过真人验证（见 `docs/QA.md` 的「未验收」一节）。
- 角色 JSON 和擂台 JSON 都是生成文件，只能改生成器后重新生成，不能手改。

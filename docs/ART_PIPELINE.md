# v0.2 原创街机像素资产生产规范

## 硬性验收
- 角色完整人体 7–8 头身，站立显示高度 189–227 px（540px 画面的35%–42%）。
- CINDER：维修工、橙色短夹克、均衡拳架；VALE：轻装青色短披肩、前倾低重心；ATLAS：宽肩护臂、厚重靴、抓握姿态；NOX：长外套、紫色细线和细长轮廓。
- 禁止把 v0.1 几何占位资产换色/放大作为正式角色。
- 独立动作：idle 4、walk 6、run 6、prejump/jump 4、crouch 2、A/B/C/D 各至少5、special/super 各至少8、hit 3、block 2、throw 6、down/rise 6。
- 每格统一 192×224 原始像素，角色足底锚点 (96,216)，轮廓不得越格；透明 RGBA，无地面阴影烘焙。画面 1× 或整数缩放，Nearest。
- 主调色板每人不超过32色、统一深色外轮廓，肌肉/布料用手工像素簇处理。无抗锯齿晕边。

## 生产步骤
1. 角色概念/剪影审批（自检保留证据），确保不复制商业角色。
2. 生成或绘制每动作关键帧；以固定参考图保持服装/人体/朝向一致。
3. 逐帧修正体积、四肢、比例、足底锚点，补中间帧；AI 图不可未经检查直接作为最终动画。
4. 导出 atlas PNG 和 JSON 动作索引/锚点；将来源、提示词与修改记录保存在 assets/source/。
5. 工具检查透明度、格尺寸、足底漂移、空帧、数量、颜色；Godot 真窗口检查动作张力和招式 active 帧视觉对应。
6. 所有动画进度读取权威 move_frame/state，禁止动画回调触发伤害。

## 当前实测状态

### 参考与取舍

SNK 的《拳皇 XIII》官方图廊提供同一角色的站姿与动作样本。对照看了草薙京、八神庵和雷电的站姿与动作。启发是角色辨识度先来自重心、手的位置和腿的开合，再由衣领、护具和像素明暗强化。动作设计把蓄力、出手和回架各做成可读的姿势。另对照《拳皇 XV》的 King 和 Clark 角色介绍，了解招式轮廓怎样呈现腿法和擒摔的区别。 [SNK 像素美术图廊](https://www.snk-corp.co.jp/us/games/kof13gm/2ddot/) · [King](https://www.snk-corp.co.jp/official/kof-xv/characters/characters_king.php) · [Clark](https://www.snk-corp.co.jp/press/2021/052003/)

| 角色 | 造型与拳架 | 动作重心 |
|---|---|---|
| CINDER | 橙色维修夹克、青色护目镜、紧凑高架 | 近身摆拳，双脚扎地后打出重拳 |
| VALE | 青色轻装和辫发，肩部压低前倾 | 前冲、侧踢与跳踢，出手时步幅更大 |
| ATLAS | 宽肩、重靴、旧工装背带，双手张开 | 近身前扑抓取，超必杀向后翻摔 |
| NOX | 银发、紫色立领长外套，侧身探掌 | 左右重心拉开，长距离掌击拖出紫色轨迹 |

### 运行素材（v1.1 KOF XIII 级 5 阶轮廓光立绘、6 大独立动作体系与 30 套拳皇特效）

- `assets/portraits.png` 保留原四宫格透明选角肖像（主菜单大图仍使用）；`assets/roster_portraits.png`（1200×960，5 × 4 网格）由 `tools/generate_portraits.py` 生成，前四格等比裁切自原图，后十六格为 **120×120 四阶赛璐璐精绘**（2× 输出至 240×240，强化大眼眼神光、鼻梁高光与下颌暗部）。
- 二十套对战图集来自 `tools/pixel_figure.py`、`tools/fighter_poses.py` 与 `tools/style_poses.py`，每人 **291 格**（全阵容共 **5,820 格**，单张图集 3360×6600，`cheat_o*` 复用 `rush_kick*` 槽位保持图集紧凑）：
  - **KOF XIII 级 5 阶赛璐璐 + 背缘 Rim Light 轮廓光**：`MULT = (0.48, 0.72, 0.98, 1.18, 1.36)`、背缘融合角色 `accent` 轮廓高光、4 阶多边形明暗、1px 内部肌肉与衣褶线条、宽裤腿武道裤与泰拳短裤轮廓，以及全 20 名角色独一无二的头饰/发型/服装剪影；
  - **6 大差异化移动/跳跃骨架体系与拳皇极姿**：按 `brawler` / `kunoichi`（双臂后摆忍者跑与空翻跳） / `kicker`（直立弹步与鹤跃） / `martial` / `colossus`（重踏与张臂蛮牛冲） / `weapon`（贵族侧身滑步）独立编排中性与移动动画，并加入红丸 `pitch=142°` 倒立旋踢、金家藩 `pitch=-58°` 飞燕斩、舞 `pitch=54°` 火焰忍蜂、特瑞单膝三重喷泉、卢卡尔 `pitch=-52°` 后翻圆月斩等标志极姿；
  - **正前主光高清五官、真实深蹲与内置防呆自检**：`LIGHT = (0.48, -0.84)`、所有帽檐/头带严守眉线上方 `y >= 9.0`，内置全员 `crouch <= 72%` / `low_block <= 74%`、0 越格裁剪、400 握点唯一性自检。
- 音频资产：`tools/weapon_audio.py` 用 `numpy` 合成 **78 条三层物理打击与元素 WAV 音效**（含升级版 `hit.wav`/`block.wav` 及 `genei-flurry`、`orochinagi-pulse`、`yaotome-claw` 等）；`tools/arcade_voice_sfx.py` 合成并母带处理 **71 条真声街机配音**（英文播音员 + 男女日系经典必杀台词 + 6 大声线战吼与 4 重回声 KO 惨叫），启动时预加载入「播音员 + 1P/2P 角色嗓音 + 6 通道打击池」三路混音总线。
- 重烘焙命令：`PYTHONDONTWRITEBYTECODE=1 python3 tools/pixel_figure.py`、`PYTHONDONTWRITEBYTECODE=1 python3 tools/generate_portraits.py`、`PYTHONDONTWRITEBYTECODE=1 python3 tools/weapon_audio.py`、`PYTHONDONTWRITEBYTECODE=1 python3 tools/arcade_voice_sfx.py`。

## 已可用表现
- `ui/fighter_art.gd`：只读战斗状态，提供**全周期三段式特效引擎**（启动蓄力聚气环 → active 白热爆发 → recovery 24–34 帧延展余烬消散）、**9 种拳皇定制波型**（贴地紫炎、龙卷飓风、旋转红扇、毒蛇光刃、虎煌球、霸王翔吼巨炮、卢卡尔霸王波、单/双火轮）、**30 套拳皇必杀专属特效**（含特瑞 3 阶三重喷泉、红丸通天雷光拳、千鹤本体前方真实 `draw_pose` 镜影分身、莉安娜巨型 V 字斩、拉尔夫机炮拳/核爆拳、卢卡尔 220° 死神圆月斩等）以及 7 套致敬大招特效。
- `ui/combat_fx.gd`、`ui/front_end.gd` 与 `ui/main.gd`：移除 `SubViewport` 直出原生 960×540 根视口，提供全攻招第 1 帧白色起手星芒闪光、**28 帧慢速必杀暗转蓄力**、**26 帧终结与 KO 1/3 慢动作特写**、**外侧血条下方 286×62 零遮挡边角特写徽章（暗转结束即消散）**、大招期间自动隐去的顶部提示栏、防黑边动态推拉镜头、Hitstop 受击高频震颤、六重主题色残影与侧边战术提示。所有表现层均不写权威状态。

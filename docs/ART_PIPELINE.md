# 美术资产流程

## 原则
- 所有角色、服装、动作与特效必须原创，不参考、不临摹现有游戏的角色造型或招式画面。
- 动画进度只读取权威 `state` / `move_frame`，禁止用动画回调触发伤害。
- 图像生成工具产出的素材（背景、头像）必须保存提示词到 `assets/source/`，并经人工检查后才能入库。

## 角色：高清赛璐璐烘焙器（`tools/cel_baker/`）
- `looks.py`：21 人的原创造型表，全部依据各自背景故事设计，例如码头叉车工的反光背带工装、上班族的衬衫领带加柔道腰带、穆拉诺玻璃匠的皮围裙和护目镜。只组合通用部件（发型、上衣、下装、鞋、手部、配饰），不以任何现有游戏角色为模板。
- `rig.py`：两段式骨架；`pose_data.py`、`poses.py`：数值姿势表与动画片段。攻击按阶段生成：预备、爆发、接触、过冲、真实收招，帧数为轻攻击 8、重攻击 12、投 9、必杀 14、超必杀 18、满能奥义 20。必杀与超必杀按招式实际效果套用通用剪影（上冲拳、上冲腿、双手推掌、抓投）。
- `canvas.py`：以 6 倍分辨率光栅化（2 倍显示 × 3 倍超采样），记录底色、光照、部件层和材质；然后统一解算：3 阶赛璐璐明暗（暗部偏冷色）、部件互相投下的阴影、部件交界内轮廓线、材质交界细线和外描边，最后盒式滤波缩小。另输出半分辨率边缘光遮罩（R = 朝右边缘，G = 朝左边缘），供 M6 按擂台光色着色。
- `draw.py`：身体、服装、发型、五官的绘制；比例偏格斗游戏风格，拳 ×1.28、脚 ×1.18、头 ×1.06。
- `bake.py`：多进程渲染，按姿势和渲染器源码的哈希缓存到 `builds/cel_cache/`（造型改动只重画对应角色）。完全相同的帧只存一份，裁边后按货架算法打包成 ≤4096² 的图集页。输出 `assets/fighters/<id>.json`、`<id>_<n>.png`、`<id>_mask_<n>.png` 和 21 格头像表 `portraits.png`（每格 512²）。
- 图集 JSON（schema 2）：`frames` 每项为 `[页, x, y, 宽, 高, 锚点x, 锚点y]`，锚点 y 即最低像素；`clips` 为帧序号列表；`phases` 为攻击片段的起手 / 有效 / 收招帧数；`strikes` 为首个有效帧的打击点（相对锚点，世界像素）。
- 烘焙自检，任一失败即中止：
  - 蹲姿高度 ≤ 站姿 72%，下段防御 ≤ 74%；
  - KO 末帧必须躺平；
  - 外描边覆盖率 ≥ 90%；
  - 单人纹理 ≤ 180 MB；
  - 待机剪影两两 IoU < 0.80；
  - 判定与画面一致：每个打击技首个有效帧的拳、脚或膝落在判定框内，容差 12px。
- 运行时（`ui/fighter_art.gd`）：按需加载，对局只常驻双方，菜单里外加最近浏览的 2 人；以 0.5 倍、线性过滤绘制。

## 特效：精灵图库（`tools/vfx_baker.py`）
- 用 numpy 程序化绘制 16 种精灵特效（固定随机种子，可复现），输出 `assets/vfx/<名>.png` 与 `assets/vfx/vfx.json`（帧数、尺寸、轴心、混合方式、能否染色、是否循环、帧率）：
  - 命中与防御：轻 / 重 / Counter 火花、防御闪光、冲击环、斩击弧；
  - 环境：尘土、地裂；
  - 元素：火焰（热度场映射到火焰色带）、电光、旋风、暗影；
  - 其他：飞行道具光球、聚气光环、能量柱、KO 爆发。
- 运行时 `ui/vfx_library.gd` 按“年龄（帧）”无状态取帧；`ui/fight_view.gd` 把每招的 `vfx` 键映射到配方（例如上冲火焰、电光、暗影斩、地裂冲击），旧的约 1100 行矢量特效代码已删除。命中火花出现在接触点，被打方受击闪白 3 帧，Counter 闪金。

## 运行时画面层（`ui/fight_view.gd`）
- 世界层自下而上：擂台背景与暗场 → 影子 → 聚气光环（加色）→ 两名斗士（各自残影层 + 带 `shaders/fighter.gdshader` 的本体层，出招方在上）→ 普通混合特效 → 加色特效 → 前景雨雾与对白。
- 斗士着色器：擂台环境光相乘；按烘焙的边缘光遮罩打双侧边缘光（左侧暖色码头灯、右侧冷色海面）；受击闪光。纹理按 S3TC 压缩并生成 mipmap，以三线性过滤绘制。
- 后期（`shaders/post.gdshader`，独立画布层）：饱和度 / 对比度调色与暗角；超必杀暗转时去饱和，决胜 KO 慢动作时色差。
- HUD（`ui/hud.gd`，后期之上）：
  - 斜切血条：受伤后先停顿 28 帧，再拖尾追平；低于 25% 时闪烁；
  - 头像框、计时牌、胜局菱形和三段能量；
  - 大号连击数与连段伤害。
  - 超必杀切入改为斜向全宽横幅，同样在后期之上，暗转时颜色不被去饱和。
- 字体：标题用得意黑（Smiley Sans），数字与英文用 Teko，均为 SIL OFL 1.1，原文件与许可证在 `assets/fonts/`；正文仍用系统中文字体。

## 擂台与头像
- 擂台：三座多层擂台（九号码头 · 夜雨、熔炉工厂 · 烬王王座、黎明雪桥）。背景原画由图像生成工具绘制，原图在 `assets/source/stages/<id>.png`，提示词见 `assets/source/stages.md`。
- `tools/stage_painter.py` 在原画底部补一段镜像地面（震屏不露边），写出 `assets/stages/<id>/backdrop.png`（视差 0.5）；再程序化绘制前景 `fg.png`（码头缆桩、熔炉铁链、雪桥栏杆柱，视差 1.2，只占画面边角），并生成 `stages/<id>.json`。JSON 记录图层、环境光与左右边缘光、调色、天气（雨 / 火星 / 雪）、闪电和闪烁光源，禁止手改，改生成器后重跑：`PYTHONDONTWRITEBYTECODE=1 python3 tools/stage_painter.py`。
- 运行时 `ui/stage.gd` 读取擂台 JSON，绘制图层、光晕、天气和闪电，并把环境光与边缘光交给斗士着色器、调色交给后期着色器。只做表现，不写战斗状态。
- 头像：由烘焙器渲染每人的待机胸像，与对战图集同源。

## 重烘焙命令
```sh
PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py          # 全部角色 + 头像（约 6 分钟，有缓存时只重画改动）
PYTHONDONTWRITEBYTECODE=1 python3 tools/cel_baker/bake.py --only cinder --check   # 只自检不写文件
PYTHONDONTWRITEBYTECODE=1 python3 tools/vfx_baker.py               # 精灵特效（约 10 秒）
PYTHONDONTWRITEBYTECODE=1 python3 tools/weapon_audio.py            # 音效（确定性）
PYTHONDONTWRITEBYTECODE=1 python3 tools/arcade_voice_sfx.py announcer   # 播音员口令（macOS say）
PYTHONDONTWRITEBYTECODE=1 python3 tools/arcade_voice_sfx.py --tighten vo-   # 战吼压缩到时长预算
```

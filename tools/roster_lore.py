"""Character lore, rival intros, scripted close throws and third specials."""

LORE = {
    "cinder": {
        "country": "美国 · 奥克兰船坞",
        "tagline": "先别急着走——这一拳还没打完！",
        "bio": "在奥克兰船坞开叉车长大的码头拳手，工装口袋里永远揣着一块没吃完的肉桂卷。白天跟集装箱较劲，晚上去码头地下拳赛把工资翻倍，号称没有一扇卷帘门挡得住他的上勾拳。",
        "win_quotes": [
            "下班铃还没响，我还能再打三局！",
            "这一拳的热度，够码头的锅炉烧到天亮。",
        ],
        "ending": "CINDER 把冠军奖金全换成了新叉车，第二天一早又准时出现在船坞，工友们说他的拳头比柴油还提神。",
    },
    "vale": {
        "country": "挪威 · 北极圈特训营",
        "tagline": "任务计时开始：三分钟内解决战斗。",
        "bio": "以高冷著称的极地格斗教官，连喝热咖啡都要精准控制在 62 度。平时沉默寡言，可谁敢把她的训练计划改迟一分钟，就会当场体验什么叫极夜里的雷针。",
        "win_quotes": [
            "任务完成。你的破绽比极夜还明显。",
            "收工，比预定计划提前了四秒。",
        ],
        "ending": "VALE 在任务日志上冷冷写下「灰烬擂台：已清场」，把奖杯塞进背包，转身奔赴下一场极地演习。",
    },
    "atlas": {
        "country": "日本 · 山岳道场",
        "tagline": "大地不会说谎，摔下去才知道多疼。",
        "bio": "隐居深山的古流柔术宗师，徒手震地能让方圆三里的泡面碗一起跳起来。为了给徒弟赚道场修缮费才下山参赛，口头禅是「基础没打牢就别想站着走出去」。",
        "win_quotes": [
            "下盘太浮，回去扎三年马步再来。",
            "山崩一落，连港口的地砖都服气了。",
        ],
        "ending": "ATLAS 扛着奖金回到山顶道场，顺手一脚把塌了半年的院墙又震塌了一次。",
    },
    "nox": {
        "country": "罗马尼亚 · 喀尔巴阡古堡",
        "tagline": "夜还长，你的体力撑得到天亮吗？",
        "bio": "住在喀尔巴阡山古堡里的失眠贵族，白天睡觉、夜里练拳，已经三百个晚上没见过日出。他用长手长脚把对手钉在远处，只因为贴身打架会弄皱他熨了一下午的衬衫领子。",
        "win_quotes": [
            "天快亮了，我得回去拉窗帘了。",
            "离我远一点——你踩到我的影子了。",
        ],
        "ending": "NOX 举着奖杯赶在日出前回到古堡，拉上第七层遮光窗帘，心满意足地睡了个白天。",
    },
    "kofi": {
        "country": "加纳 · 海岸拳馆",
        "tagline": "打赢就跳抬棺舞：下一位记得提前预约！",
        "bio": "加纳阿克拉最受欢迎的海岸硬汉拳王，出拳像非洲鼓点一样又密又响，赛后最爱带着兄弟踩着魔性节拍来一段抬棺舞步。对手怕的不是他的拳头，而是输了之后响起的那段音乐。",
        "win_quotes": [
            "音乐起！下一个上场的，记得提前预约！",
            "三连高抛只是热身，抬棺节拍才是正戏！",
        ],
        "ending": "KOFI 夺冠后把奖杯扛在肩上领跳海岸抬棺舞，整个灰烬港口的观众跟着抖了一整晚的腿。",
    },
    "suri": {
        "country": "泰国 · 曼谷拳场",
        "tagline": "吃我一记冬阴功旋风膝！",
        "bio": "曼谷夜市连续十届的泰拳女王，赛前热身能把场边吊扇踢出旋风。她坚信辣度和膝撞一样越多越好，每场比赛前都要先干掉一碗加了三倍青辣椒的冬阴功。",
        "win_quotes": [
            "哈哈！今晚夜市的芒果糯米饭我包了！",
            "连我的旋风膝都接不住，回去多喝两碗冬阴功吧！",
        ],
        "ending": "SURI 举起拳头宣布今晚曼谷夜市烧烤全部半价，结果一记旋风膝把摊主的烤串吹上了天。",
    },
    "jin": {
        "country": "韩国 · 首尔屋顶道馆",
        "tagline": "腿比你的话快，也比你的话重。",
        "bio": "在首尔一栋老公寓屋顶开道馆的跆拳道教官，学员只有一只鸽子和楼下便利店的打工生。为了招满学员，他每场比赛都穿着印有招生电话的道服上场，踢完还要对着镜头报一遍号码。",
        "win_quotes": [
            "记住号码：屋顶道馆，前三课免费！",
            "腿法要像首尔地铁一样准点。",
        ],
        "ending": "JIN 用奖金给屋顶道馆装上了遮雨棚，招生海报贴满了整条街——那只鸽子成了第一位黑带学员。",
    },
    "mei": {
        "country": "中国 · 岭南武馆",
        "tagline": "白天散打冠军，晚上广场舞领队，音响比你拳还响！",
        "bio": "身兼散打金牌与小区广场舞总领队的双料狠人，一条红绸既能抡出火花又能抢下晚上七点的广场 C 位。谁敢动她的蓝牙音箱，就会当场见识什么叫穿堂快步拳。",
        "win_quotes": [
            "收拳收工！七点半广场舞可不能迟到！",
            "连我一套热身绸法都扛不住，还想抢广场 C 位？",
        ],
        "ending": "MEI 把灰烬擂台的冠军大音响搬回了小区广场，当晚方圆两公里都响起了最炫格斗风。",
    },
    "akira": {
        "country": "日本 · 冲绳海岸",
        "tagline": "冲绳苦瓜吃多了，所以出拳绝不留情。",
        "bio": "来自冲绳海边的空手道传人，每天清晨对着太平洋打三千记正拳，打到浪花都绕着他走。饮食秘诀是每天三盘苦瓜炒蛋，苦到看谁都想来一记大浪拳炮。",
        "win_quotes": [
            "燃起来了吧！比冲绳的正午太阳还烫！",
            "苦瓜吃够了，拳头自然就硬了！",
        ],
        "ending": "AKIRA 捧着奖杯回到冲绳海边，又对着太平洋打了三千记正拳——这一次，浪花真的停了。",
    },
    "ren": {
        "country": "日本 · 东京社畜",
        "tagline": "出招前先鞠躬，打完还得赶末班电车加班。",
        "bio": "白天在东京写字楼改 PPT、晚上换上柔道服抱人满地打滚的传奇打工战士。哪怕把对手连滚三圈摔飞，起身第一句话仍是礼貌的「非常抱歉，请问能快点结束吗我要赶电车」。",
        "win_quotes": [
            "承让了！失礼先走一步，23 点 48 分末班电车要开了！",
            "比老板临时加需求好对付多了，敬礼！",
        ],
        "ending": "REN 拿完奖杯连合影都没拍，一路狂奔滑铲进末班电车，刚好赶上打卡。",
    },
    "ayu": {
        "country": "印尼 · 雅加达夜市",
        "tagline": "猫走路不出声，我也是。",
        "bio": "雅加达夜市卖沙爹烤串的少女，跟着爷爷学了十年朋卡克席拉，出手像屋檐上的猫一样又低又快。她声称紫色的火焰是烤炉里炼出来的，至于为什么烤串从来不糊，她拒绝回答。",
        "win_quotes": [
            "沙爹要趁热吃，比赛也一样。",
            "你的脚步太吵了，猫都被你吓跑了。",
        ],
        "ending": "AYU 把奖金换成了一台全新的烤炉，夜市从此多了一道招牌菜：「紫焰沙爹」。",
    },
    "rafa": {
        "country": "菲律宾 · 马尼拉吉普尼总站",
        "tagline": "电压满格，车门关好，出发！",
        "bio": "马尼拉最花哨的吉普尼司机，车身挂满霓虹灯管，据说是被雷劈过三次的车顶天线让他的拳头带了电。他开车和打架一个风格：快、吵、从不刹车。",
        "win_quotes": [
            "上车上车！下一站：冠军领奖台！",
            "十万伏特的拳头，外加免费霓虹灯秀。",
        ],
        "ending": "RAFA 用奖金给吉普尼加装了第二百根霓虹灯管，马尼拉的夜里从此多了一颗会移动的星星。",
    },
    "dae": {
        "country": "韩国 · 釜山渔港",
        "tagline": "输了去吃炸鸡配啤酒，赢了更要去！",
        "bio": "釜山渔港搬冰块出身的朝鲜族摔跤力士，一次能扛起三箱冻带鱼。他相信摔跤的秘诀就是吃饱，比赛前一定要先吃完两只整鸡，摔人时还会把对手当冰块一样左右各甩一下再码好。",
        "win_quotes": [
            "哈哈哈！肚子饿了，走，炸鸡啤酒我请客！",
            "比搬冰块轻松多了，再来一箱！",
        ],
        "ending": "DAE 拍着肚子大笑走下擂台，一口气点空了釜山渔港整条街的炸鸡店。",
    },
    "celine": {
        "country": "法国 · 巴黎右岸",
        "tagline": "打到一半宣布罢工：今天就到这，明天再踢。",
        "bio": "优雅又毒舌的巴黎萨瓦特腿法名家，随身带着咖啡杯和休假申请表。严格遵守每周三十五小时格斗工时制，只要比赛拖进加时，她就会理直气壮地当场举牌罢工。",
        "win_quotes": [
            "正好到下午茶时间，今天就踢到这，明天见。",
            "你的站姿毫无艺术感，差评。",
        ],
        "ending": "CELINE 把奖杯留在领奖台并贴上纸条：「本人即日起带薪休假两周。」",
    },
    "bianca": {
        "country": "意大利 · 威尼斯穆拉诺岛",
        "tagline": "谁敢在我面前把意面折断，谁就得挨镜掌！",
        "bio": "穆拉诺岛玻璃工坊的第十二代传人，常年对着熔炉与镜面练掌，手稳得能在一片玻璃上画出整幅威尼斯。平时温文尔雅，但只要有人在她面前折断意大利面，或者在披萨上放菠萝，她就会摆出三重镜阵。",
        "win_quotes": [
            "镜子不会骗人：菠萝绝不该出现在披萨上。",
            "请记住，意面要整根下锅，格斗也是。",
        ],
        "ending": "BIANCA 优雅欠身致意，随后在赛后晚宴上亲手没收了厨房里所有的菠萝罐头。",
    },
    "luana": {
        "country": "巴西 · 里约海滩",
        "tagline": "把格斗当桑巴，裁判叫停了她还在跳！",
        "bio": "里约热内卢海滩的卡波耶拉旋风女王，脚法快得像自带重低音鼓点。经常在比赛里踢着踢着就进入狂欢节状态，连裁判挥手喊停都被她当成伴舞手势。",
        "win_quotes": [
            "节奏太慢啦！跟着我的桑巴脚步再练十年吧！",
            "海滩、音乐、疾风连蹴，生活本该如此！",
        ],
        "ending": "LUANA 一个后空翻跃上领奖台，把严肃的颁奖典礼硬生生办成了狂欢节花车巡游。",
    },
    "amadou": {
        "country": "塞内加尔 · 达喀尔港",
        "tagline": "鼓点一响，摔跤场就是我的舞台。",
        "bio": "达喀尔港口的拉姆摔跤冠军，上场前必须先听完一整段萨巴鼓，跟着节奏跺地三下才肯出手。体型像铁塔，动作却像沙丘上的风，一个闪身就能绕到你背后把你抱离地面。",
        "win_quotes": [
            "鼓点还没停，你就已经倒了。",
            "回去多晒晒太阳，力气会长出来的。",
        ],
        "ending": "AMADOU 扛着奖杯跳上港口集装箱，跟着全场观众的鼓点跳了一整晚的胜利舞。",
    },
    "tariq": {
        "country": "埃及 · 开罗老城",
        "tagline": "金字塔是我爷爷的爷爷搭的，真不是外星人！",
        "bio": "开罗老城走出的火轮拳风大师，最讨厌游客问他金字塔是不是飞碟修的。为了证明古埃及纯手工的肌肉力量，他带着旋风火轮拳法环游世界，见到外星人阴谋论者就要讲上一小时历史课。",
        "win_quotes": [
            "看清楚了吗？靠的是双手火轮，不是外星飞碟！",
            "再说一遍：金字塔纯手工打造，拒绝造谣！",
        ],
        "ending": "TARIQ 高举奖杯大喊「没有外星人！」，结果头顶夜空恰好嗖地飞过一颗流星。",
    },
    "olga": {
        "country": "乌克兰 · 金色麦田",
        "tagline": "罗宋汤配大列巴，力气够把对手当麦捆扛！",
        "bio": "在广袤金色麦田边长大的桑搏摔投女将，每天早饭三大碗浓香罗宋汤配烤大列巴。性格爽朗爱笑，赢了会把对手像丰收的麦捆一样整整齐齐码在场边。",
        "win_quotes": [
            "哈哈，轻得像一捆干麦子！来碗热罗宋汤补补吧！",
            "麦田里练出的腰力，可不是花架子！",
        ],
        "ending": "OLGA 用奖金在港口开了一家「金色麦田罗宋汤大食堂」，开业当天免费续汤。",
    },
    "mateo": {
        "country": "墨西哥 · 蒙面摔角馆",
        "tagline": "塔可吃完才上台，面具底下藏着魔鬼辣椒酱！",
        "bio": "墨西哥城最矮小却最难缠的蒙面自由摔角手，人送外号「飞天辣椒王」。个头不够跳高来凑，最招牌的损招就是直接骑到对手肩上连锤四下，边锤还边秀二头肌。",
        "win_quotes": [
            "辣椒之力！面具绝不摘，塔可双倍辣！",
            "别低头看，我正在你头顶上锤你呢！",
        ],
        "ending": "MATEO 站在擂台绳顶狂秀双二头肌，顺手给全场观众派发了一人一瓶特辣魔鬼辣椒酱。",
    },
    "ember": {
        "country": "灰烬擂台 · 幕后王座",
        "tagline": "欢迎来到我的舞台——万象终将归于灰烬。",
        "bio": "灰烬擂台的真正幕后主办者，头顶不灭炎冠、身披燃烬长袍的传说霸主。他把全世界最具个性的格斗家召集到港口，只为寻找能逼出他「二阶段霸体真身」的唯一对手。",
        "win_quotes": [
            "蝼蚁的挣扎，不过是助燃王座的火星。",
            "连我的灰烬天柱都接不住，还谈什么制霸？",
        ],
        "ending": "烬王坐回烈焰王座，望着海面微微笑道：「不错，下一届灰烬擂台，我会准备更疯狂的规则。」",
    },
}

# Six rival pairs (keyed by the sorted ids "a|b"), plus mirror-match and boss lines.
RIVAL_INTROS = {
    "atlas|ren": {
        "atlas": "年轻人，柔道的根在下盘，不在末班车。",
        "ren": "师父，下盘我练了，可末班车真的不等人！",
    },
    "kofi|suri": {
        "kofi": "听说泰拳的膝盖很硬？我的拳头可是鼓点做的！",
        "suri": "鼓点？我的膝撞会让你的鼓直接破音！",
    },
    "celine|jin": {
        "jin": "法国腿法？来比比谁先踢到对方的脑门！",
        "celine": "可以，但五分钟后我要去喝下午茶。",
    },
    "bianca|celine": {
        "celine": "丑话说前头，超过五分钟我就当场罢工。",
        "bianca": "随你罢工——只要别在我面前折断意大利面！",
    },
    "luana|mei": {
        "mei": "今晚港口广场 C 位和音响全归我散打舞队！",
        "luana": "哈哈！先追上我的里约桑巴节拍再说吧！",
    },
    "dae|olga": {
        "dae": "听说你的罗宋汤能补力气？赢了我请你吃炸鸡！",
        "olga": "成交！输的人负责把赢家扛回家！",
    },
    "__mirror__": {
        "p1": "喂！哪里冒出来的冒牌货？！",
        "p2": "哼，谁才是真正的本体，打完见分晓！",
    },
    "__boss__": {
        "boss": "居然能走到第六战……就让你见识灰烬王座的真身！",
    },
}


def _stage(frames, damage, atk_frame, vic_dx, vic_dy, vic_rot, atk_dy=0, atk_dx=0, hitstop=4, shake=8, vfx="slam", vic_pose="hit"):
    return dict(
        frames=frames, damage=damage, atk_frame=atk_frame,
        atk_dx=atk_dx, atk_dy=atk_dy,
        vic_dx=vic_dx, vic_dy=vic_dy, vic_rot=vic_rot,
        vic_pose=vic_pose, hitstop=hitstop, shake=shake, vfx=vfx,
    )


THROW_MAX_TICKS = 56


def _sig_throw(name, stages, end_dx=125, end_swap=False, knockdown=38):
    """Signature throw choreography played by the close throw (towards/back + HP).

    Stage lengths are compressed so the whole throw stays within THROW_MAX_TICKS;
    stage damage is rescaled per archetype in roster_expansion.finish_throw().
    """
    total = sum(stage["frames"] for stage in stages)
    if total > THROW_MAX_TICKS:
        for stage in stages:
            stage["frames"] = max(6, stage["frames"] * THROW_MAX_TICKS // total)
    return dict(
        name=name, kind="throw", level="throw", ground_only=True,
        startup=3, active=2, recovery=27, damage=0,
        hitstun=32, blockstun=0, hitstop=6, push=0,
        cancel_window=[0, 0], cancels=[],
        travel=0, cost=0,
        throw_script=dict(stages=stages, end_dx=end_dx, end_swap=end_swap, knockdown=knockdown),
    )


# All 21 fighters: scripted close throw and third special (qcb + punch)
SIGNATURE_MOVES = {
    "cinder": dict(
        throw=_sig_throw("码头过肩摔", [
            _stage(14, 38, 1, 24, -48, 45, vfx="grab", shake=6),
            _stage(16, 46, 4, -36, -120, 180, vfx="ground_fire_surge", shake=11),
            _stage(16, 60, 7, -86, -8, 110, vfx="furnace_pillar", shake=16, hitstop=7),
        ], end_dx=120, end_swap=True),
        special_3=dict(
            name="锚链冲拳", startup=10, active=8, recovery=24, damage=122,
            hitbox=[16, -88, 96, 56], travel=440, knockdown=26,
            ground_only=True, vfx="ground_fire_surge",
        ),
    ),
    "vale": dict(
        throw=_sig_throw("剪颈缠摔", [
            _stage(14, 34, 1, 18, -68, 30, atk_dy=-46, vfx="spin_blade", shake=6),
            _stage(16, 44, 4, -22, -96, 170, atk_dy=-30, vfx="cross_dive", shake=10),
            _stage(14, 58, 7, -84, -10, 95, vfx="volt_thrust", shake=14, hitstop=7),
        ], end_dx=120, end_swap=True),
        special_3=dict(
            name="破云上刃", startup=8, active=7, recovery=26, damage=118,
            hitbox=[12, -132, 86, 94], launch=700, self_lift=420,
            ground_only=True, vfx="cross_dive",
        ),
    ),
    "atlas": dict(
        throw=_sig_throw("三叠落山摔", [
            _stage(14, 36, 1, 20, -64, 40, vfx="grab", shake=7),
            _stage(15, 42, 3, 6, -155, 180, vfx="seismic", shake=10),
            _stage(15, 44, 5, -18, -145, 310, vfx="seismic", shake=12),
            _stage(16, 56, 7, 88, -6, 175, vfx="ground_quake", shake=18, hitstop=8),
        ], end_dx=135, end_swap=False),
        special_3=dict(
            name="云梯擒落", startup=7, active=4, recovery=32, damage=158,
            hitbox=[0, -112, 82, 112], kind="command_throw", level="throw",
            ground_only=True, vfx="seismic",
        ),
    ),
    "nox": dict(
        throw=_sig_throw("黑幕压墙", [
            _stage(14, 36, 1, 34, -82, 15, atk_dx=440, vfx="dark_pillar", shake=8),
            _stage(16, 46, 4, 42, -88, 25, atk_dx=480, vfx="dark_pillar", shake=12),
            _stage(16, 64, 7, 94, -22, 95, vfx="dark_pillar", shake=18, hitstop=8),
        ], end_dx=130, end_swap=False),
        special_3=dict(
            name="夜幕屏障", startup=6, active=16, recovery=18, damage=84,
            hitbox=[14, -92, 86, 72], wave_destroy=True,
            ground_only=True, vfx="dark_pillar",
        ),
    ),
    "kofi": dict(
        throw=_sig_throw("三连高抛", [
            _stage(16, 34, 2, 38, -155, 180, vfx="drum_jabs", shake=8),
            _stage(18, 36, 4, 42, -185, 360, vfx="drum_jabs", shake=10),
            _stage(20, 38, 6, 46, -215, 540, vfx="drum_jabs", shake=12),
            _stage(14, 46, 7, 92, -8, 90, vfx="megaton_punch", shake=16, hitstop=8),
        ], end_dx=130, end_swap=False),
        special_3=dict(
            name="浪头飞踹", startup=10, active=8, recovery=24, damage=118,
            hitbox=[16, -90, 96, 62], travel=420, self_lift=220, knockdown=26,
            ground_only=True, vfx="thrust",
        ),
    ),
    "suri": dict(
        throw=_sig_throw("箍颈膝撞", [
            _stage(12, 32, 1, 30, -24, 12, vfx="pillar", shake=7),
            _stage(11, 32, 3, 30, -32, 18, vfx="pillar", shake=8),
            _stage(11, 34, 5, 32, -38, 24, vfx="pillar", shake=9),
            _stage(14, 46, 7, 82, -55, 75, vfx="cyclone_upper", shake=14, hitstop=7),
        ], end_dx=125, end_swap=False),
        special_3=dict(
            name="百肘连环", startup=7, active=4, recovery=22, damage=46,
            hitbox=[14, -88, 86, 60], travel=130, flurry_repeats=3, lock_close=True,
            ground_only=True, vfx="drum_jabs",
        ),
    ),
    "jin": dict(
        throw=_sig_throw("回旋踢摔", [
            _stage(13, 32, 1, 34, -88, 45, vfx="crescent_launch", shake=7),
            _stage(12, 34, 3, 42, -135, 130, atk_dy=-38, vfx="sky_kicks", shake=9),
            _stage(12, 36, 5, 48, -155, 220, atk_dy=-56, vfx="sky_kicks", shake=11),
            _stage(14, 44, 7, 86, -18, 95, vfx="crescent_launch", shake=14, hitstop=7),
        ], end_dx=130, end_swap=False),
        special_3=dict(
            name="鹰扑下劈", startup=9, active=8, recovery=24, damage=114,
            hitbox=[14, -98, 92, 74], travel=320, self_lift=340, level="overhead",
            ground_only=True, vfx="sky_kicks",
        ),
    ),
    "mei": dict(
        throw=_sig_throw("风车翻身投", [
            _stage(14, 38, 1, 20, -70, 90, atk_dy=-24, vfx="flame_spin", shake=7),
            _stage(15, 46, 4, -28, -110, 240, atk_dy=-40, vfx="flame_spin", shake=10),
            _stage(14, 58, 7, -86, -12, 110, vfx="flame_dash", shake=14, hitstop=7),
        ], end_dx=125, end_swap=True),
        special_3=dict(
            name="穿堂快步拳", startup=10, active=8, recovery=24, damage=118,
            hitbox=[14, -84, 96, 58], travel=420, spin=True, knockdown=26,
            ground_only=True, vfx="flame_dash",
        ),
    ),
    "akira": dict(
        throw=_sig_throw("膝顶投", [
            _stage(13, 38, 1, 28, -36, 15, vfx="flame_uppercut", shake=7),
            _stage(14, 48, 4, 34, -84, 90, vfx="flame_wall", shake=12),
            _stage(15, 58, 7, 94, -14, 115, vfx="flame_uppercut", shake=15, hitstop=7),
        ], end_dx=135, end_swap=False),
        special_3=dict(
            name="连环正拳", startup=8, active=5, recovery=22, damage=56,
            hitbox=[14, -96, 90, 68], travel=180, flurry_repeats=2, lock_close=True, launch=640,
            ground_only=True, vfx="flame_uppercut",
        ),
    ),
    "ren": dict(
        throw=_sig_throw("抱摔翻滚", [
            _stage(15, 36, 2, 24, -24, 360, atk_dx=320, vfx="seismic", shake=9),
            _stage(15, 38, 4, 24, -28, 360, atk_dx=320, vfx="seismic", shake=10),
            _stage(15, 40, 6, 24, -32, 360, atk_dx=320, vfx="seismic", shake=12),
            _stage(16, 48, 7, -56, -96, 160, vfx="seismic", shake=16, hitstop=8),
        ], end_dx=118, end_swap=True),
        special_3=dict(
            name="迎空巴投", startup=7, active=4, recovery=32, damage=154,
            hitbox=[0, -108, 80, 108], kind="command_throw", level="throw",
            ground_only=True, vfx="seismic",
        ),
    ),
    "ayu": dict(
        throw=_sig_throw("锁喉焚掷", [
            _stage(13, 36, 1, 24, -46, 15, vfx="claw_frenzy", shake=7),
            _stage(15, 48, 4, 32, -62, 35, vfx="violet_pillar", shake=12),
            _stage(15, 60, 7, 96, -24, 105, vfx="violet_pillar", shake=16, hitstop=7),
        ], end_dx=140, end_swap=False),
        special_3=dict(
            name="低身截影", startup=9, active=8, recovery=25, damage=118,
            hitbox=[14, -84, 92, 58], travel=390, knockdown=28,
            ground_only=True, vfx="violet_pillar",
        ),
    ),
    "rafa": dict(
        throw=_sig_throw("电击擒拿", [
            _stage(12, 32, 1, 28, -44, 10, vfx="volt_orb", shake=8),
            _stage(12, 34, 3, 28, -50, -10, vfx="volt_orb", shake=9),
            _stage(12, 36, 5, 28, -56, 12, vfx="volt_storm", shake=11),
            _stage(14, 44, 7, 94, -30, 85, vfx="volt_storm", shake=15, hitstop=7),
        ], end_dx=135, end_swap=False),
        special_3=dict(
            name="闪电前踢", startup=9, active=7, recovery=23, damage=112,
            hitbox=[16, -96, 94, 68], travel=280, self_lift=260,
            ground_only=True, vfx="volt_orb",
        ),
    ),
    "dae": dict(
        throw=_sig_throw("左右甩摔", [
            _stage(22, 52, 2, -88, -12, -100, vfx="ground_quake", shake=14, hitstop=6),
            _stage(22, 54, 4, 88, -12, 100, vfx="ground_quake", shake=14, hitstop=6),
            _stage(24, 62, 7, -98, -10, -110, vfx="seismic", shake=18, hitstop=8),
        ], end_dx=130, end_swap=True),
        special_3=dict(
            name="大车轮旋击", startup=10, active=6, recovery=25, damage=60,
            hitbox=[-30, -90, 130, 72], spin=True, flurry_repeats=2, lock_close=True,
            ground_only=True, vfx="ground_quake",
        ),
    ),
    "celine": dict(
        throw=_sig_throw("踩身踢飞", [
            _stage(14, 36, 1, 24, -10, 85, atk_dy=-28, vfx="rose_dance", shake=7),
            _stage(14, 44, 4, 34, -18, 90, atk_dy=-44, vfx="rose_dance", shake=10),
            _stage(15, 58, 7, 102, -46, 120, vfx="spin_blade", shake=14, hitstop=7),
        ], end_dx=140, end_swap=False),
        special_3=dict(
            name="截击低踹", startup=8, active=7, recovery=25, damage=116,
            hitbox=[16, -128, 90, 90], launch=680, self_lift=400,
            ground_only=True, vfx="rose_dance",
        ),
    ),
    "bianca": dict(
        throw=_sig_throw("镜封锁腕", [
            _stage(13, 36, 1, 32, -42, 0, vfx="mirror_clone", shake=7),
            _stage(15, 46, 4, 44, -66, 25, vfx="sacred_seal", shake=11),
            _stage(15, 58, 7, 98, -32, 95, vfx="sacred_seal", shake=15, hitstop=7),
        ], end_dx=140, end_swap=False),
        special_3=dict(
            name="镜面反击", startup=17, active=3, recovery=18, damage=72,
            hitbox=[18, -86, 86, 58], guard_window=[2, 16], counter_strike=True, counter_damage=112,
            ground_only=True, vfx="mirror_clone",
        ),
    ),
    "luana": dict(
        throw=_sig_throw("倒立剪刀投", [
            _stage(14, 38, 1, 22, -56, 75, atk_dy=-20, vfx="flurry_kicks", shake=7),
            _stage(15, 46, 4, -26, -124, 210, atk_dy=-36, vfx="whirlwind_kick", shake=10),
            _stage(15, 56, 7, -86, -16, 115, vfx="flurry_kicks", shake=14, hitstop=7),
        ], end_dx=125, end_swap=True),
        special_3=dict(
            name="疾风连蹴", startup=9, active=8, recovery=24, damage=116,
            hitbox=[14, -92, 96, 62], travel=440, self_lift=200, knockdown=26,
            ground_only=True, vfx="flurry_kicks",
        ),
    ),
    "amadou": dict(
        throw=_sig_throw("熊抱压缩", [
            _stage(13, 36, 1, 20, -34, 8, vfx="sand_dash", shake=8),
            _stage(13, 38, 3, 18, -38, -8, vfx="sand_dash", shake=10),
            _stage(13, 40, 5, 18, -42, 10, vfx="sand_dash", shake=12),
            _stage(15, 48, 7, 86, -10, 95, vfx="seismic", shake=16, hitstop=8),
        ], end_dx=125, end_swap=False),
        special_3=dict(
            name="沙尘闪身", startup=5, active=14, recovery=10, damage=0,
            hitbox=[0, 0, 0, 0], crossup_dash=True, travel=520,
            ground_only=True, vfx="sand_dash",
        ),
    ),
    "tariq": dict(
        throw=_sig_throw("旋转甩飞", [
            _stage(14, 38, 2, -46, -58, 180, vfx="fire_wheel_spin", shake=8),
            _stage(14, 44, 4, 52, -68, 360, vfx="fire_wheel_spin", shake=10),
            _stage(15, 58, 7, 106, -34, 130, vfx="fire_wheel_spin", shake=15, hitstop=7),
        ], end_dx=145, end_swap=False),
        special_3=dict(
            name="落鹰手刀", startup=9, active=6, recovery=24, damage=118,
            hitbox=[20, -124, 96, 88], launch=660,
            ground_only=True, vfx="fire_wheel_spin",
        ),
    ),
    "olga": dict(
        throw=_sig_throw("熊抱背摔", [
            _stage(14, 42, 1, 20, -64, 60, vfx="storm_suplex", shake=8),
            _stage(16, 50, 4, -34, -140, 220, vfx="storm_suplex", shake=12),
            _stage(16, 62, 7, -92, -10, 120, vfx="seismic", shake=16, hitstop=8),
        ], end_dx=125, end_swap=True),
        special_3=dict(
            name="冲天膝撞", startup=8, active=7, recovery=25, damage=116,
            hitbox=[14, -130, 86, 92], launch=680, self_lift=420,
            ground_only=True, vfx="storm_suplex",
        ),
    ),
    "mateo": dict(
        throw=_sig_throw("骑肩连锤", [
            _stage(14, 28, 1, 0, 0, 0, atk_dy=-92, vfx="star_dive", shake=7),
            _stage(11, 28, 3, 0, 0, 0, atk_dy=-96, vfx="star_dive", shake=8),
            _stage(11, 28, 5, 0, 0, 0, atk_dy=-96, vfx="star_dive", shake=9),
            _stage(11, 30, 6, 0, 0, 0, atk_dy=-98, vfx="star_dive", shake=10),
            _stage(14, 34, 7, 58, -20, 28, atk_dy=-40, vfx="star_dive", shake=13, hitstop=7),
        ], end_dx=115, end_swap=False),
        special_3=dict(
            name="绳边旋踢", startup=9, active=8, recovery=23, damage=112,
            hitbox=[14, -84, 92, 58], travel=410, spin=True, knockdown=24,
            ground_only=True, vfx="star_dive",
        ),
    ),
    "ember": dict(
        throw=_sig_throw("王座焚身", [
            _stage(14, 40, 1, 30, -86, 15, vfx="dark_pillar", shake=9),
            _stage(15, 46, 3, 36, -130, 60, vfx="flame_wall", shake=12),
            _stage(15, 50, 5, 42, -150, 140, vfx="flame_wall", shake=15),
            _stage(16, 62, 7, 102, -16, 110, vfx="dark_pillar", shake=20, hitstop=8),
        ], end_dx=145, end_swap=False),
        special_3=dict(
            name="烬王闪", startup=4, active=13, recovery=10, damage=0,
            hitbox=[0, 0, 0, 0], crossup_dash=True, travel=560,
            ground_only=True, vfx="dark_pillar",
        ),
    ),
}

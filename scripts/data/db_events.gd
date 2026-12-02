class_name DBEvents
## 事件库。文本中 {n} 会替换成狗的名字。
##
## 随机事件字段：
##   when    after（做完动作后）/ morning（早晨开始时）/ night（夜晚结算前）
##   place   限定地点（缺省为任意）；stages 限定阶段序号；seasons 限定季节
##   cond    特殊条件，见 Game.event_cond_ok()
##   w       权重；once 一生只发生一次
##   opts    选项：t 文本 / fx 效果 / say 结果描述
## fx 可用键：hunger energy clean mood health bond money social attach weight treats
##            item（获得物品）cond（染上疾病）flag（设置标记）salary（加薪）photo（拍照）

static var EVENTS: Array = [
	# ================================================================ 幼犬 / 少年
	{"id": "chew_shoes", "when": "after", "cond": "alone", "stages": [0, 1], "w": 4.0,
		"title": "拆家", "text": "下班回家，门口的拖鞋只剩一只，沙发上多了一个洞。{n}坐在一堆棉花中间，尾巴摇得飞快。",
		"opts": [
			{"t": "严肃地教育它", "fx": {"mood": -8, "bond": 1, "money": -150}, "say": "它耷拉着耳朵，好像知道错了……大概吧。"},
			{"t": "算了，抱抱它", "fx": {"mood": 6, "attach": 6, "money": -150}, "say": "它舔了舔你的下巴。沙发下周再买。"}]},
	{"id": "pee_floor", "when": "after", "cond": "not_potty", "place": "home", "w": 4.0,
		"title": "地板上的小水洼", "text": "你踩到了一滩……温热的东西。{n}在旁边一脸无辜。",
		"opts": [
			{"t": "立刻把它带到尿垫上", "fx": {"clean": -5, "bond": 1, "flag_add": "potty_progress"}, "say": "它在尿垫上闻了闻，好像有点明白了。"},
			{"t": "默默擦干净", "fx": {"clean": -5, "mood": 2}, "say": "你叹了口气。它跟在你身后看你擦地。"}]},
	{"id": "night_cry", "when": "night", "stages": [0], "w": 3.0,
		"title": "半夜的呜咽", "text": "凌晨两点，{n}在笼子里小声地哭。",
		"opts": [
			{"t": "起来陪它一会儿", "fx": {"mood": 8, "attach": 8, "bond": 3}, "say": "你把手指伸进笼子，它抱着你的手指睡着了。"},
			{"t": "忍住，让它学会独立", "fx": {"mood": -6, "attach": -8}, "say": "哭声持续了半小时，慢慢停了。"}]},
	{"id": "first_cat", "when": "after", "place": "park", "stages": [0, 1, 2], "w": 2.0, "once": true,
		"title": "第一次见猫", "text": "草丛里窜出一只橘猫。{n}全身的毛都炸开了，然后……",
		"opts": [
			{"t": "拉住它", "fx": {"mood": -2, "social": 2}, "say": "它冲着猫叫了两声，猫打了个哈欠走了。"},
			{"t": "让它们认识一下", "fx": {"mood": 4, "social": 6, "clean": -6}, "say": "猫给了它一爪子。它从此对猫非常尊重。"}]},
	{"id": "puppy_class", "when": "after", "place": "park", "stages": [0, 1], "w": 2.0, "once": true,
		"title": "幼犬社交课", "text": "公园里有人在办幼犬社交课，报名费 ¥200。",
		"opts": [
			{"t": "报名！", "fx": {"money": -200, "social": 14, "mood": 8, "bond": 2}, "say": "它交到了三个狗朋友，回家路上一直在笑。"},
			{"t": "下次吧", "fx": {}, "say": "它趴在栏杆外看了很久。"}]},
	{"id": "rebel", "when": "after", "stages": [1], "w": 3.0,
		"title": "叛逆期", "text": "你喊{n}的名字，它看了你一眼，扭头走了。",
		"opts": [
			{"t": "耐心地再训练一次", "fx": {"bond": 2, "energy": -5, "skill": 15}, "say": "第十次的时候，它终于过来了。"},
			{"t": "用零食诱惑", "fx": {"treats": -1, "mood": 6, "weight": 1}, "say": "它飞奔过来，你怀疑它是故意的。"}]},
	{"id": "socks", "when": "after", "place": "home", "cond": "quirk:socks", "w": 3.0,
		"title": "袜子失踪案", "text": "你的袜子又少了一只。{n}的窝里有一座小山。",
		"opts": [
			{"t": "没收", "fx": {"mood": -6}, "say": "它眼睁睁看着它的宝藏被拿走。"},
			{"t": "送它一只旧袜子", "fx": {"mood": 10, "attach": 4}, "say": "它叼着袜子在家里巡逻了一下午。"}]},
	{"id": "dig_yard", "when": "after", "place": "park", "cond": "quirk:digger", "w": 3.0,
		"title": "挖！", "text": "{n}在草坪上挖了一个大坑，脸上全是泥。管理员正朝这边走过来。",
		"opts": [
			{"t": "赶紧把坑填上道歉", "fx": {"clean": -10, "mood": -2}, "say": "管理员笑着说：柴犬嘛，都这样。"},
			{"t": "抱起来就跑", "fx": {"clean": -14, "mood": 8, "bond": 2}, "say": "你们一路跑回家，它在你怀里很兴奋。"}]},
	# ================================================================ 公园
	{"id": "rain", "when": "after", "place": "park", "w": 3.0,
		"title": "下雨了", "text": "散步到一半，天突然下起雨。{n}站在屋檐下不肯走。",
		"opts": [
			{"t": "淋着走回家", "fx": {"mood": 6, "clean": -14, "bond": 2}, "say": "它居然踩水踩得很开心。"},
			{"t": "躲雨等一阵", "fx": {"mood": -3, "energy": 6}, "say": "你们挤在屋檐下，听了很久的雨。"}]},
	{"id": "big_dog", "when": "after", "place": "park", "w": 2.5,
		"title": "大狗来了", "text": "一只金毛冲过来想和{n}玩，个头是它的三倍。",
		"opts": [
			{"t": "让它们玩", "fx": {"social": 6, "mood": 8, "energy": -8}, "say": "金毛趴下来让{n}爬到它背上。"},
			{"t": "把它抱起来", "fx": {"social": -3, "attach": 3}, "say": "它在你怀里冲金毛叫，很勇敢的样子。"}]},
	{"id": "lost_leash", "when": "after", "place": "park", "stages": [1, 2, 3], "w": 1.5,
		"title": "挣脱了！", "text": "牵引绳一松，{n}像一枚橘色的子弹冲了出去。",
		"opts": [
			{"t": "大声喊它的名字", "fx": {"bond": 3}, "cond_skill": "come", "say": "它停下来，回头，向你跑了回来。"},
			{"t": "拿零食追", "fx": {"treats": -1, "energy": -10, "mood": 4}, "say": "追了两条街，它终于停下来等你。"}]},
	{"id": "old_lady", "when": "after", "place": "park", "w": 2.0,
		"title": "晨练的奶奶", "text": "一位奶奶每天这个时候都在长椅上，她说{n}很像她以前养的狗。",
		"opts": [
			{"t": "让奶奶摸摸它", "fx": {"mood": 8, "social": 4}, "say": "奶奶给了它一块小饼干，摸了它很久。"},
			{"t": "聊聊她以前的狗", "fx": {"bond": 2}, "say": "奶奶说那只狗活了十六岁。你低头看了看{n}。"}]},
	{"id": "frisbee_contest", "when": "after", "place": "park", "stages": [2, 3], "w": 1.2, "once": true,
		"title": "飞盘比赛", "text": "公园里在办狗狗飞盘赛，冠军奖金 ¥1000。",
		"opts": [
			{"t": "报名参加", "fx": {"energy": -20, "mood": 12, "money": 600, "bond": 4, "photo": true}, "say": "它拿了第二名！奖牌挂在脖子上走了一路。"},
			{"t": "在旁边看", "fx": {"mood": 4}, "say": "它看得很认真，好像在学习。"}]},
	{"id": "hot_day", "when": "after", "place": "park", "seasons": [1], "w": 2.5,
		"title": "好热", "text": "地面烫得能煎蛋。{n}吐着舌头往树荫里钻。",
		"opts": [
			{"t": "赶紧回家吹空调", "fx": {"energy": 8, "mood": -2}, "say": "它在空调口下面摊成一张饼。"},
			{"t": "去喷泉边泡泡爪子", "fx": {"mood": 8, "clean": -8}, "say": "它试图喝喷泉，被喷了一脸。"}]},
	{"id": "snow_day", "when": "after", "place": "park", "seasons": [3], "w": 2.5,
		"title": "下雪了", "text": "公园白茫茫一片。{n}把脸埋进雪里，抬起来时鼻子上全是雪。",
		"opts": [
			{"t": "陪它打雪仗", "fx": {"mood": 14, "energy": -10, "bond": 3, "photo": true}, "say": "它咬碎了你扔的每一个雪球。"},
			{"t": "太冷了回家", "fx": {"energy": 4}, "say": "回家后它趴在窗边看了一下午的雪。"}]},
	{"id": "leaves", "when": "after", "place": "park", "seasons": [2], "w": 2.0,
		"title": "落叶堆", "text": "清洁工扫了一大堆落叶。{n}看看你，又看看落叶堆。",
		"opts": [
			{"t": "去吧！", "fx": {"mood": 12, "clean": -12, "photo": true}, "say": "落叶飞得满天都是，它从叶子堆里探出头来。"},
			{"t": "不行，会被骂的", "fx": {"mood": -4}, "say": "它很懂事地走开了，回头看了三次。"}]},
	{"id": "stray", "when": "after", "place": "park", "w": 1.0, "once": true,
		"title": "流浪的小猫", "text": "一只瘦小的流浪猫跟着你们走了一路，{n}时不时回头看它。",
		"opts": [
			{"t": "带它去救助站", "fx": {"money": -100, "bond": 2, "mood": 4}, "say": "工作人员说会给它找个好人家。{n}很安静地陪你等了很久。"},
			{"t": "给它留点吃的", "fx": {"treats": -1, "mood": 2}, "say": "小猫吃得很急。{n}守在旁边，没去抢。"}]},
	{"id": "friend_dog", "when": "after", "place": "park", "cond": "social_high", "w": 2.0,
		"title": "老朋友", "text": "{n}的柯基朋友「馒头」也在。它们一见面就转圈圈。",
		"opts": [
			{"t": "让它们玩一会儿", "fx": {"mood": 16, "energy": -8, "photo": true, "flag": "friend_met"}, "say": "两只狗闻闻彼此，最后并排趴在草地上。"},
			{"t": "和馒头的主人聊聊", "fx": {"mood": 6, "social": 4, "flag": "friend_met"}, "say": "你们约好了周末一起来。"}]},
	{"id": "thunder", "when": "night", "cond": "quirk:thunder", "seasons": [1], "w": 4.0,
		"title": "雷雨夜", "text": "窗外打了一个很响的雷。{n}钻到床底下发抖。",
		"opts": [
			{"t": "抱着它直到雨停", "fx": {"mood": 6, "attach": 6, "bond": 4, "energy": -6}, "say": "它把头埋在你胳膊里，慢慢不抖了。"},
			{"t": "打开电视盖住雷声", "fx": {"mood": -2}, "say": "它从床底下探出头，看了一会儿动画片。"}]},
	# ================================================================ 家
	{"id": "steal_food", "when": "after", "place": "home", "cond": "quirk:glutton", "w": 3.0,
		"title": "偷吃", "text": "你转身倒水的工夫，桌上的半个包子不见了。{n}舔着嘴，看向别处。",
		"opts": [
			{"t": "没收狗粮作为惩罚", "fx": {"hunger": -10, "mood": -6}, "say": "它一晚上都在你脚边哼哼。"},
			{"t": "包子没有葱，算了", "fx": {"hunger": 10, "weight": 2, "mood": 4}, "say": "以后吃饭要藏好了。"}]},
	{"id": "window", "when": "after", "place": "home", "cond": "quirk:sunny", "w": 2.0,
		"title": "窗台的阳光", "text": "下午的阳光正好落在窗边。{n}躺在光斑里，一动不动。",
		"opts": [
			{"t": "躺在它旁边", "fx": {"mood": 10, "energy": 10, "bond": 3}, "say": "你们一起晒了一下午。阳光慢慢移走了。"},
			{"t": "给它拍张照", "fx": {"mood": 4, "photo": true}, "say": "照片里的它，毛被阳光照成了金色。"}]},
	{"id": "scream_hug", "when": "after", "place": "home", "cond": "quirk:scream", "w": 2.0,
		"title": "柴犬尖叫", "text": "你只是想抱抱它。{n}发出了一种邻居会报警的声音。",
		"opts": [
			{"t": "放下，尊重它", "fx": {"mood": 4, "attach": -3}, "say": "它抖了抖毛，走到一米外坐下，一脸“这样就好”。"},
			{"t": "坚持抱抱", "fx": {"mood": -6, "attach": 4}, "say": "叫了十秒，它放弃了，在你怀里装死。"}]},
	{"id": "lonely", "when": "after", "cond": "alone", "stages": [2, 3, 4, 5], "w": 2.0,
		"title": "等你回家", "text": "邻居说，你不在的时候，{n}一直趴在门口。",
		"opts": [
			{"t": "今晚多陪陪它", "fx": {"mood": 8, "attach": 4, "bond": 2}, "say": "你们窝在沙发上看了一整部电影。"},
			{"t": "下次给它留件旧衣服", "fx": {"mood": 4}, "say": "它把你的旧T恤拖进了窝里。"}]},
	{"id": "toy_broken", "when": "after", "place": "home", "cond": "has_toy", "w": 1.5,
		"title": "玩具坏了", "text": "{n}最爱的玩具被它咬破了，棉花撒了一地。它看着你，好像在等你修好。",
		"opts": [
			{"t": "缝好它", "fx": {"mood": 10, "bond": 3}, "say": "针脚歪歪扭扭的，但它很喜欢。"},
			{"t": "买个新的给它", "fx": {"money": -60, "mood": 6}, "say": "它闻了闻新玩具，还是叼起了旧的那个。"}]},
	{"id": "visitor", "when": "after", "place": "home", "w": 1.5,
		"title": "朋友来访", "text": "朋友来家里做客。{n}围着他闻了一圈。",
		"opts": [
			{"t": "让它表演技能", "fx": {"mood": 8, "social": 4}, "cond_skill": "paw", "say": "{n}伸出了爪子。朋友惊呼：好聪明！"},
			{"t": "让它自己待着", "fx": {"social": -2}, "say": "它在角落里观察了一晚上。"}]},
	{"id": "weight_warn", "when": "morning", "cond": "fat", "w": 3.0,
		"title": "好像胖了", "text": "{n}的腰不见了。抱起来明显比以前沉。",
		"opts": [
			{"t": "开始减肥计划", "fx": {"weight": -6, "mood": -6}, "say": "从今天起零食减半，散步加倍。"},
			{"t": "胖点可爱", "fx": {"mood": 4, "health": -2}, "say": "……医生下次会说什么呢。"}]},
	{"id": "shed", "when": "morning", "seasons": [0, 2], "w": 2.5,
		"title": "换毛季", "text": "家里的每个角落都有{n}的毛，你的黑裤子已经变成了橘色。",
		"opts": [
			{"t": "好好给它梳一次", "fx": {"clean": 14, "mood": 6, "energy": -4}, "say": "梳下来的毛团有它脑袋那么大。"},
			{"t": "买个吸尘器", "fx": {"money": -300}, "say": "吸尘器很好用，它非常讨厌吸尘器。"}]},
	{"id": "birthday_cake", "when": "morning", "cond": "birthday_week", "w": 6.0,
		"title": "生日蛋糕", "text": "宠物店有狗狗能吃的生日蛋糕，¥120。",
		"opts": [
			{"t": "买一个", "fx": {"money": -120, "mood": 20, "bond": 4, "photo": true}, "say": "{n}把脸埋进蛋糕里，鼻子上全是奶油。"},
			{"t": "做一碗鸡胸肉", "fx": {"mood": 10, "hunger": 20, "bond": 3}, "say": "插上一根小蜡烛，它不知道为什么，但很开心。"}]},
	# ================================================================ 医院 / 宠物店 / 咖啡馆
	{"id": "vet_scale", "when": "after", "place": "vet", "cond": "fat", "w": 3.0,
		"title": "称体重", "text": "护士说{n}超重了。",
		"opts": [
			{"t": "按医生说的控制饮食", "fx": {"weight": -8, "mood": -6, "health": 2}, "say": "接下来一周，它每顿都在盯着你的碗。"},
			{"t": "嗯嗯好的（然后照旧）", "fx": {"mood": 2}, "say": "医生叹了口气。"}]},
	{"id": "vet_brave", "when": "after", "place": "vet", "w": 2.0,
		"title": "候诊室", "text": "候诊室里有只小猫在叫，{n}紧张地贴着你的腿。",
		"opts": [
			{"t": "摸着它的头安慰它", "fx": {"mood": 4, "attach": 3, "bond": 2}, "say": "它慢慢地放松下来，靠在你脚上。"},
			{"t": "给它一块零食", "fx": {"treats": -1, "mood": 6}, "say": "它立刻忘了自己在医院。"}]},
	{"id": "store_sale", "when": "after", "place": "store", "w": 2.0,
		"title": "打折", "text": "宠物店零食半价，{n}在货架前不走了。",
		"opts": [
			{"t": "囤一些", "fx": {"money": -45, "treats": 6}, "say": "零食库存 +6。"},
			{"t": "家里还有", "fx": {"mood": -3}, "say": "它一步三回头。"}]},
	{"id": "store_kid", "when": "after", "place": "store", "w": 1.5,
		"title": "小朋友", "text": "一个小女孩问能不能摸摸{n}。",
		"opts": [
			{"t": "当然可以", "fx": {"mood": 6, "social": 5}, "say": "小女孩说它像一只狐狸。它很骄傲。"},
			{"t": "它有点怕生", "fx": {"social": -2}, "say": "小女孩挥挥手走了。"}]},
	{"id": "cafe_star", "when": "after", "place": "cafe", "w": 2.0,
		"title": "店里的明星", "text": "咖啡馆的店员说{n}是这个月最受欢迎的客人，想拍张照贴在墙上。",
		"opts": [
			{"t": "好呀", "fx": {"mood": 10, "social": 4, "photo": true}, "say": "照片里的它端坐着，像个小绅士。"},
			{"t": "它不喜欢镜头", "fx": {}, "say": "店员送了它一块饼干作为补偿。"}]},
	# ================================================================ 中老年
	{"id": "white_face", "when": "morning", "stages": [3, 4], "w": 1.5,
		"title": "白了", "text": "你突然发现{n}的嘴边全白了。什么时候的事呢？",
		"opts": [
			{"t": "翻看以前的照片", "fx": {"bond": 3, "mood": 2}, "say": "照片里那只小狗，原来已经这么久了。"},
			{"t": "摸摸它的脸", "fx": {"mood": 6, "bond": 2}, "say": "它用脸蹭了蹭你的手心。"}]},
	{"id": "stairs", "when": "after", "place": "home", "stages": [4, 5], "w": 2.5,
		"title": "楼梯", "text": "{n}站在楼梯下面，看了看楼梯，又看了看你。",
		"opts": [
			{"t": "抱它上去", "fx": {"mood": 6, "bond": 3, "energy": 4}, "say": "它比以前轻了。"},
			{"t": "陪它慢慢走", "fx": {"energy": -8, "health": 1}, "say": "一级，一级。你们花了很久，但走上去了。"}]},
	{"id": "deaf", "when": "after", "stages": [4, 5], "w": 2.0,
		"title": "叫不应", "text": "你喊了三遍{n}的名字，它都没有回头。你走过去碰了碰它，它吓了一跳，然后很高兴地摇尾巴。",
		"opts": [
			{"t": "以后用手势叫它", "fx": {"bond": 3}, "cond_skill": "come", "say": "它还记得小时候学的手势。"},
			{"t": "走到它面前再说话", "fx": {"mood": 4, "attach": 3}, "say": "从此你回家都会先走到它面前蹲下。"}]},
	{"id": "night_bark", "when": "night", "cond": "has:dementia", "w": 4.0,
		"title": "深夜", "text": "凌晨三点，{n}对着墙角一直叫，好像那里有什么。",
		"opts": [
			{"t": "起来抱着它", "fx": {"mood": 6, "bond": 3, "energy": -6}, "say": "你轻轻拍着它，直到它重新睡着。"},
			{"t": "开一盏小夜灯", "fx": {"mood": 2}, "say": "灯亮了以后，它安静了下来。"}]},
	{"id": "old_walk", "when": "after", "place": "park", "stages": [5], "w": 3.0,
		"title": "老地方", "text": "{n}走到它年轻时最爱的那片草地，停下来，闻了很久。",
		"opts": [
			{"t": "陪它站着", "fx": {"mood": 10, "bond": 4}, "say": "风吹过草地，它眯起了眼睛。"},
			{"t": "抱它坐在长椅上", "fx": {"energy": 10, "mood": 6, "photo": true}, "say": "你们看着别的小狗在草地上跑。"}]},
	{"id": "old_friend_gone", "when": "after", "place": "park", "cond": "met_friend", "stages": [4, 5], "w": 1.0, "once": true,
		"title": "很久不见", "text": "很久没有在公园见到馒头了。主人说，它上个月走了。",
		"opts": [
			{"t": "抱紧{n}", "fx": {"bond": 5, "mood": 2}, "say": "{n}不明白，但它安静地让你抱着。"},
			{"t": "陪馒头的主人坐一会儿", "fx": {"bond": 3, "social": 3}, "say": "{n}把头靠在了她的膝盖上。"}]},
	{"id": "slow_eat", "when": "morning", "stages": [5], "w": 2.5,
		"title": "吃不动了", "text": "{n}闻了闻碗里的狗粮，又抬头看你。",
		"opts": [
			{"t": "把狗粮泡软", "fx": {"hunger": 20, "bond": 2}, "say": "它一口一口，全吃完了。"},
			{"t": "手喂它", "fx": {"hunger": 24, "mood": 6, "bond": 4}, "say": "它从你手心里吃，舌头软软的。"}]},
]

## 里程碑：在特定时刻必定触发一次，并自动拍照。
## trigger：day:N（第 N 天早晨）/ age:Y（满 Y 岁）/ stage:S（进入阶段）/ first:ACTION（第一次做某事）
##          season_first:SEASON（第一次经历某季）/ year:Y（主人人生事件，满 Y 岁时）
static var MILESTONES: Array = [
	{"id": "m_first_morning", "cg": "first_morning", "trigger": "day:0", "title": "第一个早晨",
		"text": "晨光照进房间时，{n}从小窝里抬起头，安静地看着你。你伸出手，它又凑近了一点。", "opts": [{"t": "早安，{n}", "fx": {"bond": 3}}]},
	{"id": "m_first_bath", "cg": "first_bath", "trigger": "first:bath", "title": "第一次洗澡",
		"text": "湿透的{n}只有原来的一半大。原来那些圆滚滚的都是毛。", "opts": [{"t": "哈哈哈", "fx": {"mood": 4}}]},
	{"id": "m_first_walk", "cg": "first_walk", "trigger": "first:walk", "title": "第一次出门",
		"text": "{n}第一次踩在草地上。它抬起爪子，看看草，又小心地放下去。然后——它疯了一样跑起来。", "opts": [{"t": "慢点！", "fx": {"mood": 8, "bond": 3}}]},
	{"id": "m_first_summer", "trigger": "season_first:1", "title": "第一个夏天",
		"text": "{n}发现了地板最凉快的地方，整个夏天都摊在那里。", "opts": [{"t": "开空调", "fx": {"mood": 4}}]},
	{"id": "m_first_autumn", "trigger": "season_first:2", "title": "第一个秋天",
		"text": "一片落叶从窗外飘进来，{n}追着它跑了一整个客厅。", "opts": [{"t": "抓到了吗？", "fx": {"mood": 4}}]},
	{"id": "m_first_snow", "cg": "first_snow", "trigger": "first:snow", "need_place": "park", "need_season": 3, "title": "第一场雪",
		"text": "{n}第一次见到雪。它咬了一口，打了个喷嚏，然后在雪地上打了个滚。", "opts": [{"t": "这就是冬天", "fx": {"mood": 8, "bond": 3}}]},
	{"id": "m_stage_junior", "cg": "junior", "trigger": "stage:1", "title": "一岁了",
		"text": "{n}一岁了。腿变长了，脸变尖了，那只圆滚滚的小狗不知道什么时候不见了。", "opts": [{"t": "生日快乐！", "fx": {"mood": 10, "bond": 4}}]},
	{"id": "m_stage_adult", "trigger": "stage:2", "title": "长大了",
		"text": "{n}两岁了，已经是一只成熟稳重的柴犬了。大部分时候。", "opts": [{"t": "以后去更远的地方吧", "fx": {"bond": 4}}]},
	{"id": "m_stage_middle", "cg": "middle", "trigger": "stage:3", "title": "第一根白毛",
		"text": "给{n}梳毛时，你在它下巴上发现了一根白毛。它七岁了。", "opts": [{"t": "以后每半年体检一次", "fx": {"bond": 3}}]},
	{"id": "m_stage_senior", "cg": "senior", "trigger": "stage:4", "title": "老了",
		"text": "{n}十岁了。它睡得越来越多，走得越来越慢。可每次你回家，它还是第一个跑到门口。", "opts": [{"t": "我回来了", "fx": {"bond": 5, "mood": 6}}]},
	{"id": "m_stage_elder", "cg": "elder", "trigger": "stage:5", "title": "暮年",
		"text": "{n}十三岁了。医生说，它已经是一只很老很老的狗了。\n\n剩下的日子，每一天都很珍贵。", "opts": [{"t": "我会一直陪着你", "fx": {"bond": 8}}]},
	{"id": "m_age_5", "cg": "birthday5", "trigger": "age:5", "title": "五岁生日",
		"text": "{n}五岁了，正是一只柴犬最好的年纪。你给它拍了一张生日照。", "opts": [{"t": "茄子！", "fx": {"mood": 10, "bond": 3}}]},
	{"id": "m_age_15", "trigger": "age:15", "title": "十五岁",
		"text": "{n}十五岁了。邻居都说，没见过这么长寿的柴犬。", "opts": [{"t": "因为它被爱着", "fx": {"bond": 6}}]},
	# ------------------------------------------------ 主人的人生
	{"id": "y_job", "trigger": "year:2", "title": "升职", "life": true,
		"text": "公司给你升职了，薪水涨了不少，但以后要经常加班。",
		"opts": [{"t": "接受（工资 +40%，独处更孤单）", "fx": {"salary": 0.4, "flag": "busy"}}, {"t": "婉拒，多陪陪{n}", "fx": {"bond": 6, "salary": 0.1}}]},
	{"id": "y_love", "trigger": "year:4", "title": "要开始一段关系吗", "life": true,
		"text": "有人邀请你周末见面。你想了想现在的生活，也看看身边的{n}。这段关系要不要继续，由你决定。",
		"opts": [{"t": "认真交往，带{n}介绍给对方", "cg": "love", "record_title": "恋爱", "story": {"partner": true}, "fx": {"mood": 8, "social": 6}, "say": "你们在公园坐下。{n}闻了闻对方的手，又回头看看你。生活里多了一个人。"}, {"t": "暂时保持一个人和一只狗的生活", "record_title": "暂时独身", "story": {"partner": false}, "fx": {"attach": 4}, "say": "你婉拒了邀请。这个周末，仍然是你和{n}一起过。"}]},
	{"id": "y_move", "trigger": "year:6", "title": "搬家", "life": true,
		"text": "你们要搬到一个更大的房子，有书房、阳台，还有一个小花园。{n}在空荡荡的旧家里转了一圈又一圈，闻每一个角落。",
		"opts": [{"t": "把它的旧窝也带走", "fx": {"mood": 8, "bond": 4, "money": -1500, "flag": "moved"}},
			{"t": "给它买个新窝", "fx": {"money": -1900, "item": "bed_soft", "flag": "moved"}}]},
	{"id": "y_wedding", "trigger": "year:8", "title": "生活的下一步", "life": true, "need_flag": "partner",
		"text": "你和伴侣聊到了结婚。你们可以办一场有{n}参加的婚礼，也可以继续保持现在的生活。",
		"opts": [{"t": "结婚，让{n}参加婚礼（¥2000）", "cg": "wedding", "record_title": "婚礼", "story": {"married": true}, "fx": {"mood": 14, "bond": 6, "money": -2000}, "say": "婚礼上，{n}戴着小领结，陪你们走过红毯。它也成了这一天的主角。"},
			{"t": "继续相伴，暂不结婚", "record_title": "继续相伴", "story": {"married": false}, "fx": {"bond": 4}, "say": "你们决定先照旧生活。今晚一起带{n}散步，日子平静而熟悉。"}]},
	{"id": "y_baby", "trigger": "year:10", "title": "家庭的新决定", "life": true, "need_flag": "married",
		"text": "你们开始讨论是否要迎接一个孩子。{n}已经老了，新的家庭成员也意味着重新安排照料和陪伴。",
		"opts": [{"t": "迎接孩子，也为{n}留好位置", "cg": "baby", "record_title": "新成员", "story": {"child": true}, "fx": {"bond": 6, "mood": 6}, "say": "后来，家里多了一个小婴儿。{n}小心地闻了闻，安静地趴在一旁。"},
			{"t": "保持现在的家庭生活", "record_title": "熟悉的家", "story": {"child": false}, "fx": {"bond": 4}, "say": "你们决定不作改变。家中仍是熟悉的人，和它熟悉的生活节奏。"}]},
	{"id": "y_kid", "cg": "kid", "trigger": "year:12", "title": "小朋友和老狗", "life": true, "need_flag": "child",
		"text": "孩子会走路了，每天跟在{n}后面喊它的名字。{n}走得很慢，刚好等得上。",
		"opts": [{"t": "真好", "fx": {"mood": 10, "bond": 4, "photo": true}}]},
	{"id": "m_trip_beach", "cg": "trip_beach", "trigger": "first:waves", "need_action": "waves", "title": "第一次看海",
		"text": "{n}冲向海浪，又被海浪追着跑回来。它舔了一口海水，皱起了整张脸。", "opts": [{"t": "咸吧？", "fx": {"mood": 10, "bond": 4}}]},
	{"id": "m_trip_mountain", "cg": "trip_mountain", "trigger": "first:hike", "need_action": "hike", "title": "山顶",
		"text": "爬到山顶时，{n}站在你身边，看着脚下翻涌的云海，耳朵被风吹得一动一动。", "opts": [{"t": "我们一起爬上来了", "fx": {"mood": 10, "bond": 4}}]},
	{"id": "y_solo", "cg": "solo", "trigger": "year:9", "title": "一个人和一只狗", "life": true, "need_flag_not": "partner",
		"text": "朋友们都结婚了。周末的晚上，你和{n}一起吃外卖、看电影。它把头搁在你腿上。",
		"opts": [{"t": "这样也很好", "fx": {"bond": 8, "attach": 6}}]},
]


## 终章的结语，根据一生的特征挑选
static var EPILOGUES: Array = [
	{"cond": "bond_max", "text": "它这一生，最喜欢的东西，一直都是你。"},
	{"cond": "km300", "text": "你们一起走过的路，足够绕这座小镇很多很多圈。"},
	{"cond": "outgoing", "text": "公园里的每一只狗都认识它。它是小镇上最受欢迎的柴犬。"},
	{"cond": "clingy", "text": "它一辈子都是你的小尾巴。你去哪儿，它就去哪儿。"},
	{"cond": "shy", "text": "它一辈子都有点胆小，可是在你身边，它什么都不怕。"},
	{"cond": "independent", "text": "它是一只骄傲的柴犬，从不黏人。可每天晚上，它都睡在你够得着的地方。"},
	{"cond": "long_life", "text": "它活得很久很久，久到见证了你人生里所有重要的时刻。"},
	{"cond": "skills", "text": "它学会了很多本领。最后一个，是在你难过的时候把头靠过来。"},
	{"cond": "travel", "text": "它见过海，也爬过山。它的一生，比大多数狗都要辽阔。"},
	{"cond": "sick_brave", "text": "它生过病，也挺过来了。每一次，你都在。"},
	{"cond": "default", "text": "它的一辈子，是你的十几年。谢谢你，陪它走完了全部。"},
]

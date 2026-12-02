class_name DB
## 《柴犬的一生》静态数据表：阶段 / 需求 / 地点 / 动作 / 物品 / 技能 / 疾病 / 成就。
## 嵌套字典统一用 static var，避免 const 嵌套字典在不同 Godot 版本中的解析差异。

# ------------------------------------------------------------------ 人生阶段
## until：该阶段结束时的年龄（岁）。g：台词分组 y 年轻 / a 成年 / o 年老
static var STAGES: Array = [
	{"id": "puppy",  "name": "幼犬期", "until": 1.0,  "g": "y", "train": 1.5, "theme": "手忙脚乱"},
	{"id": "junior", "name": "少年期", "until": 2.0,  "g": "y", "train": 1.3, "theme": "叛逆"},
	{"id": "adult",  "name": "成年期", "until": 7.0,  "g": "a", "train": 1.0, "theme": "最好的时光"},
	{"id": "middle", "name": "中年期", "until": 10.0, "g": "a", "train": 0.6, "theme": "慢下来"},
	{"id": "senior", "name": "老年期", "until": 13.0, "g": "o", "train": 0.3, "theme": "珍惜"},
	{"id": "elder",  "name": "暮年期", "until": 99.0, "g": "o", "train": 0.1, "theme": "陪伴"},
]

## 每个阶段每时段的需求衰减
static var DECAY: Dictionary = {
	"puppy":  {"hunger": 11.0, "energy": 9.0, "clean": 4.0, "mood": 6.0},
	"junior": {"hunger": 10.0, "energy": 8.0, "clean": 4.0, "mood": 6.0},
	"adult":  {"hunger": 9.0,  "energy": 6.0, "clean": 3.0, "mood": 5.0},
	"middle": {"hunger": 8.0,  "energy": 6.0, "clean": 3.0, "mood": 5.0},
	"senior": {"hunger": 7.0,  "energy": 7.0, "clean": 3.0, "mood": 4.0},
	"elder":  {"hunger": 6.0,  "energy": 8.0, "clean": 3.0, "mood": 4.0},
}

## 体力上限随年龄降低
static var ENERGY_CAP: Dictionary = {
	"puppy": 100.0, "junior": 100.0, "adult": 100.0, "middle": 95.0, "senior": 85.0, "elder": 70.0,
}

# ------------------------------------------------------------------ 需求
static var NEEDS: Dictionary = {
	"hunger": {"name": "饱腹", "low": "肚子咕咕叫", "c": Color(0.80, 0.52, 0.30)},
	"energy": {"name": "体力", "low": "没精神", "c": Color(0.52, 0.62, 0.38)},
	"clean":  {"name": "清洁", "low": "身上有味道了", "c": Color(0.40, 0.60, 0.68)},
	"mood":   {"name": "心情", "low": "尾巴垂下来了", "c": Color(0.82, 0.45, 0.42)},
}
static var NEED_KEYS: Array = ["hunger", "energy", "clean", "mood"]

# ------------------------------------------------------------------ 时段 / 季节
static var PERIODS: Array = [
	{"name": "早晨", "tint": Color(1.0, 0.96, 0.88, 0.10)},
	{"name": "午后", "tint": Color(1.0, 0.92, 0.75, 0.06)},
	{"name": "傍晚", "tint": Color(1.0, 0.70, 0.45, 0.20)},
	{"name": "夜晚", "tint": Color(0.20, 0.25, 0.48, 0.42)},
]
static var SEASONS: Array = [
	{"name": "春", "fx": "petal"},
	{"name": "夏", "fx": "firefly"},
	{"name": "秋", "fx": "leaf"},
	{"name": "冬", "fx": "snow"},
]

# ------------------------------------------------------------------ 外观
static var COATS: Dictionary = {
	"red":    {"name": "赤柴", "fur": Color(0.86, 0.52, 0.26), "dark": Color(0.70, 0.38, 0.17), "cream": Color(0.98, 0.93, 0.83)},
	"black":  {"name": "黑柴", "fur": Color(0.20, 0.17, 0.16), "dark": Color(0.10, 0.08, 0.08), "cream": Color(0.95, 0.88, 0.76)},
	"white":  {"name": "白柴", "fur": Color(0.97, 0.93, 0.85), "dark": Color(0.86, 0.80, 0.70), "cream": Color(1.0, 0.98, 0.95)},
	"sesame": {"name": "胡麻柴", "fur": Color(0.66, 0.46, 0.30), "dark": Color(0.36, 0.25, 0.18), "cream": Color(0.96, 0.90, 0.80)},
}
static var COAT_KEYS: Array = ["red", "black", "white", "sesame"]

static var MARKS: Dictionary = {
	"fold_ear":   "一只耳朵总是折着",
	"tight_tail": "尾巴卷得特别紧",
	"forehead":   "额头有一个小白点",
	"brows":      "有两颗豆豆眉",
	"sock":       "一只前爪是白色的",
}
static var MARK_KEYS: Array = ["fold_ear", "tight_tail", "forehead", "brows", "sock"]

## 天生小癖好
static var QUIRKS: Dictionary = {
	"glutton":  {"name": "贪吃", "desc": "听到塑料袋响就会冲过来"},
	"digger":   {"name": "爱挖洞", "desc": "看到泥土就停不下爪子"},
	"thunder":  {"name": "怕打雷", "desc": "雷雨夜会钻进你怀里发抖"},
	"sunny":    {"name": "爱晒太阳", "desc": "哪里有阳光就躺在哪里"},
	"socks":    {"name": "爱叼袜子", "desc": "你的袜子总是少一只"},
	"scream":   {"name": "柴犬尖叫", "desc": "不喜欢被抱，一抱就尖叫"},
}
static var QUIRK_KEYS: Array = ["glutton", "digger", "thunder", "sunny", "socks", "scream"]

static var NAMES: Array = ["豆豆", "阿柴", "栗子", "小八", "年糕", "麦麦", "团子", "可乐", "旺财", "糯米", "福福", "饼干", "大福", "橘子", "芝麻", "柿子"]

# ------------------------------------------------------------------ 地点
## min_stage：最早可去的阶段序号；need_flag：需要的标记；trip：旅行地点（只能早晨出发、占一整天）
static var PLACES: Dictionary = {
	"home":     {"name": "家", "bg": "bg_home", "floor": 528.0, "min_stage": 0, "cost": 0},
	"park":     {"name": "公园", "bg": "bg_park", "floor": 532.0, "min_stage": 0, "need_flag": "vaccinated", "cost": 0},
	"vet":      {"name": "宠物医院", "bg": "bg_vet", "floor": 532.0, "min_stage": 0, "cost": 0},
	"store":    {"name": "宠物店", "bg": "bg_store", "floor": 530.0, "min_stage": 0, "cost": 0},
	"cafe":     {"name": "宠物咖啡馆", "bg": "bg_cafe", "floor": 530.0, "min_stage": 2, "cost": 0},
	"beach":    {"name": "海边", "bg": "bg_beach", "floor": 534.0, "min_stage": 2, "trip": true, "cost": 1200},
	"mountain": {"name": "山里", "bg": "bg_mountain", "floor": 534.0, "min_stage": 2, "trip": true, "cost": 900},
}
static var PLACE_KEYS: Array = ["home", "park", "vet", "store", "cafe", "beach", "mountain"]

## 家里的房间：切换不耗时间；need_move：搬家（标记 moved）后才有；outdoor：有季节粒子
static var ROOMS: Dictionary = {
	"living":  {"name": "客厅", "bg": "bg_home", "floor": 528.0},
	"bedroom": {"name": "卧室", "bg": "bg_room_bedroom", "floor": 530.0},
	"petroom": {"name": "宠物房", "bg": "bg_room_petroom", "floor": 530.0},
	"study":   {"name": "书房", "bg": "bg_room_study", "floor": 530.0, "need_move": true},
	"balcony": {"name": "阳台", "bg": "bg_room_balcony", "floor": 532.0, "need_move": true, "outdoor": true},
	"garden":  {"name": "花园", "bg": "bg_room_garden", "floor": 532.0, "need_move": true, "outdoor": true},
}
static var ROOM_KEYS: Array = ["living", "bedroom", "petroom", "study", "balcony", "garden"]
## 居家动作所在的房间（未列出的在客厅）；新加的房间动作直接在动作里写 room
static var ACTION_ROOM: Dictionary = {
	"nap": "bedroom", "cuddle": "bedroom",
	"feed": "petroom", "bath": "petroom", "brush": "petroom", "potty": "petroom", "pill": "petroom", "massage": "petroom",
	"sunbath_home": "balcony",
}
## 家具所在的房间（玩具和未列出的在客厅）
static var ITEM_ROOM: Dictionary = {
	"bed_soft": "petroom", "bed_heated": "petroom", "fence": "petroom", "fountain": "petroom", "pee_pad": "petroom",
	"lamp": "study", "plant": "balcony", "stairs": "bedroom", "wheelchair": "petroom",
}


static func room_of_action(aid: String) -> String:
	return String(ACTIONS[aid].get("room", ACTION_ROOM.get(aid, "living")))


static func room_of_item(iid: String) -> String:
	return String(ITEM_ROOM.get(iid, "living"))

# ------------------------------------------------------------------ 动作
## game：小游戏类型 timing / rhythm / bubbles / frisbee / simon / brush / none
## fx：基础效果（正向数值随小游戏质量放大）；bond：羁绊；cost：花费
## stages：可用阶段（缺省为全部）；periods：可用时段（缺省为前三个，夜晚只能在家做少数事）
## lines：按 y/a/o 分组的反应台词
static var ACTIONS: Dictionary = {
	# ---------------- 家
	"feed": {"name": "喂饭", "icon": "饭", "place": "home", "game": "timing", "width": 0.30, "speed": 0.9,
		"fx": {"hunger": 45.0}, "bond": 1.0, "periods": [0, 1, 2, 3], "desc": "定时定量，实际喂饭才扣餐费；持续缺食会危及生命",
		"lines": {"y": ["狼吞虎咽！", "碗都被舔到发亮了。", "吃完还盯着你的手。"],
			"a": ["开饭！", "吃得很香。", "吃完打了个小嗝。"],
			"o": ["慢慢地嚼着……", "今天胃口不错。", "吃了一半，歇了一会儿又吃完了。"]}},
	"scent": {"name": "嗅闻寻宝", "icon": "闻", "place": "home", "room": "living", "game": "scent", "stages": [3, 4, 5], "periods": [0, 1, 2, 3],
		"fx": {"mood": 18.0, "energy": -4.0}, "bond": 4.0, "desc": "七岁起，观察它嗅闻的线索，找到藏着奖励的碗；不必奔跑",
		"lines": {"a": ["它找到熟悉的气味，尾巴轻轻摇起来。"], "o": ["慢慢闻，也能找到。它抬头看看你。"]}},
	"memory": {"name": "默契回忆", "icon": "忆", "place": "home", "room": "bedroom", "game": "memory", "stages": [4, 5], "periods": [0, 1, 2, 3],
		"fx": {"mood": 16.0, "energy": 4.0}, "bond": 5.0, "desc": "十岁起，用真实经历里的玩具、行动和地点，找回熟悉的默契",
		"lines": {"o": ["熟悉的东西放在眼前，它安静地靠近了你。"]}},
	"treat": {"name": "零食", "icon": "骨", "place": "home", "game": "timing", "width": 0.18, "speed": 1.3,
		"fx": {"mood": 16.0, "hunger": 6.0}, "weight": 3.0, "bond": 2.0, "need_item": "treat", "periods": [0, 1, 2, 3],
		"desc": "需要库存零食", "lines": {"y": ["嗷呜！", "眼睛在发光。"], "a": ["握手换零食，成交。", "嘎嘣嘎嘣。"], "o": ["用门牙小心地叼走了。", "尾巴慢慢摇了两下。"]}},
	"play": {"name": "陪玩", "icon": "球", "place": "home", "game": "rhythm", "count": 10,
		"fx": {"mood": 26.0, "energy": -14.0}, "weight": -1.0, "bond": 4.0, "desc": "拔河、扔球、躲猫猫",
		"lines": {"y": ["疯跑了三圈！", "咬住你的袖子不松口。", "玩到翻肚皮。"],
			"a": ["叼着球放在你脚边。", "拔河赢了，得意。", "玩得满屋子都是毛。"],
			"o": ["追了两步就停下来看你。", "轻轻用鼻子推球。", "玩了一小会儿，很满足。"]}},
	"bath": {"name": "洗澡", "icon": "泡", "place": "home", "game": "bubbles", "count": 7,
		"fx": {"clean": 60.0, "mood": -10.0}, "bond": 1.0, "desc": "它最讨厌这个",
		"lines": {"y": ["湿透了，像只小老鼠。", "甩了你一身水。"], "a": ["……一脸不情愿。", "吹干后蓬成一团。"], "o": ["乖乖站着让你洗。", "洗完裹着毛巾睡着了。"]}},
	"brush": {"name": "梳毛", "icon": "梳", "place": "home", "game": "brush", "periods": [0, 1, 2, 3],
		"fx": {"clean": 22.0, "mood": 8.0}, "bond": 3.0, "desc": "换毛季效果翻倍",
		"lines": {"y": ["一直想咬梳子。", "梳着梳着就躺平了。"], "a": ["梳下来的毛能再做一只狗。", "舒服得眯起眼。"], "o": ["毛变薄了，梳得很轻。", "靠在你腿上睡着了。"]}},
	"train": {"name": "训练", "icon": "训", "place": "home", "game": "simon",
		"fx": {"mood": 5.0, "energy": -8.0}, "bond": 3.0, "desc": "学新本领（越小学得越快）",
		"lines": {"y": ["歪着头努力理解你。", "学会了就疯狂摇尾巴。"], "a": ["一点就通。", "做完等着你夸它。"], "o": ["它很努力了。", "动作慢，但还记得。"]}},
	"cuddle": {"name": "依偎", "icon": "抱", "place": "home", "game": "none", "periods": [0, 1, 2, 3],
		"fx": {"mood": 12.0, "energy": 12.0}, "bond": 4.0, "desc": "窝在沙发上什么也不做",
		"lines": {"y":["在你怀里扭来扭去。", "啃你的手指睡着了。"], "a": ["把下巴搁在你腿上。", "发出满足的叹气声。"], "o": ["靠着你，呼吸慢慢的。", "你们一起打了个盹。"]}},
	"nap": {"name": "睡觉", "icon": "眠", "place": "home", "game": "none", "periods": [0, 1, 2, 3],
		"fx": {"energy": 38.0}, "bond": 1.0, "desc": "补充体力",
		"lines": {"y": ["睡得四脚朝天。", "梦里还在跑。"], "a": ["打起了小呼噜。", "蜷成一个甜甜圈。"], "o": ["睡得很沉很沉。", "睡着时爪子偶尔动一动。"]}},
	"potty": {"name": "如厕训练", "icon": "厕", "place": "home", "game": "timing", "width": 0.26, "speed": 1.1,
		"fx": {"clean": 10.0}, "bond": 2.0, "stages": [0, 1], "need_flag_not": "potty_trained", "desc": "教它在尿垫上解决",
		"lines": {"y": ["……成功了！夸它！", "差一点点。", "它好像懂了。"]}},
	"pill": {"name": "喂药", "icon": "药", "place": "home", "game": "timing", "width": 0.22, "speed": 1.2, "periods": [0, 1, 2, 3],
		"fx": {"mood": -3.0}, "bond": 1.0, "need_chronic": true, "desc": "藏在零食里骗它吃下去",
		"lines": {"a": ["一口吞了，没发现。", "把药吐出来了……再来一次。"], "o": ["乖乖吃了。", "吃完舔了舔你的手。"]}},
	"massage": {"name": "按摩关节", "icon": "揉", "place": "home", "game": "brush", "stages": [3, 4, 5], "periods": [0, 1, 2, 3],
		"fx": {"mood": 10.0, "energy": 8.0, "health": 1.0}, "bond": 3.0, "desc": "老了腿脚不好",
		"lines": {"a": ["舒服地伸直了腿。"], "o": ["哼哼了两声，很享受。", "揉着揉着它睡着了。"]}},
	"sunbath_home": {"name": "抱它晒太阳", "icon": "阳", "place": "home", "game": "none", "stages": [5],
		"fx": {"mood": 16.0, "energy": 10.0}, "bond": 5.0, "desc": "走不远了，就在窗边",
		"lines": {"o": ["阳光落在它花白的脸上。", "它眯着眼，很安静。", "你数着它的呼吸。"]}},
	"work": {"name": "去上班", "icon": "工", "place": "home", "game": "none", "weekday": true, "work": true,
		"fx": {}, "bond": 0.0, "desc": "赚钱，但它要独自在家",
		"lines": {"y": ["出门时它扒着门叫。"], "a": ["它趴在门口目送你。"], "o": ["它在窝里抬了抬眼皮。"]}},
	"home_office": {"name": "在家办公", "icon": "书", "place": "home", "room": "study", "game": "none", "weekday": true,
		"work": true, "remote": true, "pay": 0.5, "fx": {"mood": 6.0}, "bond": 2.0, "desc": "收入一半，它趴在你脚边",
		"lines": {"y": ["它在桌子底下啃你的拖鞋。"], "a": ["它枕着你的脚睡着了。", "开会时它打了个哈欠，同事都笑了。"],
			"o": ["它在你脚边，呼吸慢慢的。"]}},
	"balcony_watch": {"name": "看街景", "icon": "望", "place": "home", "room": "balcony", "game": "none",
		"fx": {"mood": 12.0}, "social": 3.0, "bond": 2.0, "desc": "趴在栏杆边看楼下的人和狗",
		"lines": {"y": ["对着楼下的猫叫了半天。"], "a": ["认真地看着每一个路过的人。", "看到楼下的柴犬，尾巴摇了起来。"],
			"o": ["风吹着它的胡子，它眯起了眼。"]}},
	"balcony_night": {"name": "听晚风", "icon": "望", "place": "home", "room": "balcony", "game": "none", "periods": [3],
		"fx": {"mood": 12.0, "energy": 8.0}, "bond": 3.0, "photo": true, "desc": "在栏杆内侧，一起看街灯",
		"lines": {"y": ["它在你脚边听着远处的声音。"], "a": ["灯亮起来了，它安静地靠着你。"], "o": ["你把垫子挪近一点，陪它听风。"]}},
	"garden_night": {"name": "花园赏月", "icon": "星", "place": "home", "room": "garden", "game": "none", "periods": [3],
		"fx": {"mood": 12.0, "energy": 10.0}, "bond": 3.0, "photo": true, "desc": "不用远走，在门边坐一会儿",
		"lines": {"y": ["鼻子动了动，闻见夜里的花香。"], "a": ["它趴在你旁边，草地上有微凉的露水。"], "o": ["你们就在门边，月光落在它身上。"]}},
	"garden_dig": {"name": "花园挖土", "icon": "土", "place": "home", "room": "garden", "game": "bubbles", "count": 6,
		"fx": {"mood": 20.0, "energy": -10.0, "clean": -18.0}, "bond": 3.0, "desc": "你种花，它挖坑",
		"lines": {"y": ["把你刚种的花挖出来了……"], "a": ["挖出一根骨头，不知道是谁埋的。", "鼻子上全是泥。"],
			"o": ["挖了两下，就趴在土坑里晒太阳。"]}},
	"butterfly": {"name": "追蝴蝶", "icon": "蝶", "place": "home", "room": "garden", "game": "rhythm", "count": 8,
		"seasons": [0, 1], "fx": {"mood": 22.0, "energy": -14.0}, "weight": -2.0, "bond": 3.0, "desc": "春天和夏天才有",
		"lines": {"y": ["扑了个空，栽进花丛里。"], "a": ["跳起来，差一点就碰到了。"], "o": ["看着蝴蝶飞过，没有追。"]}},
	# ---------------- 公园
	"night_walk": {"name": "夜间短走", "icon": "绳", "place": "park", "game": "none", "periods": [3], "stages": [1, 2, 3, 4],
		"energy_min": 18.0, "walk": true, "km": 0.5, "fx": {"mood": 14.0, "energy": -6.0, "clean": -2.0}, "bond": 3.0,
		"photo": true, "desc": "沿灯下小路慢慢走，不追跑",
		"lines": {"y": ["灯下的影子跟着你们走。"], "a": ["它走几步，回头等你。"], "o": ["只走半圈，你们就坐下来歇脚。"]}},
	"walk": {"name": "遛弯", "icon": "绳", "place": "park", "game": "rhythm", "count": 10, "walk": true,
		"fx": {"mood": 20.0, "energy": -16.0, "hunger": -6.0, "clean": -6.0}, "weight": -3.0, "bond": 3.0, "km": 2.5,
		"desc": "每天都要出门",
		"lines": {"y": ["每棵树都要闻一遍！", "被落叶吓了一跳。"], "a": ["雷打不动的散步时间。", "走在你前面半步。"], "o": ["走走停停。", "慢慢走，不着急。"]}},
	"frisbee": {"name": "飞盘", "icon": "盘", "place": "park", "game": "frisbee", "stages": [1, 2, 3], "need_item": "frisbee", "need_no_cond": "cataract",
		"fx": {"mood": 30.0, "energy": -24.0, "hunger": -8.0}, "weight": -4.0, "bond": 4.0, "km": 1.0, "desc": "需要飞盘",
		"lines": {"y": ["跳得好高！"], "a": ["空中接住！", "叼回来还要再来！"]}},
	"rollball": {"name": "滚球", "icon": "滚", "place": "park", "game": "rhythm", "count": 6, "stages": [4, 5],
		"fx": {"mood": 18.0, "energy": -8.0}, "bond": 3.0, "desc": "飞盘追不动了，就滚球吧",
		"lines": {"o": ["用鼻子把球推回来。", "追了几步，回头看你。"]}},
	"socialize": {"name": "交朋友", "icon": "友", "place": "park", "game": "none",
		"fx": {"mood": 14.0, "energy": -8.0}, "social": 6.0, "bond": 1.0, "desc": "见见别的狗和人",
		"lines": {"y": ["和一只泰迪玩成一团。", "躲在你腿后面偷看。"], "a": ["和老朋友互相闻了闻。", "礼貌地打了招呼。"], "o": ["老朋友们都老了。", "小狗围着它转，它很耐心。"]}},
	"sunbath": {"name": "晒太阳", "icon": "阳", "place": "park", "game": "none",
		"fx": {"mood": 10.0, "energy": 14.0}, "bond": 2.0, "desc": "找一块有阳光的草地",
		"lines": {"y": ["晒着晒着开始啃草。"], "a": ["翻过来晒肚皮。"], "o": ["在长椅边睡着了。"]}},
	# ---------------- 医院
	"checkup": {"name": "体检", "icon": "检", "place": "vet", "game": "bubbles", "count": 5, "cost": 300,
		"fx": {"mood": -8.0, "health": 4.0}, "bond": 1.0, "checkup": true, "desc": "早发现、早治疗",
		"lines": {"y": ["对听诊器很好奇。"], "a": ["体温计……它不想说。"], "o": ["医生说的很多，你都记下了。"]}},
	"vaccine": {"name": "打疫苗", "icon": "针", "place": "vet", "game": "timing", "width": 0.24, "speed": 1.2, "cost": 150,
		"fx": {"mood": -6.0}, "bond": 1.0, "vaccine": true, "desc": "幼犬三针，之后每年一针",
		"lines": {"y": ["打完针委屈巴巴地看着你。"], "a": ["它盯着你，像在说你背叛了我。"], "o": ["一声没吭。"]}},
	"dental": {"name": "洁牙", "icon": "牙", "place": "vet", "game": "brush", "cost": 400, "stages": [2, 3, 4, 5],
		"fx": {"clean": 15.0, "health": 3.0, "mood": -6.0}, "bond": 1.0, "dental": true, "desc": "预防牙周病",
		"lines": {"a": ["口气清新了。"], "o": ["牙齿掉了一颗，剩下的要好好保护。"]}},
	"treat_ill": {"name": "治疗", "icon": "医", "place": "vet", "game": "none", "need_sick": true,
		"fx": {"mood": -5.0}, "bond": 2.0, "desc": "花费取决于病情",
		"lines": {"y": ["打完针在你怀里睡着了。"], "a": ["医生说恢复得会很快。"], "o": ["你摸着它的头，说没事的。"]}},
	"neuter": {"name": "绝育", "icon": "术", "place": "vet", "game": "none", "cost": 1200, "stages": [1], "need_flag_not": "neutered",
		"fx": {"mood": -18.0, "energy": -20.0, "health": 4.0}, "bond": 1.0, "desc": "降低很多疾病风险",
		"lines": {"y": ["戴着伊丽莎白圈，撞了好几次门框。"]}},
	# ---------------- 宠物店
	"groom": {"name": "美容", "icon": "剪", "place": "store", "game": "bubbles", "count": 6, "cost": 200,
		"fx": {"clean": 80.0, "mood": 4.0}, "bond": 1.0, "desc": "专业的就是不一样",
		"lines": {"y": ["蓬松成一颗栗子。"], "a": ["镜子里的它很精神。"], "o": ["美容师说它是店里最乖的老狗。"]}},
	"browse": {"name": "让它挑玩具", "icon": "挑", "place": "store", "game": "none",
		"fx": {"mood": 14.0}, "bond": 2.0, "desc": "在货架间逛一圈",
		"lines": {"y": ["每个货架都想拆。"], "a": ["对着一个玩具看了很久。"], "o": ["闻了闻，又回到你身边。"]}},
	# ---------------- 咖啡馆
	"cafe_evening": {"name": "晚间陪伴", "icon": "聊", "place": "cafe", "game": "none", "periods": [3],
		"energy_min": 12.0, "fx": {"mood": 12.0, "energy": 8.0}, "bond": 3.0, "photo": true, "desc": "灯下坐一会儿，今晚不办公",
		"lines": {"a": ["暖灯下，它把头靠在你鞋边。"], "o": ["你给它铺好垫子，一起听街上的声音。"]}},
	"remote": {"name": "带它办公", "icon": "电", "place": "cafe", "game": "none", "work": true, "remote": true,
		"fx": {"mood": 4.0}, "bond": 1.0, "desc": "收入少一些，但它在身边",
		"lines": {"a": ["它在你脚边打瞌睡。"], "o": ["它枕着你的脚。"]}},
	"chat": {"name": "和主人们聊天", "icon": "聊", "place": "cafe", "game": "none",
		"fx": {"mood": 10.0}, "social": 4.0, "bond": 1.0, "tip": true, "desc": "学到养狗的知识",
		"lines": {"a": ["别人家的狗也有一样的毛病。"], "o": ["大家都说它保养得好。"]}},
	"pupcup": {"name": "狗狗冰淇淋", "icon": "冰", "place": "cafe", "game": "none", "cost": 40,
		"fx": {"mood": 22.0, "hunger": 8.0}, "weight": 2.0, "bond": 2.0, "desc": "一年一次的放纵",
		"lines": {"a": ["舔得满脸都是。"], "o": ["慢慢舔，舔了好久。"]}},
	# ---------------- 海边
	"waves": {"name": "踩浪", "icon": "浪", "place": "beach", "game": "rhythm", "count": 10,
		"fx": {"mood": 30.0, "energy": -18.0, "clean": -20.0}, "bond": 5.0, "km": 2.0, "photo": true, "desc": "第一次见到海",
		"lines": {"a": ["被浪追着跑！", "试图咬海浪。"], "o": ["站在浅水里，很安静。"]}},
	"dig": {"name": "挖沙", "icon": "沙", "place": "beach", "game": "bubbles", "count": 8,
		"fx": {"mood": 24.0, "energy": -12.0, "clean": -16.0}, "bond": 4.0, "photo": true, "desc": "挖一个大坑",
		"lines": {"a": ["挖出了一只小螃蟹。", "把自己埋了一半。"], "o": ["挖了两下就躺进坑里。"]}},
	"sunset": {"name": "看日落", "icon": "霞", "place": "beach", "game": "none",
		"periods": [2],
		"fx": {"mood": 18.0, "energy": 10.0}, "bond": 8.0, "photo": true, "desc": "一起坐在沙滩上",
		"lines": {"a": ["它靠在你身上，看着海。"], "o": ["海风吹着它花白的毛。"]}},
	"beach_stars": {"name": "海边看星星", "icon": "星", "place": "beach", "game": "none", "periods": [3],
		"fx": {"mood": 18.0, "energy": 12.0}, "bond": 6.0, "photo": true, "desc": "在干燥沙地上听海，不下水",
		"lines": {"a": ["星光映在海上，它蜷在你身旁。"], "o": ["海风凉了，你给它披好毯子。"]}},
	# ---------------- 山里
	"hike": {"name": "爬山", "icon": "山", "place": "mountain", "game": "rhythm", "count": 12,
		"fx": {"mood": 28.0, "energy": -26.0, "hunger": -10.0}, "weight": -5.0, "bond": 5.0, "km": 6.0, "photo": true, "desc": "走得比你还快",
		"lines": {"a": ["冲在最前面！", "在山顶回头等你。"], "o": ["走一段，抱一段。"]}},
	"stream": {"name": "溪边玩水", "icon": "溪", "place": "mountain", "game": "bubbles", "count": 6,
		"fx": {"mood": 22.0, "clean": -10.0, "energy": -8.0}, "bond": 4.0, "photo": true, "desc": "清凉的山泉",
		"lines": {"a": ["追着小鱼跑。"], "o": ["喝了几口溪水，很满足。"]}},
	"stargaze": {"name": "看星星", "icon": "星", "place": "mountain", "game": "none", "periods": [2, 3],
		"fx": {"mood": 18.0, "energy": 12.0}, "bond": 8.0, "photo": true, "desc": "山里的星星特别多",
		"lines": {"a": ["它不懂星星，但它懂你在身边。"], "o": ["它睡着了，你看了很久的星星。"]}},
}

# ------------------------------------------------------------------ 商店
## kind：treat 零食 / toy 玩具 / furn 家具 / wear 穿戴 / food 狗粮档次
static var ITEMS: Dictionary = {
	"food_basic":   {"name": "普通狗粮", "kind": "food", "price": 0, "meal_cost": 8, "health": -0.3, "desc": "喂饭时每餐 ¥8，营养一般"},
	"food_premium": {"name": "优质狗粮", "kind": "food", "price": 0, "meal_cost": 18, "health": 0.2, "desc": "喂饭时每餐 ¥18，营养均衡"},
	"food_fresh":   {"name": "新鲜鲜食", "kind": "food", "price": 0, "meal_cost": 30, "health": 0.5, "desc": "喂饭时每餐 ¥30，老年狗也爱吃"},
	"treat_jerky":  {"name": "鸡肉干 ×5", "kind": "treat", "price": 30, "qty": 5, "desc": "零食库存 +5"},
	"treat_dental": {"name": "洁齿骨 ×5", "kind": "treat", "price": 45, "qty": 5, "dental": true, "desc": "零食库存 +5，顺便护牙"},
	"ball":    {"name": "网球", "kind": "toy", "price": 30,  "play": 3.0, "desc": "最经典的玩具"},
	"rope":    {"name": "拔河绳", "kind": "toy", "price": 50,  "play": 4.0, "desc": "陪玩效果更好"},
	"duck":    {"name": "尖叫鸭", "kind": "toy", "price": 60,  "play": 5.0, "desc": "吱——吱——"},
	"frisbee": {"name": "飞盘", "kind": "toy", "price": 80,  "play": 0.0, "desc": "解锁公园飞盘"},
	"chew":    {"name": "磨牙棒", "kind": "toy", "price": 40,  "play": 2.0, "chew": true, "desc": "幼犬期少拆家"},
	"plush":   {"name": "毛绒柴犬", "kind": "toy", "price": 120, "play": 4.0, "comfort": true, "desc": "独处时不那么孤单"},
	"puzzle":  {"name": "漏食球", "kind": "toy", "price": 150, "play": 6.0, "comfort": true, "desc": "独处时有事做"},
	"bed_soft":   {"name": "软垫狗窝", "kind": "furn", "price": 400,  "sleep": 6.0, "desc": "夜间体力恢复更多"},
	"bed_heated": {"name": "恒温狗窝", "kind": "furn", "price": 1200, "sleep": 10.0, "old": true, "desc": "老年狗的最爱"},
	"rug":        {"name": "圆地毯", "kind": "furn", "price": 300,  "mood": 1.0, "desc": "每天心情 +1"},
	"fence":      {"name": "宠物围栏", "kind": "furn", "price": 250,  "safe": true, "desc": "幼犬期大大减少拆家"},
	"fountain":   {"name": "循环饮水机", "kind": "furn", "price": 280, "health": 0.2, "desc": "每天健康 +0.2"},
	"stairs":     {"name": "宠物楼梯", "kind": "furn", "price": 350,  "joint": true, "desc": "减轻关节负担"},
	"pee_pad":    {"name": "尿垫", "kind": "furn", "price": 80,   "pad": true, "desc": "如厕训练更容易、老年更干净"},
	"plant":      {"name": "绿植", "kind": "furn", "price": 150,  "mood": 0.5, "desc": "家里更有生气"},
	"lamp":       {"name": "落地灯", "kind": "furn", "price": 260,  "mood": 0.5, "desc": "夜里暖暖的"},
	"wheelchair": {"name": "狗狗轮椅", "kind": "furn", "price": 1500, "wheel": true, "desc": "腿脚不便时也能去公园"},
	"collar_red":   {"name": "红色项圈", "kind": "wear", "price": 60,  "color": Color(0.80, 0.20, 0.20), "desc": "经典款"},
	"collar_blue":  {"name": "蓝色项圈", "kind": "wear", "price": 60,  "color": Color(0.22, 0.42, 0.75), "desc": "清爽"},
	"collar_green": {"name": "绿色项圈", "kind": "wear", "price": 60,  "color": Color(0.30, 0.60, 0.36), "desc": "像春天"},
	"bandana_check":  {"name": "格子领巾", "kind": "wear", "price": 90,  "color": Color(0.70, 0.30, 0.25), "bandana": true, "desc": "英伦风"},
	"bandana_sakura": {"name": "樱花领巾", "kind": "wear", "price": 120, "color": Color(0.95, 0.68, 0.74), "bandana": true, "desc": "粉粉的"},
	"bell":         {"name": "铃铛项圈", "kind": "wear", "price": 100, "color": Color(0.85, 0.65, 0.20), "bell": true, "desc": "叮铃叮铃"},
	"sweater":      {"name": "毛衣", "kind": "wear", "price": 200, "color": Color(0.55, 0.62, 0.78), "sweater": true, "desc": "冬天心情更好"},
}
static var SHOP_TABS: Array = [
	{"id": "treat", "name": "零食"}, {"id": "toy", "name": "玩具"}, {"id": "furn", "name": "家具"},
	{"id": "wear", "name": "穿戴"}, {"id": "food", "name": "狗粮"},
]

# ------------------------------------------------------------------ 技能
static var SKILLS: Array = [
	{"id": "sit",     "name": "坐下", "diff": 1.0},
	{"id": "paw",     "name": "握手", "diff": 1.0},
	{"id": "down",    "name": "趴下", "diff": 1.2},
	{"id": "come",    "name": "过来", "diff": 1.2},
	{"id": "stay",    "name": "等待", "diff": 1.5},
	{"id": "spin",    "name": "转圈", "diff": 1.5},
	{"id": "beg",     "name": "作揖", "diff": 1.8},
	{"id": "five",    "name": "击掌", "diff": 1.8},
	{"id": "dead",    "name": "装死", "diff": 2.2},
	{"id": "slipper", "name": "叼拖鞋", "diff": 2.5},
]

# ------------------------------------------------------------------ 疾病
## min：最早阶段；chance：每日基础概率；loss：每日健康损失；cost：治疗费
## chronic：确诊后需每天喂药；incurable：无法治愈只能陪伴
static var CONDITIONS: Dictionary = {
	"parvo":   {"name": "细小病毒", "min": 0, "max": 1, "chance": 0.04, "loss": 7.0, "cost": 2500, "sym": "上吐下泻，一点精神都没有"},
	"worms":   {"name": "肠道寄生虫", "min": 0, "max": 2, "chance": 0.02, "loss": 2.0, "cost": 150, "sym": "肚子胀胀的，屁股蹭地"},
	"skin":    {"name": "皮肤病", "min": 0, "max": 5, "chance": 0.0, "loss": 2.0, "cost": 400, "sym": "一直在挠痒，掉了一块毛"},
	"stomach": {"name": "肠胃炎", "min": 0, "max": 5, "chance": 0.0, "loss": 3.0, "cost": 300, "sym": "吐了，不肯吃饭"},
	"ear":     {"name": "耳道炎", "min": 0, "max": 5, "chance": 0.0, "loss": 1.5, "cost": 250, "sym": "一直甩头、挠耳朵"},
	"dental":  {"name": "牙周病", "min": 3, "max": 5, "chance": 0.0, "loss": 1.5, "cost": 800, "sym": "口臭严重，啃东西时会疼"},
	"pancreas":{"name": "胰腺炎", "min": 3, "max": 5, "chance": 0.0, "loss": 6.0, "cost": 2000, "sym": "弓着背，碰肚子就躲"},
	"arthritis":{"name": "关节炎", "min": 4, "max": 5, "chance": 0.03, "loss": 1.5, "cost": 600, "chronic": true, "sym": "起身很慢，后腿一瘸一拐"},
	"heart":   {"name": "心脏病", "min": 3, "max": 5, "chance": 0.012, "loss": 2.0, "cost": 1500, "chronic": true, "sym": "走几步就喘，夜里咳嗽"},
	"kidney":  {"name": "慢性肾病", "min": 4, "max": 5, "chance": 0.015, "loss": 2.0, "cost": 1800, "chronic": true, "sym": "喝很多水，越来越瘦"},
	"cataract":{"name": "白内障", "min": 4, "max": 5, "chance": 0.03, "loss": 0.0, "cost": 300, "incurable": true, "sym": "眼睛蒙上一层白雾，常撞到东西"},
	"dementia":{"name": "认知障碍", "min": 5, "max": 5, "chance": 0.05, "loss": 1.0, "cost": 1000, "chronic": true, "sym": "半夜对着墙叫，有时不认识回家的路"},
}

# ------------------------------------------------------------------ 羁绊
static var BOND_LV: Array = [
	{"at": 0.0,   "name": "陌生的小家伙"},
	{"at": 80.0,  "name": "熟悉"},
	{"at": 220.0, "name": "信任"},
	{"at": 450.0, "name": "家人"},
	{"at": 750.0, "name": "彼此的全部"},
]

# ------------------------------------------------------------------ 咖啡馆知识
static var TIPS: Array = [
	"柴犬是原始犬种，独立又固执，训练要短而频繁，每次 5 分钟就够了。",
	"柴犬每年春秋两季大换毛，梳毛能帮它舒服很多。",
	"幼犬 3～14 周是社会化黄金期，多见人见狗，长大会更自信。",
	"葡萄、巧克力、洋葱、木糖醇对狗都有毒，一口也不要给。",
	"柴犬的标准体重：公犬约 10 kg，母犬约 8 kg，摸得到肋骨但看不到最好。",
	"七岁以后建议每半年体检一次，很多老年病早发现都能控制。",
	"关节炎的狗狗要控制体重、减少跳跃，楼梯和防滑垫很有用。",
	"柴犬尖叫是出了名的，它不是疼，只是不想被你抱。",
	"牙周病是中老年犬最常见的病之一，洁齿零食和定期洗牙都有用。",
	"老年犬视力和听力下降后，靠气味认人，你的味道就是它的安全感。",
	"每天散步不只是运动，闻气味对狗来说就像人刷新闻。",
	"狗狗独自在家太久会焦虑，漏食球和带着你味道的旧衣服能帮上忙。",
	"认知障碍的老狗会昼夜颠倒，白天多晒太阳、多动动脑会好一些。",
	"夏天别在中午遛狗，柏油路面能烫伤肉垫。",
	"柴犬很爱干净，往往会憋着不在家里上厕所，所以出门频率很重要。",
	"给老狗换软一点的食物，或者把狗粮泡软，吃起来会轻松很多。",
	"狗狗舔你，有时是爱，有时只是因为你手上有零食味。",
	"疫苗打完前不要带幼犬去公园，细小病毒对小狗非常危险。",
	"绝育能降低很多生殖系统疾病风险，但术后要注意控制体重。",
	"老狗睡得多是正常的，但如果突然不吃不喝，要尽快看医生。",
]

# ------------------------------------------------------------------ 成就
static var ACHIEVEMENTS: Dictionary = {
	"adopt":       {"name": "回家", "desc": "领养了一只小柴犬"},
	"first_night": {"name": "第一夜", "desc": "陪它度过第一个夜晚"},
	"vaccinated":  {"name": "全副武装", "desc": "打完幼犬三针疫苗"},
	"potty":       {"name": "文明柴犬", "desc": "学会定点上厕所"},
	"skill3":      {"name": "小学生", "desc": "学会 3 个技能"},
	"skill10":     {"name": "天才柴犬", "desc": "学会全部 10 个技能"},
	"bond_family": {"name": "家人", "desc": "羁绊达到「家人」"},
	"bond_max":    {"name": "彼此的全部", "desc": "羁绊达到最高级"},
	"beach":       {"name": "看海", "desc": "带它去了海边"},
	"mountain":    {"name": "登顶", "desc": "带它去了山里"},
	"km100":       {"name": "百里路", "desc": "一起走过 100 公里"},
	"km300":       {"name": "走遍小镇", "desc": "一起走过 300 公里"},
	"photo30":     {"name": "摄影师", "desc": "亲手拍下 30 张照片"},
	"cured":       {"name": "挺过来了", "desc": "陪它治好一场大病"},
	"birthday5":   {"name": "五岁啦", "desc": "陪它过了 5 个生日"},
	"birthday10":  {"name": "十岁啦", "desc": "陪它过了 10 个生日"},
	"age15":       {"name": "十五岁", "desc": "它活到了 15 岁"},
	"age16":       {"name": "长寿柴犬", "desc": "它活到了 16 岁"},
	"rich":        {"name": "小有积蓄", "desc": "存款超过 ¥20000"},
	"collector":   {"name": "收藏家", "desc": "拥有 6 件玩具"},
	"decorator":   {"name": "温馨小窝", "desc": "拥有 6 件家具"},
	"outgoing":    {"name": "社交明星", "desc": "养出一只外向的柴犬"},
	"clingy":      {"name": "小尾巴", "desc": "养出一只黏人的柴犬"},
	"never_hungry":{"name": "从没饿着", "desc": "一生中饱腹从未在夜晚低于 20"},
	"farewell":    {"name": "陪它到最后", "desc": "陪它走完了一生"},
}
static var ACH_KEYS: Array = ["adopt", "first_night", "vaccinated", "potty", "skill3", "skill10", "bond_family", "bond_max",
	"beach", "mountain", "km100", "km300", "photo30", "cured", "birthday5", "birthday10", "age15", "age16",
	"rich", "collector", "decorator", "outgoing", "clingy", "never_hungry", "farewell"]


# ------------------------------------------------------------------ 工具函数
static func stage_index_for_age(age: float) -> int:
	for i in STAGES.size():
		if age < float(STAGES[i]["until"]):
			return i
	return STAGES.size() - 1


static func bond_level(b: float) -> int:
	var lv := 0
	for i in BOND_LV.size():
		if b >= float(BOND_LV[i]["at"]):
			lv = i
	return lv


static func bond_name(b: float) -> String:
	return String(BOND_LV[bond_level(b)]["name"])


static func skill_def(id: String) -> Dictionary:
	for s in SKILLS:
		if s["id"] == id:
			return s
	return {}

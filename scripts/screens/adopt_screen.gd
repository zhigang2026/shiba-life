extends Control
## 序章：收容所领养 → 起名 → 第一夜

signal go(screen: String)

const TEMPERS := [
	{"name": "活泼", "desc": "一看到人就扑过来", "social": 35.0, "attach": 5.0},
	{"name": "胆小", "desc": "缩在角落里偷偷看你", "social": -35.0, "attach": 10.0},
	{"name": "黏人", "desc": "一直用鼻子拱你的手", "social": 5.0, "attach": 35.0},
	{"name": "独立", "desc": "自己玩自己的，偶尔瞥你一眼", "social": 10.0, "attach": -35.0},
]
## bg_home 里木箱狗窝坐垫的位置（第一夜它睡在这里）
const BED_SPOT := Vector2(425, 572)

var _pups: Array = []
var _views: Array = []
var _scene: SceneView
var _ui: Control
var _chosen := -1
var _name_edit: LineEdit
var _pace := "standard"
var _inherit := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene = SceneView.new()
	add_child(_scene)
	_scene.set_bg_name("bg_shelter")
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	if G.s.get("prologue", "") == "first_night":
		_chosen = 0
		var dog := DogView.new()
		dog.setup_from_state()
		_scene.actor_layer.add_child(dog)
		_views.append(dog)
		_first_night()
		return
	_make_pups()
	_intro()
	Sfx.music("day")


func _make_pups() -> void:
	var coats: Array = DB.COAT_KEYS.duplicate()
	coats.shuffle()
	if not coats.slice(0, 3).has("red"):
		coats[0] = "red"
	var tempers: Array = TEMPERS.duplicate()
	tempers.shuffle()
	var marks: Array = DB.MARK_KEYS.duplicate()
	marks.shuffle()
	var quirks: Array = DB.QUIRK_KEYS.duplicate()
	quirks.shuffle()
	for i in 3:
		_pups.append({"coat": coats[i], "temper": tempers[i], "mark": marks[i], "quirk": quirks[i]})
		var d := DogView.new()
		d.age = 0.17
		d.coat = coats[i]
		d.mark = marks[i]
		d.pose = "sit" if tempers[i]["social"] < 0 else "stand"
		d.expr = "normal"
		d.base_scale = 1.15
		d.position = Vector2(300 + i * 276, 600)
		d.facing = -1.0 if i == 2 else 1.0
		d.interactive = true
		var idx := i
		d.clicked.connect(func(_r): _tease(idx))
		_scene.actor_layer.add_child(d)
		_views.append(d)


func _clear_ui() -> void:
	for c in _ui.get_children():
		c.queue_free()


func _intro() -> void:
	_clear_ui()
	var p := _panel(Vector2(276, 60), Vector2(600, 0))
	var v: VBoxContainer = p.get_child(0)
	v.add_child(UI.wrap_label("春天的一个周末，你走进了小镇的动物收容所。\n\n王阿姨领着你走到最里面的围栏前：“这三个小家伙两个月大，都是柴犬，一直在等一个家。”\n\n你可以点它们逗一逗，看看它们的反应。", 17, UI.INK, 560))
	var b := UI.button("去看看它们", 17, 200, 42)
	b.pressed.connect(_choose_ui)
	v.add_child(b)


func _panel(pos: Vector2, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.custom_minimum_size = sz
	var v := UI.vbox(10)
	p.add_child(v)
	_ui.add_child(p)
	UI.fade_in(p)
	return p


func _choose_ui() -> void:
	_clear_ui()
	var head := UI.label("选择一只小柴犬", 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	head.add_theme_font_override("font", UI.bold())
	head.position = Vector2(0, 26)
	head.size = Vector2(UI.W, 40)
	_ui.add_child(head)
	for i in 3:
		var pup: Dictionary = _pups[i]
		var p := _panel(Vector2(176 + i * 276 - 4, 150), Vector2(256, 0))
		var v: VBoxContainer = p.get_child(0)
		v.add_child(UI.label("%s · %s" % [DB.COATS[pup["coat"]]["name"], pup["temper"]["name"]], 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(UI.wrap_label(String(pup["temper"]["desc"]), 14, UI.INK_SOFT, 220))
		v.add_child(UI.wrap_label("特征：" + String(DB.MARKS[pup["mark"]]), 14, UI.INK_SOFT, 220))
		var row := UI.hbox(8)
		var t := UI.button("逗一逗", 15, 100, 36)
		var idx := i
		t.pressed.connect(func(): _tease(idx))
		row.add_child(t)
		var c := UI.button("就是它了", 15, 110, 36)
		c.pressed.connect(func(): _pick(idx))
		row.add_child(c)
		v.add_child(row)


func _tease(i: int) -> void:
	var d: DogView = _views[i]
	var tp: Dictionary = _pups[i]["temper"]
	var soc := float(tp["social"])
	var att := float(tp["attach"])
	if soc > 20.0:
		d.expr = "happy"
		d.jump()
		d.hearts(3)
		Sfx.bark(0)
	elif soc < -20.0:
		d.expr = "sad"
		d.hold("lie", 2.0)
		d.emote("?", 1.5)
		Sfx.play("whine", 1.3)
	elif att > 20.0:
		d.expr = "happy"
		d.hold("belly", 2.0)
		d.hearts(4)
		Sfx.play("heart")
	else:
		d.facing = -d.facing
		d.hold("sit", 2.0)
		d.emote("...", 1.5)


func _pick(i: int) -> void:
	_chosen = i
	for j in 3:
		if j != i:
			var d: DogView = _views[j]
			create_tween().tween_property(d, "modulate:a", 0.0, 0.5)
	var me: DogView = _views[i]
	create_tween().tween_property(me, "position", Vector2(576, 600), 0.6)
	me.expr = "happy"
	me.hearts(3)
	_name_ui()


func _name_ui() -> void:
	_clear_ui()
	var p := _panel(Vector2(316, 90), Vector2(520, 0))
	var v: VBoxContainer = p.get_child(0)
	var pup: Dictionary = _pups[_chosen]
	v.add_child(UI.wrap_label("王阿姨笑着说：“它好像也挑中你了。给它起个名字吧。”", 17, UI.INK, 480))
	var row := UI.hbox(8)
	_name_edit = LineEdit.new()
	_name_edit.text = DB.NAMES[randi() % DB.NAMES.size()]
	_name_edit.max_length = 6
	_name_edit.custom_minimum_size = Vector2(260, 40)
	_name_edit.add_theme_font_size_override("font_size", 20)
	row.add_child(_name_edit)
	var r := UI.button("随机", 15, 80, 40)
	r.pressed.connect(func(): _name_edit.text = DB.NAMES[randi() % DB.NAMES.size()])
	row.add_child(r)
	v.add_child(row)
	var q: Dictionary = DB.QUIRKS[pup["quirk"]]
	v.add_child(UI.wrap_label("王阿姨补充道：“对了，它有个小毛病——%s，%s。”" % [q["name"], q["desc"]], 14, UI.INK_SOFT, 480))
	v.add_child(UI.label("人生节奏", 16, UI.INK))
	var prow := UI.hbox(8)
	var b1 := UI.button("标准（约 125 天，推荐）", 14, 230, 36)
	var b2 := UI.button("紧凑（约 64 天）", 14, 180, 36)
	b1.pressed.connect(func(): _set_pace("standard", b1, b2))
	b2.pressed.connect(func(): _set_pace("compact", b2, b1))
	prow.add_child(b1)
	prow.add_child(b2)
	v.add_child(prow)
	_set_pace("standard", b1, b2)
	var lg: Dictionary = G.memorial.get("legacy", {})
	if not lg.is_empty() and (not lg.get("items", []).is_empty() or float(lg.get("money", 0)) > 0):
		var cb := CheckBox.new()
		cb.text = "继承「%s」留下的家具和 ¥%d 积蓄" % [lg.get("name", ""), int(lg.get("money", 0))]
		cb.add_theme_color_override("font_color", UI.INK)
		cb.add_theme_color_override("font_hover_color", UI.INK)
		cb.add_theme_color_override("font_pressed_color", UI.INK)
		cb.toggled.connect(func(on): _inherit = on)
		v.add_child(cb)
	var go_b := UI.button("带它回家", 18, 200, 46)
	go_b.pressed.connect(_go_home)
	v.add_child(go_b)


func _set_pace(p: String, on: Button, off: Button) -> void:
	_pace = p
	on.add_theme_color_override("font_color", UI.ACCENT)
	off.add_theme_color_override("font_color", UI.INK)


func _go_home() -> void:
	var nm := _name_edit.text.strip_edges()
	if nm == "":
		nm = DB.NAMES[randi() % DB.NAMES.size()]
	var pup: Dictionary = _pups[_chosen]
	G.begin_update()
	G.new_game({"name": nm, "coat": pup["coat"], "mark": pup["mark"], "quirk": pup["quirk"],
		"social": pup["temper"]["social"], "attach": pup["temper"]["attach"]}, _pace, _inherit)
	G.s["prologue"] = "first_night"
	G.end_update("带回家等待第一夜选择")
	_first_night()


func _first_night() -> void:
	_clear_ui()
	_scene.set_state("home", 3, 0, G.s["items"])
	for d in _views:
		d.visible = false
	var me: DogView = _views[_chosen]
	me.visible = true
	me.modulate.a = 1.0
	me.position = BED_SPOT
	me.base_scale = 1.0
	me.pose = "lie"
	me.expr = "sad"
	me.interactive = false
	Sfx.music("night")
	var p := _panel(Vector2(560, 120), Vector2(520, 0))
	var v: VBoxContainer = p.get_child(0)
	v.add_child(UI.label("第一夜", 24, UI.INK))
	v.add_child(UI.wrap_label("%s在新窝里转了好几圈，怎么也睡不着。\n关灯以后，黑暗里传来小小的呜咽声。" % G.s["name"], 17, UI.INK, 480))
	var a := UI.button("起来陪它", 16, 480, 42)
	a.pressed.connect(func(): _night_choice(true))
	v.add_child(a)
	var b := UI.button("让它自己适应", 16, 480, 42)
	b.pressed.connect(func(): _night_choice(false))
	v.add_child(b)


func _night_choice(stay: bool) -> void:
	if G.s.get("prologue", "") == "done":
		return
	G.begin_update()
	G.s["prologue"] = "done"
	_clear_ui()
	var me: DogView = _views[_chosen]
	var txt := ""
	if stay:
		G.apply_fx({"attach": 10, "bond": 8, "mood": 10})
		me.pose = "sleep"
		me.expr = "sleepy"
		me.hearts(3)
		txt = "你在窝边坐下，把手伸过去。它闻了闻，把小脑袋搁在你的手心里，很快就睡着了。\n\n它的呼吸很轻，暖暖的。"
	else:
		G.apply_fx({"attach": -10, "mood": -4})
		me.pose = "sleep"
		me.expr = "sleepy"
		txt = "呜咽声持续了很久，后来渐渐小了。\n\n天亮的时候，你发现它睡在离你房门最近的地方。"
	G.unlock("first_night")
	G.take_photo("%s回家的第一夜" % G.s["name"], "sleep", "", "story", "first_night", {"memory_tag": "first_night", "period": 3})
	G.end_update("第一夜选择完成")
	var p := _panel(Vector2(560, 120), Vector2(520, 0))
	var v: VBoxContainer = p.get_child(0)
	v.add_child(UI.wrap_label(txt, 17, UI.INK, 480))
	var b := UI.button("迎接第一个早晨", 17, 220, 44)
	b.pressed.connect(func(): go.emit("play"))
	v.add_child(b)

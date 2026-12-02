class_name MiniGame
extends Control
## Six rules share the current dog's renderer and one modal settlement gate.
signal finished(quality: float)

const SKIP_QUALITY := 0.75
const PW := 800.0
const PH := 520.0
const ORIGIN := Vector2((UI.W - PW) * 0.5, (UI.H - PH) * 0.5)
const GESTURES := ["坐下", "握手", "趴下", "转圈"]
var kind := "timing"
var title := ""
var def: Dictionary = {}
var action_id := ""
var running := false
var _paused := false
var _settled := false
var _t := 0.0
var _flash := 0.0
var _flash_col := Color.WHITE
var _font: Font
var _area := Rect2(30, 120, PW - 60, 260)
var _result_t := -1.0
var _result_q := 0.0
var _msg := ""
var _reply := ""
var _dog: DogView
var _front: Node2D
var _prop := ""
var _food := "food_basic"
var _toy := "play"
var _cursor := Vector2(-100, -100)
var _response_t := 0.0
var _gesture := -1
var _pos := 0.0
var _dir := 1.0
var _center := 0.5
var _half := 0.15
var _hits := 0
var _good := 0
var _need := 10
var _beat := 0.62
var _tap_at := -1.0
var _bubbles: Array = []
var _limit := 8.0
var _throw := 0
var _catches := 0
var _fr_t := 0.0
var _fr_from := Vector2.ZERO
var _fr_to := Vector2.ZERO
var _dog_x := 400.0
var _target_x := 400.0
var _fr_state := ""
var _seq: Array = []
var _show_i := -1
var _input_i := 0
var _simon_ok := 0
var _simon_phase := "show"
var _simon_btns: Array = []
var _step := 0.85
var _brush := 0.0
var _last_mouse := Vector2.ZERO
var _stroking := false
var _fur: Array = []
var _skip_btn: Button
var _pause_btn: Button
var _questions: Array = []
var _round := 0
var _choice_target := 0
var _choice_clock := 0.0
var _choice_feedback := ""

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	_font = UI.font()
	_front = Node2D.new()
	_front.position = ORIGIN
	_front.draw.connect(_draw_front)
	add_child(_front)
	_pause_btn = UI.button("暂停 · Esc", 14)
	_pause_btn.position = ORIGIN + Vector2(32, PH - 48)
	_pause_btn.size = Vector2(122, 32)
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.pressed.connect(_toggle_pause)
	add_child(_pause_btn)
	_skip_btn = UI.button("跳过 · 按「不错」结算", 14)
	_skip_btn.position = ORIGIN + Vector2(PW - 242, PH - 48)
	_skip_btn.size = Vector2(210, 32)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(func(): _finish(SKIP_QUALITY))
	add_child(_skip_btn)

func start(p_kind: String, p_def: Dictionary, p_action: String = "") -> void:
	if is_instance_valid(_dog): return
	kind = p_kind
	def = p_def.duplicate(true)
	action_id = p_action
	if action_id == "":
		for aid in DB.ACTIONS:
			if DB.ACTIONS[aid].get("name", "") == def.get("name", ""):
				action_id = aid
				break
	title = String(def.get("name", ""))
	# Configure before entering the tree: no crossfade from the default red puppy.
	_dog = DogView.new()
	_dog.interactive = false
	_dog.idle_enabled = false
	_dog.base_scale = 1.4
	_dog.setup_from_state()
	_dog.animated = bool(G.settings.get("motion", true))
	_food = String(G.s.get("food", "food_basic"))
	var chosen_toy := G.toy_for("play")
	if chosen_toy != "": _toy = chosen_toy
	_prop = {"rollball": "rollball", "walk": "walk", "hike": "walk", "play": _toy, "train": "treat", "potty": "pee_pad"}.get(action_id, action_id)
	_dog.position = ORIGIN + Vector2(350, 355)
	_dog.hold("lie" if kind == "brush" else ("sit" if kind in ["timing", "simon"] else "stand"), 999)
	add_child(_dog)
	move_child(_dog, 0)
	running = true
	match kind:
		"timing":
			_half = float(def.get("width", 0.26)) * 0.5
			_center = randf_range(0.25 + _half, 0.75 - _half)
		"rhythm":
			_need = int(def.get("count", 10))
			_beat = 0.8 if _dog.age >= 10 else 0.62
			_dog.position.x = ORIGIN.x + 285
		"bubbles":
			_make_targets(int(def.get("count", 6)))
			_limit = 4.0 + _bubbles.size() * 0.9
		"frisbee":
			_dog.position.x = ORIGIN.x + _dog_x
			_next_throw()
		"simon":
			_step = 1.1 if _dog.age >= 10 else 0.85
			for i in (3 if _dog.age < 2 else 4): _seq.append(randi() % GESTURES.size())
			_build_simon_buttons()
		"brush":
			_limit = 7.0
		"scent", "memory":
			_questions = LifePlans.memory_questions(G.s) if kind == "memory" else []
			_need = _questions.size() if kind == "memory" else 3
			_build_choice_buttons()
			_choice_round()
	_dog._sync_art()
	queue_redraw()

func _process(delta: float) -> void:
	if not running or _paused: return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 3.0)
	_response_t = maxf(0.0, _response_t - delta)
	if _result_t >= 0.0:
		_result_t += delta
		if _result_t >= 1.0 and not _settled:
			_settled = true
			running = false
			finished.emit(_result_q)
	else:
		match kind:
			"timing":
				_pos = clampf(_pos + _dir * float(def.get("speed", 1.0)) * 0.9 * delta, 0, 1)
				if _pos >= 1 or _pos <= 0: _dir *= -1
			"rhythm": _animate_rhythm(delta)
			"bubbles":
				if _t > _limit: _finish(float(_hits) / maxf(1, _bubbles.size()))
			"frisbee": _process_frisbee(delta)
			"simon": _process_simon()
			"scent":
				if _simon_phase == "show":
					_choice_clock += delta
					_dog.position.x = move_toward(_dog.position.x, ORIGIN.x + 150 + _choice_target * 190, delta * 170)
					if _choice_clock >= (2.8 if _dog.age >= 10 else 2.4):
						_simon_phase = "return"
				elif _simon_phase == "return":
					_dog.position.x = move_toward(_dog.position.x, ORIGIN.x + 340, delta * 170)
					if is_equal_approx(_dog.position.x, ORIGIN.x + 340):
						_simon_phase = "input"
						_dog.hold("sit", 999)
						for b in _simon_btns: b.disabled = false
			"brush":
				for f in _fur:
					f["p"] += Vector2(0, -18) * delta
					f["t"] += delta
				_fur = _fur.filter(func(f): return float(f["t"]) < 0.8)
				if _t > _limit or _brush >= 1: _finish(clampf(_brush, 0, 1))
	if kind == "simon": _animate_gesture(delta)
	_front.queue_redraw()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not running or not is_visible_in_tree() or not event is InputEventKey: return
	# Modal key ownership prevents focused buttons and the game behind it also reacting.
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo or _result_t >= 0: return
	if event.keycode == KEY_ESCAPE:
		_toggle_pause()
	elif not _paused:
		if event.is_action_pressed("confirm"):
			if kind == "timing": _lock_timing()
			elif kind == "rhythm": _tap_rhythm()
		elif kind == "simon" and event.keycode >= KEY_1 and event.keycode <= KEY_4:
			_simon_press(event.keycode - KEY_1)
		elif kind in ["scent", "memory"] and event.keycode >= KEY_1 and event.keycode <= KEY_3:
			_choice_press(event.keycode - KEY_1)

func _gui_input(event: InputEvent) -> void:
	if not running or _paused or _result_t >= 0: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = event.position - ORIGIN
		_stroking = event.pressed and _care_hit(mp)
		_last_mouse = mp
		if not event.pressed or not Rect2(30, 120, PW - 60, 330).has_point(mp): return
		match kind:
			"timing": _lock_timing()
			"rhythm": _tap_rhythm()
			"bubbles": _pop_target(mp)
		accept_event()
	elif event is InputEventMouseMotion:
		_cursor = event.position - ORIGIN
		if kind == "frisbee": _target_x = clampf(_cursor.x, 160, PW - 160)
		elif kind == "brush":
			if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) and _stroking and _care_hit(_cursor) and _care_hit(_last_mouse):
				var d := _cursor.distance_to(_last_mouse)
				if d < 80:
					_brush += minf(d, 24) / 1100.0
					_dog._pet_blink = 0.18
					if _fur.size() < 18: _fur.append({"p": _cursor, "t": 0.0})
			_last_mouse = _cursor

func _toggle_pause() -> void:
	if not running or _result_t >= 0: return
	_paused = not _paused
	_stroking = false
	_dog.motion_paused = _paused
	_pause_btn.text = "继续 · Esc" if _paused else "暂停 · Esc"
	for b in _simon_btns: b.disabled = _paused or _simon_phase != "input"
	_front.queue_redraw()
	queue_redraw()

func _finish(q: float) -> void:
	if not running or _result_t >= 0 or _settled: return
	_paused = false
	_dog.motion_paused = false
	_result_q = clampf(q, 0, 1)
	_result_t = 0.0
	_skip_btn.disabled = true
	_pause_btn.disabled = true
	for b in _simon_btns: b.visible = false
	_dog.paw_lift = 0
	_gesture = -1
	_dog.hold("lie" if kind == "brush" else "sit", 999)
	_dog.expr = "happy"
	_dog._pet_blink = 0.6
	_dog.hearts(2)
	_msg = "很好！" if q >= 0.85 else ("不错" if q >= 0.5 else "慢慢来")
	_reply = {"timing": "它摇了摇尾巴，靠近你的手。", "rhythm": "它停在你身边，尾巴轻轻摇着。", "bubbles": "它抖抖毛，安静地看着你。", "frisbee": "它在你脚边坐下，等你收好飞盘。", "simon": "它望着你的手，等着下一次夸奖。", "brush": "它眯起眼睛，放松地靠着你。"}.get(kind, "它靠在你身边。")
	Sfx.play("good", 1.0 if q >= 0.85 else 0.9)
	_front.queue_redraw()
	queue_redraw()

func _lock_timing() -> void:
	var d := absf(_pos - _center)
	_finish(1.0 if d <= _half * 0.35 else clampf(1 - (d - _half * 0.35) / (_half * 1.6), 0, 1))

func _beat_phase() -> float:
	return fmod(_t, _beat) / _beat

func _tap_rhythm() -> void:
	# Mouse + keyboard in the same beat counts once.
	if _t - _tap_at < _beat * 0.45: return
	_tap_at = _t
	_hits += 1
	var ph := _beat_phase()
	if minf(ph, 1 - ph) < 0.16:
		_good += 1
		_flash_col = UI.GOOD
		Sfx.play("pop")
	else: _flash_col = UI.BAD
	_flash = 0.6
	_response_t = 0.4
	if _hits >= _need: _finish(float(_good) / _need)

func _animate_rhythm(delta: float) -> void:
	var moving := _response_t > 0
	var p := "walk" if action_id in ["walk", "hike", "waves"] else ("stand" if moving else "sit")
	if action_id == "rollball": p = "walk" if moving else "lie"
	if action_id in ["play", "butterfly"] and moving: p = _dog.safe_pose("run")
	_dog.pose = p
	_dog._walk_phase += delta * (6 if _dog.age >= 10 else 10)
	_dog.position.x = ORIGIN.x + 285 + sin(_t * 2) * (8 if _dog.age >= 10 else 20)

func _care_hit(mp: Vector2) -> bool:
	if not is_instance_valid(_dog): return false
	var region := _dog.hit_region(mp - (_dog.position - ORIGIN))
	return region == "head" if action_id == "dental" else region in ["body", "belly"]

func _make_targets(n: int) -> void:
	var dig := action_id in ["dig", "garden_dig", "stream"]
	var candidates: Array[Vector2] = []
	var bounds := _dog.visual_bounds()
	for y in range(14, int(bounds.size.y) - 8, 13):
		for x in range(12, int(bounds.size.x) - 8, 13):
			var p := bounds.position + Vector2(x, y)
			if _dog.hit_region(p) in ["body", "belly"]: candidates.append(p + _dog.position - ORIGIN)
	for i in n:
		var at := Vector2(180 + i * 440.0 / maxf(1, n - 1), 343 + (i % 2) * 18) if dig else Vector2(350, 290)
		if not dig and not candidates.is_empty():
			var best := -1.0
			for p in candidates:
				var distance := p.distance_squared_to(Vector2(350, 295)) if _bubbles.is_empty() else INF
				for b in _bubbles: distance = minf(distance, p.distance_squared_to(b["p"]))
				if distance > best:
					best = distance
					at = p
			candidates.erase(at)
		_bubbles.append({"p": at, "r": 18.0 if _dog.age < 1 else 22.0, "alive": true})

func _pop_target(mp: Vector2) -> void:
	for b in _bubbles:
		if b["alive"] and mp.distance_to(b["p"]) <= float(b["r"]) + 4:
			b["alive"] = false
			_hits += 1
			Sfx.play("pop")
			if _hits == _bubbles.size(): _finish(clampf(1 - maxf(0, _t - _limit * 0.6) / _limit, 0.75, 1))
			break

func _next_throw() -> void:
	_fr_from = Vector2(115, 320)
	_fr_to = Vector2(randf_range(175, PW - 175), 334)
	_fr_t = 0
	_fr_state = "fly"

func _process_frisbee(delta: float) -> void:
	if Input.is_action_pressed("sel_left"): _target_x -= delta * 300
	if Input.is_action_pressed("sel_right"): _target_x += delta * 300
	_target_x = clampf(_target_x, 160, PW - 160)
	var dx := _target_x - _dog_x
	_dog_x += signf(dx) * minf(absf(dx), delta * (330 if DogBehavior.can_run(_dog.age, _dog.energy, _dog.unwell, _dog.fragile) else 160))
	_dog.position.x = ORIGIN.x + _dog_x
	_dog.facing = signf(dx) if absf(dx) > 3 else _dog.facing
	_dog.pose = _dog.safe_pose("run") if absf(dx) > 4 else "stand"
	_dog._walk_phase += delta * 15
	if _fr_state == "fly":
		_fr_t += delta / 1.5
		if _fr_t >= 1:
			var ok := absf(_dog_x - _fr_to.x) < 56
			if ok: _catches += 1
			_flash_col = UI.GOOD if ok else UI.BAD
			_flash = 0.7
			Sfx.play("good" if ok else "pop")
			_throw += 1
			_fr_state = "wait"
			_fr_t = 0
	elif _fr_state == "wait":
		_fr_t += delta
		if _fr_t > 0.6:
			if _throw >= 3:
				_fr_state = "done"
				_finish(float(_catches) / 3)
			else: _next_throw()

func _frisbee_pos() -> Vector2:
	var p := _fr_from.lerp(_fr_to, clampf(_fr_t, 0, 1))
	p.y -= sin(clampf(_fr_t, 0, 1) * PI) * 168
	return p

func _build_simon_buttons() -> void:
	for i in GESTURES.size():
		var b := UI.button("%d · %s" % [i + 1, GESTURES[i]], 16)
		b.position = ORIGIN + Vector2(70 + i * 170, 404)
		b.size = Vector2(150, 42)
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _simon_press(i))
		add_child(b)
		_simon_btns.append(b)

func _build_choice_buttons() -> void:
	for i in 3:
		var b := UI.button("", 15)
		b.position = ORIGIN + Vector2(120 + i * 190, 404)
		b.size = Vector2(180, 42)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _choice_press(i))
		add_child(b)
		_simon_btns.append(b)

func _choice_round() -> void:
	if _need <= 0:
		_finish(SKIP_QUALITY)
		return
	_choice_clock = 0
	_choice_target = randi() % 3
	_simon_phase = "show" if kind == "scent" else "input"
	_dog.hold("walk" if kind == "scent" else "lie", 999)
	_dog.base_scale = 1.0
	_dog.position = ORIGIN + Vector2(340 if kind == "scent" else 105, 369)
	for i in _simon_btns.size():
		var b: Button = _simon_btns[i]
		b.disabled = _simon_phase != "input"
		b.text = "%d · 这个碗" % (i + 1) if kind == "scent" else "%d · %s" % [i + 1, _questions[_round]["choices"][i]["text"]]

func _choice_press(index: int) -> void:
	if not running or _paused or _result_t >= 0 or _simon_phase != "input" or index not in [0, 1, 2]: return
	var ok: bool = index == _choice_target if kind == "scent" else _questions[_round].get("accepted", [_questions[_round]["correct"]]).has(_questions[_round]["choices"][index]["id"])
	if ok: _good += 1
	_choice_feedback = ("找到了！" if ok else "再慢慢观察它的线索。") if kind == "scent" else String(_questions[_round]["evidence"])
	_flash_col = UI.GOOD if ok else UI.BAD
	_flash = 0.8
	_round += 1
	if _round >= _need: _finish(float(_good) / _need)
	else: _choice_round()

func _process_simon() -> void:
	if _simon_phase != "show": return
	var i := int(_t / _step)
	if i >= _seq.size():
		_simon_phase = "input"
		for b in _simon_btns: b.disabled = false
	elif _show_i != i:
		_show_i = i
		_do_gesture(int(_seq[i]))

func _do_gesture(idx: int) -> void:
	_gesture = idx
	_response_t = _step * 0.9
	_dog.hold("lie" if idx == 2 else ("walk" if idx == 3 else "sit"), 999)

func _animate_gesture(delta: float = 1.0 / 60.0) -> void:
	_dog.paw_lift = sin(clampf(_response_t / _step, 0, 1) * PI) * 17 if _gesture == 1 else 0.0
	if _gesture == 3 and _response_t > 0:
		_dog.facing = -1 if _response_t > _step * 0.4 else 1
		_dog._walk_phase += delta * 6
	else: _dog.facing = 1

func _simon_press(idx: int) -> void:
	if _paused or _simon_phase != "input" or _result_t >= 0 or not running: return
	var ok := idx == int(_seq[_input_i])
	if ok: _simon_ok += 1
	_do_gesture(idx)
	_flash_col = UI.GOOD if ok else UI.BAD
	_flash = 0.5
	Sfx.play("pop")
	_input_i += 1
	if _input_i >= _seq.size(): _finish(float(_simon_ok) / _seq.size())

func _hint() -> String:
	match kind:
		"timing": return "指针进入绿色区域时，点击画面 / 空格"
		"rhythm": return "右侧光环变绿时，点击画面 / 空格  ·  %d / %d" % [_hits, _need]
		"bubbles": return ("点击脚边的圆点" if action_id in ["dig", "garden_dig", "stream"] else "点击它身上的" + ("泡泡" if action_id == "bath" else "护理圆点")) + "  ·  %d / %d  ·  剩余 %.1f 秒" % [_hits, _bubbles.size(), maxf(0, _limit - _t)]
		"frisbee": return "移动鼠标 / ← →，带它走到圆形落点  ·  %d / 3" % _throw
		"simon": return "先看动作，记住顺序" if _simon_phase == "show" else "按顺序点击指令 / 数字 1–4  ·  %d / %d" % [_input_i, _seq.size()]
		"brush": return ("按住左键，在它头部轻轻来回护理" if action_id == "dental" else "按住左键，在它身体上轻轻来回" + ("按摩" if action_id == "massage" else "梳毛")) + "  ·  剩余 %.1f 秒" % maxf(0, _limit - _t)
		"scent": return ("观察它停下来嗅闻的碗" if _simon_phase == "show" else ("等它回到你身边" if _simon_phase == "return" else "它刚才闻了哪只碗？点击按钮 / 数字 1–3")) + "  ·  %d / %d" % [mini(_round + 1, _need), _need]
		"memory": return "回想你们实际经历过的事  ·  点击按钮 / 数字 1–3  ·  %d / %d" % [_round + 1, _need]
	return ""

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.10, 0.06, 0.52))
	draw_set_transform(ORIGIN)
	draw_style_box(UI.box(UI.PAPER, Color(0.62, 0.50, 0.40, 0.8), 20, 2, 0), Rect2(0, 0, PW, PH))
	draw_string(UI.bold(), Vector2(32, 39), title, HORIZONTAL_ALIGNMENT_LEFT, 300, 25, UI.INK)
	if _dog:
		draw_string(_font, Vector2(350, 37), "%s · %s · %s" % [G.s.get("name", ""), DB.COATS[_dog.coat]["name"], "轻缓陪伴" if _dog.age >= 10 or _dog.unwell else "一起玩一会儿"], HORIZONTAL_ALIGNMENT_RIGHT, PW - 382, 14, UI.INK_SOFT)
	draw_line(Vector2(32, 53), Vector2(PW - 32, 53), Color(UI.INK_SOFT, 0.18), 1)
	draw_string(_font, Vector2(0, 82), _hint() if _result_t < 0 else "谢谢你陪它一起完成", HORIZONTAL_ALIGNMENT_CENTER, PW, 16, UI.INK)
	var col := Color(0.89, 0.92, 0.84, 0.6) if kind in ["rhythm", "frisbee"] else Color(0.93, 0.89, 0.81, 0.55)
	draw_style_box(UI.box(col, Color.TRANSPARENT, 16, 0, 0), _area)
	draw_style_box(UI.box(Color(0.76, 0.68, 0.54, 0.12), Color.TRANSPARENT, 40, 0, 0), Rect2(90, 334, PW - 180, 38))
	if kind == "timing":
		_icon(self, _food if action_id == "feed" else _prop, Vector2(570, 265), 108)
		if action_id == "feed": _icon(self, "feed", Vector2(460, 332), 92)
		if action_id == "potty": _icon(self, "pee_pad", Vector2(350, 351), 105)
	elif kind in ["bubbles", "brush"]: _icon(self, _prop, Vector2(636, 258), 95)
	elif kind == "scent":
		for i in 3:
			var at := Vector2(210 + i * 190, 245)
			_icon(self, "feed", at, 100)
			if _simon_phase == "show" and i == _choice_target:
				draw_arc(at, 58 + sin(_choice_clock * 4) * 5, 0, TAU, 32, UI.ACCENT, 3, true)
				draw_string(_font, at + Vector2(-70, -68), "嗅嗅……", HORIZONTAL_ALIGNMENT_CENTER, 140, 18, UI.ACCENT)
		if _choice_feedback != "": draw_string(_font, Vector2(100, 151), _choice_feedback, HORIZONTAL_ALIGNMENT_CENTER, 600, 16, UI.INK_SOFT)
	elif kind == "memory" and not _questions.is_empty():
		var question: Dictionary = _questions[mini(_round, _questions.size() - 1)]
		draw_string(UI.bold(), Vector2(160, 181), question["text"], HORIZONTAL_ALIGNMENT_CENTER, 590, 23, UI.ACCENT)
		for i in 3:
			var choice: Dictionary = question["choices"][i]
			var icon := String(choice["id"])
			if DB.PLACES.has(icon): icon = {"park": "walk", "cafe": "chat", "beach": "waves", "mountain": "hike"}.get(icon, "nap")
			_icon(self, icon, Vector2(280 + i * 170, 280), 82)
		if _choice_feedback != "": draw_string(_font, Vector2(170, 365), _choice_feedback, HORIZONTAL_ALIGNMENT_CENTER, 560, 15, UI.INK_SOFT)
	elif kind == "simon":
		_icon(self, "treat", Vector2(643, 302), 64)
		var cue: String = GESTURES[int(_seq[_show_i])] if _simon_phase == "show" and _show_i >= 0 and _show_i < _seq.size() else "轮到你了"
		draw_string(UI.bold(), Vector2(510, 202), cue, HORIZONTAL_ALIGNMENT_CENTER, 240, 27, UI.ACCENT)
		draw_string(_font, Vector2(510, 232), "你的手势 · %d / %d" % [_show_i + 1, _seq.size()] if _simon_phase == "show" else "你的手势", HORIZONTAL_ALIGNMENT_CENTER, 240, 13, UI.INK_SOFT)
	elif kind == "frisbee" and _fr_state == "fly":
		draw_arc(_fr_to + Vector2(0, 20), 30, 0, TAU, 48, UI.ACCENT, 3, true)
		draw_string(_font, _fr_to + Vector2(-42, 52), "到这里", HORIZONTAL_ALIGNMENT_CENTER, 84, 14, UI.INK_SOFT)
	if kind == "rhythm":
		var c := Vector2(630, 245)
		var ph := _beat_phase()
		var near := minf(ph, 1 - ph) < 0.16
		draw_arc(c, 55, 0, TAU, 48, Color(UI.INK_SOFT, 0.25), 3, true)
		draw_arc(c, 75 - ph * 24, 0, TAU, 48, UI.GOOD if near else UI.ACCENT, 5, true)
		_icon(self, _prop, c, 66)
		draw_string(_font, Vector2(550, 345), "跟着节奏", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, UI.GOOD if near else UI.INK_SOFT)
	if _result_t < 0:
		if kind == "timing":
			var x := 100.0
			var w := PW - 200
			draw_style_box(UI.box(UI.PAPER_DARK, Color.TRANSPARENT, 10, 0, 0), Rect2(x, 404, w, 24))
			draw_style_box(UI.box(UI.GOOD, Color.TRANSPARENT, 8, 0, 0), Rect2(x + (_center - _half) * w, 404, _half * 2 * w, 24))
			draw_line(Vector2(x + _pos * w, 394), Vector2(x + _pos * w, 437), UI.INK, 4)
		elif kind == "brush":
			draw_style_box(UI.box(UI.PAPER_DARK, Color.TRANSPARENT, 7, 0, 0), Rect2(150, 410, 500, 13))
			draw_style_box(UI.box(UI.GOOD, Color.TRANSPARENT, 7, 0, 0), Rect2(150, 410, 500 * clampf(_brush, 0, 1), 13))
		elif kind in ["rhythm", "frisbee"]:
			var n := _need if kind == "rhythm" else 3
			for i in n:
				var good := _good if kind == "rhythm" else _catches
				var done := _hits if kind == "rhythm" else _throw
				draw_circle(Vector2(PW / 2 - (n - 1) * 13 + i * 26, 420), 6, UI.GOOD if i < good else (UI.BAD if i < done else UI.PAPER_DARK))
	draw_set_transform(Vector2.ZERO)

func _icon(canvas: CanvasItem, id: String, at: Vector2, side: float) -> void:
	var tex := UI.icon_tex(id)
	if tex:
		var sz := tex.get_size() * (side / maxf(tex.get_width(), tex.get_height()))
		canvas.draw_texture_rect(tex, Rect2(at - sz / 2, sz), false)
	else:
		canvas.draw_circle(at, side * 0.25, Color(UI.ACCENT, 0.2))

func _draw_front() -> void:
	if not running: return
	if kind == "rhythm" and _flash > 0 and _result_t < 0:
		_front.draw_arc(Vector2(630, 245), 83, 0, TAU, 48, Color(_flash_col, _flash), 5, true)
	if kind == "bubbles" and _result_t < 0:
		for b in _bubbles:
			if not b["alive"]: continue
			var p: Vector2 = b["p"]
			var r: float = b["r"]
			_front.draw_circle(p, r, Color(0.60, 0.83, 0.95, 0.57) if action_id == "bath" else Color(0.72, 0.80, 0.49, 0.65))
			_front.draw_arc(p, r, 0, TAU, 32, Color(1, 1, 1, 0.95), 2, true)
			_front.draw_circle(p + Vector2(-r * 0.30, -r * 0.30), r * 0.18, Color.WHITE)
	elif kind == "frisbee" and _fr_state == "fly" and _result_t < 0:
		_icon(_front, "frisbee", _frisbee_pos(), 67)
	elif kind == "rhythm" and _result_t < 0:
		var item := _toy if action_id == "play" else ("rollball" if action_id == "rollball" else _prop)
		var at := Vector2(430 + sin(_t * 3) * 25, 338)
		if action_id in ["butterfly", "waves"]: at.y = 272 + sin(_t * 2) * 15
		_icon(_front, item, at, 62)
		if action_id in ["walk", "hike"]:
			var spec := DogArt.profile(_dog.coat, _dog.age, _dog._sprite_pose())
			var bounds := _dog._sprite_rect(_dog._sprite()) if _dog._sprite() else Rect2(-80, -154, 160, 154)
			var neck := _dog.position - ORIGIN + (bounds.position + bounds.size * Vector2(spec["neck"])) * _dog.size_scale()
			_front.draw_polyline(PackedVector2Array([neck, neck + Vector2(45, -36), Vector2(448, 250)]), Color(0.69, 0.34, 0.27), 2, true)
	elif kind == "brush" and _result_t < 0:
		for f in _fur: _front.draw_circle(f["p"], 3, Color(UI.ACCENT, 1 - float(f["t"]) / 0.8))
		if _area.has_point(_cursor): _icon(_front, _prop, _cursor + Vector2(16, 0), 48)
	if _result_t >= 0:
		_front.draw_style_box(UI.box(UI.PAPER_DARK, Color.TRANSPARENT, 12, 0, 0), Rect2(45, 393, PW - 90, 60))
		_front.draw_string(UI.bold(), Vector2(64, 432), _msg, HORIZONTAL_ALIGNMENT_LEFT, 135, 26, UI.ACCENT)
		_front.draw_string(_font, Vector2(206, 429), _reply, HORIZONTAL_ALIGNMENT_LEFT, PW - 265, 16, UI.INK)
	if _paused:
		_front.draw_style_box(UI.box(Color(0.98, 0.95, 0.89, 0.96), UI.PAPER_DARK, 14, 1, 0), Rect2(180, 172, 440, 135))
		_front.draw_string(UI.bold(), Vector2(180, 220), "暂停了，慢慢来", HORIZONTAL_ALIGNMENT_CENTER, 440, 26, UI.INK)
		_front.draw_string(_font, Vector2(180, 265), "按 Esc / 继续，或跳过这一次", HORIZONTAL_ALIGNMENT_CENTER, 440, 16, UI.INK_SOFT)

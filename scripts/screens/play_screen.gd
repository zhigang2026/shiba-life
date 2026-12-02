extends Control
## 主游戏界面：场景 + 狗 + HUD + 行动卡片。
## 流程：选动作 →（小游戏）→ 结算与反应 → 事件队列 → 推进时段 →（一天结束）日结算 → 新一天的里程碑/事件。

signal go(screen: String)

var _scene: SceneView
var _dog: DogView
var _hud: Control
var _overlay: Control

var _lbl_dog: Label
var _lbl_date: Label
var _lbl_money: Label
var _lbl_goal: Label
var _dots: PeriodDots
var _bars: Dictionary = {}
var _lbl_health: Label
var _lbl_care: Label
var _lbl_bond: Label
var _lbl_treats: Label
var _lbl_place: Label
var _actions: HBoxContainer
var _card_w := 98.0
var _skip_btn: Button
var _photo_btn: Button
var _speech: PanelContainer
var _speech_lbl: Label
var _speech_t := 0.0

var _queue: Array = []
var _busy := false
var _mini: MiniGame
var _mini_serial := 0
var _last_place := ""
var _last_room := ""
var _rooms_box: GridContainer
var _rooms_key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if int(G.s["period"]) >= 4:
		G.begin_update()
		var summary := G.end_day()
		G.ensure_flow()["active"] = {"type": "summary", "sum": summary}
		G.end_update("恢复日末检查点")
	_scene = SceneView.new()
	add_child(_scene)
	_dog = DogView.new()
	# Configure the adopted dog before its first frame, avoiding a default puppy flash.
	_dog.setup_from_state()
	_dog.autonomous = true
	_dog.min_x = 330.0
	_dog.max_x = 860.0
	_dog.position = Vector2(560, 560)
	_dog.clicked.connect(_on_dog_clicked)
	_scene.actor_layer.add_child(_dog)
	_build_hud()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	G.changed.connect(_refresh)
	_refresh()
	_queue = G.ensure_flow()["queue"]
	_start_period()
	if not G.ensure_flow()["active"].is_empty():
		_dispatch_item(G.ensure_flow()["active"])
	elif not _queue.is_empty():
		_run_queue()
	elif G.s["done"] or int(G.s["period"]) >= 4:
		G.begin_update()
		var previous: Dictionary = G.s.get("last_action", {})
		if not previous.is_empty():
			_queue_after_action(previous)
		else:
			_queue.append({"type": "advance"})
		G.end_update("恢复动作后的流程")
		_run_queue()
	elif int(G.s["day"]) == 0 and int(G.s["period"]) == 0 and not G.s["seen"].has("tutorial"):
		G.begin_update()
		G.s["seen"]["tutorial"] = 0
		_queue.append({"type": "tutorial"})
		_push_milestone("day:0")
		G.end_update("第一天引导")
		_run_queue()
	elif G.s["final_day"]:
		_queue.append({"type": "final"})
		_run_queue()


func _exit_tree() -> void:
	if G.changed.is_connected(_refresh):
		G.changed.disconnect(_refresh)


# ================================================================== HUD
func _build_hud() -> void:
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	# 顶栏
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UI.box(Color(0.99, 0.96, 0.90, 0.88), Color(0, 0, 0, 0), 0, 0, 8))
	top.position = Vector2.ZERO
	top.size = Vector2(UI.W, 84)
	top.custom_minimum_size = Vector2(UI.W, 84)
	_hud.add_child(top)
	var rows := UI.vbox(2)
	top.add_child(rows)
	var th := UI.hbox(18)
	rows.add_child(th)
	_lbl_dog = UI.label("", 18, UI.INK)
	_lbl_dog.add_theme_font_override("font", UI.bold())
	_lbl_dog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_dog.clip_text = true
	th.add_child(_lbl_dog)
	_lbl_date = UI.label("", 16, UI.INK_SOFT)
	th.add_child(_lbl_date)
	_lbl_money = UI.label("", 18, UI.INK)
	_lbl_money.custom_minimum_size.x = 110
	_lbl_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	th.add_child(_lbl_money)
	var tools := UI.hbox(12)
	rows.add_child(tools)
	_dots = PeriodDots.new()
	_dots.custom_minimum_size = Vector2(172, 36)
	tools.add_child(_dots)
	_lbl_goal = UI.label("", 14, UI.INK_SOFT)
	_lbl_goal.clip_text = true
	_lbl_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(_lbl_goal)
	_photo_btn = UI.button("拍照", 14, 56, 32)
	_photo_btn.pressed.connect(_manual_photo)
	tools.add_child(_photo_btn)
	for pair in [["相册", "_open_album"], ["计划", "_open_plan"], ["档案", "_open_profile"], ["菜单", "_open_menu"]]:
		var b := UI.button(pair[0], 14, 56, 32)
		b.pressed.connect(Callable(self, pair[1]))
		tools.add_child(b)
	# 左侧状态
	var np := PanelContainer.new()
	np.add_theme_stylebox_override("panel", UI.box(Color(0.99, 0.96, 0.90, 0.86), Color(0.62, 0.50, 0.40, 0.35), 14, 1, 12))
	np.position = Vector2(12, 96)
	np.custom_minimum_size = Vector2(236, 0)
	_hud.add_child(np)
	var nv := UI.vbox(5)
	np.add_child(nv)
	for k in DB.NEED_KEYS:
		var row := UI.hbox(8)
		var l := UI.label(String(DB.NEEDS[k]["name"]), 14, UI.INK)
		l.custom_minimum_size = Vector2(36, 0)
		row.add_child(l)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(160, 14)
		pb.show_percentage = false
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.add_theme_stylebox_override("fill", UI.box(DB.NEEDS[k]["c"], Color(0, 0, 0, 0), 6, 0, 0))
		row.add_child(pb)
		nv.add_child(row)
		_bars[k] = pb
	_lbl_health = UI.label("", 14, UI.INK)
	nv.add_child(_lbl_health)
	_lbl_care = UI.wrap_label("", 13, UI.BAD, 210)
	nv.add_child(_lbl_care)
	_lbl_bond = UI.label("", 14, UI.INK)
	nv.add_child(_lbl_bond)
	_lbl_treats = UI.label("", 13, UI.INK_SOFT)
	nv.add_child(_lbl_treats)
	# 右上：地点
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UI.box(Color(0.99, 0.96, 0.90, 0.86), Color(0.62, 0.50, 0.40, 0.35), 14, 1, 10))
	pp.position = Vector2(UI.W - 212, 96)
	pp.custom_minimum_size = Vector2(200, 0)
	_hud.add_child(pp)
	var pv := UI.vbox(6)
	pp.add_child(pv)
	_lbl_place = UI.label("", 30, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_place.add_theme_font_override("font", UI.brush_font())
	pv.add_child(_lbl_place)
	_rooms_box = GridContainer.new()
	_rooms_box.columns = 3
	_rooms_box.add_theme_constant_override("h_separation", 4)
	_rooms_box.add_theme_constant_override("v_separation", 4)
	pv.add_child(_rooms_box)
	var gb := UI.button("出门 / 换地方", 15, 0, 36)
	gb.pressed.connect(_open_map)
	pv.add_child(gb)
	# 底部行动卡片
	_actions = UI.hbox(8)
	_actions.position = Vector2(0, UI.H - 108)
	_actions.size = Vector2(UI.W, 100)
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud.add_child(_actions)
	_skip_btn = UI.button("发呆一会儿\n（跳过时段）", 12, 92, 52)
	_skip_btn.position = Vector2(UI.W - 104, UI.H - 170)
	_skip_btn.pressed.connect(_skip)
	_hud.add_child(_skip_btn)
	# 说话气泡
	_speech = PanelContainer.new()
	_speech.add_theme_stylebox_override("panel", UI.box(Color(1, 0.99, 0.95, 0.95), Color(0.62, 0.50, 0.40, 0.6), 14, 2, 12))
	_speech.visible = false
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_speech)
	_speech_lbl = UI.wrap_label("", 16, UI.INK, 360)
	_speech.add_child(_speech_lbl)


func _refresh() -> void:
	if G.s.is_empty():
		return
	_lbl_dog.text = "%s · %s · %s" % [G.s["name"], G.age_text(), G.stage()["name"]]
	_lbl_date.text = G.date_text()
	_dots.period = int(G.s["period"])
	_dots.queue_redraw()
	_lbl_money.text = "¥%d" % int(G.s["money"])
	_update_goal()
	_lbl_money.add_theme_color_override("font_color", UI.BAD if float(G.s["money"]) < 0.0 else UI.INK)
	for k in DB.NEED_KEYS:
		var pb: ProgressBar = _bars[k]
		pb.max_value = 100.0
		create_tween().tween_property(pb, "value", G.need(k), 0.35)
	var sick := G.needs_treatment()
	var htxt := "健康：%s" % G.health_word()
	if not sick.is_empty():
		htxt += "  （不舒服）"
	_lbl_health.text = htxt
	_lbl_health.add_theme_color_override("font_color", UI.BAD if (not sick.is_empty() or float(G.s["health"]) < 40.0) else UI.INK)
	_lbl_care.text = G.care_warning()
	_lbl_care.visible = _lbl_care.text != ""
	_lbl_bond.text = "羁绊：%s" % DB.bond_name(float(G.s["bond"]))
	_lbl_treats.text = "零食 %d · %s · %s" % [int(G.s["treats"]), G.weight_word(), G.personality_text()]
	_lbl_place.text = String(DB.PLACES[G.s["place"]]["name"])
	_refresh_rooms()
	_photo_btn.disabled = not G.manual_photo_ok()
	_dog.setup_from_state()
	var room := String(G.s["room"]) if G.s["place"] == "home" else ""
	var moved: bool = G.s["place"] != _last_place or room != _last_room
	_scene.set_state(String(G.s["place"]), int(G.s["period"]), G.season_index(), G.visible_items(), room)
	_scene.place_dog(_dog, moved)
	_last_place = String(G.s["place"])
	_last_room = room
	Sfx.music("night" if G.is_night() else "day")
	_build_actions()
	UI.warm_scene(String(G.s["place"]), String(G.s.get("room", "living")), G.season_index(), mini(3, int(G.s["period"]) + 1))


func _update_goal() -> void:
	var text := G.care_warning()
	if text == "":
		if G.need("hunger") < 35: text = "它肚子饿了，回家喂一餐饭吧。"
		elif G.need("energy") < 25: text = "让它休息一会儿，今天可以慢下来。"
		elif not G.needs_treatment().is_empty(): text = "它有些不舒服，可以去医院看看。"
		elif G.stage_index() == 0 and not G.has_flag("vaccinated"): text = "先熟悉新家；医院可查看疫苗进度。"
		elif G.plan_record().is_empty(): text = "这一阶段有新的陪伴计划，点「计划」选择。"
		else:
			for goal in G.plan_goals():
				if goal["count"] < goal["target"]:
					text = "陪伴计划 · %s %d/%d" % [goal["title"], goal["count"], goal["target"]]
					break
			if text == "": text = "陪伴计划已达成，点「计划」查看；也可以自在相伴。"
	_lbl_goal.text = text
	_lbl_goal.tooltip_text = text


func _open_plan() -> void:
	var panel := LifePlanPanel.new()
	_overlay.add_child(panel)
	panel.setup()


func _build_actions() -> void:
	for c in _actions.get_children():
		_actions.remove_child(c)
		c.queue_free()
	_actions.size = Vector2(UI.W, 100)
	var list := G.actions_here()
	var n := list.size() + (1 if G.s["place"] == "store" else 0)
	var gap := 8 if n <= 10 else 5
	_actions.add_theme_constant_override("separation", gap)
	_card_w = clampf((UI.W - 24.0 - gap * (n - 1)) / maxf(n, 1), 72.0, 98.0)
	for a in list:
		_actions.add_child(_action_card(String(a["id"]), bool(a["ok"]) and not _busy, String(a["reason"])))
	if G.s["place"] == "store":
		var shop := _card("店", "购物", "不占时段", true, "买零食、玩具、家具和穿戴")
		shop.pressed.connect(_open_shop)
		_actions.add_child(shop)
	_skip_btn.disabled = _busy


func _action_card(aid: String, ok: bool, reason: String) -> Button:
	var a: Dictionary = DB.ACTIONS[aid]
	var sub := ""
	var cost := G.action_cost(aid)
	if cost > 0:
		sub = "¥%d" % cost
	elif a.get("work", false):
		sub = "+¥%d" % int(float(G.s["salary"]) * G.pay_rate(aid))
	else:
		var best := ""
		var bv := 0.0
		for k in a["fx"].keys():
			if DB.NEEDS.has(k) and float(a["fx"][k]) > bv:
				bv = float(a["fx"][k])
				best = k
		sub = (String(DB.NEEDS[best]["name"]) + "↑") if best != "" else ""
	if not ok and reason != "":
		sub = reason if reason.length() <= 7 else reason.substr(0, 6) + "…"
	var tip := String(a.get("desc", ""))
	if aid == "feed":
		sub = "¥%d / 餐" % G.action_cost(aid)
		tip += "\n当前狗粮：" + String(DB.ITEMS[G.s["food"]]["name"])
	if reason != "":
		tip += "\n" + reason
	var b := _card(String(a["icon"]), String(a["name"]), sub, ok, tip, UI.icon_tex(aid))
	b.pressed.connect(func(): _on_action(aid))
	b.mouse_entered.connect(func():
		_lbl_goal.text = String(a["name"]) + " · " + (reason if reason != "" else String(a.get("desc", "")))
		_lbl_goal.tooltip_text = tip)
	b.mouse_exited.connect(_update_goal)
	return b


func _card(icon: String, title: String, sub: String, ok: bool, tip: String, icon_tex: Texture2D = null) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(_card_w, 96)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := UI.vbox(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	if icon_tex:
		var ir := TextureRect.new()
		ir.texture = icon_tex
		ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ir.custom_minimum_size = Vector2(0, 44)
		ir.modulate = Color.WHITE if ok else Color(1, 1, 1, 0.4)
		v.add_child(ir)
	else:
		var il := UI.label(icon, 30, UI.ACCENT if ok else Color(0.6, 0.55, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
		il.add_theme_font_override("font", UI.brush_font())
		v.add_child(il)
	v.add_child(UI.label(title, 15, UI.INK if ok else Color(0.55, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(sub, 12, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


# ================================================================== 动作
func _on_action(aid: String) -> void:
	if _busy:
		return
	var st := G.action_state(aid)
	if not st["ok"]:
		_say(String(st["reason"]))
		return
	var a: Dictionary = DB.ACTIONS[aid]
	var game := String(a.get("game", "none"))
	if game == "none" or G.settings["skip_games"]:
		_resolve(aid, MiniGame.SKIP_QUALITY if game != "none" else 0.85)
		return
	_set_busy(true)
	_mini_serial += 1
	_mini = MiniGame.new()
	_overlay.add_child(_mini)
	_mini.start(game, a, aid)
	var slot := G.period_key()
	var session := _mini_serial
	_mini.finished.connect(func(q): _on_mini_done(aid, q, slot, session), CONNECT_ONE_SHOT)


func _on_mini_done(aid: String, q: float, slot: String, session: int) -> void:
	if session != _mini_serial or not is_instance_valid(_mini):
		return
	_mini.queue_free()
	_mini = null
	_resolve(aid, q, slot)


func _resolve(aid: String, q: float, slot: String = "") -> void:
	_set_busy(true)
	G.begin_update()
	var res := G.do_action(aid, q, slot)
	if not res.get("applied", false):
		G.end_update("忽略重复动作")
		_set_busy(false)
		return
	var a: Dictionary = DB.ACTIONS[aid]
	# 狗的反应
	var spot := _scene.anchor(SceneLayout.action_anchor(aid))
	_dog.perform(aid, spot)
	var mood_fx := float(a["fx"].get("mood", 0.0))
	if a.get("work", false) and not a.get("remote", false):
		_dog.expr = "sad"
		_dog.emote("...", 2.0)
		Sfx.play("whine")
	elif mood_fx < 0.0:
		_dog.emote("!", 1.5)
		Sfx.play("whine", 1.1)
	else:
		_dog.hearts(2 if q < 0.8 else 4)
		if randf() < 0.5:
			Sfx.bark(G.stage_index())
		if G.stage_index() < 4 and q > 0.6 and aid in ["play", "walk", "frisbee", "treat", "waves", "hike"]:
			_dog.jump()
	var text := String(res["say"])
	var notes: Array = res["notes"]
	if not notes.is_empty():
		text += "\n" + "  ".join(notes)
	_say(text, 3.6)
	# 事件队列
	_queue_after_action(res)
	G.end_update("动作与后续事件")
	_run_queue()


func _queue_after_action(res: Dictionary) -> void:
	_push_milestone(String(res["first"]))
	if G.s["place"] == "park" and G.season_index() == 3:
		_push_milestone("first:snow")
	var e := G.pick_event("after")
	if not e.is_empty():
		_queue.append({"type": "event", "e": e, "m": false, "delay": 1.2})
	_queue.append({"type": "advance", "delay": 0.9 if e.is_empty() else 0.0})


func _skip() -> void:
	if _busy:
		return
	_set_busy(true)
	_dog.hold("lie", 3.0)
	_say("你们什么也没做，就这样待了一会儿。", 2.2)
	G.begin_update()
	G.s["done"] = true
	_queue.append({"type": "advance", "delay": 0.6})
	G.end_update("跳过时段")
	_run_queue()


func _set_busy(v: bool) -> void:
	_busy = v
	_dog.idle_enabled = not v
	_build_actions()


# ================================================================== 队列
func _push_milestone(trigger: String) -> void:
	var m := G.milestone_for(trigger)
	if not m.is_empty():
		_queue.append({"type": "event", "e": m, "m": true})


func _run_queue() -> void:
	if _queue.is_empty():
		_set_busy(false)
		_refresh()
		return
	_busy = true
	var item: Dictionary = _queue.pop_front()
	G.ensure_flow()["active"] = item
	G.checkpoint("流程节点")
	_dispatch_item(item)


func _continue_queue() -> void:
	G.ensure_flow()["active"] = {}
	G.checkpoint("确认流程节点")
	_run_queue()


func _dispatch_item(item: Dictionary) -> void:
	_set_busy(true)
	var delay := float(item.get("delay", 0.0))
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if not is_inside_tree():
			return
	match String(item["type"]):
		"event":
			if item.get("m", false) and not item.get("chosen", false) and not G.milestone_allowed(item["e"]):
				_continue_queue()
				return
			_dog.react_event(item["e"])
			var d := EventDialog.new()
			_overlay.add_child(d)
			d.setup(item["e"], bool(item["m"]), item)
			d.closed.connect(_continue_queue)
		"advance":
			_advance()
		"endday":
			_end_day()
		"summary":
			_show_day_summary(item["sum"])
		"tutorial":
			_tutorial()
		"final":
			G.ensure_flow()["active"] = {}
			G.checkpoint("进入终章")
			go.emit("ending")
		_:
			_continue_queue()


func _advance() -> void:
	G.begin_update()
	G.ensure_flow()["active"] = {}
	if G.is_night():
		var ne := G.pick_event("night")
		if not ne.is_empty():
			_queue.push_front({"type": "endday"})
			_queue.push_front({"type": "event", "e": ne, "m": false})
		else:
			_queue.push_front({"type": "endday"})
		G.end_update("夜间事件与日结算待办")
		_run_queue()
		return
	G.advance_period()
	_refresh()
	_start_period()
	G.end_update("时段与请求")
	_run_queue()


func _start_period() -> void:
	var r := G.roll_request()
	_dog.set_bubble(r)


func _end_day() -> void:
	G.begin_update()
	G.advance_period()
	var sum := G.end_day()
	G.ensure_flow()["active"] = {"type": "summary", "sum": sum}
	G.end_update("日结算与次日待办")
	_show_day_summary(sum)


func _show_day_summary(sum: Dictionary) -> void:
	_refresh()
	var m := Modal.new()
	_overlay.add_child(m)
	m.build("第 %d 天结束" % (int(sum["day"]) + 1), 520, 0, false)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(480, 410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.body.add_child(scroll)
	var content := UI.vbox(8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	if sum.get("diary") is Dictionary:
		var diary := DiaryView.new()
		content.add_child(diary)
		diary.setup(sum["diary"], 450)
	elif sum.get("scene") is Dictionary:
		var shot: Dictionary = sum["scene"]
		var preview := ScenePreview.new()
		preview.setup(shot["place"], shot.get("room", "living"), int(shot["season"]), int(shot["period"]), 280)
		content.add_child(preview)
	for l in sum["lines"]:
		content.add_child(UI.label(String(l), 16, UI.INK))
	for w in sum["warn"]:
		content.add_child(UI.wrap_label("· " + String(w), 15, UI.BAD, 460))
	if sum["warn"].is_empty():
		content.add_child(UI.label("它今天过得很好，睡得很沉。", 15, UI.GOOD))
	var terminal := bool(G.s["final_day"])
	m.body.add_child(UI.label("陪它走过最后的时光" if terminal else "明天：%s" % G.date_text(), 14, UI.INK_SOFT))
	var b := UI.button("陪着它" if terminal else "迎接新的一天", 17, 200, 44)
	b.pressed.connect(m.close)
	m.body.add_child(b)
	m.panel.position.y = 35
	Sfx.play("chime")
	m.closed.connect(func(): _after_summary(sum))


func _after_summary(sum: Dictionary) -> void:
	if G.ensure_flow()["active"].get("type", "") != "summary":
		return
	G.begin_update()
	G.ensure_flow()["active"] = {}
	for trig in sum["new_day"]:
		_push_milestone(String(trig))
	if G.s["final_day"]:
		_queue.append({"type": "final", "delay": 0.4})
	else:
		var e := G.pick_event("morning")
		if not e.is_empty():
			_queue.append({"type": "event", "e": e, "m": false, "delay": 0.4})
	_start_period()
	G.end_update("晨间里程碑与事件")
	_run_queue()


func _tutorial() -> void:
	var m := Modal.new()
	_overlay.add_child(m)
	m.build("怎么照顾%s" % G.s["name"], 620, 0, false)
	for step in [
		["① 选一件事", "一天四个时段，每段做一件事，没有倒计时。底部选动作，右上角换房间或出门。"],
		["② 照顾它的需要", "规律喂饭、休息，生病及时就医。持续缺食会消瘦、虚弱。工作赚钱，也记得留些时间陪它。"],
		["③ 留下你们的生活", "点击它摸摸头，点心愿贴纸回应需要；随时拍照。顶部提示当前目标，「计划」里有分龄活动。"]]:
		m.body.add_child(UI.label(step[0], 19, UI.ACCENT))
		m.body.add_child(UI.wrap_label(step[1], 16, UI.INK, 580))
	m.body.add_child(UI.wrap_label("第一步：在家喂一餐饭吧。小游戏可暂停，也可跳过，统一按「不错」结算。", 15, UI.INK_SOFT, 580))
	var b := UI.button("开始陪伴", 17, 160, 42)
	b.pressed.connect(m.close)
	m.body.add_child(b)
	m.panel.position.y = 110
	m.closed.connect(_continue_queue)


# ================================================================== 互动
func _on_dog_clicked(region: String) -> void:
	if _busy or _overlay.get_child_count() > 0:
		return
	if region == "bubble":
		var request := String(G.s["request"])
		var t := G.answer_request()
		_dog.set_bubble("")
		_dog.hearts(2)
		_dog.respond_request(request)
		Sfx.play("heart")
		_say(t, 2.0)
		return
	var res := G.pet(region)
	if res["heart"]:
		_dog.hearts(2)
		Sfx.play("heart")
	else:
		_dog.emote("!", 1.2)
		if G.s["quirk"] == "scream":
			Sfx.bark(G.stage_index())
	_dog.pet_response(region, String(res["pose"]), bool(res["heart"]))
	_say(String(res["text"]), 1.8)
	_refresh_bars_only()


func _refresh_bars_only() -> void:
	for k in DB.NEED_KEYS:
		var pb: ProgressBar = _bars[k]
		pb.value = G.need(k)
	_lbl_bond.text = "羁绊：%s" % DB.bond_name(float(G.s["bond"]))


func _say(text: String, dur: float = 2.5) -> void:
	if text == "":
		return
	_speech_lbl.text = text
	_speech.visible = true
	_speech.size = Vector2.ZERO
	_speech.reset_size()
	_speech_t = dur
	UI.fade_in(_speech, 0.15)


func _process(delta: float) -> void:
	if _dog and _overlay:
		_dog.motion_paused = _overlay.get_child_count() > 0
		_dog.interactive = not _busy and not _dog.motion_paused
	if _speech.visible:
		_speech_t -= delta
		var sz := _speech.size
		# Narration sits above the sticker and never over the dog's face.
		var p := _dog.position + Vector2(-sz.x * 0.5, _dog.request_center().y - sz.y - 42.0)
		p.x = clampf(p.x, 260.0, UI.W - sz.x - 230.0)
		p.y = clampf(p.y, 60.0, UI.H - 200.0)
		_speech.position = p
		if _speech_t <= 0.0:
			_speech.visible = false


# ================================================================== 面板
func _refresh_rooms() -> void:
	var at_home: bool = G.s["place"] == "home" and G.s["trip"] == ""
	var open: Array = G.rooms_open() if at_home else []
	var key := "%s|%s" % [",".join(open), G.s["room"]]
	_rooms_box.visible = at_home
	if key == _rooms_key:
		return
	_rooms_key = key
	for c in _rooms_box.get_children():
		_rooms_box.remove_child(c)
		c.queue_free()
	for rid in open:
		var b := UI.button(String(DB.ROOMS[rid]["name"]), 13, 60, 30)
		b.focus_mode = Control.FOCUS_NONE
		if rid == G.s["room"]:
			b.add_theme_color_override("font_color", UI.ACCENT)
			b.add_theme_stylebox_override("normal", UI.box(Color(1.0, 0.92, 0.80, 1.0), UI.ACCENT, 8, 2, 4))
		var r := String(rid)
		b.pressed.connect(func(): _go_room(r))
		b.mouse_entered.connect(func(): UI.warm_scene("home", r, G.season_index(), int(G.s["period"])))
		_rooms_box.add_child(b)


func _go_room(rid: String) -> void:
	if _busy or rid == G.s["room"]:
		return
	Sfx.play("click")
	G.go_room(rid)


func _open_map() -> void:
	if _busy:
		return
	var m := MapPanel.new()
	_overlay.add_child(m)
	m.setup()
	m.chosen.connect(_go_place)


func _go_place(pid: String) -> void:
	if pid == G.s["place"]:
		return
	G.begin_update()
	if G.go(pid):
		_refresh()
		_say("来到了%s" % DB.PLACES[pid]["name"], 1.6)
		if DB.PLACES[pid].get("trip", false):
			Sfx.play("coin")
			_push_milestone("trip:" + pid)
			if not _busy and not _queue.is_empty():
				_run_queue()
		_start_period()
	G.end_update("地点与旅行里程碑")


func _open_shop() -> void:
	var m := ShopPanel.new()
	_overlay.add_child(m)
	m.setup()
	m.closed.connect(_refresh)


func _open_album() -> void:
	var m := AlbumPanel.new()
	_overlay.add_child(m)
	m.setup(G.s["photos"], "相册", G.s.get("cg", []), String(G.s["coat"]), G.s.get("journal", []))


func _open_profile() -> void:
	var m := ProfilePanel.new()
	_overlay.add_child(m)
	m.setup()
	m.closed.connect(_refresh)


func _open_menu() -> void:
	var m := SettingsPanel.new()
	_overlay.add_child(m)
	m.setup(true)
	m.quit_to_title.connect(func(): go.emit("title"))


func _manual_photo() -> void:
	if not G.manual_photo_ok():
		return
	Sfx.play("camera")
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.9)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.4)
	tw.tween_callback(flash.queue_free)
	var snapshot := _scene.photo_state()
	snapshot.merge(_dog.photo_state(), true)
	G.manual_photo(snapshot)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _overlay.get_child_count() == 0:
		_open_menu()


## 顶栏的四个时段圆点
class PeriodDots:
	extends Control
	var period := 0

	func _draw() -> void:
		var f := UI.font()
		for i in 4:
			var c := Vector2(20 + i * 42, 12)
			var col := UI.ACCENT if i == period else (Color(0.62, 0.50, 0.40, 0.8) if i < period else Color(0.8, 0.75, 0.68, 0.7))
			draw_circle(c, 7.0 if i == period else 5.0, col)
			draw_string(f, c + Vector2(-20, 24), String(DB.PERIODS[i]["name"]), HORIZONTAL_ALIGNMENT_CENTER, 40, 11, UI.INK if i == period else UI.INK_SOFT)

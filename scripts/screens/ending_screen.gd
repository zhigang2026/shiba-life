extends Control
## 终章：最后一天 → 愿望清单 → 傍晚的告别 → 回忆相册 → 一生总结 → 回忆馆

signal go(screen: String)

var _scene: SceneView
var _dog: DogView
var _ui: Control
var _wishes: Array = []
var _done: Array = []
var _fade: ColorRect
var _cg_layer: Control
var _timeline: Tween
var _sequence := 0
var _archiving := false
var _film: FilmView
var _rainbow_done := false
var _film_checkpoint := 0.0
var _film_pause: Button
var _film_status: Label
var _film_continue: Button
var _video: VideoStreamPlayer
var _ending: Dictionary
var cg_view: CGView


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene = SceneView.new()
	add_child(_scene)
	_scene.set_state("home", 0, G.season_index(), G.visible_items(), G.favorite_room())
	_dog = DogView.new()
	_dog.interactive = false
	_dog.setup_from_state()
	_dog.pose = "lie"
	_dog.expr = "normal"
	_scene.place_dog(_dog)
	_dog.facing = -1.0
	_scene.actor_layer.add_child(_dog)
	_cg_layer = Control.new()
	_cg_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cg_layer.clip_contents = true
	_cg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cg_layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_fade = ColorRect.new()
	_fade.color = Color(1, 1, 1, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_ending = G.ensure_ending()
	if String(_ending["stage"]) != "intro":
		G.begin_update()
		G.collect_cg("last_day", "最后一天")
		if String(_ending["stage"]) in ["farewell", "rainbow", "departed", "slideshow", "summary", "archive"]:
			G.collect_cg("farewell", "告别")
		G.end_update("恢复终章插画记录")
	_wishes = _ending["wishes"]
	_done = _ending["done"]
	Sfx.music("ending")
	match String(_ending["stage"]):
		"wishes": _wish_list()
		"wish": _show_wish(int(_ending["wish_index"]))
		"farewell": _farewell()
		"rainbow": _rainbow()
		"departed": _departed()
		"slideshow": _slideshow()
		"summary", "archive": _summary()
		_: _intro()


func _clear() -> void:
	_sequence += 1
	if _timeline and _timeline.is_valid():
		_timeline.kill()
	for c in _ui.get_children():
		c.queue_free()


func _stage(value: String) -> void:
	_ending["stage"] = value
	G.checkpoint("终章：" + value)


func _card(pos: Vector2, w: float) -> VBoxContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.custom_minimum_size = Vector2(w, 0)
	_ui.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	UI.fade_in(p, 0.5)
	return v


## 全屏插画，缓慢推近；没有插画时什么也不做，返回 false
func _show_cg(scene: String) -> bool:
	_hide_cg()
	var paper := ColorRect.new()
	paper.color = UI.PAPER
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_layer.add_child(paper)
	cg_view = CGView.new()
	cg_view.animated = true
	cg_view.setup(scene, String(G.s["coat"]), 740, G.age_years())
	cg_view.position = Vector2(28, 85)
	_cg_layer.add_child(cg_view)
	return true


func _hide_cg() -> void:
	if is_instance_valid(_film): _film.release()
	_film = null
	_video = null
	for c in _cg_layer.get_children():
		c.queue_free()


func _intro() -> void:
	_clear()
	G.begin_update()
	G.collect_cg("last_day", "最后一天")
	_stage("intro")
	G.end_update("终章开场")
	var has_cg := _show_cg("last_day")
	var v := _card(Vector2(792, 85) if has_cg else Vector2(306, 80), 332 if has_cg else 540)
	var t := UI.label("最后一天", 30, UI.INK)
	t.add_theme_font_override("font", UI.brush_font())
	v.add_child(t)
	var narration := "今天早上，%s没有像往常一样来叫你起床。\n\n它躺在窝里，抬起头看着你，尾巴轻轻地摇了一下。\n\n你请了一天假。你知道，就是今天了。" % G.s["name"]
	if G.s.get("ending_reason", "") in ["malnutrition", "illness"]:
		var cause := "长期进食不足" if G.s["ending_reason"] == "malnutrition" else "持续恶化的病情"
		var time_line := "它还没有等到慢慢变老，就走到了生命的尽头。" if G.age_years() < 13 else "它的身体已经极度虚弱，余下的时间不多了。"
		narration = "%s让%s的身体没能撑下去。\n\n%s\n\n你留在它身边，陪它度过最后的时光。" % [cause, G.s["name"], time_line]
	v.add_child(UI.wrap_label(narration, 17, UI.INK, 292 if has_cg else 500))
	var b := UI.button("陪着它", 18, 200, 46)
	b.pressed.connect(_wish_list)
	v.add_child(b)


func _wish_list() -> void:
	_clear()
	_stage("wishes")
	_hide_cg()
	_scene.set_state("home", mini(_done.size(), 3), G.season_index(), G.visible_items(), G.favorite_room())
	_scene.place_dog(_dog)
	_dog.pose = "lie"
	var v := _card(Vector2(326, 70), 500)
	v.add_child(UI.label("它最后的心愿", 24, UI.INK))
	v.add_child(UI.label("今天，就陪它做这些事吧。", 15, UI.INK_SOFT))
	for i in _wishes.size():
		var w: Dictionary = _wishes[i]
		var done := _done.has(i)
		var b := UI.button(("✓  " if done else "○  ") + String(w["title"]), 18, 460, 48)
		b.disabled = done
		var idx := i
		b.pressed.connect(func(): _do_wish(idx))
		v.add_child(b)


func _do_wish(i: int) -> void:
	if i < 0 or i >= _wishes.size() or _done.has(i):
		return
	G.begin_update()
	_done.append(i)
	_ending["done"] = _done
	_ending["wish_index"] = i
	var wish: Dictionary = _wishes[i]
	_show_wish(i)
	var snapshot := _scene.photo_state()
	snapshot.merge(_dog.photo_state(), true)
	if wish["id"] == "nap": snapshot["memory_tag"] = "final_nap"
	G.take_photo("最后一天：" + String(wish["title"]), String(wish["pose"]), String(wish["place"]), "story", "final_wish", snapshot)
	_stage("wish")
	G.end_update("完成最后心愿")


func _show_wish(i: int) -> void:
	_clear()
	var w: Dictionary = _wishes[i]
	var pid := String(w["place"])
	_scene.set_state(pid, int(w.get("period", mini(_done.size() - 1, 3))), G.season_index(), G.visible_items(), String(w.get("room", G.favorite_room())))
	_scene.place_dog(_dog)
	_dog.pose = String(w["pose"])
	_dog.expr = "happy" if w["pose"] != "sleep" else "sleepy"
	# A scripted keepsake is taken after the pose settles, including final sleep.
	_dog._sync_art()
	_dog._fade_left = 0.0
	_dog._sync_art()
	_dog.hearts(3)
	var v := _card(Vector2(226, 380), 700)
	v.add_child(UI.wrap_label(String(w["text"]), 18, UI.INK, 660))
	var b := UI.button("嗯", 17, 140, 42)
	b.pressed.connect(_after_wish)
	v.add_child(b)


func _after_wish() -> void:
	if _done.size() >= _wishes.size():
		_farewell()
	else:
		_wish_list()


func _farewell() -> void:
	_clear()
	G.begin_update()
	G.collect_cg("farewell", "告别")
	_stage("farewell")
	G.end_update("告别段落")
	_scene.set_state("home", 2, G.season_index(), G.visible_items(), G.favorite_room())
	_dog.position = _scene.anchor("bed")
	_dog.pose = "sleep"
	_dog.expr = "sleepy"
	_show_cg("farewell")
	var lines := [
		"傍晚，%s在它最喜欢的位置睡着了。" % G.s["name"],
		"你坐在它旁边，一下一下地摸着它的头。",
		"它的呼吸越来越慢，越来越轻。",
		"你告诉它：你是世界上最好的狗狗。",
		"……",
	]
	var narration := _card(Vector2(792, 150), 332)
	narration.add_child(UI.label("告别", 28, UI.INK))
	var lbl := UI.wrap_label("", 20, UI.INK, 292)
	narration.add_child(lbl)
	var tw := create_tween()
	_timeline = tw
	tw.tween_interval(1.0)
	for index in range(int(_ending.get("farewell_line", 0)), lines.size()):
		tw.tween_callback(_set_line.bind(lbl, String(lines[index]), index))
		tw.tween_property(lbl, "modulate:a", 1.0, 0.8)
		tw.tween_interval(2.4)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func(): _scene.set_state("home", 3, G.season_index(), G.visible_items()))
	tw.tween_interval(1.0)
	tw.tween_property(_fade, "color:a", 1.0, 2.5)
	tw.tween_callback(_rainbow)


func _set_line(lbl: Label, text: String, index: int) -> void:
	_ending["farewell_line"] = index
	G.checkpoint("告别文字段落")
	lbl.text = text
	lbl.modulate.a = 0.0


func _rainbow() -> void:
	_clear()
	_stage("rainbow")
	_hide_cg()
	_rainbow_done = false
	_scene.set_bg_name("bg_farewell")
	_dog.visible = false
	_film = FilmView.new()
	_film.size = Vector2(UI.W, UI.H - 78)
	_cg_layer.add_child(_film)
	var footer := PanelContainer.new()
	footer.position = Vector2(16, UI.H - 78)
	footer.size = Vector2(UI.W - 32, 68)
	_ui.add_child(footer)
	var row := UI.hbox(12)
	footer.add_child(row)
	var words := UI.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(UI.label("彩虹桥 · 愿它在那边自在奔跑", 17, UI.INK))
	_film_status = UI.label("绘本纪念影片", 13, UI.INK_SOFT)
	words.add_child(_film_status)
	_film_pause = UI.button("暂停", 16, 100, 38)
	_film_pause.pressed.connect(_toggle_film_pause)
	row.add_child(_film_pause)
	_film_continue = UI.button("跳过影片", 16, 130, 38)
	_film_continue.pressed.connect(func(): _film.skip())
	row.add_child(_film_continue)
	_film.state_changed.connect(_film_state)
	_film.progress.connect(_film_progress)
	_film.finished.connect(_rainbow_finished)
	_film.start(FilmArt.personal_key(String(G.s["coat"])), float(_ending.get("rainbow_time", 0.0)), bool(_ending.get("rainbow_paused", false)))
	_video = _film.player
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)


func _film_progress(seconds: float) -> void:
	if _rainbow_done: return
	_ending["rainbow_time"] = seconds
	_film_checkpoint += get_process_delta_time()
	if _film_checkpoint >= 1.0:
		_film_checkpoint = 0.0
		G.checkpoint("告别影片播放位置")


func _film_state(value: String) -> void:
	_film_pause.disabled = value not in ["loading", "playing", "paused"]
	_film_pause.text = "继续" if value == "paused" else "暂停"
	_film_continue.text = "继续告别" if value in ["static", "failed"] else "跳过影片"
	match value:
		"static": _film_status.text = "动态画面已关闭 · 展示对应封面"
		"failed": _film_status.text = "影片暂时无法播放 · 展示对应封面，可继续告别"
		"loading": _film_status.text = "正在打开影片…"
		"paused": _film_status.text = "已暂停 · 离开后仍会记住这里"
		_: _film_status.text = "绘本纪念影片"


func _toggle_film_pause() -> void:
	if not is_instance_valid(_film): return
	_film.toggle_pause()
	_ending["rainbow_paused"] = _film._paused
	_ending["rainbow_time"] = _film.position_seconds
	G.checkpoint("告别影片暂停状态")


func _rainbow_finished(_reason: String) -> void:
	if _rainbow_done: return
	_rainbow_done = true
	_ending["rainbow_paused"] = false
	# Commit completion before fading, so closing the window cannot replay this node.
	_stage("departed")
	_film_continue.disabled = true
	_film_pause.disabled = true
	var tw := create_tween()
	_timeline = tw
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	tw.tween_callback(_departed)


func _unhandled_input(event: InputEvent) -> void:
	if String(_ending.get("stage", "")) == "rainbow" and event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_toggle_film_pause()
		elif event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_film.skip()


func _departed() -> void:
	_clear()
	_stage("departed")
	_hide_cg()
	_scene.set_bg_name("bg_farewell")
	_dog.visible = false
	var age_t := G.age_text()
	var v := UI.vbox(18)
	v.position = Vector2(176, 150)
	v.custom_minimum_size = Vector2(800, 0)
	_ui.add_child(v)
	var t1 := UI.label("%s，%s。" % [G.s["name"], age_t], 34, Color(0.35, 0.25, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
	t1.add_theme_font_override("font", UI.brush_font())
	t1.custom_minimum_size = Vector2(800, 0)
	v.add_child(t1)
	var t2 := UI.label("在睡梦中，安静地离开了。", 22, Color(0.40, 0.30, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	t2.custom_minimum_size = Vector2(800, 0)
	v.add_child(t2)
	var t3 := UI.label("谢谢你来到我身边。", 20, Color(0.45, 0.35, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
	t3.custom_minimum_size = Vector2(800, 0)
	t3.modulate.a = 0.0
	v.add_child(t3)
	var tw := create_tween()
	_timeline = tw
	tw.tween_property(_fade, "color:a", 0.0, 2.5)
	tw.tween_interval(1.5)
	tw.tween_property(t3, "modulate:a", 1.0, 1.5)
	tw.tween_interval(2.5)
	tw.tween_callback(_slideshow)


func _slideshow() -> void:
	_clear()
	_stage("slideshow")
	var photos: Array = G.s["photos"]
	var cgs := []
	for c in CGArt.personal_records(G.s.get("cg", [])):
		cgs.append(c)
	var picks := []
	var n := photos.size()
	var maxn := maxi(6, 18 - cgs.size())
	if n <= maxn:
		picks = photos.duplicate()
	else:
		for i in maxn:
			picks.append(photos[int(round(float(i) * float(n - 1) / float(maxn - 1)))])
	picks.append_array(cgs)
	picks = CGArt.chronological(picks)
	var dimr := UI.dim(0.25)
	dimr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(dimr)
	var head := UI.label("回忆", 30, Color(1, 0.97, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	head.add_theme_font_override("font", UI.brush_font())
	head.position = Vector2(0, 24)
	head.size = Vector2(UI.W, 40)
	_ui.add_child(head)
	var holder := Control.new()
	holder.position = Vector2(UI.W * 0.5 - 358, 80)
	_ui.add_child(holder)
	var date := UI.label("", 16, Color(1, 0.97, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	date.position = Vector2(0, 560)
	date.size = Vector2(UI.W, 30)
	_ui.add_child(date)
	var skip := UI.button("跳过", 14, 80, 32)
	skip.position = Vector2(UI.W - 100, UI.H - 50)
	_ui.add_child(skip)
	var state := {"stop": false, "paused": bool(_ending.get("slide_paused", false)), "jump": -1}
	skip.pressed.connect(func(): state["stop"] = true)
	var row := UI.hbox(12)
	row.position = Vector2(310, 604)
	_ui.add_child(row)
	var previous := UI.button("上一张", 14, 100, 32)
	row.add_child(previous)
	var pause := UI.button("继续" if state["paused"] else "暂停", 14, 100, 32)
	pause.pressed.connect(func():
		state["paused"] = not state["paused"]
		_ending["slide_paused"] = state["paused"]
		pause.text = "继续" if state["paused"] else "暂停"
		G.checkpoint("结局相册暂停"))
	row.add_child(pause)
	var next := UI.button("下一张", 14, 100, 32)
	row.add_child(next)
	previous.pressed.connect(func(): state["jump"] = maxi(0, int(_ending.get("slide_index", 0)) - 1))
	next.pressed.connect(func(): state["jump"] = mini(picks.size() - 1, int(_ending.get("slide_index", 0)) + 1))
	var sequence := _sequence
	var index := int(_ending.get("slide_index", 0))
	while index < picks.size() and not state["stop"]:
		var p: Dictionary = picks[index]
		if not is_inside_tree(): return
		for c in holder.get_children(): c.queue_free()
		var item: Control
		if p.has("scene"):
			var illustration := CGView.new()
			illustration.animated = true
			illustration.setup(String(p["scene"]), String(G.s["coat"]), 700, float(p.get("age", CGArt.age(String(p["scene"])))))
			item = illustration
			date.text = "%s · %s" % [String(p.get("title", "")), G.age_text_for(float(p.get("age", 1.0)))]
		else:
			var photo := PhotoView.new()
			photo.setup(p, 700.0, true)
			item = photo
			date.text = "%s · %s" % [String(p.get("date", "")), G.age_text_for(float(p.get("age", 1.0)))]
		holder.add_child(item)
		UI.fade_in(item, 0.4)
		Sfx.play("page")
		_ending["slide_index"] = index
		previous.disabled = index == 0
		next.disabled = index == picks.size() - 1
		G.checkpoint("回忆翻页")
		var elapsed := float(_ending.get("slide_time", 0.0))
		while elapsed < 2.6 and not state["stop"] and int(state["jump"]) < 0:
			await get_tree().create_timer(0.1).timeout
			if not is_inside_tree() or sequence != _sequence: return
			if not state["paused"]: elapsed += 0.1
			_ending["slide_time"] = elapsed
		if int(state["jump"]) >= 0:
			index = int(state["jump"])
			state["jump"] = -1
		else: index += 1
		_ending["slide_index"] = index
		_ending["slide_time"] = 0.0
		G.checkpoint("回忆下一页")

	_summary()


func _summary() -> void:
	_clear()
	_stage("summary")
	_scene.set_bg_name("bg_title")
	var sum := G.life_summary()
	var panel := PanelContainer.new()
	panel.position = Vector2(76, 24)
	panel.size = Vector2(1000, 600)
	_ui.add_child(panel)
	var outer := UI.vbox(10)
	panel.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(960, 475)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var v := UI.vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var t := UI.label("%s 的一生" % sum["name"], 30, UI.INK)
	t.add_theme_font_override("font", UI.brush_font())
	v.add_child(t)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	var rows := [
		["活了", String(sum["age_text"])],
		["相伴", "%d 天（游戏日）" % int(sum["days"])],
		["一起走过", "%.1f 公里" % float(sum["km"])],
		["羁绊", String(sum["bond"])],
		["性格", String(sum["personality"])],
		["学会的本领", ("、".join(sum["skills"]) if not sum["skills"].is_empty() else "还没有学会本领")],
		["最常一起玩的玩具", String(sum["fav_toy"]) if String(sum["fav_toy"]) != "" else "没有留下使用记录"],
		["旅行", "%d 次" % int(sum["trips"])],
		["亲手拍照", "%d 张" % int(sum.get("camera_photos", 0))],
		["完成陪伴计划", "%d 段" % int(sum.get("completed_plans", 0))],
	]
	for r in rows:
		grid.add_child(UI.label(String(r[0]), 16, UI.INK_SOFT))
		grid.add_child(UI.wrap_label(String(r[1]), 16, UI.INK, 480))
	var ep := UI.wrap_label("“%s”" % sum["epilogue"], 20, UI.ACCENT, 660)
	v.add_child(ep)
	var echoes := G.memory_echoes()
	if not echoes.is_empty():
		v.add_child(UI.label("那些还记得的画面", 21, UI.ACCENT))
		var row := UI.hbox(12)
		v.add_child(row)
		for echo in echoes:
			var cell := UI.vbox(4)
			var photo := PhotoView.new()
			photo.setup(echo["photo"], 280, true)
			cell.add_child(photo)
			cell.add_child(UI.wrap_label(echo["title"], 14, UI.INK_SOFT, 280))
			row.add_child(cell)
	var b := UI.button("把它放进回忆馆", 18, 260, 48)
	b.pressed.connect(_finish)
	outer.add_child(b)


func _finish() -> void:
	if _archiving:
		return
	_archiving = true
	if G.archive_life():
		go.emit("title")
	else:
		_archiving = false


func _exit_tree() -> void:
	_sequence += 1
	if _video and is_instance_valid(_video):
		_video.stop()
	if _timeline and _timeline.is_valid():
		_timeline.kill()

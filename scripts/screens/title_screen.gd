extends Control
## 标题画面

signal go(screen: String)

const OPENING_SECONDS := 2.0

var show_intro := true
var _content: Control
var _film: FilmView
var _pause: Button
var _video: VideoStreamPlayer
var _opening_layer: Control
var _opening := false
var _opening_generation := 0
var _opening_deadline := 0
var _opening_pause_at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UI.bg_rect("bg_title"))
	_add_video_bg()
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_add_menu_scrim()
	var holder := Node2D.new()
	_content.add_child(holder)
	var dog := DogView.new()
	dog.age = 6.0
	dog.coat = "red"
	dog.mark = "brows"
	dog.pose = "sit"
	dog.expr = "happy"
	dog.facing = -1.0
	dog.position = Vector2(860, 612)
	dog.base_scale = 0.85
	dog.interactive = false
	holder.add_child(dog)
	if not G.memorial["lives"].is_empty():
		var last: Dictionary = G.memorial["lives"][G.memorial["lives"].size() - 1]
		dog.coat = String(last.get("coat", "red"))
		dog.mark = String(last.get("mark", ""))
		dog.apply_look()
	var title := UI.label("柴犬的一生", 92, Color(0.30, 0.20, 0.14))
	title.add_theme_font_override("font", UI.brush_font())
	title.position = Vector2(90, 70)
	_content.add_child(title)
	var sub := UI.label("它的一辈子，是你的十几年。", 22, Color(0.45, 0.32, 0.24))
	sub.position = Vector2(100, 190)
	_content.add_child(sub)
	var box := UI.vbox(10)
	box.position = Vector2(100, 270)
	_content.add_child(box)
	if G.has_save() and G.load_game():
		var info := "%s · %s" % [G.s["name"], G.age_text()]
		var b := UI.button("继续  ——  " + info, 20, 340, 50)
		b.pressed.connect(func(): go.emit("play"))
		box.add_child(b)
	var nb := UI.button("新的一生", 20, 340, 50)
	nb.pressed.connect(_new_life)
	box.add_child(nb)
	if not G.memorial["lives"].is_empty() or not G.memorial["achievements"].is_empty():
		var mb := UI.button("回忆馆", 20, 340, 50)
		mb.pressed.connect(func(): go.emit("memorial"))
		box.add_child(mb)
	var sb := UI.button("设置", 18, 340, 44)
	sb.pressed.connect(_settings)
	box.add_child(sb)
	var replay := UI.button("观看开场", 16, 340, 38)
	replay.tooltip_text = "2 秒樱花开场动画，可随时跳过"
	replay.disabled = not FileAccess.file_exists("res://assets/video/title_loop.ogv")
	replay.pressed.connect(_start_opening.bind(true))
	box.add_child(replay)
	var qb := UI.button("退出", 18, 340, 44)
	qb.pressed.connect(func(): go.emit("quit"))
	box.add_child(qb)
	UI.fade_in(self, 0.6)
	Sfx.music("day")
	if show_intro and _video:
		_start_opening()


## Corresponding cover always remains beneath video, including static mode.
func _add_video_bg() -> void:
	_film = FilmView.new()
	_film.loop = true
	_film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_film)
	_film.start("title_loop")
	_video = _film.player


func _add_menu_scrim() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.99, 0.95, 0.88, 0.82))
	g.set_color(1, Color(0.99, 0.95, 0.88, 0.0))
	g.add_point(0.32, Color(0.99, 0.95, 0.88, 0.6))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	var scrim := TextureRect.new()
	scrim.texture = gt
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	scrim.offset_right = 620
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(scrim)


func _ensure_video(force: bool) -> void:
	_film.force_motion = force
	if not is_instance_valid(_film.player) or _film.state in ["static", "failed", "finished"]:
		_film.start("title_loop")
	_video = _film.player


func _start_opening(force: bool = false) -> void:
	if _opening:
		return
	_ensure_video(force)
	if _video == null:
		return
	_opening = true
	_opening_generation += 1
	_content.visible = false
	_opening_layer = Control.new()
	_opening_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_opening_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_opening_layer)
	var caption := UI.label("它的一辈子，是你的十几年。", 22, Color(1, 0.98, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	caption.position = Vector2(0, UI.H - 90)
	caption.size = Vector2(UI.W, 40)
	caption.add_theme_color_override("font_shadow_color", Color(0.25, 0.17, 0.13, 0.8))
	caption.add_theme_constant_override("shadow_offset_y", 2)
	_opening_layer.add_child(caption)
	var skip := UI.button("跳过开场", 15, 110, 36)
	skip.position = Vector2(UI.W - 130, 20)
	skip.pressed.connect(_finish_opening)
	_opening_layer.add_child(skip)
	_pause = UI.button("暂停", 15, 90, 36)
	_pause.position = Vector2(UI.W - 230, 20)
	_pause.pressed.connect(_toggle_opening_pause)
	_opening_layer.add_child(_pause)
	_film.start("title_loop")
	_video = _film.player
	_opening_deadline = Time.get_ticks_msec() + int(OPENING_SECONDS * 1000)
	_opening_pause_at = 0
	get_tree().create_timer(OPENING_SECONDS).timeout.connect(_opening_elapsed.bind(_opening_generation))


func _toggle_opening_pause() -> void:
	_film.toggle_pause()
	_pause.text = "继续" if _film._paused else "暂停"
	if _film._paused:
		_opening_pause_at = Time.get_ticks_msec()
	elif _opening_pause_at > 0:
		_opening_deadline += Time.get_ticks_msec() - _opening_pause_at
		_opening_pause_at = 0


func _process(_delta: float) -> void:
	# Wall time preserves the requested two seconds even after a slow render frame.
	if _opening and not _film._paused and Time.get_ticks_msec() >= _opening_deadline:
		_finish_opening()


func _finish_opening() -> void:
	if not _opening:
		return
	_opening = false
	if is_instance_valid(_opening_layer):
		_opening_layer.queue_free()
	_content.visible = true
	UI.fade_in(_content, 0.4)
	_film.set_paused(false)
	_film.force_motion = false
	if not bool(G.settings.get("motion", true)):
		_film.show_static()


func _opening_elapsed(generation: int) -> void:
	if _opening and not _film._paused and generation == _opening_generation and Time.get_ticks_msec() >= _opening_deadline:
		_finish_opening()




func _unhandled_input(event: InputEvent) -> void:
	if _opening and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		_finish_opening()


func _exit_tree() -> void:
	if _video:
		_video.stop()


func _new_life() -> void:
	if G.has_save():
		var m := Modal.new()
		add_child(m)
		m.build("开始新的一生？", 460, 0)
		m.body.add_child(UI.wrap_label("当前存档中的「%s」会被覆盖。确定吗？" % G.s.get("name", ""), 16, UI.INK, 420))
		var row := UI.hbox(10)
		var yes := UI.button("确定", 16, 120, 40)
		yes.pressed.connect(_confirm_new)
		row.add_child(yes)
		var no := UI.button("取消", 16, 120, 40)
		no.pressed.connect(m.close)
		row.add_child(no)
		m.body.add_child(row)
		m.panel.position.y = 220
		return
	go.emit("adopt")


func _confirm_new() -> void:
	G.delete_save()
	go.emit("adopt")


func _settings() -> void:
	var p := SettingsPanel.new()
	add_child(p)
	p.setup(false)
	p.closed.connect(_refresh_motion)


func _refresh_motion() -> void:
	_film.force_motion = false
	_film.start("title_loop")
	_video = _film.player

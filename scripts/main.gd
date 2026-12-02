extends Control
## 入口：管理界面切换，以及全局的提示条和成就弹窗。

const SCREENS := {
	"title": "res://scripts/screens/title_screen.gd",
	"adopt": "res://scripts/screens/adopt_screen.gd",
	"play": "res://scripts/screens/play_screen.gd",
	"ending": "res://scripts/screens/ending_screen.gd",
	"memorial": "res://scripts/screens/memorial_screen.gd",
}

var _current: Control
var _top: CanvasLayer
var _toasts: VBoxContainer
var _title_seen := false
var _save_notice: Modal
var _quit_requested := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().auto_accept_quit = false
	DisplayServer.window_set_min_size(UI.MIN_WINDOW)
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if G.settings["fullscreen"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_top = CanvasLayer.new()
	_top.layer = 10
	add_child(_top)
	_toasts = UI.vbox(6)
	_toasts.position = Vector2(UI.W * 0.5 - 220, UI.H - 330)
	_toasts.size = Vector2(440, 210)
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.theme = UI.theme()
	_top.add_child(_toasts)
	G.toast.connect(_toast)
	G.achievement.connect(_achievement)
	G.persistence_failed.connect(_persistence_error)
	G.persistence_ok.connect(_persistence_restored)
	if SelfTest.wanted():
		await get_tree().process_frame
		SelfTest.run(self)
		return
	show_screen("title")
	if G.last_save_error != "":
		_persistence_error(G.last_save_error)


func show_screen(id: String) -> void:
	if id == "quit":
		_request_quit()
		return
	if _current:
		_current.queue_free()
		_current = null
	if id == "play" and G.s.is_empty() and not G.load_game():
		id = "title"
	if id == "play" and not G.s.is_empty():
		if G.s.get("prologue", "") == "first_night":
			id = "adopt"
		elif G.s["final_day"] and G.ensure_flow()["active"].is_empty() and G.ensure_flow()["queue"].is_empty():
			id = "ending"
	var scr: Control = load(SCREENS[id]).new()
	if id == "title":
		scr.show_intro = not _title_seen
		_title_seen = true
	_current = scr
	add_child(scr)
	move_child(scr, 0)
	scr.go.connect(show_screen)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_request_quit()


func _request_quit() -> void:
	_quit_requested = true
	if G.save_game():
		get_tree().quit()
	else:
		_persistence_error(G.last_save_error)


func _persistence_error(message: String) -> void:
	if is_instance_valid(_save_notice):
		return
	_save_notice = Modal.new()
	_save_notice.theme = UI.theme()
	_top.add_child(_save_notice)
	_save_notice.closed.connect(_cancel_save_notice)
	_save_notice.build("进度尚未保存", 540, 0, false)
	_save_notice.body.add_child(UI.wrap_label(message + "\n\n请先留在游戏里，重试保存。", 17, UI.INK, 500))
	var retry := UI.button("重试保存", 17, 0, 42)
	retry.pressed.connect(_retry_save)
	_save_notice.body.add_child(retry)
	var stay := UI.button("暂不退出，继续留在游戏", 16, 0, 40)
	stay.pressed.connect(_stay)
	_save_notice.body.add_child(stay)
	_save_notice.panel.position.y = 180


func _retry_save() -> void:
	if G.save_game():
		_save_notice.queue_free()
		if _quit_requested:
			get_tree().quit()


func _stay() -> void:
	_cancel_save_notice()
	_save_notice.queue_free()


func _cancel_save_notice() -> void:
	_quit_requested = false
	# A later failed checkpoint must be visible again after dismissing this notice.
	G.last_save_error = ""


func _persistence_restored() -> void:
	if is_instance_valid(_save_notice) and not _quit_requested:
		_save_notice.queue_free()


func _toast(text: String) -> void:
	_push(text, Color(0.99, 0.96, 0.90, 0.95), UI.INK, 2.6)


func _achievement(id: String) -> void:
	if not DB.ACHIEVEMENTS.has(id):
		return
	var a: Dictionary = DB.ACHIEVEMENTS[id]
	_push("★ 成就解锁：%s —— %s" % [a["name"], a["desc"]], Color(0.98, 0.88, 0.70, 0.97), UI.INK, 3.2)
	Sfx.play("chime")


func _push(text: String, bg: Color, fg: Color, dur: float) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(bg, Color(0.62, 0.50, 0.40, 0.5), 12, 1, 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, 15, fg, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420, 0)
	p.add_child(l)
	_toasts.add_child(p)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).free()
	UI.fade_in(p, 0.2)
	var tw := p.create_tween()
	tw.tween_interval(dur)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

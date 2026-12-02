class_name FilmPanel
extends Modal
## Replay has no gameplay effects and no automatic next film.
var film: FilmView
var pause_button: Button
var restart_button: Button
var status: Label
var _key := ""

func setup(key: String, heading: String, reference: bool = false, raw: bool = false) -> void:
	_key = key
	build(heading, 1000, 600)
	panel.position.y = 24
	film = FilmView.new()
	film.custom_minimum_size = Vector2(960, 432)
	film.size_flags_vertical = Control.SIZE_EXPAND_FILL
	film.original = raw
	body.add_child(film)
	body.add_child(UI.label("影片手记 · 原画欣赏，不计入个人经历" if reference else "绘本纪念影片 · 彩虹桥是对它的祝福", 14, UI.INK_SOFT))
	var row := UI.hbox(12)
	body.add_child(row)
	pause_button = UI.button("暂停", 16, 110, 38)
	pause_button.pressed.connect(func(): film.toggle_pause())
	row.add_child(pause_button)
	restart_button = UI.button("重新播放", 16, 130, 38)
	restart_button.pressed.connect(_restart)
	row.add_child(restart_button)
	status = UI.label("", 14, UI.INK_SOFT)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(status)
	film.state_changed.connect(_status)
	film.finished.connect(func(_reason): _status("finished"))
	film.start(key)

func _status(value: String) -> void:
	pause_button.disabled = value not in ["playing", "paused", "loading"]
	pause_button.text = "继续" if value == "paused" else "暂停"
	restart_button.text = "播放一次" if value == "static" else ("重试播放" if value == "failed" else "重新播放")
	match value:
		"static": status.text = "动态画面已关闭 · 展示对应封面"
		"failed": status.text = "影片暂时无法播放 · 展示对应封面"
		"loading": status.text = "正在打开影片…"
		"finished": status.text = "影片结束 · 可以重新播放或关闭"
		"paused": status.text = "已暂停"
		_: status.text = ""

func _restart() -> void:
	if film.state == "static": film.force_motion = true
	film.start(_key)

func close() -> void:
	film.release()
	super.close()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		film.toggle_pause()
	else: super._unhandled_input(event)

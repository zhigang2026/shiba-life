class_name CGGallery
extends Modal
## Personal illustrations only. Browsing never changes the collection.
var records: Array = []
var coat := "red"
var index := 0
var view: CGView
var _holder: VBoxContainer
var _caption: Label
var _previous: Button
var _next: Button
var reference := false
var raw_original := false
var playing := false
var _elapsed := 0.0
var _slide: Button

func setup(items: Array, fur: String, start: int = 0, art_reference: bool = false, raw: bool = false) -> void:
	coat = fur
	reference = art_reference
	raw_original = raw
	records = items.duplicate(true)
	index = clampi(start, 0, maxi(0, records.size() - 1))
	build("珍贵时刻", 990, 590)
	_holder = UI.vbox(0)
	body.add_child(_holder)
	var nav := UI.hbox(14)
	body.add_child(nav)
	_previous = UI.button("上一张", 15, 100, 34)
	_previous.pressed.connect(func(): _turn(-1))
	nav.add_child(_previous)
	_slide = UI.button("播放幻灯片", 15, 150, 34)
	_slide.pressed.connect(_toggle_slide)
	nav.add_child(_slide)
	_caption = UI.label("", 14, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(_caption)
	_next = UI.button("下一张", 15, 100, 34)
	_next.pressed.connect(func(): _turn(1))
	nav.add_child(_next)
	_refresh()

func _turn(step: int) -> void:
	if records.is_empty(): return
	playing = false
	_elapsed = 0.0
	index = clampi(index + step, 0, records.size() - 1)
	_refresh()

func _refresh() -> void:
	for child in _holder.get_children(): child.free()
	if records.is_empty(): return
	var c: Dictionary = records[index]
	var id := String(c.get("scene", ""))
	title_label.text = ("原画欣赏 · " if reference else "") + String(c.get("title", CGArt.title(id)))
	title_label.tooltip_text = title_label.text
	view = CGView.new()
	view.animated = true
	view.setup(id, coat, 800, -1.0 if reference else float(c.get("age", CGArt.age(id))), raw_original)
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_holder.add_child(view)
	_caption.text = "%d / %d · %s · %s" % [index + 1, records.size(), DB.COATS[coat]["name"], G.age_text_for(float(c.get("age", CGArt.age(id))))]
	if reference: _caption.text = "%d / %d · 原画欣赏，不计入个人经历" % [index + 1, records.size()]
	if raw_original: _caption.text += " · 修订前初稿（含构图/毛色问题）"
	_slide.text = "暂停幻灯片" if playing else "播放幻灯片"
	_previous.disabled = index <= 0
	_next.disabled = index >= records.size() - 1
	for neighbor in [index - 1, index + 1]:
		if neighbor >= 0 and neighbor < records.size():
			UI.prefetch(CGArt.path(String(records[neighbor].get("scene", "")), coat, raw_original))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT: _turn(-1)
		elif event.keycode == KEY_RIGHT: _turn(1)
		elif event.keycode == KEY_SPACE: _toggle_slide()
		elif event.keycode == KEY_ESCAPE: close()
		else: return
		get_viewport().set_input_as_handled()

func _toggle_slide() -> void:
	if records.size() < 2: return
	playing = not playing
	if playing and index == records.size() - 1: index = 0
	_elapsed = 0.0
	_refresh()

func _process(delta: float) -> void:
	if not playing: return
	_elapsed += delta
	if _elapsed < 3.0: return
	_elapsed = 0.0
	if index >= records.size() - 1: playing = false
	else: index += 1
	_refresh()

func close() -> void:
	playing = false
	super.close()

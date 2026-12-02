class_name PhotoGallery
extends Modal
## Finite, ordered slideshow; pause/turn/close never modifies the records.
var records: Array = []
var index := 0
var view: PhotoView
var playing := false
var _elapsed := 0.0
var _holder: VBoxContainer
var _caption: Label
var _previous: Button
var _next: Button
var _slide: Button

func setup(items: Array, start: int = 0) -> void:
	records = items.duplicate(true)
	index = clampi(start, 0, maxi(0, records.size() - 1))
	build("照片", 960, 600)
	panel.position.y = 24
	_holder = UI.vbox(0)
	body.add_child(_holder)
	_caption = UI.wrap_label("", 14, UI.INK_SOFT, 900)
	body.add_child(_caption)
	var nav := UI.hbox(12)
	body.add_child(nav)
	_previous = UI.button("上一张", 15, 110, 34)
	_previous.pressed.connect(func(): turn(-1))
	nav.add_child(_previous)
	_slide = UI.button("播放幻灯片", 15, 160, 34)
	_slide.pressed.connect(toggle_slide)
	nav.add_child(_slide)
	_next = UI.button("下一张", 15, 110, 34)
	_next.pressed.connect(func(): turn(1))
	nav.add_child(_next)
	_refresh()

func _refresh() -> void:
	for c in _holder.get_children(): c.free()
	if records.is_empty(): return
	var photo: Dictionary = records[index]
	title_label.text = String(photo.get("caption", "照片"))
	title_label.tooltip_text = title_label.text
	view = PhotoView.new()
	view.setup(photo, 740, false)
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_holder.add_child(view)
	_caption.text = "%d / %d · %s · %s · %s\n%s" % [index + 1, records.size(), G.age_text_for(float(photo.get("age", 0))), PhotoRecord.location(photo), DB.PERIODS[clampi(int(photo.get("period", 0)), 0, 3)]["name"], PhotoRecord.note(photo)]
	_previous.disabled = index == 0
	_next.disabled = index == records.size() - 1
	_slide.text = "暂停幻灯片" if playing else "播放幻灯片"

func toggle_slide() -> void:
	if records.size() < 2: return
	playing = not playing
	if playing and index == records.size() - 1: index = 0
	_elapsed = 0.0
	_refresh()

func turn(step: int) -> void:
	playing = false
	_elapsed = 0.0
	index = clampi(index + step, 0, maxi(0, records.size() - 1))
	_refresh()

func _process(delta: float) -> void:
	if not playing: return
	_elapsed += delta
	if _elapsed < 3.0: return
	_elapsed = 0.0
	if index >= records.size() - 1: playing = false
	else: index += 1
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: turn(-1)
			KEY_RIGHT: turn(1)
			KEY_SPACE: toggle_slide()
			KEY_ESCAPE: close()
			_: return
		get_viewport().set_input_as_handled()

func close() -> void:
	playing = false
	super.close()

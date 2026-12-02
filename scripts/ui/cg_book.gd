class_name CGBook
extends Modal
## First-play spoiler guard. Full art references unlock after a completed life.
var personal: Array = []
var coat := "red"
var complete := false
var scenes: Array = []
var coat_choice: OptionButton
var raw_choice: CheckBox
var grid: GridContainer

func setup(records: Array, fur: String) -> void:
	personal = records.duplicate(true)
	coat = fur
	complete = not G.memorial.get("lives", []).is_empty()
	scenes = CGArt.available(personal, complete)
	build("插画手记", 960, 560)
	body.add_child(UI.wrap_label("原画欣赏，不是个人经历。" + ("已完成一生，可查看其他毛色与不同人生分支。" if complete else "首次游玩只展示已见时刻；完成一生后开放其他毛色和分支。"), 14, UI.INK_SOFT, 900))
	var controls := UI.hbox(16)
	body.add_child(controls)
	coat_choice = OptionButton.new()
	for id in DB.COAT_KEYS: coat_choice.add_item(DB.COATS[id]["name"])
	coat_choice.select(DB.COAT_KEYS.find(coat))
	coat_choice.disabled = not complete
	coat_choice.item_selected.connect(func(i): coat = DB.COAT_KEYS[i]; _refresh())
	controls.add_child(coat_choice)
	raw_choice = CheckBox.new()
	raw_choice.text = "修订前初稿（含构图/毛色问题）"
	raw_choice.visible = complete
	raw_choice.toggled.connect(func(_checked): _refresh())
	controls.add_child(raw_choice)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	_refresh()

func _refresh() -> void:
	for c in grid.get_children(): c.free()
	if scenes.is_empty():
		grid.add_child(UI.label("你们的故事刚刚开始。见过的插画会收在这里。", 16, UI.INK_SOFT))
	for i in scenes.size():
		var id: String = scenes[i]
		var cell := UI.vbox(4)
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", UI.box(Color.WHITE, Color(0.8, 0.72, 0.62), 4, 1, 3))
		var view := CGView.new()
		view.setup(id, coat, 274, -1, raw_choice.button_pressed, true)
		frame.add_child(view)
		frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		frame.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: _open(i))
		cell.add_child(frame)
		cell.add_child(UI.label(CGArt.title(id), 14, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		grid.add_child(cell)

func _open(index: int) -> void:
	var records := []
	for id in scenes: records.append({"scene": id, "title": CGArt.title(id), "age": CGArt.age(id)})
	var gallery := CGGallery.new()
	add_child(gallery)
	gallery.setup(records, coat, index, true, raw_choice.button_pressed)

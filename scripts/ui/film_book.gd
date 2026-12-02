class_name FilmBook
extends Modal
## Available only after a completed life; never registers personal memories.
var unlocked := false

func setup() -> void:
	unlocked = not G.memorial.get("lives", []).is_empty()
	build("影片手记", 950, 560)
	if not unlocked:
		body.add_child(UI.label("完成一生后，影片手记会在这里打开。", 18, UI.INK))
		return
	body.add_child(UI.wrap_label("原画欣赏，不是某一只狗的经历。每次只播放你选中的一段。", 15, UI.INK_SOFT, 900))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for key in FilmArt.KEYS:
		var cell := UI.vbox(4)
		var cover := TextureRect.new()
		cover.texture = FilmArt.cover(key)
		cover.material = FilmArt.material_for(key)
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cover.custom_minimum_size = Vector2(280, 154)
		cell.add_child(cover)
		var open := UI.button(FilmArt.title(key), 15, 280, 34)
		open.pressed.connect(_open.bind(key, false))
		cell.add_child(open)
		if key == "rainbow_sesame":
			var raw := UI.button("修订前原片（毛色偏赤）", 13, 280, 30)
			raw.pressed.connect(_open.bind(key, true))
			cell.add_child(raw)
		grid.add_child(cell)

func _open(key: String, raw: bool = false) -> void:
	if not unlocked or get_children().any(func(c): return c is FilmPanel): return
	var viewer := FilmPanel.new()
	add_child(viewer)
	viewer.setup(key, FilmArt.title(key) + (" · 修订前原片（毛色偏赤）" if raw else ""), true, raw)

func _unhandled_input(event: InputEvent) -> void:
	if get_children().any(func(c): return c is FilmPanel): return
	super._unhandled_input(event)

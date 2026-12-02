class_name HistoryBook
extends Modal
## Only distinct source art is shown; duplicate room_bg and production sheets stay out.
const ART := [
	["res://assets/bg/bg_title.jpg", "标题原画", false],
	["res://assets/bg/bg_shelter.jpg", "最初见面的收容所", false],
	["res://assets/bg/bg_farewell.jpg", "告别原画", true],
	["res://assets/title.png", "旧版《柴犬八岁》封面", false],
	["res://assets/shiba_main.png", "旧版柴犬立绘", false],
]
var entries: Array = []

func setup() -> void:
	build("历史原画 · 原画欣赏", 960, 580)
	body.add_child(UI.wrap_label("旧作封面和早期画稿仅作历史原画；当前游戏仍叫《柴犬的一生》。这些画作不计入个人照片或剧情。", 15, UI.INK_SOFT, 900))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for entry in ART:
		if entry[2] and G.memorial.get("lives", []).is_empty(): continue
		entries.append(entry)
		var cell := UI.vbox(4)
		var image := TextureRect.new()
		image.texture = UI.asset(String(entry[0]).get_basename())
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(280, 158)
		cell.add_child(image)
		var button := UI.button(String(entry[1]), 14, 280, 34)
		button.pressed.connect(_open.bind(entry))
		cell.add_child(button)
		grid.add_child(cell)

func _open(entry: Array) -> void:
	var view := Modal.new()
	add_child(view)
	view.build(String(entry[1]) + " · 历史原画", 1000, 590)
	var image := TextureRect.new()
	image.texture = UI.asset(String(entry[0]).get_basename())
	image.custom_minimum_size = Vector2(950, 465)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.body.add_child(image)
	view.body.add_child(UI.label("历史原画，不是个人经历或现在的游戏封面", 15, UI.INK_SOFT))

func _unhandled_input(event: InputEvent) -> void:
	if get_children().any(func(c): return c is Modal): return
	super._unhandled_input(event)

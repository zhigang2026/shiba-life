class_name DogArtBook
extends Modal
## Current coat only; reference poses never become actions or personal photos.
var age_choice: OptionButton
var grid: GridContainer
var coat := "red"

func setup(fur: String = "") -> void:
	coat = fur if fur != "" else String(G.s.get("coat", "red"))
	build("立绘手记 · %s" % DB.COATS[coat]["name"], 900, 560)
	if not G.memorial.get("lives", []).is_empty():
		var coats := OptionButton.new()
		for key in DB.COAT_KEYS: coats.add_item(DB.COATS[key]["name"])
		coats.select(DB.COAT_KEYS.find(coat))
		coats.item_selected.connect(func(i): coat = DB.COAT_KEYS[i]; _refresh())
		body.add_child(coats)
	body.add_child(UI.label("原画参考，不是这只柴犬的真实经历。老年奔跑原画只在这里欣赏。", 14, UI.INK_SOFT))
	age_choice = OptionButton.new()
	for label in ["幼犬原画", "成年原画", "老年原画"]: age_choice.add_item(label)
	var age := G.age_years() if not G.s.is_empty() else 5.0
	age_choice.select(0 if age < 1 else (2 if age >= 10 else 1))
	age_choice.item_selected.connect(func(_index): _refresh())
	body.add_child(age_choice)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	_refresh()

func _refresh() -> void:
	for child in grid.get_children(): child.free()
	for pose in DogArt.POSES:
		var card := Panel.new()
		card.custom_minimum_size = Vector2(202, 164)
		card.add_theme_stylebox_override("panel", UI.box(Color(1, 0.98, 0.93, 0.7), Color(0.73, 0.63, 0.51, 0.4), 10, 1, 0))
		var dog := DogView.new()
		dog.coat = coat
		dog.age = [0.3, 5.0, 14.0][age_choice.selected]
		dog.art_reference = true
		dog.animated = false
		dog.interactive = false
		dog.pose = pose
		dog.base_scale = 0.72 / dog.size_scale()
		dog.position = Vector2(101, 130)
		card.add_child(dog)
		var label := UI.label(DogArt.NAMES[pose] + ("（仅原画）" if pose == "run" and age_choice.selected == 2 else ""), 14, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		label.position = Vector2(4, 136)
		label.size = Vector2(194, 22)
		card.add_child(label)
		grid.add_child(card)

class_name RoomPanel
extends Modal
signal chosen(room: String)

func setup() -> void:
	build("家里的房间", 840, 520)
	body.add_child(UI.label("预览当下的季节与光线；搬家后开放更多房间。", 14, UI.INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	for rid in DB.ROOM_KEYS:
		var card := UI.button("", 14, 250, 180)
		var col := UI.vbox(5)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(col)
		col.position = Vector2(8, 8)
		var open := G.room_unlocked(rid)
		if open:
			var preview := ScenePreview.new()
			preview.setup("home", rid, G.season_index(), int(G.s["period"]), 234, G.visible_items())
			col.add_child(preview)
		else:
			var placeholder := UI.label("搬家后，一起布置这里", 14, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
			placeholder.custom_minimum_size = Vector2(234, 131)
			col.add_child(placeholder)
		var label := UI.label(String(DB.ROOMS[rid]["name"]), 16, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(label)
		card.disabled = not open or G.s["place"] != "home" or G.s["trip"] != ""
		card.pressed.connect(func():
			chosen.emit(rid)
			close())
		grid.add_child(card)

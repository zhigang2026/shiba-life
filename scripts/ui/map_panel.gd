class_name MapPanel
extends Modal
## 出门：选择要去的地点。移动本身不占用时段；旅行地点要一早出发，占用一整天。

signal chosen(place: String)


func setup() -> void:
	build("去哪儿？", 900, 520)
	var top := UI.hbox(8)
	body.add_child(top)
	var hint := UI.label("移动不花时间；旅行需早晨出发。", 14, UI.INK_SOFT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(hint)
	var rooms := UI.button("房间预览", 14, 100, 32)
	rooms.pressed.connect(func():
		var panel := RoomPanel.new()
		add_child(panel)
		panel.setup()
		panel.chosen.connect(func(rid):
			if G.s["place"] == "home" and G.s["trip"] == "":
				G.go_room(rid)
				close()))
	top.add_child(rooms)
	var book := UI.button("场景画册", 14, 100, 32)
	book.pressed.connect(func():
		var panel := SceneBook.new()
		add_child(panel)
		panel.setup())
	top.add_child(book)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	for pid in DB.PLACE_KEYS:
		var p: Dictionary = DB.PLACES[pid]
		var st := G.place_state(pid)
		var card := Button.new()
		card.custom_minimum_size = Vector2(204, 190)
		card.focus_mode = Control.FOCUS_NONE
		card.disabled = not st["ok"]
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var v := UI.vbox(4)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 8
		v.offset_top = 8
		v.offset_right = -8
		v.offset_bottom = -8
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		var thumb := ScenePreview.new()
		thumb.setup(pid, String(G.s["room"]) if pid == "home" else "", G.season_index(), int(G.s["period"]), 188)
		if not st["ok"]:
			thumb.modulate = Color(0.72, 0.72, 0.72)
		v.add_child(thumb)
		var nm := String(p["name"])
		if pid == G.s["place"]:
			nm += "（当前）"
		v.add_child(UI.label(nm, 17, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		var sub := String(st["reason"])
		if sub == "" and p.get("trip", false):
			sub = "旅费 ¥%d" % int(p["cost"])
		if sub == "":
			sub = _hint(pid)
		var sl := UI.wrap_label(sub, 12, UI.BAD if not st["ok"] else UI.INK_SOFT, 188)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sl)
		var id := String(pid)
		card.pressed.connect(func(): _pick(id))
		grid.add_child(card)


func _hint(pid: String) -> String:
	match pid:
		"home": return "照顾、陪伴、上班"
		"park": return "灯下短走，不追跑" if G.is_night() else "遛弯、飞盘、交朋友"
		"vet": return "体检、疫苗、治疗"
		"store": return "购物、美容"
		"cafe": return "晚间安静陪伴" if G.is_night() else "办公、聊天"
	return ""


func _pick(pid: String) -> void:
	Sfx.play("click")
	chosen.emit(pid)
	close()

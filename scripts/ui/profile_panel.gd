class_name ProfilePanel
extends Modal
## 狗狗档案：外观、性格、技能、病历、统计、物品。


func setup() -> void:
	build("%s 的档案" % G.s["name"], 960, 580)
	var cols := UI.hbox(18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	# ---------------- 左：形象与性格
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size.x = 320
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(left_scroll)
	var left := UI.vbox(6)
	left.custom_minimum_size.x = 300
	left_scroll.add_child(left)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(300, 190)
	portrait.clip_contents = true
	var pbg := Panel.new()
	pbg.add_theme_stylebox_override("panel", UI.box(Color(0.96, 0.90, 0.80), Color(0, 0, 0, 0), 12, 0, 0))
	pbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.add_child(pbg)
	var dog := DogView.new()
	dog.interactive = false
	dog.setup_from_state()
	dog.pose = "sit"
	dog.position = Vector2(150, 178)
	dog.base_scale = 0.95
	dog.facing = -1.0
	portrait.add_child(dog)
	var art_button := UI.button("立绘手记", 13, 88, 28)
	art_button.position = Vector2(204, 8)
	art_button.pressed.connect(func():
		var book := DogArtBook.new()
		add_child(book)
		book.setup())
	portrait.add_child(art_button)
	left.add_child(portrait)
	var c: Dictionary = DB.COATS[G.s["coat"]]
	var q: Dictionary = DB.QUIRKS[G.s["quirk"]]
	left.add_child(UI.label("%s · %s · %s" % [G.age_text(), G.stage()["name"], c["name"]], 16))
	left.add_child(UI.wrap_label("特征：%s" % DB.MARKS[G.s["mark"]], 14, UI.INK_SOFT, 300))
	left.add_child(UI.wrap_label("癖好：%s —— %s" % [q["name"], q["desc"]], 14, UI.INK_SOFT, 300))
	left.add_child(UI.label("性格：%s" % G.personality_text(), 16))
	left.add_child(_axis("胆小", "外向", float(G.s["social"])))
	left.add_child(_axis("独立", "黏人", float(G.s["attach"])))
	left.add_child(UI.label("体重 %.1f kg（%s）   健康 %s" % [G.kg(), G.weight_word(), G.health_word()], 15))
	if G.care_warning() != "": left.add_child(UI.wrap_label(G.care_warning(), 14, UI.BAD, 300))
	var lv := DB.bond_level(float(G.s["bond"]))
	var nxt := "（已满）" if lv >= DB.BOND_LV.size() - 1 else "（下一级还需 %d）" % int(float(DB.BOND_LV[lv + 1]["at"]) - float(G.s["bond"]))
	left.add_child(UI.label("羁绊：%s %s" % [DB.bond_name(float(G.s["bond"])), nxt], 15))
	# ---------------- 右：滚动区
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(sc)
	var right := UI.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(right)
	right.add_child(_head("技能（%d/10）" % G.skills_learned()))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	right.add_child(grid)
	for sk in DB.SKILLS:
		var row := UI.hbox(6)
		var prog := float(G.s["skills"][sk["id"]])
		row.add_child(UI.label(("✓ " if prog >= 100.0 else "") + String(sk["name"]), 14, UI.GOOD if prog >= 100.0 else UI.INK))
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(150, 12)
		pb.show_percentage = false
		pb.value = prog
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pb)
		grid.add_child(row)
	right.add_child(_head("病历"))
	var vac := "已完成" if G.has_flag("vaccinated") else "%d/3" % int(G.s["vaccine_doses"])
	right.add_child(UI.label("幼犬疫苗：%s    绝育：%s" % [vac, "已做" if G.has_flag("neutered") else "未做"], 14))
	var any := false
	for id in G.s["conds"].keys():
		var cd: Dictionary = G.s["conds"][id]
		if not cd.get("known", false):
			continue
		any = true
		var d: Dictionary = DB.CONDITIONS[id]
		var status := "已控制（每天喂药）" if (cd.get("managed", false) and d.get("chronic", false)) else ("无法治愈，陪伴就好" if d.get("incurable", false) and cd.get("managed", false) else "待治疗")
		var nm := String(d["name"]) if cd.get("diagnosed", false) or cd.get("managed", false) else "未确诊（去医院看看）"
		right.add_child(UI.wrap_label("· %s：%s —— %s" % [nm, String(d["sym"]), status], 14, UI.BAD if status == "待治疗" else UI.INK, 560))
	if not any:
		right.add_child(UI.label("· 目前没有已知的病", 14, UI.INK_SOFT))
	right.add_child(UI.label("治好过 %d 次病，去过 %d 次医院" % [int(G.s["stats"]["cured"]), int(G.s["stats"]["vet"])], 14, UI.INK_SOFT))
	right.add_child(_head("一起走过的日子"))
	var st: Dictionary = G.s["stats"]
	right.add_child(UI.label("相伴 %d 天 · 走了 %.1f 公里 · 旅行 %d 次 · 照片 %d 张" % [int(G.s["day"]) + 1, float(st["km"]), int(st["trips"]), G.s["photos"].size()], 14))
	right.add_child(UI.label("上班 %d 次（其中它独自在家 %d 次）" % [int(st["work"]), int(st["alone"])], 14))
	var fav := String(G.s["favorite_toy"])
	if DB.ITEMS.has(fav):
		right.add_child(UI.label("最爱的玩具：%s" % DB.ITEMS[fav]["name"], 14))
	right.add_child(_head("物品"))
	var owned := []
	for it in G.s["items"]:
		if DB.ITEMS.has(it) and DB.ITEMS[it]["kind"] != "wear":
			owned.append(String(DB.ITEMS[it]["name"]))
	right.add_child(UI.wrap_label("、".join(owned) if not owned.is_empty() else "还没有添置东西", 14, UI.INK_SOFT, 560))
	var wears := UI.hbox(6)
	right.add_child(wears)
	for it in G.s["items"]:
		if DB.ITEMS.has(it) and DB.ITEMS[it]["kind"] == "wear":
			var b := UI.button(("✓ " if G.s["wear"] == it else "") + String(DB.ITEMS[it]["name"]), 13)
			var iid := String(it)
			b.pressed.connect(_toggle_wear.bind(iid))
			wears.add_child(b)


func _toggle_wear(id: String) -> void:
	G.buy(id)
	close()


func _head(t: String) -> Label:
	var l := UI.label(t, 18, UI.ACCENT)
	l.add_theme_font_override("font", UI.bold())
	return l


func _axis(a: String, b: String, v: float) -> Control:
	var row := UI.hbox(6)
	row.add_child(UI.label(a, 13, UI.INK_SOFT))
	var bar := AxisBar.new()
	bar.value = v
	bar.custom_minimum_size = Vector2(200, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	row.add_child(UI.label(b, 13, UI.INK_SOFT))
	return row


class AxisBar:
	extends Control
	var value := 0.0

	func _draw() -> void:
		draw_style_box(UI.box(Color(0.85, 0.80, 0.72, 0.7), Color(0, 0, 0, 0), 6, 0, 0), Rect2(Vector2(0, 5), Vector2(size.x, 6)))
		var x := size.x * (0.5 + value / 200.0)
		draw_line(Vector2(size.x * 0.5, 2), Vector2(size.x * 0.5, 14), Color(0.6, 0.5, 0.4, 0.6), 1.0)
		draw_circle(Vector2(x, 8), 7.0, UI.ACCENT)

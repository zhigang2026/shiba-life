extends Control
## 回忆馆：每一只狗的一生 + 成就

signal go(screen: String)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UI.bg_rect("bg_farewell"))
	add_child(UI.dim(0.15))
	var p := PanelContainer.new()
	p.position = Vector2(60, 30)
	p.custom_minimum_size = Vector2(UI.W - 120, UI.H - 60)
	p.size = p.custom_minimum_size
	add_child(p)
	var v := UI.vbox(10)
	p.add_child(v)
	var head := UI.hbox(10)
	v.add_child(head)
	var t := UI.label("回忆馆", 32, UI.INK)
	t.add_theme_font_override("font", UI.brush_font())
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	if not G.memorial.get("lives", []).is_empty():
		var book := UI.button("影片手记", 16, 120, 38)
		book.pressed.connect(_film_book)
		head.add_child(book)
	var art := UI.button("绘本收藏", 16, 120, 38)
	art.pressed.connect(func():
		var book := ArtBook.new()
		add_child(book)
		var lives: Array = G.memorial.get("lives", [])
		var last: Dictionary = lives[-1] if not lives.is_empty() else {}
		book.setup(last.get("cg_list", []), String(last.get("coat", "red"))))
	head.add_child(art)
	var back := UI.button("返回", 16, 90, 38)
	back.pressed.connect(func(): go.emit("title"))
	head.add_child(back)
	var cols := UI.hbox(20)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	# 左：一生的记录
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(sc)
	var list := UI.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var lives: Array = G.memorial["lives"]
	if lives.is_empty():
		list.add_child(UI.label("这里还是空的。", 16, UI.INK_SOFT))
	for i in range(lives.size() - 1, -1, -1):
		list.add_child(_life_card(lives[i]))
	# 右：成就
	var right := UI.vbox(6)
	right.custom_minimum_size = Vector2(380, 0)
	cols.add_child(right)
	var got := 0
	for id in DB.ACH_KEYS:
		if G.memorial["achievements"].has(id):
			got += 1
	right.add_child(UI.label("成就  %d / %d" % [got, DB.ACH_KEYS.size()], 20, UI.ACCENT))
	var asc := ScrollContainer.new()
	asc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	asc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(asc)
	var al := UI.vbox(4)
	asc.add_child(al)
	for id in DB.ACH_KEYS:
		var a: Dictionary = DB.ACHIEVEMENTS[id]
		var has: bool = G.memorial["achievements"].has(id)
		var row := UI.hbox(8)
		row.add_child(UI.label("★" if has else "☆", 18, UI.ACCENT if has else Color(0.7, 0.65, 0.6)))
		var tv := UI.vbox(0)
		tv.add_child(UI.label(String(a["name"]) if has else "？？？", 15, UI.INK if has else UI.INK_SOFT))
		tv.add_child(UI.label(String(a["desc"]), 12, UI.INK_SOFT))
		row.add_child(tv)
		al.add_child(row)
	UI.fade_in(self, 0.4)


func _life_card(rec: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.65), Color(0.8, 0.72, 0.62, 0.6), 12, 1, 12))
	var h := UI.hbox(14)
	card.add_child(h)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(100, 120)
	var dog := DogView.new()
	dog.interactive = false
	dog.age = 5.0
	dog.coat = String(rec.get("coat", "red"))
	dog.mark = String(rec.get("mark", ""))
	dog.pose = "sit"
	dog.expr = "happy"
	dog.base_scale = 0.62
	dog.position = Vector2(50, 112)
	portrait.add_child(dog)
	h.add_child(portrait)
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UI.wrap_label("%s   %s · %s" % [rec.get("name", ""), DB.COATS.get(String(rec.get("coat", "red")), DB.COATS["red"])["name"], rec.get("age_text", "")], 20, UI.INK, 400))
	v.add_child(UI.wrap_label("羁绊：%s · 走过 %.0f 公里 · 学会 %d 个本领" % [rec.get("bond", ""), float(rec.get("km", 0)), rec.get("skills", []).size()], 14, UI.INK_SOFT, 400))
	if int(rec.get("completed_plans", 0)) > 0: v.add_child(UI.label("共同完成了 %d 段陪伴计划" % int(rec["completed_plans"]), 14, UI.INK_SOFT))
	v.add_child(UI.wrap_label("“%s”" % rec.get("epilogue", ""), 15, UI.ACCENT, 400))
	var records: int = rec.get("photo_list", []).size() + CGArt.personal_records(rec.get("cg_list", [])).size()
	var b := UI.button("翻看照片与回忆（%d）" % records, 14, 0, 34)
	b.pressed.connect(_album.bind(rec))
	v.add_child(b)
	var film_key := FilmArt.personal_key(String(rec.get("coat", "")))
	if film_key != "":
		var cover := TextureRect.new()
		cover.texture = FilmArt.cover(film_key)
		cover.material = FilmArt.material_for(film_key)
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cover.custom_minimum_size = Vector2(230, 110)
		v.add_child(cover)
		var film := UI.button("重看它的纪念影片", 14, 0, 34)
		film.pressed.connect(_film.bind(rec))
		v.add_child(film)
	return card


func _album(rec: Dictionary) -> void:
	var a := AlbumPanel.new()
	add_child(a)
	a.setup(rec.get("photo_list", []), "%s 的相册" % rec.get("name", ""), rec.get("cg_list", []), String(rec.get("coat", "red")), rec.get("journal", []))


func _film(rec: Dictionary) -> void:
	var key := FilmArt.personal_key(String(rec.get("coat", "")))
	if key == "" or get_children().any(func(c): return c is FilmPanel): return
	var viewer := FilmPanel.new()
	add_child(viewer)
	viewer.setup(key, "%s 的纪念影片" % String(rec.get("name", "")))


func _film_book() -> void:
	if G.memorial.get("lives", []).is_empty(): return
	if get_children().any(func(c): return c is FilmBook): return
	var book := FilmBook.new()
	add_child(book)
	book.setup()

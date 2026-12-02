class_name AlbumPanel
extends Modal
## Camera photos and actual story memories have separate entrances.

var _photos: Array = []
var _cgs: Array = []
var _coat := "red"
var _all_photos: Array = []
var _content: VBoxContainer
var _camera_button: Button
var _memory_button: Button
var _memories := false
var _base_title := "相册"
var _legacy_art := 0
var _all_cgs: Array = []
var journal: Array = []
var age_filter: OptionButton
var stage_filter: OptionButton
var place_filter: OptionButton
var order_filter: OptionButton
var _age_values: Array = [-1]
var _place_values: Array = [""]
const PAGE_SIZE := 9
var page := 0
var pages := 1
var _page_previous: Button
var _page_next: Button
var _page_label: Label
var _scroll: ScrollContainer


func setup(photos: Array, title: String = "相册", cgs: Array = [], coat: String = "red", diary: Array = []) -> void:
	_all_photos = photos.duplicate(true)
	_coat = coat
	_base_title = title
	_all_cgs = CGArt.personal_records(cgs)
	_cgs = _all_cgs.duplicate(true)
	journal = diary.duplicate(true)
	_legacy_art = cgs.size() - _cgs.size()
	build(title, 1000, 590)
	var tabs := UI.hbox(10)
	body.add_child(tabs)
	_camera_button = UI.button("我拍的照片", 14, 190, 32)
	_camera_button.pressed.connect(func(): _show_tab(false))
	tabs.add_child(_camera_button)
	_memory_button = UI.button("经历回忆", 14, 190, 32)
	_memory_button.pressed.connect(func(): _show_tab(true))
	tabs.add_child(_memory_button)
	var book := UI.button("插画手记 · 原画欣赏", 14, 210, 32)
	book.pressed.connect(func():
		var art := CGBook.new()
		add_child(art)
		art.setup(_all_cgs, _coat))
	tabs.add_child(book)
	var days := UI.button("生活日记", 14, 110, 32)
	days.pressed.connect(func():
		var panel := JournalPanel.new()
		add_child(panel)
		panel.setup(journal))
	tabs.add_child(days)
	var collection := UI.button("绘本收藏", 14, 110, 32)
	collection.pressed.connect(func():
		var panel := ArtBook.new()
		add_child(panel)
		panel.setup(_all_cgs, _coat))
	tabs.add_child(collection)
	_build_filters()
	var pager := UI.hbox(12)
	body.add_child(pager)
	_page_previous = UI.button("上一页", 14, 95, 32)
	_page_previous.pressed.connect(_turn_page.bind(-1))
	pager.add_child(_page_previous)
	_page_label = UI.label("", 14, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager.add_child(_page_label)
	_page_next = UI.button("下一页", 14, 95, 32)
	_page_next.pressed.connect(_turn_page.bind(1))
	pager.add_child(_page_next)
	var sc := ScrollContainer.new()
	_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	_content = UI.vbox(10)
	sc.add_child(_content)
	_show_tab(false)


func _show_tab(memories: bool, reset_page: bool = true) -> void:
	_memories = memories
	if reset_page: page = 0
	for c in _content.get_children(): c.free()
	var age_year: int = _age_values[age_filter.selected]
	var stage: int = stage_filter.selected - 1
	var place: String = _place_values[place_filter.selected]
	_photos = PhotoRecord.ordered(_all_photos.filter(func(p): return ((p.get("source", "legacy") == "manual") != memories) and PhotoRecord.matches(p, age_year, stage, place)))
	_cgs = PhotoRecord.ordered(_all_cgs.filter(func(p): return PhotoRecord.matches(p, age_year, stage, place)))
	if order_filter.selected == 1:
		_photos.reverse()
		_cgs.reverse()
	var cg_count := _cgs.size() if memories else 0
	var total := cg_count + _photos.size()
	pages = maxi(1, int(ceil(total / float(PAGE_SIZE))))
	page = clampi(page, 0, pages - 1)
	_page_label.text = "第 %d / %d 页 · 共 %d 条记录" % [page + 1, pages, total]
	_page_previous.disabled = page == 0
	_page_next.disabled = page == pages - 1
	_scroll.scroll_vertical = 0
	var first := page * PAGE_SIZE
	var last := mini(first + PAGE_SIZE, total)
	var camera_count := _all_photos.filter(func(p): return p.get("source", "legacy") == "manual").size()
	_camera_button.text = "我拍的照片（%d）" % camera_count
	_memory_button.text = "经历回忆（%d）" % (_all_photos.size() - camera_count + _all_cgs.size())
	_camera_button.disabled = not memories
	_memory_button.disabled = memories
	title_label.text = _base_title + (" · 经历回忆" if memories else " · 我拍的照片")
	_content.add_child(UI.wrap_label("这里是实际经历后留下的插画和自动留念。" if memories else "这里仅收录你在游戏中点击「拍照」留下的照片。", 14, UI.INK_SOFT, 820))
	if memories and _legacy_art > 0:
		_content.add_child(UI.wrap_label("旧版部分插画缺少经历凭据，已从个人经历中移出；可在原画欣赏中查看。", 13, UI.INK_SOFT, 820))
	if memories and first < cg_count:
		_content.add_child(_section("已经历的珍贵时刻"))
		var cg_grid := _grid()
		_content.add_child(cg_grid)
		for i in range(first, mini(last, cg_count)):
			cg_grid.add_child(_cg_cell(i))
	if total == 0:
		_content.add_child(UI.label("还没有这一类记录。" if memories else "还没有亲手拍下的照片。可以在主界面点击「拍照」。", 16, UI.INK_SOFT))
		return
	if last <= cg_count: return
	if memories: _content.add_child(_section("自动留念与旧照片"))
	var grid := _grid()
	_content.add_child(grid)
	for i in range(maxi(0, first - cg_count), last - cg_count):
		var cell := UI.vbox(2)
		var pv := PhotoTile.new()
		pv.setup(_photos[i], 258.0)
		cell.add_child(pv)
		var source: String = {"manual": "亲手拍摄", "story": "剧情留念", "automatic": "自动留念", "legacy": "旧照片 · 未标注来源"}.get(_photos[i].get("source", "legacy"), "留念")
		var date := UI.label("%s · %s\n%s" % [String(_photos[i].get("date", "")), G.age_text_for(float(_photos[i].get("age", 1.0))), source], 12, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		date.custom_minimum_size = Vector2(274, 0)
		cell.add_child(date)
		pv.gui_input.connect(_on_photo_input.bind(i))
		pv.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		grid.add_child(cell)


func _turn_page(step: int) -> void:
	page = clampi(page + step, 0, pages - 1)
	_show_tab(_memories, false)


func _section(text: String) -> Label:
	var l := UI.label(text, 17, UI.ACCENT)
	l.add_theme_font_override("font", UI.bold())
	return l


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	return grid


func _cg_cell(i: int) -> Control:
	var c: Dictionary = _cgs[i]
	var cell := UI.vbox(2)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color.WHITE, Color(0.8, 0.72, 0.62), 4, 1, 6))
	frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pic := CGView.new()
	pic.setup(String(c["scene"]), _coat, 258, float(c.get("age", CGArt.age(String(c["scene"])))), false, true)
	frame.add_child(pic)
	frame.gui_input.connect(_on_cg_input.bind(i))
	cell.add_child(frame)
	var cap := UI.label("%s · %s" % [String(c.get("title", "")), G.age_text_for(float(c.get("age", 1.0)))], 12, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	cap.custom_minimum_size = Vector2(274, 0)
	cell.add_child(cap)
	return cell


func _on_photo_input(ev: InputEvent, idx: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_show_big(idx)


func _on_cg_input(ev: InputEvent, idx: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_show_cg(idx)


func _show_big(idx: int) -> void:
	var m := PhotoGallery.new()
	add_child(m)
	m.setup(_photos, idx)
	Sfx.play("page")


func _show_cg(idx: int) -> void:
	var m := CGGallery.new()
	add_child(m)
	m.setup(_cgs, _coat, idx)
	Sfx.play("page")


func _build_filters() -> void:
	var row := UI.hbox(12)
	body.add_child(row)
	age_filter = OptionButton.new()
	age_filter.custom_minimum_size.x = 175
	age_filter.add_item("全部年龄")
	var ages := []
	for p in _all_photos + _all_cgs:
		var year := int(floor(float(p.get("age", 0))))
		if not ages.has(year): ages.append(year)
	ages.sort()
	for year in ages:
		_age_values.append(year)
		age_filter.add_item("不到1岁" if year == 0 else "%d岁" % int(year))
	row.add_child(age_filter)
	stage_filter = OptionButton.new()
	stage_filter.custom_minimum_size.x = 175
	stage_filter.add_item("全部阶段")
	for stage in DB.STAGES: stage_filter.add_item(stage["name"])
	row.add_child(stage_filter)
	place_filter = OptionButton.new()
	place_filter.custom_minimum_size.x = 245
	place_filter.add_item("全部地点与房间")
	var locations := {}
	for p in _all_photos + _all_cgs:
		var key := String(p.get("place", "home"))
		if key == "home": key += ":" + String(p.get("room", ""))
		locations[key] = PhotoRecord.location(p)
	var keys := locations.keys()
	keys.sort()
	for key in keys:
		_place_values.append(key)
		place_filter.add_item(String(locations[key]))
	row.add_child(place_filter)
	order_filter = OptionButton.new()
	order_filter.custom_minimum_size.x = 160
	order_filter.add_item("从早到晚")
	order_filter.add_item("从近到远")
	row.add_child(order_filter)
	for option in [age_filter, stage_filter, place_filter, order_filter]:
		option.item_selected.connect(func(_i): _show_tab(_memories))


func _unhandled_input(event: InputEvent) -> void:
	if get_children().any(func(c): return c is Modal): return
	super._unhandled_input(event)

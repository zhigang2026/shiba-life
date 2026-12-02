class_name ShopPanel
extends Modal
## 宠物店：零食 / 玩具 / 家具 / 穿戴 / 狗粮。购物不占用时段。

var _tab := "treat"
var _list: VBoxContainer
var _money: Label
var _tabs: HBoxContainer


func setup(start_tab: String = "treat") -> void:
	_tab = start_tab
	build("宠物店", 760, 540)
	_money = UI.label("", 16, UI.INK_SOFT)
	body.add_child(_money)
	_tabs = UI.hbox(6)
	body.add_child(_tabs)
	for t in DB.SHOP_TABS:
		var b := UI.button(String(t["name"]), 16, 100, 36)
		var id := String(t["id"])
		b.pressed.connect(_set_tab.bind(id))
		_tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	_list = UI.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_list)
	_refresh()


func _refresh() -> void:
	_money.text = "存款 ¥%d    零食库存 %d    狗粮：%s" % [int(G.s["money"]), int(G.s["treats"]), DB.ITEMS[G.s["food"]]["name"]]
	for i in _tabs.get_child_count():
		var b: Button = _tabs.get_child(i)
		b.add_theme_color_override("font_color", UI.ACCENT if DB.SHOP_TABS[i]["id"] == _tab else UI.INK)
	for c in _list.get_children():
		c.queue_free()
	for id in DB.ITEMS.keys():
		var it: Dictionary = DB.ITEMS[id]
		if String(it["kind"]) != _tab:
			continue
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.6), Color(0.8, 0.72, 0.62, 0.5), 10, 1, 10))
		var h := UI.hbox(12)
		row.add_child(h)
		var itex := UI.icon_tex(String(id))
		if itex:
			var ir := TextureRect.new()
			ir.texture = itex
			ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ir.custom_minimum_size = Vector2(48, 48)
			ir.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(ir)
		if it.has("color"):
			var sw := ColorRect.new()
			sw.color = it["color"]
			sw.custom_minimum_size = Vector2(22, 22)
			sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(sw)
		var v := UI.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UI.label(String(it["name"]), 17, UI.INK))
		var desc := String(it["desc"])
		if it["kind"] in ["furn", "toy"]:
			desc += " · 摆在" + String(DB.ROOMS[DB.room_of_item(id)]["name"])
		v.add_child(UI.label(desc, 13, UI.INK_SOFT))
		h.add_child(v)
		var st := G.item_state(id)
		var b := UI.button(String(st["label"]), 15, 110, 38)
		b.disabled = not st["ok"]
		var iid := String(id)
		b.pressed.connect(func(): _buy(iid))
		h.add_child(b)
		_list.add_child(row)


func _set_tab(id: String) -> void:
	_tab = id
	_refresh()


func _buy(id: String) -> void:
	var msg := G.buy(id)
	Sfx.play("coin")
	G.toast.emit(msg)
	_refresh()

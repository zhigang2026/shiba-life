class_name SceneBook
extends Modal
## A quiet, spoiler-free background art entry. It never changes the dog's day.
var entries: Array = []
var location: OptionButton
var season: OptionButton
var period: OptionButton
var holder: VBoxContainer
var preview: ScenePreview
var source_label: Label

func setup() -> void:
	build("小镇与四季 · 场景画册", 700, 600)
	var row := UI.hbox(10)
	body.add_child(row)
	location = OptionButton.new()
	location.custom_minimum_size.x = 260
	row.add_child(location)
	var complete: bool = not G.memorial.get("lives", []).is_empty()
	var stage := G.stage_index() if not G.s.is_empty() else 0
	for pid in DB.PLACE_KEYS:
		if pid == "home": continue
		var p: Dictionary = DB.PLACES[pid]
		if not complete and stage < int(p.get("min_stage", 0)): continue
		if not complete and p.has("need_flag") and not G.has_flag(String(p["need_flag"])): continue
		_add_entry(String(p["name"]), pid, "")
	for rid in (DB.ROOM_KEYS if complete else (G.rooms_open() if not G.s.is_empty() else ["living"])):
		_add_entry("家 · " + String(DB.ROOMS[rid]["name"]), "home", rid)
	season = OptionButton.new()
	for s in DB.SEASONS: season.add_item(String(s["name"]) + "季")
	season.select(G.season_index() if not G.s.is_empty() else 0)
	row.add_child(season)
	period = OptionButton.new()
	for label in ["白天", "傍晚", "夜景", "基础原画"]: period.add_item(label)
	period.select(maxi(int(G.s.get("period", 0)) - 1, 0))
	row.add_child(period)
	for option in [location, season, period]: option.item_selected.connect(func(_i): _refresh())
	holder = UI.vbox(4)
	body.add_child(holder)
	source_label = UI.label("", 13, UI.INK_SOFT)
	body.add_child(source_label)
	body.add_child(UI.wrap_label("原画欣赏，不消耗时段、不记作出游。医院与商店夜景在这里回看；早晨和午后共用白天原画。", 14, UI.INK_SOFT, 648))
	_refresh()

func _add_entry(label: String, place: String, room: String) -> void:
	location.add_item(label)
	entries.append({"place": place, "room": room})

func _refresh() -> void:
	for child in holder.get_children(): child.free()
	var entry: Dictionary = entries[location.selected]
	preview = ScenePreview.new()
	preview.setup(entry["place"], entry["room"], season.selected, [0, 2, 3, 0][period.selected], 648)
	holder.add_child(preview)
	if period.selected == 3:
		var bgname := String(DB.ROOMS[entry["room"]]["bg"]) if entry["place"] == "home" else String(DB.PLACES[entry["place"]]["bg"])
		preview.scene.set_bg_name(bgname)
		source_label.text = "地点基础原画 · 保留最初的光线与季节"
	else:
		source_label.text = "" if preview.scene.background["exact"] else "本景共用同一时段原画，保留画中的季节。"

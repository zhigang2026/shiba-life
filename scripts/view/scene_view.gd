class_name SceneView
extends Control
## A single scene renderer for live play, maps, the scene book and photographs.
const OUTDOOR := ["park", "beach", "mountain"]
var place := "home"
var room := ""
var period := 0
var season := 0
var items: Array = []
var animated := true
var background: Dictionary = {}
var layout: Dictionary = {}
var _bg: TextureRect
var _bg_old: TextureRect
var actor_layer: Node2D
var floor_layer: Node2D
var _tint: ColorRect
var _old_tint: ColorRect
var _fx: FxLayer
var _transition: Tween
var _decor: Array = []
var bed_style := ""
const BED_COVER = preload("res://scripts/view/bed_cover.gdshader")

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_old = UI.bg_rect("bg_home")
	add_child(_bg_old)
	_old_tint = ColorRect.new()
	_old_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_old_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_old_tint)
	_bg = UI.bg_rect("bg_home")
	add_child(_bg)
	floor_layer = Node2D.new()
	add_child(floor_layer)
	actor_layer = Node2D.new()
	actor_layer.y_sort_enabled = true
	add_child(actor_layer)
	_tint = ColorRect.new()
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tint)
	_fx = FxLayer.new()
	add_child(_fx)

func set_state(p_place: String, p_period: int, p_season: int, p_items: Array, p_room: String = "") -> void:
	var first := background.is_empty()
	place = p_place
	room = p_room if place == "home" and DB.ROOMS.has(p_room) else ("living" if place == "home" else "")
	period = clampi(p_period, 0, 3)
	season = clampi(p_season, 0, 3)
	items = p_items.duplicate()
	layout = SceneLayout.data(place, room)
	var found := UI.scene_bg(place, room, season, period)
	var changed: bool = background.get("key", "") != found["key"]
	if _transition and _transition.is_valid(): _transition.kill()
	if changed:
		_bg_old.texture = _bg.texture
		_bg_old.modulate = _bg.modulate
		_bg_old.modulate.a = 1.0
		_bg_old.material = _bg.material
		_old_tint.color = _tint.color
		_bg.texture = found["tex"]
		_bg.modulate = found["correction"]
		_tint.color = found["tint"]
		if not first and animated and G.settings.get("motion", true) and is_inside_tree():
			_bg.modulate.a = 0.0
			_tint.color.a = 0.0
			_transition = create_tween().set_parallel()
			_transition.tween_property(_bg, "modulate:a", 1.0, 0.45)
			_transition.tween_property(_tint, "color", found["tint"], 0.45)
		else:
			_old_tint.color.a = 0.0
	else:
		_bg.modulate = found["correction"]
		_tint.color = found["tint"]
	background = found
	_rebuild_decor()
	_fx.kind = _fx_kind() if animated and G.settings.get("motion", true) else ""
	_fx.reset()

func set_bg_name(bgname: String, tint: Color = Color(0, 0, 0, 0)) -> void:
	if _transition and _transition.is_valid(): _transition.kill()
	place = ""
	room = ""
	background = {}
	_bg.texture = UI.tex(bgname)
	_bg.modulate = Color.WHITE
	_tint.color = tint
	_old_tint.color.a = 0.0
	items = []
	_rebuild_decor()
	_fx.kind = ""
	_fx.reset()

func floor_y() -> float:
	return anchor("spawn").y

func photo_state() -> Dictionary:
	var particles := []
	for part in _fx.parts:
		var at: Vector2 = part["p"]
		particles.append({"p": [at.x, at.y], "r": part["r"], "ph": part["ph"], "v": part["v"]})
	return {"place": place, "room": room, "season": season, "period": period, "items": items.duplicate(true),
		"fx": {"kind": _fx.kind, "clock": _fx._t, "parts": particles}}

func restore_photo_fx(p: Dictionary) -> void:
	var fx: Dictionary = p.get("fx", {})
	_fx.kind = String(fx.get("kind", ""))
	_fx._t = float(fx.get("clock", 0.0))
	_fx.parts.clear()
	for part in fx.get("parts", []):
		var copy: Dictionary = part.duplicate(true)
		copy["p"] = Vector2(float(part["p"][0]), float(part["p"][1]))
		_fx.parts.append(copy)
	_fx.set_process(false)
	_fx.queue_redraw()

func anchor(id: String) -> Vector2:
	return SceneLayout.anchor(layout if not layout.is_empty() else SceneLayout.data("home"), id)

func place_dog(dog: DogView, reset: bool = true) -> void:
	dog.ground_layout = layout
	var lane: Vector2 = layout["lane"]
	dog.min_x = lane.x
	dog.max_x = lane.y
	for key in ["bed", "food", "window", "door", "owner"]: dog.anchors[key] = anchor(key)
	if reset:
		dog.position = anchor("spawn")
		dog.stop_motion()
		dog.walk_to(dog.position.x)
	else:
		dog.position.x = clampf(dog.position.x, lane.x, lane.y)
		dog.position.y = SceneLayout.ground(layout, dog.position.x)

func _fx_kind() -> String:
	if not OUTDOOR.has(place) and not (room != "" and DB.ROOMS[room].get("outdoor", false)): return ""
	match season:
		0: return "petal"
		1: return "firefly" if period >= 2 else ""
		2: return "leaf"
		3: return "snow"
	return ""

func _rebuild_decor() -> void:
	for prop in _decor:
		prop.free()
	_decor.clear()
	bed_style = ""
	_bg.material = null
	if room == "": return
	if room == "petroom" and (items.has("bed_soft") or items.has("bed_heated")):
		bed_style = "bed_heated" if items.has("bed_heated") else "bed_soft"
		var cloth := ShaderMaterial.new()
		cloth.shader = BED_COVER
		cloth.set_shader_parameter("cloth_tone", Vector3(1.13, 0.87, 0.85) if bed_style == "bed_heated" else Vector3(0.74, 0.88, 1.18))
		_bg.material = cloth
	# Perspective-sized transparent illustrations, without stretching their aspect.
	if room == "petroom":
		_prop("feed", Vector2(475, 525), 54.0)
	for item in items:
		if DB.room_of_item(item) != room or not DB.ITEMS.has(item): continue
		var pos := Vector2.ZERO
		var width := 0.0
		match item:
			"rug": pos = Vector2(620, 534); width = 250.0
			"bed_soft", "bed_heated": continue
			"fountain": pos = Vector2(665, 540); width = 55.0
			"fence": pos = Vector2(370, 524); width = 105.0
			"pee_pad": pos = Vector2(382, 538); width = 96.0
			"plant": pos = Vector2(755, 513); width = 86.0
			"lamp": pos = Vector2(985, 586); width = 184.0
			"stairs": pos = Vector2(370, 528); width = 98.0
			"wheelchair": pos = Vector2(870, 527); width = 82.0
			_:
				if DB.ITEMS[item]["kind"] == "toy":
					var toy_ids := ["ball", "rope", "duck", "frisbee", "chew", "plush", "puzzle"]
					pos = Vector2(480 + toy_ids.find(item) * 38, 531)
					width = 36.0
		if width > 0.0: _prop(item, pos, width)

func _prop(id: String, at: Vector2, width: float) -> void:
	var texture := UI.icon_tex(id)
	if texture == null: return
	var prop := SceneProp.new()
	prop.texture = texture
	prop.kind = id
	prop.art_width = width
	prop.floor_item = id in ["rug", "pee_pad"]
	prop.position = at
	# Flat floor objects are behind feet. Upright objects and the dog share y-sort.
	if prop.floor_item: floor_layer.add_child(prop)
	else: actor_layer.add_child(prop)
	_decor.append(prop)

class SceneProp:
	extends Node2D
	var texture: Texture2D
	var art_width := 80.0
	var floor_item := false
	var kind := ""
	func _draw() -> void:
		if kind == "wheelchair":
			# The shop badge includes a second dog. Use an empty parked support frame.
			for x in [-24.0, 25.0]:
				draw_circle(Vector2(x, -17), 16, Color(0.28, 0.30, 0.31))
				draw_circle(Vector2(x, -17), 11, Color(0.87, 0.82, 0.72))
				draw_line(Vector2(x, -17), Vector2(x - 5, -49), Color(0.48, 0.40, 0.32), 4, true)
			draw_line(Vector2(-28, -48), Vector2(27, -48), Color(0.48, 0.40, 0.32), 4, true)
			draw_style_box(UI.box(Color(0.68, 0.62, 0.50), Color(0.48, 0.40, 0.32), 6, 1, 0), Rect2(-23, -49, 46, 17))
			return
		var h := art_width * texture.get_height() / float(texture.get_width())
		# The rug is a top-down woven circle: project it onto the floor plane.
		# Other transparent illustrations retain their painted perspective.
		if kind == "rug": h = art_width * 0.18
		if not floor_item:
			draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.16))
			draw_circle(Vector2.ZERO, art_width * 0.4, Color(0.22, 0.18, 0.14, 0.14))
			draw_set_transform(Vector2.ZERO)
		# Keep the painted perspective of mats and cushions; no forced flattening.
		draw_texture_rect(texture, Rect2(-art_width * 0.5, -h, art_width, h), false)

## 季节粒子
class FxLayer:
	extends Node2D
	var kind := ""
	var parts: Array = []
	var _t := 0.0

	func reset() -> void:
		parts.clear()
		if kind == "":
			queue_redraw()
			return
		var n := 26 if kind != "snow" else 60
		for i in n:
			parts.append(_spawn(true))

	func _spawn(anywhere: bool) -> Dictionary:
		return {"p": Vector2(randf_range(-40, 1190), randf_range(-40, 640) if anywhere else -20.0),
			"v": randf_range(0.6, 1.4), "ph": randf_range(0, TAU), "r": randf_range(3.0, 6.0)}

	func _process(delta: float) -> void:
		if kind == "":
			return
		_t += delta
		for p in parts:
			var pos: Vector2 = p["p"]
			match kind:
				"snow":
					pos += Vector2(sin(_t + p["ph"]) * 12.0, 40.0 * p["v"]) * delta
				"petal", "leaf":
					pos += Vector2(28.0 + sin(_t * 1.3 + p["ph"]) * 30.0, 32.0 * p["v"]) * delta
				"firefly":
					pos += Vector2(sin(_t * 0.7 + p["ph"]) * 18.0, cos(_t * 0.9 + p["ph"]) * 12.0) * delta
			if pos.y > 660 or pos.x > 1200:
				var np := _spawn(false)
				pos = np["p"]
				if kind == "firefly":
					pos.y = randf_range(300, 620)
			p["p"] = pos
		queue_redraw()

	func _draw() -> void:
		for p in parts:
			var pos: Vector2 = p["p"]
			var r: float = p["r"]
			match kind:
				"snow":
					draw_circle(pos, r * 0.6, Color(1, 1, 1, 0.85))
				"petal":
					var rot: float = _t * 2.0 + float(p["ph"])
					draw_set_transform(pos, rot, Vector2(1.0, 0.55))
					draw_circle(Vector2.ZERO, r, Color(0.98, 0.76, 0.82, 0.85))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				"leaf":
					var rot2: float = _t * 1.5 + float(p["ph"])
					draw_set_transform(pos, rot2, Vector2(1.0, 0.5))
					draw_circle(Vector2.ZERO, r * 1.3, Color(0.88, 0.52, 0.22, 0.85))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				"firefly":
					var a := 0.5 + 0.5 * sin(_t * 3.0 + float(p["ph"]))
					draw_circle(pos, r * 2.2, Color(1.0, 0.95, 0.5, 0.15 * a))
					draw_circle(pos, r * 0.5, Color(1.0, 0.98, 0.7, 0.9 * a))

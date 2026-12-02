class_name CGView
extends Control
## A contained illustration with no text overlay and no cross-coat fallback.
var scene := ""
var coat := "red"
var actual_age := 5.0
var original := false
var animated := false
var texture: Texture2D
var drawn_rect := Rect2()
var age_scene := false
var fallback := false
var dog: DogView
var preview: ScenePreview
var _zoom := 1.0
var _tween: Tween
var loading := false
var _base := ""

func setup(id: String, fur: String, width: float, years: float = -1.0, raw: bool = false, deferred: bool = false) -> void:
	scene = id
	coat = fur if DB.COAT_KEYS.has(fur) else "red"
	actual_age = years if years >= 0 else CGArt.age(id)
	original = raw
	age_scene = not original and CGArt.needs_age_scene(scene, actual_age)
	_base = CGArt.path(scene, coat, original)
	loading = deferred and not age_scene and _base != ""
	texture = null if loading else UI.cg_tex(scene, coat, original)
	fallback = not loading and texture == null
	custom_minimum_size = Vector2(width, width * 9.0 / 16.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _ready() -> void:
	set_process(loading)
	if age_scene or fallback: _build_scene()
	if animated and bool(G.settings.get("motion", true)) and not age_scene and not fallback:
		modulate.a = 0
		_tween = create_tween().set_parallel()
		_tween.tween_property(self, "modulate:a", 1.0, 0.55)
		_tween.tween_method(_set_zoom, 1.0, 1.02, 14.0).set_trans(Tween.TRANS_SINE)
	queue_redraw()

func _process(_delta: float) -> void:
	# A scroll book only decodes visible tiles. The next row starts when scrolled in.
	if not UI.visible_on_page(self): return
	if not UI.asset_ready(_base): return
	texture = UI.asset(_base)
	loading = false
	fallback = texture == null
	if fallback: _build_scene()
	set_process(false)
	queue_redraw()

func _set_zoom(value: float) -> void:
	_zoom = value
	queue_redraw()

func finish_presentation() -> void:
	if _tween and _tween.is_valid(): _tween.kill()
	modulate.a = 1
	_zoom = 1.0
	queue_redraw()

func _build_scene() -> void:
	var place := "park" if scene in ["first_walk", "first_snow", "trip_mountain"] else "home"
	if scene == "trip_beach": place = "beach"
	preview = ScenePreview.new()
	var terminal := scene in ["last_day", "farewell"]
	preview.setup(place, "bedroom" if terminal else "petroom", 3 if scene == "first_snow" else 0, 2 if scene == "farewell" else 0, size.x - 16)
	preview.position = Vector2(8, 8)
	add_child(preview)
	dog = DogView.new()
	dog.coat = coat
	dog.age = actual_age
	dog.pose = "lie" if scene in ["last_day", "farewell", "middle", "senior"] else "sit"
	if scene == "first_walk": dog.pose = "walk"
	dog.animated = false
	dog.interactive = false
	if scene in ["last_day", "farewell"]:
		dog.unwell = true
		if scene == "farewell": dog.pose = "sleep"
	preview.scene.place_dog(dog)
	preview.scene.actor_layer.add_child(dog)
	var note := UI.label("按当时年龄重绘" if age_scene else "插画暂缺 · 保留这只柴犬的记录", 12, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	note.position = Vector2(8, size.y - 27)
	note.size = Vector2(size.x - 16, 20)
	add_child(note)

func _draw() -> void:
	draw_style_box(UI.box(Color(1, 0.985, 0.96), Color(0.73, 0.64, 0.52, 0.65), 5, 1, 0), Rect2(Vector2.ZERO, size))
	if loading:
		draw_string(UI.font(), Vector2(8, size.y * 0.5), "正在翻开插画…", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 14, UI.INK_SOFT)
		return
	if texture == null or age_scene: return
	var fit := minf((size.x - 16) / texture.get_width(), (size.y - 16) / texture.get_height()) * _zoom
	var extent := texture.get_size() * fit
	drawn_rect = Rect2((size - extent) / 2, extent)
	draw_texture_rect(texture, drawn_rect, false)

func _exit_tree() -> void:
	if _tween and _tween.is_valid(): _tween.kill()

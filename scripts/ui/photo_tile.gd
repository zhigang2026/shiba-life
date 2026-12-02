class_name PhotoTile
extends Control
## Lightweight album slot. Only visible slots construct a frozen scene, one per frame.
static var _last_build_frame := -1
var photo: Dictionary = {}
var view: PhotoView
var _width := 258.0
var _background := ""
var _dog := ""

func setup(record: Dictionary, width: float) -> void:
	photo = record
	_width = width
	custom_minimum_size = Vector2(width + 16, width * 9.0 / 16.0 + 44)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_PASS
	var place := String(record.get("place", "home"))
	var room := String(record.get("room", "living"))
	var bg: String = DB.ROOMS.get(room, DB.ROOMS["living"])["bg"] if place == "home" else DB.PLACES.get(place, DB.PLACES["home"])["bg"]
	_background = "res://assets/bg/var/%s_%s_%s" % [bg, UI.SEASON_IDS[clampi(int(record.get("season", 0)), 0, 3)], UI.PERIOD_LOOKS[clampi(int(record.get("period", 0)), 0, 3)]]
	_dog = "res://assets/dog/" + DogArt.key(String(record.get("coat", "red")), float(record.get("age", 1.0)), String(record.get("pose", "sit")))

func _process(_delta: float) -> void:
	if not UI.visible_on_page(self): return
	var bg_ready := UI.asset_ready(_background)
	var dog_ready := UI.asset_ready(_dog)
	if not bg_ready or not dog_ready or _last_build_frame == Engine.get_process_frames(): return
	_last_build_frame = Engine.get_process_frames()
	view = PhotoView.new()
	view.setup(photo, _width, true)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	set_process(false)
	queue_redraw()

func _draw() -> void:
	if is_instance_valid(view): return
	draw_style_box(UI.box(Color(1, 0.985, 0.96), Color(0.73, 0.64, 0.52, 0.65), 5, 1, 0), Rect2(Vector2.ZERO, size))
	draw_string(UI.font(), Vector2(8, size.y * 0.5), "正在翻开照片…", HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 14, UI.INK_SOFT)

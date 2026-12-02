class_name PhotoView
extends Control
## 一张“照片”：按拍摄时的地点、季节、年龄、姿势重新绘制，套上相框。

var photo: Dictionary = {}
var show_caption := true
var _dog: DogView
var _bg: TextureRect
var scene: ScenePreview


func setup(p: Dictionary, w: float, caption: bool = true) -> void:
	photo = p.duplicate(true)
	show_caption = caption
	var h := w * 9.0 / 16.0
	custom_minimum_size = Vector2(w + 16, h + (44 if caption else 16))
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1), Color(0.75, 0.68, 0.6, 0.6), 4, 1, 0))
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var view := Control.new()
	view.position = Vector2(8, 8)
	view.size = Vector2(w, h)
	view.clip_contents = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	scene = ScenePreview.new()
	var pl := String(p.get("place", "home"))
	var room := String(p.get("room", "living"))
	scene.setup(pl, room, int(p.get("season", 0)), int(p.get("period", 0)), w, p.get("items", []))
	view.add_child(scene)
	_bg = scene.scene._bg
	_dog = DogView.new()
	_dog.interactive = false
	_dog.animated = false
	scene.scene.actor_layer.add_child(_dog)
	scene.scene.place_dog(_dog)
	_dog.setup_from_photo(p)
	scene.scene.restore_photo_fx(p)
	if caption:
		var cap := UI.label(String(p.get("caption", "")), 13 if w < 300 else 16, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		cap.position = Vector2(4, h + 12)
		cap.size = Vector2(w + 8, 24)
		cap.clip_text = true
		add_child(cap)

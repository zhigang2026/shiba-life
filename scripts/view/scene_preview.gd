class_name ScenePreview
extends Control
## A scaled logical canvas, keeping scene coordinates and artwork identical.
var scene: SceneView

func setup(place: String, room: String, season: int, period: int, width: float, items: Array = []) -> void:
	custom_minimum_size = Vector2(width, width * 9.0 / 16.0)
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene = SceneView.new()
	scene.animated = false
	add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(UI.W, UI.H)
	scene.scale = Vector2.ONE * width / UI.W
	scene.set_state(place, period, season, items, room)

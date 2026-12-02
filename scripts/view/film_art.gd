class_name FilmArt
extends RefCounted
## The five original clips remain immutable. Personal films are always coat-specific.
const KEYS := ["title_loop", "rainbow_red", "rainbow_black", "rainbow_white", "rainbow_sesame"]
const SESAME_SHADER = preload("res://scripts/view/film_sesame.gdshader")
const FUR_TRACK = preload("res://scripts/view/film_fur_track.gd")

static func personal_key(coat: String) -> String:
	return "rainbow_" + coat if coat in DB.COAT_KEYS else ""

static func video_path(key: String) -> String:
	return "res://assets/video/" + key + ".ogv" if key in KEYS else ""

static func cover(key: String) -> Texture2D:
	return UI.asset("res://assets/video/" + key + "_first") if key in KEYS else null

static func duration(key: String) -> float:
	return 8.0 if key == "title_loop" else 10.125

static func title(key: String) -> String:
	return "樱花开场" if key == "title_loop" else String(DB.COATS.get(key.trim_prefix("rainbow_"), {}).get("name", "")) + " · 彩虹桥"

static func material_for(key: String, original: bool = false) -> ShaderMaterial:
	if key != "rainbow_sesame" or original: return null
	var mat := ShaderMaterial.new()
	mat.shader = SESAME_SHADER
	update_material(mat, 0.0)
	return mat

static func update_material(mat: ShaderMaterial, seconds: float) -> void:
	if mat == null: return
	var box: Array = FUR_TRACK.FRAMES[clampi(int(seconds * 24.0), 0, FUR_TRACK.FRAMES.size() - 1)]
	mat.set_shader_parameter("fur_box", Vector4(float(box[0]), float(box[1]), float(box[2]), float(box[3])))

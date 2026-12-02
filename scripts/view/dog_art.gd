class_name DogArt
extends RefCounted
## Canonical coordinates face right. Artwork is never resized out of proportion.
const HEIGHTS := {"stand": 154.0, "walk": 152.0, "run": 120.0, "sit": 150.0, "lie": 98.0, "sleep": 96.0, "belly": 90.0}
const POSES := ["stand", "walk", "run", "sit", "lie", "sleep", "belly"]
const NAMES := {"stand": "站立", "walk": "慢走", "run": "奔跑", "sit": "坐下", "lie": "趴下", "sleep": "睡眠", "belly": "露肚皮"}
const TAIL_ANGLE := 0.018
static var _meshes: Dictionary = {}
static var _masks: Dictionary = {}

static func group(age: float) -> String:
	return "puppy" if age < 1.0 else ("senior" if age >= 10.0 else "adult")

static func key(coat: String, age: float, pose: String) -> String:
	return "%s_%s_%s" % [coat, group(age), pose if HEIGHTS.has(pose) else "stand"]

static func profile(coat: String, age: float, pose: String) -> Dictionary:
	var g := group(age)
	var pup := g == "puppy"
	var p := {
		"key": key(coat, age, pose), "height": HEIGHTS.get(pose, 154.0),
		"native_left": coat == "white" and pose == "stand" and g != "adult",
		"eyes": [Vector2(0.85, 0.20), Vector2(0.85, 0.20)], "eye_radius": Vector2(0.025, 0.021),
		"head": Vector2(0.83, 0.23), "head_radius": Vector2(0.21, 0.24),
		"ear": Vector2(0.73, 0.10), "ear_radius": Vector2(0.075, 0.12), "ear_base": Vector2(0.74, 0.20),
		"tail": Vector2(0.20, 0.26), "tail_radius": Vector2(0.17, 0.20),
		"neck": Vector2(0.77, 0.37), "chest": Vector2(0.58, 0.48),
		"body": Rect2(0.27, 0.30, 0.46, 0.37), "paw": Vector2(0.76, 0.93),
		"eye_axis": Vector2(1, 0), "mouth": Vector2(0.94, 0.29),
	}
	match pose:
		"stand":
			p["mouth"] = Vector2(0.85, 0.30)
			p["eyes"] = [Vector2(0.78, 0.19), Vector2(0.89, 0.19)]
			if pup:
				p["eyes"] = [Vector2(0.64, 0.30), Vector2(0.84, 0.28)]
				p["head"] = Vector2(0.73, 0.32)
				p["head_radius"] = Vector2(0.27, 0.32)
				p["eye_radius"] = Vector2(0.035, 0.035)
				p["ear"] = Vector2(0.49, 0.11)
				p["ear_base"] = Vector2(0.53, 0.28)
				p["neck"] = Vector2(0.72, 0.52)
				p["tail"] = Vector2(0.17, 0.37)
				p["body"] = Rect2(0.27, 0.40, 0.39, 0.30)
				p["mouth"] = Vector2(0.76, 0.41)
			elif g == "senior" and coat != "sesame":
				p["tail"] = Vector2(0.055, 0.66)
				p["tail_radius"] = Vector2(0.08, 0.16)
			if coat == "sesame" and pup: p["eyes"] = [Vector2(0.71, 0.27), Vector2(0.88, 0.27)]
			if coat == "black" and pup: p["eyes"] = [Vector2(0.64, 0.28), Vector2(0.83, 0.27)]
			if coat == "white" and pup: p["eyes"] = [Vector2(0.65, 0.30), Vector2(0.84, 0.27)]
		"walk", "run":
			p["eyes"] = [Vector2(0.87, 0.18), Vector2(0.95, 0.18)]
			p["body"] = Rect2(0.26, 0.34, 0.48, 0.34)
			if pup:
				p["eyes"] = [Vector2(0.81, 0.29), Vector2(0.94, 0.27)]
				p["head"] = Vector2(0.83, 0.32)
				p["neck"] = Vector2(0.75, 0.49)
				p["ear"] = Vector2(0.61, 0.10)
				p["ear_base"] = Vector2(0.64, 0.29)
				p["eye_radius"] = Vector2(0.027, 0.029)
			if pose == "run":
				p["eyes"] = [Vector2(0.84, 0.24), Vector2(0.84, 0.24)]
				p["tail"] = Vector2(0.30, 0.27)
				p["neck"] = Vector2(0.77, 0.47)
				p["paw"] = Vector2(0.93, 0.78)
		"sit":
			p["mouth"] = Vector2(0.95, 0.22)
			p["eyes"] = [Vector2(0.81, 0.13), Vector2(0.81, 0.13)]
			p["head"] = Vector2(0.80, 0.18)
			p["neck"] = Vector2(0.75, 0.32)
			p["ear"] = Vector2(0.65, 0.08)
			p["ear_base"] = Vector2(0.68, 0.22)
			p["tail"] = Vector2(0.14, 0.85)
			p["tail_radius"] = Vector2(0.18, 0.15)
			p["body"] = Rect2(0.38, 0.31, 0.39, 0.36)
			if coat == "red" and g == "adult":
				p["eyes"] = [Vector2(0.76, 0.17), Vector2(0.88, 0.16)]
				p["mouth"] = Vector2(0.87, 0.24)
			if pup:
				p["eyes"] = [Vector2(0.77, 0.22), Vector2(0.77, 0.22)]
				p["neck"] = Vector2(0.73, 0.45)
				p["mouth"] = Vector2(0.95, 0.31)
		"lie":
			p["eyes"] = [Vector2(0.70, 0.24), Vector2(0.80, 0.22)] if pup else [Vector2(0.73, 0.18), Vector2(0.73, 0.18)]
			p["head"] = Vector2(0.73, 0.28)
			p["neck"] = Vector2(0.69, 0.49)
			p["ear"] = Vector2(0.61, 0.10)
			p["ear_base"] = Vector2(0.65, 0.30)
			p["tail"] = Vector2(0.12, 0.49)
			p["body"] = Rect2(0.25, 0.48, 0.41, 0.35)
			p["paw"] = Vector2(0.88, 0.91)
		"sleep":
			p["eyes"] = [Vector2(0.73, 0.73), Vector2(0.73, 0.73)]
			p["head"] = Vector2(0.77, 0.73)
			p["head_radius"] = Vector2(0.23, 0.25)
			p["ear"] = Vector2(0.71, 0.49)
			p["ear_base"] = Vector2(0.75, 0.66)
			p["neck"] = Vector2(0.69, 0.77)
			p["chest"] = Vector2(0.47, 0.43)
			p["body"] = Rect2(0.28, 0.26, 0.38, 0.35)
			p["tail"] = Vector2(0.23, 0.73)
			p["paw"] = Vector2(0.59, 0.88)
		"belly":
			p["eyes"] = [Vector2(0.78, 0.48), Vector2(0.84, 0.69)]
			p["eye_axis"] = Vector2(0.35, 0.94)
			p["head"] = Vector2(0.83, 0.66)
			p["head_radius"] = Vector2(0.20, 0.34)
			p["ear"] = Vector2(0.91, 0.47)
			p["ear_base"] = Vector2(0.88, 0.65)
			p["neck"] = Vector2(0.73, 0.67)
			p["chest"] = Vector2(0.51, 0.65)
			p["body"] = Rect2(0.35, 0.38, 0.34, 0.43)
			p["tail"] = Vector2(0.12, 0.76)
			p["paw"] = Vector2(0.18, 0.13)
			if pup:
				p["eyes"] = [Vector2(0.73, 0.29), Vector2(0.78, 0.61)]
				p["head"] = Vector2(0.77, 0.54)
	# The adult red coat's near ear moves between the front and side poses.
	if coat == "red" and g == "adult":
		match pose:
			"stand":
				p["ear"] = Vector2(0.73, 0.065)
				p["ear_base"] = Vector2(0.75, 0.15)
				p["ear_radius"] = Vector2(0.065, 0.12)
			"walk":
				p["ear"] = Vector2(0.775, 0.07)
				p["ear_base"] = Vector2(0.775, 0.16)
				p["ear_radius"] = Vector2(0.065, 0.12)
			"sit":
				p["ear"] = Vector2(0.65, 0.085)
				p["ear_base"] = Vector2(0.665, 0.17)
				p["ear_radius"] = Vector2(0.085, 0.13)
	# These hinges sit at the tail/body join. Only the distal tail can move.
	p["tail_axis"] = Vector2.UP
	match pose:
		"stand":
			p["tail_base"] = Vector2(0.17, 0.34)
			if pup:
				p["tail_base"] = Vector2(0.23, 0.53)
			elif g == "senior" and coat != "sesame":
				p["tail_base"] = Vector2(0.14, 0.40)
				p["tail_axis"] = Vector2.DOWN
			else:
				p["tail"] = Vector2(0.23, 0.18)
				p["tail_radius"] = Vector2(0.18, 0.18)
		"walk": p["tail_base"] = Vector2(0.13, 0.43)
		"run": p["tail_base"] = Vector2(0.27, 0.43)
		"sit":
			p["tail_base"] = Vector2(0.31, 0.88)
			p["tail_axis"] = Vector2.LEFT
		"lie": p["tail_base"] = Vector2(0.23, 0.72)
		_:
			p["tail_base"] = Vector2(0.34, 0.82)
			p["tail_axis"] = Vector2.ZERO # Sleeping and belly-up tails stay at rest.
	return p

## Mirrors the shader so petting and snapshots follow the same fixed-root motion.
static func tail_offset(uv: Vector2, spec: Dictionary, size: Vector2, angle: float) -> Vector2:
	var tail: Vector2 = spec["tail"]
	var base: Vector2 = spec["tail_base"]
	var axis: Vector2 = spec["tail_axis"]
	var radius: Vector2 = spec["tail_radius"]
	var reach := maxf((tail - base).dot(axis), 0.001)
	var hinge := smoothstep(0.55, 1.0, (uv - base).dot(axis) / reach)
	var edge := 1.0 - smoothstep(0.65, 1.0, ((uv - tail) / radius).length())
	var v := (uv - base) * size
	return (v.rotated(clampf(angle, -0.05, 0.05)) - v) * hinge * edge

## CPU counterpart of dog_art.gdshader, used when mapping clicks to the artwork.
static func fold_offset(uv: Vector2, spec: Dictionary, size: Vector2) -> Vector2:
	var ear: Vector2 = spec["ear"]
	var radius: Vector2 = spec["ear_radius"]
	var base: Vector2 = spec["ear_base"]
	var tip := clampf((base.y - uv.y) / maxf(base.y - ear.y, 0.001), 0.0, 1.0)
	var side := (uv.x - ear.x) / radius.x
	var bend := tip * tip * exp(-side * side * 2.2)
	return Vector2(radius.x * 0.22, radius.y * 0.10) * size * bend

static func mesh(texture: Texture2D, height: float) -> ArrayMesh:
	var size := Vector2(height * texture.get_width() / float(texture.get_height()), height)
	var id := str(size)
	if _meshes.has(id): return _meshes[id]
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	const COLS := 40
	const ROWS := 28
	for y in ROWS + 1:
		for x in COLS + 1:
			var uv := Vector2(x / float(COLS), y / float(ROWS))
			uvs.append(uv)
			vertices.append(Vector3((uv.x - 0.5) * size.x, (uv.y - 1.0) * size.y, 0))
	for y in ROWS:
		for x in COLS:
			var i := y * (COLS + 1) + x
			indices.append_array(PackedInt32Array([i, i + 1, i + COLS + 1, i + 1, i + COLS + 2, i + COLS + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[id] = result
	return result

static func opaque(texture: Texture2D, uv: Vector2, native_left: bool) -> bool:
	if native_left: uv.x = 1.0 - uv.x
	if uv.x < 0 or uv.x >= 1 or uv.y < 0 or uv.y >= 1: return false
	var id := texture.get_instance_id()
	if not _masks.has(id):
		var bitmap := BitMap.new()
		bitmap.create_from_image_alpha(texture.get_image(), 0.12)
		_masks[id] = bitmap
	var mask: BitMap = _masks[id]
	return mask.get_bitv(Vector2i(uv * Vector2(mask.get_size())))

static func action_pose(action: String) -> String:
	if action == "nap": return "sleep"
	if action in ["cuddle", "massage", "brush", "sunbath", "sunbath_home", "sunset", "stargaze", "beach_stars", "balcony_night", "garden_night", "cafe_evening", "home_office", "remote"]: return "lie"
	if action in ["feed", "treat", "pill", "train", "potty", "bath", "checkup", "vaccine", "groom"]: return "sit"
	return "stand"

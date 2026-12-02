class_name DogView
extends Node2D
## 程序化绘制的侧视柴犬。所有部件在“面朝右”的局部坐标中绘制，地面为 y=0。
## 外形随年龄参数化：幼犬头大腿短、成年标准、老年白脸消瘦；毛色/小特征/穿戴可配置。

signal clicked(region: String)

# ---------------------------------------------------------------- 外观参数
var age := 0.3
var coat := "red"
var mark := ""
var wear := ""
var cloudy := false          ## 白内障：眼睛蒙白
var unwell := false
var base_scale := 1.0
var facing := 1.0

# ---------------------------------------------------------------- 状态
var pose := "stand"          ## stand walk run sit lie sleep belly jump
var expr := "normal"         ## happy normal sad sleepy
var energy := 1.0
var autonomous := false
var min_x := 200.0
var max_x := 800.0
var ground_layout: Dictionary = {}
var interactive := true
var animated := true
var art_reference := false
var idle_enabled := true
var motion_paused := false
var fragile := false
var context: Dictionary = {}
var anchors: Dictionary = {}
var activity := "安静陪伴"
var photo_visual: Dictionary = {}
var photo_blend: Dictionary = {}
var photo_bounds: Array = []
var paw_lift := 0.0          ## Training gesture: local forepaw lift, never whole-body scaling.
var _rise_left := 0.0
var _turn_left := 0.0
var _desired_facing := 1.0
var _intent := false
var _pending_pose := ""
var _intent_hold := 3.0
var _intent_run := false
var _carry_t := 0.0
var _dig_t := 0.0
var _fear_t := 0.0
var _pet_blink := 0.0
var _art: ArtLayer
var _previous_art: ArtLayer
var _details: DetailsLayer
var _art_key := ""
var _previous_bounds := Rect2()
var _fade_left := 0.0
var _fade_duration := 0.2
const ART_SHADER = preload("res://scripts/view/dog_art.gdshader")

var _t := 0.0
var _blink := 0.0
var _blink_next := 2.0
var _wag := 0.0
var _wag_level := 0.0
var _wag_rest := 2.0
var _wag_elapsed := 0.0
var _wag_duration := 0.0
var _walk_phase := 0.0
var _target_x := 0.0
var _behave_t := 2.0
var _jump_t := 0.0
var _emote := ""
var _emote_t := 0.0
var _bubble := ""           ## request ID, never dog speech
var _hearts: Array = []
var _hold_pose := 0.0
var _font: Font

var _fur := Color()
var _dark := Color()
var _cream := Color()
var _line := Color(0.25, 0.16, 0.10, 0.9)


func _ready() -> void:
	_font = UI.font()
	_wag_rest = randf_range(1.5, 3.5)
	_target_x = position.x
	_previous_art = ArtLayer.new()
	add_child(_previous_art)
	_art = ArtLayer.new()
	add_child(_art)
	_details = DetailsLayer.new()
	_details.dog = self
	add_child(_details)
	apply_look()
	if not photo_blend.is_empty(): _restore_photo_blend()
	_sync_art()


func setup_from_state() -> void:
	age = G.age_years()
	coat = String(G.s["coat"])
	mark = String(G.s["mark"])
	wear = String(G.s["wear"])
	cloudy = G.s["conds"].has("cataract") and G.s["conds"]["cataract"].get("known", false)
	unwell = G.looks_unwell()
	energy = G.need("energy") / 100.0
	fragile = G.s["conds"].has("arthritis") or G.s["conds"].has("heart") or cloudy
	var learned := []
	for skill in G.s["skills"]:
		if float(G.s["skills"][skill]) >= 100: learned.append(skill)
	context = {"social": G.s["social"], "attach": G.s["attach"], "bond": G.s["bond"], "quirk": G.s["quirk"],
		"room": G.s["room"] if G.s["place"] == "home" else "", "place": G.s["place"], "period": G.s["period"], "night": G.is_night(), "learned": learned}
	var m := G.needs_avg()
	if unwell:
		expr = "sad"
	elif G.need("energy") < 22.0:
		expr = "sleepy"
	elif m >= 75.0:
		expr = "happy"
	elif m < 42.0:
		expr = "sad"
	else:
		expr = "normal"
	apply_look()


func setup_from_photo(p: Dictionary) -> void:
	age = float(p.get("age", 1.0))
	coat = String(p.get("coat", "red"))
	mark = String(p.get("mark", ""))
	wear = String(p.get("wear", ""))
	unwell = bool(p.get("unwell", false))
	cloudy = bool(p.get("cloudy", false))
	pose = String(p.get("pose", "sit"))
	# Old automatic walk pictures used run indiscriminately. Rebuild gently and label legacy.
	if not PhotoRecord.exact(p) and age >= 10 and pose == "run": pose = "walk"
	expr = String(p.get("expr", "sad" if unwell else "normal"))
	facing = float(p.get("facing", 1.0))
	base_scale = float(p.get("base_scale", 1.0))
	energy = float(p.get("energy", 1.0))
	photo_visual = p.get("visual", {}).duplicate(true)
	photo_blend = p.get("blend", {}).duplicate(true)
	photo_bounds = p.get("bounds", []).duplicate()
	fragile = bool(p.get("fragile", false))
	var timers: Dictionary = p.get("timers", {})
	_t = float(timers.get("clock", 0))
	_jump_t = float(timers.get("jump", 0))
	_carry_t = float(timers.get("carry", 0))
	_blink = float(timers.get("blink", 0))
	_walk_phase = float(timers.get("walk", 0))
	_wag = float(timers.get("wag", 0))
	if not photo_blend.is_empty() and is_instance_valid(_previous_art): _restore_photo_blend()
	if p.get("position") is Array and p["position"].size() == 2: position = Vector2(float(p["position"][0]), float(p["position"][1]))
	apply_look()


func photo_state() -> Dictionary:
	_sync_art()
	var visual := {}
	if is_instance_valid(_art) and _art.material is ShaderMaterial:
		for key in ["clock", "tail_phase", "fear", "phase", "paw_lift", "wag", "breath", "stride", "blink"]:
			visual[key] = _art.material.get_shader_parameter(key)
	var blend := {}
	if is_instance_valid(_previous_art) and _previous_art.visible and _previous_art.modulate.a > 0 and _previous_art.texture:
		var prior_uniforms := {}
		for uniform in _previous_art.material.shader.get_shader_uniform_list():
			prior_uniforms[uniform["name"]] = PhotoRecord.pack(_previous_art.material.get_shader_parameter(uniform["name"]))
		var at := _previous_art.transform
		blend = {"key": _previous_art.texture.resource_path.get_file().get_basename(),
			"transform": [at.x.x, at.x.y, at.y.x, at.y.y, at.origin.x, at.origin.y], "uniforms": prior_uniforms,
			"current": PhotoRecord.pack(_art.modulate), "previous": PhotoRecord.pack(_previous_art.modulate)}
	var bounds := visual_bounds()
	return {"age": age, "coat": coat, "mark": mark, "wear": wear, "cloudy": cloudy, "unwell": unwell,
		"pose": pose, "expr": expr, "energy": energy, "facing": facing, "base_scale": base_scale,
		"position": [position.x, position.y], "visual": visual, "blend": blend, "fragile": fragile,
		"bounds": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y],
		"timers": {"clock": _t, "jump": _jump_t, "carry": _carry_t, "blink": _blink, "walk": _walk_phase, "wag": _wag}}

func _restore_photo_blend() -> void:
	var key := String(photo_blend.get("key", ""))
	var fields := key.split("_")
	if fields.size() != 3 or not DB.COAT_KEYS.has(fields[0]) or not DogArt.POSES.has(fields[2]):
		photo_blend = {}
		return
	var texture := UI.asset("res://assets/dog/" + key)
	if texture == null:
		photo_blend = {}
		return
	var old_age: float = {"puppy": 0.3, "adult": 5.0, "senior": 14.0}.get(fields[1], 5.0)
	_previous_art.configure(texture, DogArt.profile(fields[0], old_age, fields[2]), self)
	for uniform in photo_blend.get("uniforms", {}):
		_previous_art.material.set_shader_parameter(uniform, PhotoRecord.unpack(photo_blend["uniforms"][uniform]))
	var at: Array = photo_blend["transform"]
	_previous_art.transform = Transform2D(Vector2(float(at[0]), float(at[1])), Vector2(float(at[2]), float(at[3])), Vector2(float(at[4]), float(at[5])))


func apply_look() -> void:
	var c: Dictionary = DB.COATS.get(coat, DB.COATS["red"])
	_fur = c["fur"]
	_dark = c["dark"]
	_cream = c["cream"]
	# 年老后毛色变淡
	var fade := clampf((age - 9.0) / 6.0, 0.0, 0.35)
	_fur = _fur.lerp(_cream, fade * 0.5)
	_dark = _dark.lerp(_fur, fade)
	queue_redraw()


func size_scale() -> float:
	var k := 0.58 + 0.42 * clampf(age / 1.0, 0.0, 1.0)
	if age > 12.0:
		k *= 0.96
	return k * base_scale


# ---------------------------------------------------------------- 行为
func emote(kind: String, dur: float = 1.8) -> void:
	_emote = kind
	_emote_t = dur


func set_bubble(request_id: String) -> void:
	_bubble = request_id


func hearts(n: int = 3) -> void:
	var start_y := visual_bounds().position.y - 18.0
	for i in n:
		_hearts.append({"p": Vector2(randf_range(-30, 30), start_y), "t": 0.0, "d": randf_range(0.0, 0.4)})


func jump() -> void:
	if DogBehavior.can_run(age, energy, unwell, fragile): _jump_t = 0.6

func safe_pose(p: String) -> String:
	if art_reference: return p
	if p == "run" and not DogBehavior.can_run(age, energy, unwell, fragile): return "walk"
	if p == "belly" and (age >= 13 or unwell): return "lie"
	return p

func hold(p: String, dur: float) -> void:
	pose = safe_pose(p)
	_hold_pose = dur
	_intent = false
	_pending_pose = ""
	_target_x = position.x
	_rise_left = 0.0
	_turn_left = 0.0

func stop_motion() -> void:
	_intent = false
	_pending_pose = ""
	_intent_run = false
	_rise_left = 0.0
	_turn_left = 0.0
	_hold_pose = 0.0
	_target_x = position.x

func walk_to(x: float) -> void:
	_target_x = clampf(x, min_x, max_x)
	if absf(_target_x - position.x) > 4:
		_desired_facing = signf(_target_x - position.x)
		if pose in ["lie", "sleep", "belly"] and _rise_left <= 0:
			_rise_left = DogBehavior.rise_seconds(age, unwell)
			activity = "慢慢起身" if age >= 10 else "起身看看"
		if _desired_facing != facing: _turn_left = 0.30 if age >= 10 else 0.14

func perform(action: String, at: Vector2) -> void:
	_hold_pose = 0.0
	_pending_pose = safe_pose(DogArt.action_pose(action))
	_intent_hold = 4.0
	_intent_run = action in ["play", "frisbee", "waves", "hike"] and DogBehavior.can_run(age, energy, unwell, fragile)
	_intent = true
	activity = String(DB.ACTIONS.get(action, {"name": "陪伴"})["name"])
	if action in ["walk", "night_walk", "frisbee", "waves", "hike", "play"]:
		_pending_pose = "sit" if age >= 10 else "stand"
		var lane_target := min_x if position.x > (min_x + max_x) * 0.5 else max_x
		walk_to(lane_target)
	else: walk_to(at.x)

func respond_request(request: String) -> void:
	var name := "food" if request == "hunger" else ("bed" if request == "energy" else "owner")
	var at: Vector2 = anchors.get(name, position)
	_pending_pose = "lie" if request == "energy" else "sit"
	_intent_hold = 3.0
	_intent_run = false
	_hold_pose = 0.0
	_intent = true
	activity = "回应你的陪伴"
	walk_to(at.x)

func pet_response(region: String, response: String, happy: bool) -> void:
	if region == "head": _pet_blink = 0.6
	if response != "": hold(response, 3.0)
	elif not happy: hold("sit", 1.8)
	activity = "安心地让你摸摸" if happy else "先给它一点空间"

func react_event(event: Dictionary) -> void:
	if event.get("id", "") == "thunder" and context.get("quirk", "") == "thunder":
		_fear_t = 4.0
		respond_request("mood")
		_pending_pose = "lie"
		activity = "靠近你，等雷声过去"

func _process(delta: float) -> void:
	if motion_paused:
		_sync_art()
		return
	if not animated:
		_sync_art()
		queue_redraw()
		return
	var speed := 1.0 if age < 10.0 else 0.7
	_t += delta * speed
	_advance_tail(delta)
	_blink = maxf(0, _blink - delta)
	_blink_next -= delta
	if _blink_next <= 0:
		_blink = 0.16
		_blink_next = randf_range(2.2, 5.0)
	_emote_t = maxf(0, _emote_t - delta)
	_jump_t = maxf(0, _jump_t - delta)
	_hold_pose = maxf(0, _hold_pose - delta)
	_carry_t = maxf(0, _carry_t - delta)
	_dig_t = maxf(0, _dig_t - delta)
	if _dig_t > 0: _walk_phase += delta * 9.0
	_fear_t = maxf(0, _fear_t - delta)
	_pet_blink = maxf(0, _pet_blink - delta)
	_fade_left = maxf(0, _fade_left - delta)
	for h in _hearts: h["t"] = float(h["t"]) + delta
	_hearts = _hearts.filter(func(h): return float(h["t"]) < 1.6 + float(h["d"]))
	if autonomous:
		_behave(delta)
		if not ground_layout.is_empty():
			position.x = clampf(position.x, min_x, max_x)
			position.y = SceneLayout.ground(ground_layout, position.x)
	_sync_art()
	queue_redraw()

func _wag_speed() -> float:
	if pose == "sleep": return 0.0
	return (7.0 if expr == "happy" else 5.7) * (0.65 if age >= 10 or unwell else 1.0)

func _advance_tail(delta: float) -> void:
	if pose in ["sleep", "belly"]:
		_wag_level = 0.0
		_wag_duration = 0.0
		_wag_rest = maxf(_wag_rest, 1.5)
		return
	if _wag_rest > 0.0:
		_wag_level = 0.0
		_wag_rest = maxf(0.0, _wag_rest - delta)
		return
	if _wag_duration <= 0.0:
		_wag_duration = randf_range(1.7, 2.2) if expr == "happy" else randf_range(1.4, 1.9)
		_wag_elapsed = 0.0
		_wag = 0.0
	_wag_elapsed = minf(_wag_duration, _wag_elapsed + delta)
	_wag += delta * _wag_speed()
	# Smooth starts and stops, followed by several seconds at rest.
	_wag_level = pow(sin(PI * _wag_elapsed / _wag_duration), 2.0)
	if _wag_elapsed >= _wag_duration:
		_wag_level = 0.0
		_wag_duration = 0.0
		_wag_rest = randf_range(2.5, 4.5) if expr == "happy" else randf_range(3.5, 6.0)

func _tail_wag_strength() -> float:
	if not animated or _sprite_pose() in ["sleep", "belly"]: return 0.0
	var strength := 1.8 if expr == "happy" else 1.4
	if age >= 10 or unwell: strength *= 0.55
	if expr in ["sad", "sleepy"] or energy < 0.3: strength *= 0.6
	return strength * _wag_level

func _behave(delta: float) -> void:
	if _hold_pose > 0: return
	if _rise_left > 0:
		_rise_left -= delta
		if _rise_left <= 0: pose = "stand"
		return
	if _turn_left > 0:
		_turn_left -= delta
		if _turn_left <= 0: facing = _desired_facing
		return
	var dx := _target_x - position.x
	if absf(dx) > 4.0:
		var spd := 110.0 if age < 2 else (78.0 if age < 10 else 34.0)
		if energy < 0.3 or unwell: spd *= 0.55
		position.x += signf(dx) * minf(absf(dx), spd * delta)
		facing = signf(dx)
		var burst := _intent_run or (age < 2 and idle_enabled and not _intent)
		pose = "run" if burst and DogBehavior.can_run(age, energy, unwell, fragile) else "walk"
		_walk_phase += delta * spd * 0.10
		return
	if _intent:
		pose = safe_pose(_pending_pose) if _pending_pose != "" else "sit"
		_hold_pose = _intent_hold
		_intent = false
		_pending_pose = ""
		_intent_run = false
		return
	if pose in ["walk", "run"]: pose = "stand"
	if not idle_enabled: return
	_behave_t -= delta
	if _behave_t > 0: return
	_behave_t = randf_range(3.0, 6.0) * (1.5 if age >= 10 else 1.0)
	choose_idle(randf())

func choose_idle(roll: float) -> String:
	var choice := DogBehavior.choose(DogBehavior.weights(age, energy, unwell, context), roll)
	var where := ""
	var end_pose := "sit"
	match choice:
		"explore":
			activity = "好奇地闻闻" if age < 2 else "慢慢走走"
			walk_to(randf_range(min_x, max_x))
		"owner":
			where = "owner"
			activity = "在你身旁坐一会儿"
		"window":
			where = "window"
			end_pose = "lie"
			activity = "找一处暖暖的光"
		"food":
			where = "food" if context.get("room", "") == "petroom" else "owner"
			activity = "闻到了食物的味道"
		"sock":
			where = "owner"
			_carry_t = 6.0
			activity = "叼来一只小袜子"
		"dig":
			pose = "stand"
			_dig_t = 2.5
			activity = "用前爪刨两下土"
		"practice":
			var learned: Array = context.get("learned", [])
			pose = "lie" if learned.has("down") else ("belly" if learned.has("dead") and age < 10 else "sit")
			pose = safe_pose(pose)
			activity = "又做了学会的小动作"
		_:
			pose = safe_pose(choice)
			activity = "安静地休息" if pose in ["lie", "sleep"] else "看看你"
			if choice == "sleep":
				where = "bed"
				end_pose = "sleep"
	if where != "":
		_pending_pose = end_pose
		_intent = true
		_intent_hold = 3.0
		var at: Vector2 = anchors.get(where, position)
		walk_to(at.x)
	return choice

# ---------------------------------------------------------------- 输入
func hit_region(local: Vector2) -> String:
	var sc := size_scale()
	var jy := -sin((0.6 - _jump_t) / 0.6 * PI) * 40.0 if _jump_t > 0 else 0.0
	var p := Vector2(local.x * facing, local.y - jy) / sc
	var tex := _sprite()
	if tex:
		return _sprite_hit(tex, p)
	var head := Vector2(62, -110)
	if pose in ["sit"]:
		head = Vector2(45, -128)
	elif pose in ["lie", "sleep"]:
		head = Vector2(78, -44)
	elif pose == "belly":
		head = Vector2(72, -26)
	if p.distance_to(head) < 40.0:
		return "head"
	if pose == "belly" and Rect2(-60, -70, 120, 60).has_point(p):
		return "belly"
	var body := Rect2(-75, -110, 150, 110)
	if body.has_point(p):
		if p.y > -55.0 and pose in ["stand", "sit", "walk"] and absf(p.x) < 40.0:
			return "belly"
		return "body"
	return ""


## Ignore transparent margins, then classify the actual pose's body landmarks.
func _sprite_hit(tex: Texture2D, p: Vector2) -> String:
	var r := _sprite_rect(tex)
	var uv := (p - r.position) / r.size
	var spec := DogArt.profile(coat, age, _sprite_pose())
	# Invert the local mesh motion rather than petting its old rectangular area.
	var target := uv
	for i in 3: uv = target - _art_offset(uv, spec, r.size) / r.size
	if not DogArt.opaque(tex, uv, bool(spec["native_left"])): return ""
	if ((uv - Vector2(spec["head"])) / Vector2(spec["head_radius"])).length() < 1.0: return "head"
	if _sprite_pose() == "belly" and Rect2(0.28, 0.25, 0.43, 0.62).has_point(uv): return "belly"
	if _sprite_pose() in ["stand", "walk", "sit"] and Rect2(0.34, 0.49, 0.32, 0.22).has_point(uv): return "belly"
	return "body"

func _spot(uv: Vector2, center: Vector2, radius: Vector2) -> float:
	var d := (uv - center) / radius
	return exp(-d.length_squared() * 2.2)

func _art_offset(uv: Vector2, spec: Dictionary, size: Vector2) -> Vector2:
	var tail: Vector2 = spec["tail"]
	var tw := _spot(uv, tail, spec["tail_radius"])
	var offset := DogArt.tail_offset(uv, spec, size, sin(_wag) * _tail_wag_strength() * DogArt.TAIL_ANGLE)
	offset.y -= paw_lift * _spot(uv, spec["paw"], Vector2(0.10, 0.19))
	if mark == "tight_tail" and not art_reference: offset -= (uv - tail) * size * tw * 0.23
	if animated:
		var cw := _spot(uv, spec["chest"], Vector2(0.30, 0.26)) * (1.0 - smoothstep(0.76, 0.96, uv.y))
		offset.y -= sin(_t * 1.6) * 0.9 * cw
		if _fear_t > 0: offset.x += sin(_t * 28) * cw * 0.7
		var stride := 3.0 if _sprite_pose() in ["walk", "run"] else (2.0 if _dig_t > 0 else 0.0)
		offset.x += sin(_walk_phase + (PI if uv.x < 0.5 else 0.0)) * stride * smoothstep(0.58, 0.9, uv.y)
	if mark == "fold_ear" and not art_reference:
		offset += DogArt.fold_offset(uv, spec, size)
	return offset

func _unhandled_input(event: InputEvent) -> void:
	if not interactive or not is_visible_in_tree() or motion_paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if _bubble != "" and local.distance_to(request_center()) < REQUEST_RADIUS + 7.0:
			clicked.emit("bubble")
			get_viewport().set_input_as_handled()
			return
		var r := hit_region(local)
		if r != "":
			clicked.emit(r)
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 绘制
func _draw() -> void:
	var sc := size_scale()
	var jy := 0.0
	if _jump_t > 0.0:
		jy = -sin((0.6 - _jump_t) / 0.6 * PI) * 40.0
	var tex := _sprite()
	if tex:
		_draw_sprite(tex, sc, jy)
		_draw_overlay(sc, jy)
		return
	# 影子
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 1))
	var shw := 70.0 * sc * (0.75 if jy < -10.0 else 1.0)
	_ellipse(Vector2(0, 2), shw, 9.0 * sc, Color(0.15, 0.10, 0.05, 0.22))
	var xf := Transform2D(0.0, Vector2(facing * sc, sc), 0.0, Vector2(0, jy))
	draw_set_transform_matrix(xf)
	var p := pose
	if _jump_t > 0.0:
		p = "jump"
	match p:
		"sit":
			_draw_sit(xf)
		"lie":
			_draw_lie(xf, false)
		"sleep":
			_draw_lie(xf, true)
		"belly":
			_draw_belly(xf)
		_:
			_draw_stand(xf, p)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 1))
	_draw_overlay(sc, jy)


# ---------------------------------------------------------------- 水彩立绘
## Existing resource enumeration keys; actual artwork sizing uses SPRITE_H.
const SPRITE_W := {"stand": 215.0, "walk": 215.0, "run": 235.0, "sit": 150.0, "lie": 235.0, "sleep": 175.0, "belly": 200.0}
## World-space height: upright poses share a body scale; lying/sleeping lower
## their silhouette naturally. Width comes from the artwork's real aspect ratio.
const SPRITE_H := DogArt.HEIGHTS
const REQUEST_ICONS := {"hunger": "feed", "energy": "nap", "clean": "brush", "mood": "plush", "play": "ball"}
const REQUEST_RADIUS := 25.0
## 脖子位置（相对立绘包围盒左上角的比例），用来画项圈和领巾；空数组表示不画
const SPRITE_NECK := {"stand": [0.70, 0.40], "walk": [0.70, 0.40], "run": [0.72, 0.38], "sit": [0.64, 0.36],
	"lie": [0.74, 0.46], "sleep": [], "belly": []}


func _sprite_pose() -> String:
	if _jump_t > 0.0:
		return "run" if DogBehavior.can_run(age, energy, unwell, fragile) else "stand"
	return safe_pose(pose) if SPRITE_W.has(pose) else "stand"


func _sprite() -> Texture2D:
	return UI.asset("res://assets/dog/" + DogArt.key(coat, age, _sprite_pose()))


## 立绘在局部坐标（未乘 size_scale、面朝右）中的矩形
func _sprite_rect(tex: Texture2D) -> Rect2:
	var h: float = SPRITE_H[_sprite_pose()]
	var w := h * tex.get_width() / float(tex.get_height())
	return Rect2(-w * 0.5, -h, w, h)


## Actor-local bounds shared by drawing, request stickers and interaction.
func visual_bounds() -> Rect2:
	if not animated and photo_bounds.size() == 4: return Rect2(float(photo_bounds[0]), float(photo_bounds[1]), float(photo_bounds[2]), float(photo_bounds[3]))
	var sc := size_scale()
	var tex := _sprite()
	var rect := _sprite_rect(tex) if tex else Rect2(-100, -154, 200, 154)
	var jump_y := -sin((0.6 - _jump_t) / 0.6 * PI) * 40.0 if _jump_t > 0.0 else 0.0
	var current := Rect2(rect.position * sc + Vector2(0, jump_y), rect.size * sc)
	if _fade_left > 0 and animated: current = current.merge(Rect2(_previous_bounds.position * sc, _previous_bounds.size * sc))
	return current


func request_center() -> Vector2:
	var bounds := visual_bounds()
	# Clear the whole silhouette, including breathing, running bob and rotation.
	return Vector2(bounds.size.x * 0.22 * facing, bounds.position.y - REQUEST_RADIUS - 32.0)


func _draw_sprite(_tex: Texture2D, sc: float, jy: float) -> void:
	var width := visual_bounds().size.x * 0.38
	_ellipse(Vector2(0, 2), width, 8.0 * sc, Color(0.15, 0.10, 0.05, 0.20))
	# The textured mesh bends only chest, tail, ear and lower legs. Paws stay on
	# the floor; clothing and features use the same canonical pose coordinates.
	if _art:
		_art.position.y = jy
		_details.position.y = jy

func _sync_art() -> void:
	if _art == null: return
	var tex := _sprite()
	_art.visible = tex != null
	_details.visible = tex != null
	if tex == null:
		_previous_art.visible = false
		return
	var sp := _sprite_pose()
	var next_key := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [DogArt.key(coat, age, sp), mark, wear, cloudy, facing, art_reference, size_scale(), unwell, animated]
	if not animated and next_key == _art_key:
		_art.material.set_shader_parameter("paw_lift", paw_lift)
		for key in photo_visual: _art.material.set_shader_parameter(key, photo_visual[key])
		return
	var spec := DogArt.profile(coat, age, sp)
	if next_key != _art_key:
		if _art.texture and animated and (_art_key.get_slice("|", 0) != String(spec["key"]) or _art_key.get_slice("|", 4) != str(facing)):
			_previous_art.texture = _art.texture
			_previous_art.mesh = _art.mesh
			_previous_art.material = _art.material.duplicate()
			_previous_art.transform = _art.transform
			_previous_art.queue_redraw()
			_previous_bounds = _art.bounds
			_fade_duration = 0.36 if age >= 10 else 0.18
			_fade_left = _fade_duration
		_art_key = next_key
		_art.configure(tex, spec, self)
		_details.spec = spec
		_details.queue_redraw()
	var sc := size_scale()
	var jy := -sin((0.6 - _jump_t) / 0.6 * PI) * 40.0 if _jump_t > 0 else 0.0
	_art.transform = Transform2D(0, Vector2(facing * sc, sc), 0, Vector2(0, jy))
	_details.transform = _art.transform
	var mix := 1.0 - _fade_left / _fade_duration if animated else 1.0
	_art.modulate = Color(0.93, 0.93, 0.96, mix) if unwell else Color(1, 1, 1, mix)
	_previous_art.visible = _fade_left > 0 and animated
	_previous_art.modulate.a = 1.0 - mix
	_details.modulate.a = mix
	if not animated and not photo_blend.is_empty():
		_previous_art.visible = true
		_previous_art.modulate = PhotoRecord.unpack(photo_blend["previous"])
		_art.modulate = PhotoRecord.unpack(photo_blend["current"])
		_details.modulate.a = _art.modulate.a
	var mat: ShaderMaterial = _art.material
	mat.set_shader_parameter("clock", _t if animated else 0.0)
	mat.set_shader_parameter("tail_phase", _wag if animated else 0.0)
	mat.set_shader_parameter("fear", 1.0 if _fear_t > 0 and animated else 0.0)
	mat.set_shader_parameter("phase", _walk_phase)
	mat.set_shader_parameter("paw_lift", paw_lift)
	mat.set_shader_parameter("wag", _tail_wag_strength())
	mat.set_shader_parameter("breath", 0.9 if animated else 0.0)
	mat.set_shader_parameter("stride", (3.0 if sp in ["walk", "run"] else (2.0 if _dig_t > 0 else 0.0)) if animated else 0.0)
	mat.set_shader_parameter("blink", 1.0 if animated and (_blink > 0 or _pet_blink > 0) and sp not in ["sleep", "belly"] else 0.0)
	for key in photo_visual: mat.set_shader_parameter(key, photo_visual[key])
	_details.queue_redraw()

class ArtLayer:
	extends Node2D
	var texture: Texture2D
	var mesh: ArrayMesh
	var bounds := Rect2()
	func configure(tex: Texture2D, spec: Dictionary, dog: DogView) -> void:
		texture = tex
		var h: float = spec["height"]
		bounds = Rect2(-h * tex.get_width() / float(tex.get_height()) * 0.5, -h, h * tex.get_width() / float(tex.get_height()), h)
		mesh = DogArt.mesh(tex, h)
		var mat := ShaderMaterial.new()
		mat.shader = ART_SHADER
		material = mat
		for name in ["native_left", "tail", "tail_radius", "tail_base", "tail_axis", "chest", "ear", "ear_radius", "ear_base", "eye_radius", "eye_axis", "paw"]:
			mat.set_shader_parameter(name, spec[name])
		mat.set_shader_parameter("art_size", bounds.size)
		mat.set_shader_parameter("eye_a", spec["eyes"][0])
		mat.set_shader_parameter("eye_b", spec["eyes"][1])
		mat.set_shader_parameter("cloudy", 1.0 if dog.cloudy and not dog.art_reference and dog._sprite_pose() != "sleep" else 0.0)
		for property in ["fold", "tight", "forehead", "brows", "sock"]:
			var mark_id: String = {"fold": "fold_ear", "tight": "tight_tail"}.get(property, property)
			mat.set_shader_parameter(property, 1.0 if dog.mark == mark_id and not dog.art_reference else 0.0)
		var rect: Rect2 = spec["body"]
		mat.set_shader_parameter("body_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
		var item: Dictionary = DB.ITEMS.get(dog.wear, {})
		mat.set_shader_parameter("sweater", 1.0 if item.get("sweater", false) and not dog.art_reference else 0.0)
		mat.set_shader_parameter("knit_color", item.get("color", Color.WHITE))
		queue_redraw()
	func _draw() -> void:
		if texture and mesh: draw_mesh(mesh, texture)

class DetailsLayer:
	extends Node2D
	var dog: DogView
	var spec: Dictionary = {}
	func _draw() -> void:
		if spec.is_empty() or dog.art_reference: return
		var r := dog._art.bounds
		var at := r.position + r.size * Vector2(spec["neck"])
		var item: Dictionary = DB.ITEMS.get(dog.wear, {})
		if not item.is_empty() and not item.get("sweater", false):
			var color: Color = item["color"]
			var a := at + Vector2(-4, -9).rotated(-0.35)
			var b := at + Vector2(4, 9).rotated(-0.35)
			draw_line(a, b, color.darkened(0.15), 5, true)
			if item.get("bandana", false):
				draw_colored_polygon(PackedVector2Array([a, b, at + Vector2(16, 8)]), color)
				draw_line(a, at + Vector2(16, 8), color.lightened(0.25), 1, true)
			if item.get("bell", false):
				draw_circle(b + Vector2(2, 3), 4, Color(0.94, 0.77, 0.33))
		if dog._carry_t > 0:
			var mouth := r.position + r.size * Vector2(spec["mouth"])
			draw_colored_polygon(PackedVector2Array([mouth, mouth + Vector2(7, 1), mouth + Vector2(6, 13), mouth + Vector2(-2, 16), mouth + Vector2(-7, 13), mouth + Vector2(0, 9)]), Color(0.88, 0.84, 0.73))
			draw_line(mouth + Vector2(0, 3), mouth + Vector2(6, 4), Color(0.60, 0.65, 0.72), 2, true)

## 年龄相关比例
func _prop() -> Dictionary:
	var pup := clampf(1.0 - age, 0.0, 1.0)   # 1 = 刚出生，0 = 一岁以后
	var old := clampf((age - 10.0) / 5.0, 0.0, 1.0)
	return {
		"head": 1.0 + pup * 0.32,
		"leg": 1.0 - pup * 0.32,
		"body": 1.0 - pup * 0.22,
		"round": 1.0 + pup * 0.25 - old * 0.08,
		"droop": old * 8.0 + (6.0 if unwell else 0.0),
		"grey": clampf((age - 7.0) / 6.0, 0.0, 0.85),
	}


func _draw_stand(xf: Transform2D, p: String) -> void:
	var pr := _prop()
	var L: float = pr["leg"]
	var B: float = pr["body"]
	var R: float = pr["round"]
	var leg_h := 56.0 * L
	var breathe := sin(_t * 2.2) * 1.2
	var swing := 0.0
	var amp := 0.0
	if p == "walk":
		swing = _walk_phase
		amp = 11.0
	elif p == "run":
		swing = _walk_phase * 1.4
		amp = 18.0
	elif p == "jump":
		amp = 0.0
	var by := -leg_h - 22.0 * R + (sin(swing * 2.0) * 2.0 if amp > 0.0 else 0.0)
	var hip := Vector2(-44.0 * B, by + 6.0)
	var sho := Vector2(40.0 * B, by + 4.0)
	var tuck := 14.0 if p == "jump" else 0.0
	# 远侧腿
	_leg(hip + Vector2(8, 0), Vector2(hip.x + 8 + sin(swing + PI) * amp, -tuck), _dark.darkened(0.08), 9.0 * R, false)
	_leg(sho + Vector2(-8, 0), Vector2(sho.x - 8 + sin(swing) * amp, -tuck), _dark.darkened(0.08), 8.5 * R, false)
	# 尾巴
	_tail(Vector2(-58.0 * B, by - 14.0), pr)
	# 身体
	_ellipse(Vector2(0, by + breathe * 0.3), 64.0 * B, 27.0 * R, _fur)
	_ellipse(Vector2(-8, by - 14.0 * R), 50.0 * B, 12.0 * R, _dark.lerp(_fur, 0.45))
	_ellipse(Vector2(6, by + 13.0 * R), 44.0 * B, 12.0 * R, _cream)
	_draw_wear_body(Vector2(0, by), B, R)
	# 近侧腿
	_leg(hip, Vector2(hip.x + sin(swing) * amp, -tuck), _fur, 10.0 * R, false)
	_leg(sho, Vector2(sho.x + sin(swing + PI) * amp, -tuck), _fur, 9.5 * R, mark == "sock")
	# 胸口
	_ellipse(Vector2(48.0 * B, by - 12.0), 20.0, 26.0 * R, _cream)
	# 头
	var hc := Vector2(60.0 * B, by - 44.0 + pr["droop"] + breathe)
	_draw_collar(Vector2(46.0 * B, by - 22.0), 0.6)
	_head(xf, hc, 0.08 if expr != "sad" else 0.22, pr)


func _draw_sit(xf: Transform2D) -> void:
	var pr := _prop()
	var L: float = pr["leg"]
	var R: float = pr["round"]
	var B: float = pr["body"]
	var breathe := sin(_t * 2.0) * 1.3
	# 尾巴卷在地上
	_tail(Vector2(-38.0 * B, -22.0), pr, true)
	# 远侧前腿
	_leg(Vector2(22, -70.0 * L), Vector2(26, 0), _dark.darkened(0.08), 8.5 * R, false)
	# 身体（斜立）
	var bc := Vector2(-4, -54.0 * L - 10.0)
	_ellipse_rot(bc, 44.0 * B, 30.0 * R, -1.0, _fur)
	_ellipse_rot(bc + Vector2(-10, -6), 34.0 * B, 14.0 * R, -1.0, _dark.lerp(_fur, 0.45))
	# 后腿大腿
	_ellipse(Vector2(-18, -24.0 * L), 30.0 * B, 22.0 * R, _fur)
	_ellipse(Vector2(4, -5), 15.0, 6.0, _cream)
	# 胸口
	_ellipse(Vector2(24, -78.0 * L + breathe * 0.4), 20.0, 30.0 * R, _cream)
	_draw_wear_body(bc + Vector2(6, -10), B * 0.7, R)
	# 近侧前腿
	_leg(Vector2(30, -66.0 * L), Vector2(34, 0), _fur, 9.5 * R, mark == "sock")
	var hc := Vector2(42, -118.0 * L - 4.0 + pr["droop"] + breathe)
	_draw_collar(Vector2(30, -94.0 * L), 0.4)
	_head(xf, hc, -0.05 if expr != "sad" else 0.18, pr)


func _draw_lie(xf: Transform2D, asleep: bool) -> void:
	var pr := _prop()
	var R: float = pr["round"]
	var B: float = pr["body"]
	var breathe := sin(_t * (1.2 if asleep else 2.0)) * (2.0 if asleep else 1.0)
	_tail(Vector2(-60.0 * B, -16.0), pr, true)
	# 身体
	_ellipse(Vector2(0, -26.0 + breathe * 0.4), 64.0 * B, 24.0 * R + breathe * 0.3, _fur)
	_ellipse(Vector2(-6, -40.0 * R), 50.0 * B, 10.0 * R, _dark.lerp(_fur, 0.45))
	# 后腿
	_ellipse(Vector2(-36.0 * B, -18.0), 24.0, 16.0 * R, _fur)
	_ellipse(Vector2(-18.0 * B, -4.0), 16.0, 5.0, _cream)
	_draw_wear_body(Vector2(0, -26.0), B, R)
	# 前腿前伸
	_capsule(Vector2(40.0 * B, -12.0), Vector2(86.0 * B, -6.0), 7.5 * R, _cream if mark == "sock" else _fur)
	_capsule(Vector2(34.0 * B, -10.0), Vector2(78.0 * B, -4.0), 7.0 * R, _fur.darkened(0.05))
	var hc := Vector2(70.0 * B, -42.0 + (8.0 if asleep else 0.0) + breathe * 0.3)
	_draw_collar(Vector2(50.0 * B, -30.0), 0.9)
	var saved := expr
	if asleep:
		expr = "sleepy"
	_head(xf, hc, 0.12 if asleep else 0.0, pr)
	expr = saved


func _draw_belly(xf: Transform2D) -> void:
	var pr := _prop()
	var R: float = pr["round"]
	var B: float = pr["body"]
	var kick := sin(_t * 9.0) * 5.0
	# 腿朝天
	_capsule(Vector2(-30, -40), Vector2(-40 + kick, -78), 8.0 * R, _fur)
	_capsule(Vector2(-12, -42), Vector2(-4 - kick, -80), 8.0 * R, _fur)
	_capsule(Vector2(22, -42), Vector2(18 + kick, -76), 8.0 * R, _fur)
	_capsule(Vector2(38, -40), Vector2(48 - kick, -72), 8.0 * R, _cream if mark == "sock" else _fur)
	_ellipse(Vector2(0, -26), 60.0 * B, 24.0 * R, _fur)
	_ellipse(Vector2(2, -34), 46.0 * B, 15.0 * R, _cream)
	_tail(Vector2(-60, -14), pr, true)
	var saved := expr
	expr = "happy"
	_head(xf, Vector2(70, -28), 1.2, pr)
	expr = saved


func _leg(top: Vector2, foot: Vector2, col: Color, w: float, white_sock: bool) -> void:
	var knee := top.lerp(foot, 0.55) + Vector2(-2, 0)
	_capsule(top, knee, w, col)
	_capsule(knee, foot + Vector2(0, -w * 0.5), w * 0.82, col)
	var paw_col := _cream if (white_sock or coat != "white") else _cream
	_ellipse(foot + Vector2(4, -w * 0.45), w * 1.05, w * 0.55, paw_col if white_sock else col.lerp(_cream, 0.55))


func _tail(base: Vector2, pr: Dictionary, low: bool = false) -> void:
	var wag := sin(_wag) * _tail_wag_strength() * DogArt.TAIL_ANGLE
	var tight := 1.25 if mark == "tight_tail" else 1.0
	var r := 15.0 * float(pr["round"]) / tight
	var c := base + Vector2(6, -r * 0.9)
	if low:
		c = base + Vector2(-6, -r * 0.6)
	c = base + (c - base).rotated(wag)
	var a0 := PI * 0.55 + wag
	var a1 := a0 + PI * 1.55 * tight
	var w := 13.0 * float(pr["round"])
	draw_line(base, c + Vector2(cos(a0), sin(a0)) * r, _fur, w * 0.8, true)
	draw_arc(c, r, a0, a1, 18, _fur, w, true)
	draw_arc(c, r - w * 0.28, a0 + 0.4, a1 - 0.1, 14, _cream, w * 0.38, true)
	draw_circle(c + Vector2(cos(a1), sin(a1)) * r, w * 0.5, _fur)
	draw_circle(c + Vector2(cos(a0), sin(a0)) * r, w * 0.5, _fur)


func _head(xf: Transform2D, hc: Vector2, tilt: float, pr: Dictionary) -> void:
	var hs: float = pr["head"]
	var hx := xf * Transform2D(tilt, Vector2(hs, hs), 0.0, hc)
	draw_set_transform_matrix(hx)
	var sad := expr == "sad"
	var ear_back := 0.5 if sad else 0.0
	# 远侧耳
	_ear(Vector2(-10, -24), -0.15 - ear_back, _dark.darkened(0.1), false)
	# 头
	_ellipse(Vector2(0, 0), 30.0, 27.0, _fur)
	# 脸颊白毛（柴犬的“里白”）
	_ellipse(Vector2(10, 9), 22.0, 13.0, _cream)
	# 吻部
	_ellipse(Vector2(28, 6), 17.0, 11.0, _cream)
	_ellipse(Vector2(26, 0), 14.0, 6.0, _fur.lerp(_cream, 0.3))
	# 老年白脸
	var g: float = pr["grey"]
	if g > 0.0:
		var gc := Color(0.95, 0.94, 0.90, g * 0.85)
		_ellipse(Vector2(26, 5), 18.0, 12.0, gc)
		_ellipse(Vector2(12, -6), 12.0, 8.0, Color(gc.r, gc.g, gc.b, g * 0.5))
	# 鼻子
	_ellipse(Vector2(44, 1), 5.5, 4.5, Color(0.12, 0.09, 0.08))
	draw_circle(Vector2(45, -0.5), 1.4, Color(1, 1, 1, 0.5))
	# 嘴
	if expr == "happy":
		var pts := PackedVector2Array([Vector2(30, 12), Vector2(42, 10), Vector2(38, 17), Vector2(31, 17)])
		draw_colored_polygon(pts, Color(0.35, 0.12, 0.12))
		_ellipse(Vector2(35, 18 + sin(_t * 8.0) * 0.8), 4.5, 5.5, Color(0.93, 0.50, 0.55))
	else:
		draw_polyline(PackedVector2Array([Vector2(43, 6), Vector2(40, 11), Vector2(32, 12)]), _line, 1.6, true)
	# 眉豆
	if mark == "brows" or coat == "black":
		_ellipse(Vector2(13, -14), 4.0, 2.6, _cream)
	if mark == "forehead":
		_ellipse(Vector2(2, -20), 4.0, 3.0, _cream)
	# 眼睛
	var ec := Vector2(16, -6)
	var closed := expr == "sleepy" or _blink > 0.0
	if closed:
		draw_arc(ec + Vector2(0, -2), 5.0, 0.3, PI - 0.3, 8, _line, 2.0, true)
	elif expr == "happy":
		draw_arc(ec + Vector2(0, 2), 5.0, PI + 0.3, TAU - 0.3, 8, _line, 2.4, true)
	else:
		_ellipse(ec, 4.6, 5.0 if not sad else 3.6, Color(0.14, 0.09, 0.06))
		if cloudy:
			_ellipse(ec, 4.0, 4.0, Color(0.85, 0.88, 0.92, 0.75))
		else:
			draw_circle(ec + Vector2(1.5, -1.8), 1.5, Color(1, 1, 1, 0.9))
		if sad:
			draw_line(ec + Vector2(-5, -6), ec + Vector2(5, -3), _line, 1.6, true)
	# 近侧耳
	_ear(Vector2(4, -24), 0.12 - ear_back, _fur, mark == "fold_ear")
	draw_set_transform_matrix(xf)


func _ear(base: Vector2, ang: float, col: Color, folded: bool) -> void:
	var h := 24.0
	var w := 10.0
	var tip := base + Vector2(sin(ang) * h, -cos(ang) * h)
	if folded:
		tip = base + Vector2(10, -12)
	var l := base + Vector2(-w * cos(ang), -w * sin(ang))
	var r := base + Vector2(w * cos(ang), w * sin(ang))
	draw_colored_polygon(PackedVector2Array([l, tip, r]), col)
	var c := (l + r + tip) / 3.0
	draw_colored_polygon(PackedVector2Array([l.lerp(c, 0.45), tip.lerp(c, 0.35), r.lerp(c, 0.45)]), Color(0.95, 0.78, 0.70))


func _draw_collar(at: Vector2, rot: float) -> void:
	if wear == "" or not DB.ITEMS.has(wear):
		return
	var it: Dictionary = DB.ITEMS[wear]
	var col: Color = it["color"]
	if it.get("sweater", false):
		return
	var a := at + Vector2(-6, -12).rotated(rot)
	var b := at + Vector2(6, 12).rotated(rot)
	if it.get("bandana", false):
		var tri := PackedVector2Array([a, b, at + Vector2(16, 6).rotated(rot)])
		draw_colored_polygon(tri, col)
		draw_line(a, b, col.darkened(0.2), 5.0, true)
	else:
		draw_line(a, b, col, 5.0, true)
		if it.get("bell", false):
			draw_circle(b + Vector2(3, 3), 4.5, Color(0.95, 0.80, 0.30))


func _draw_wear_body(c: Vector2, B: float, R: float) -> void:
	if wear == "" or not DB.ITEMS.has(wear):
		return
	var it: Dictionary = DB.ITEMS[wear]
	if not it.get("sweater", false):
		return
	var col: Color = it["color"]
	_ellipse(c + Vector2(12, -2), 40.0 * B, 25.0 * R, col)
	for i in 4:
		draw_line(c + Vector2(-20 + i * 14, -18), c + Vector2(-20 + i * 14, 14), col.lightened(0.2), 2.0)


func _draw_overlay(sc: float, jy: float) -> void:
	if art_reference: return
	var bounds := visual_bounds()
	var top := Vector2(bounds.size.x * 0.18 * facing, bounds.position.y - 12.0)
	if pose == "sleep" or (expr == "sleepy" and pose != "stand"):
		var k := fmod(_t * 0.6, 1.0)
		draw_string(_font, top + Vector2(20 + k * 10, -k * 20), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 + k * 8), Color(0.3, 0.3, 0.45, 1.0 - k))
	if _emote_t > 0.0 and _emote != "":
		var a := clampf(_emote_t * 2.0, 0.0, 1.0)
		var bob := sin(_t * 6.0) * 3.0
		var txt := _emote
		var col := Color(0.35, 0.25, 0.2, a)
		match _emote:
			"heart":
				_heart(top + Vector2(0, bob - 6), 10.0, Color(0.92, 0.35, 0.42, a))
				txt = ""
			"!":
				col = Color(0.85, 0.45, 0.2, a)
			"note":
				txt = "♪"
				col = Color(0.4, 0.5, 0.75, a)
		if txt != "":
			draw_string(_font, top + Vector2(-8, bob), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col)
	for h in _hearts:
		var t := float(h["t"]) - float(h["d"])
		if t < 0.0:
			continue
		var hp: Vector2 = h["p"] + Vector2(sin(t * 5.0) * 8.0, -t * 50.0)
		_heart(hp, 8.0, Color(0.92, 0.35, 0.42, clampf(1.4 - t, 0.0, 1.0)))
	if _bubble != "":
		var bp := request_center() + Vector2(0, sin(_t * 3.0) * 2.0)
		draw_circle(bp + Vector2(1, 3), REQUEST_RADIUS + 1.0, Color(0.30, 0.22, 0.16, 0.12))
		draw_circle(bp, REQUEST_RADIUS, Color(1, 0.99, 0.96, 0.97))
		draw_arc(bp, REQUEST_RADIUS, 0, TAU, 32, Color(0.68, 0.53, 0.39, 0.75), 1.5, true)
		# Thought dots instead of a speech-balloon tail: this is a need, not words.
		draw_circle(bp + Vector2(-10.0 * facing, 31), 3.4, Color(1, 0.99, 0.96, 0.96))
		draw_circle(bp + Vector2(-15.0 * facing, 38), 2.1, Color(1, 0.99, 0.96, 0.90))
		var icon := UI.icon_tex(String(REQUEST_ICONS.get(_bubble, "ball")))
		if icon:
			draw_texture_rect(icon, Rect2(bp - Vector2(18, 18), Vector2(36, 36)), false)
		else:
			# Missing-art fallback remains nonverbal.
			if _bubble == "mood":
				_heart(bp + Vector2(0, -5), 12.0, UI.ACCENT)
			else:
				draw_circle(bp, 12, UI.ACCENT)
				draw_arc(bp, 8, 0.2, PI - 0.2, 16, Color(1, 0.96, 0.82), 2, true)


func _heart(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c + Vector2(-r * 0.5, 0), r * 0.55, col)
	draw_circle(c + Vector2(r * 0.5, 0), r * 0.55, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.02, r * 0.15), c + Vector2(r * 1.02, r * 0.15), c + Vector2(0, r * 1.2)]), col)


# ---------------------------------------------------------------- 图元
func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	_ellipse_rot(c, rx, ry, 0.0, col)


func _ellipse_rot(c: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := 28
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	draw_colored_polygon(pts, col)


func _capsule(a: Vector2, b: Vector2, r: float, col: Color) -> void:
	draw_line(a, b, col, r * 2.0, true)
	draw_circle(a, r, col)
	draw_circle(b, r, col)

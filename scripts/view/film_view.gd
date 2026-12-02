class_name FilmView
extends Control
## Cover-first, silent player shared by opening, farewell and memorial replay.
signal finished(reason: String)
signal state_changed(state: String)
signal progress(seconds: float)

var key := ""
var original := false
var loop := false
var force_motion := false
var video_override := ""
var cover_override := ""
var state := "idle"
var player: VideoStreamPlayer
var poster: TextureRect
var position_seconds := 0.0
var loop_count := 0
var _done := false
var _paused := false
var _load_elapsed := 0.0
var _stalled := 0.0
var _previous := -1.0
var _blend: Tween
var _video_mat: ShaderMaterial

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_layout)

func start(film_key: String, seconds: float = 0.0, paused: bool = false) -> void:
	release()
	key = film_key
	_done = false
	_paused = paused
	position_seconds = clampf(seconds, 0.0, maxf(0.0, FilmArt.duration(key) - 0.12))
	var paper := ColorRect.new()
	paper.color = UI.PAPER
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	poster = TextureRect.new()
	poster.texture = FilmArt.cover(key) if cover_override == "" else UI.asset(cover_override)
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster.material = FilmArt.material_for(key, original)
	add_child(poster)
	var path := FilmArt.video_path(key) if video_override == "" else video_override
	if not bool(G.settings.get("motion", true)) and not force_motion:
		_set_state("static")
	elif path == "" or not FileAccess.file_exists(path):
		_set_state("failed")
	else:
		player = VideoStreamPlayer.new()
		var stream := VideoStreamTheora.new()
		stream.file = path
		player.stream = stream
		player.expand = true
		player.volume = 0.0 # Clips are silent; ambient music keeps its current playhead.
		player.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_video_mat = FilmArt.material_for(key, original)
		player.material = _video_mat
		player.modulate.a = 0.0
		add_child(player)
		player.finished.connect(_ended)
		player.play()
		player.stream_position = position_seconds
		_load_elapsed = 0.0
		_stalled = 0.0
		_previous = -1.0
		_set_state("loading")
	_layout()
	if poster.texture == null:
		var notice := UI.label("这段影片的封面暂时无法打开", 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		notice.position -= Vector2(200, 16)
		notice.size = Vector2(400, 32)
		add_child(notice)

func _layout() -> void:
	var fit := Vector2(minf(size.x, size.y * 16.0 / 9.0), minf(size.y, size.x * 9.0 / 16.0))
	for item in [poster, player]:
		if is_instance_valid(item):
			item.position = (size - fit) * 0.5
			item.size = fit

func _process(delta: float) -> void:
	if not is_instance_valid(player) or _done: return
	var pos := player.stream_position
	if state == "loading":
		_load_elapsed += delta
		# Decode before revealing the player, including a restored paused frame.
		if player.get_video_texture() != null and pos > position_seconds + 0.015:
			player.paused = _paused
			_set_state("paused" if _paused else "playing")
			_blend = create_tween()
			_blend.tween_property(player, "modulate:a", 1.0, 0.35)
		elif _load_elapsed >= 3.0:
			_fail()
			return
	if state == "playing":
		_stalled = 0.0 if pos > _previous + 0.001 else _stalled + delta
		if _stalled >= 3.0:
			_fail()
			return
	if state in ["playing", "paused"]:
		position_seconds = pos
		FilmArt.update_material(_video_mat, pos)
		progress.emit(pos)
	_previous = pos
	# Blend the last part of the title into its first-frame cover before looping.
	if loop and state == "playing" and pos > FilmArt.duration(key) - 0.5:
		player.modulate.a = clampf((FilmArt.duration(key) - pos) / 0.5, 0.0, 1.0)

func set_paused(value: bool) -> void:
	if _done or state in ["static", "failed", "idle", "finished"]: return
	_paused = value
	if state != "loading":
		player.paused = value
		_set_state("paused" if value else "playing")

func toggle_pause() -> void:
	set_paused(not _paused)

func show_static() -> void:
	if _blend and _blend.is_valid(): _blend.kill()
	if is_instance_valid(player):
		player.stop()
		player.visible = false
	_set_state("static")

func skip() -> void:
	_complete("skipped")

func _ended() -> void:
	if _done: return
	if loop:
		loop_count += 1
		player.modulate.a = 0.0
		player.play()
		position_seconds = 0.0
		_previous = -1.0
		_load_elapsed = 0.0
		_set_state("loading")
	else:
		_complete("ended")

func _complete(reason: String) -> void:
	if _done: return
	_done = true
	if is_instance_valid(player): player.paused = true
	_set_state("finished")
	finished.emit(reason)

func _fail() -> void:
	if _blend and _blend.is_valid(): _blend.kill()
	if is_instance_valid(player):
		player.stop()
		player.visible = false
	_set_state("failed")

func _set_state(value: String) -> void:
	state = value
	state_changed.emit(state)

func release() -> void:
	_done = true
	if _blend and _blend.is_valid(): _blend.kill()
	if is_instance_valid(player): player.stop()
	for child in get_children(): child.free()
	player = null
	poster = null
	_video_mat = null
	state = "idle"

func _exit_tree() -> void:
	if is_instance_valid(player): player.stop()

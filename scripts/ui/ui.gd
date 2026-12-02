class_name UI
## 界面工具：统一的纸张风格主题、常用控件工厂、背景纹理缓存。

const W := 1152.0
const H := 648.0
const MIN_WINDOW := Vector2i(800, 450)
const CACHE_BYTES := 96 * 1024 * 1024
const CACHE_ENTRIES := 64
const MAX_PENDING := 4

const PAPER := Color(0.98, 0.95, 0.89)
const PAPER_DARK := Color(0.93, 0.88, 0.80)
const INK := Color(0.30, 0.22, 0.16)
const INK_SOFT := Color(0.48, 0.40, 0.33)
const ACCENT := Color(0.82, 0.45, 0.25)
const GOOD := Color(0.42, 0.62, 0.38)
const BAD := Color(0.78, 0.33, 0.30)

static var _font: Font
static var _bold: Font
static var _theme: Theme
static var _tex: Dictionary = {}
static var _recent: Array = []
static var _sizes: Dictionary = {}
static var _pending: Dictionary = {}
static var _cache_bytes := 0
static var _cache_hits := 0
static var _evictions := 0
static var _sync_ms := 0.0
static var _threaded := 0


static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_font = f
	return _font


static func bold() -> Font:
	if _bold == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
		f.font_weight = 700
		_bold = f
	return _bold


static var _brush: Font


static func brush_font() -> Font:
	if _brush == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["STXingkai", "华文行楷", "STKaiti", "KaiTi", "楷体", "Microsoft YaHei"])
		_brush = f
	return _brush


static func tex(name: String) -> Texture2D:
	return asset("res://assets/bg/" + name)


## 按不带扩展名的路径加载图片，依次尝试 .jpg / .png；没有导入过的文件直接读图。找不到返回 null。
static func asset(base: String) -> Texture2D:
	if _tex.has(base):
		_touch(base)
		_cache_hits += 1
		return _tex[base]
	if _pending.has(base):
		var result := ResourceLoader.load_threaded_get(_pending[base]) as Texture2D
		_pending.erase(base)
		_keep(base, result)
		return result
	var started := Time.get_ticks_usec()
	var t: Texture2D = null
	for ext in [".jpg", ".png"]:
		var path: String = base + String(ext)
		if ResourceLoader.exists(path):
			t = load(path) as Texture2D
		if t == null and FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img:
				t = ImageTexture.create_from_image(img)
		if t != null:
			break
	_sync_ms += float(Time.get_ticks_usec() - started) / 1000.0
	_keep(base, t)
	return t


static func _touch(base: String) -> void:
	_recent.erase(base)
	_recent.append(base)


static func _keep(base: String, texture: Texture2D) -> void:
	_cache_bytes -= int(_sizes.get(base, 0))
	var bytes := texture.get_width() * texture.get_height() * 4 if texture else 0
	_tex[base] = texture
	_sizes[base] = bytes
	_cache_bytes += bytes
	_touch(base)
	while (_cache_bytes > CACHE_BYTES or _tex.size() > CACHE_ENTRIES) and _recent.size() > 1:
		var old: String = _recent.pop_front()
		_cache_bytes -= int(_sizes.get(old, 0))
		_sizes.erase(old)
		_tex.erase(old)
		_evictions += 1


## Only a few likely next pictures decode in the background. Active views own their
## texture references, so evicting the reusable cache never blanks a visible image.
static func prefetch(base: String) -> void:
	_poll_pending()
	if base == "" or _tex.has(base) or _pending.has(base) or _pending.size() >= MAX_PENDING: return
	for ext in [".jpg", ".png"]:
		var path := base + String(ext)
		if ResourceLoader.exists(path):
			if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
				_pending[base] = path
				_threaded += 1
			else:
				_keep(base, null)
			return
	_keep(base, null)


static func _poll_pending() -> void:
	for base in _pending.keys():
		var path: String = _pending[base]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_keep(base, ResourceLoader.load_threaded_get(path) as Texture2D)
			_pending.erase(base)
		elif status in [ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
			_keep(base, null)
			_pending.erase(base)


static func asset_ready(base: String) -> bool:
	_poll_pending()
	if _tex.has(base): return true
	prefetch(base)
	return _tex.has(base)


static func cache_info() -> Dictionary:
	_poll_pending()
	return {"entries": _tex.size(), "estimated_rgba_bytes": _cache_bytes, "limit_bytes": CACHE_BYTES,
		"pending": _pending.size(), "hits": _cache_hits, "evictions": _evictions, "sync_ms": _sync_ms, "threaded_requests": _threaded}


static func clear_cache() -> void:
	# Drain completed requests only; never block to clear a resource still decoding.
	_poll_pending()
	_tex.clear()
	_recent.clear()
	_sizes.clear()
	_cache_bytes = 0


static func warm_scene(place: String, room: String, season: int, period: int) -> void:
	var name: String = DB.ROOMS.get(room, DB.ROOMS["living"])["bg"] if place == "home" else DB.PLACES.get(place, {"bg": place})["bg"]
	prefetch("res://assets/bg/var/%s_%s_%s" % [name, SEASON_IDS[clampi(season, 0, 3)], PERIOD_LOOKS[clampi(period, 0, 3)]])


static func visible_on_page(control: Control) -> bool:
	if not control.is_visible_in_tree(): return false
	var area := control.get_viewport_rect()
	var ancestor := control.get_parent()
	while ancestor:
		if ancestor is ScrollContainer: area = area.intersection(ancestor.get_global_rect())
		ancestor = ancestor.get_parent()
	return area.intersects(control.get_global_rect())


const SEASON_IDS := ["spring", "summer", "autumn", "winter"]
const PERIOD_LOOKS := ["day", "day", "dusk", "night"]


## Shared by scenes, previews, maps and photographs. Preserve the time of day
## before falling back to daytime artwork; exact means both season and look match.
static func place_bg(bgname: String, season: int, period: int) -> Dictionary:
	var s: String = SEASON_IDS[clampi(season, 0, 3)]
	var look: String = PERIOD_LOOKS[clampi(period, 0, 3)]
	var tries := ["var/%s_%s_%s" % [bgname, s, look], "var/%s_spring_%s" % [bgname, look], "var/%s_%s_day" % [bgname, s], bgname]
	for key in tries:
		var t := tex(key)
		if t == null: continue
		var time_match: bool = key.ends_with("_" + look) or (look == "day" and key == bgname)
		var tint: Color = DB.PERIODS[clampi(period, 0, 3)]["tint"]
		if time_match: tint.a *= 0.3
		# These summer paintings contain a moon/stars but retain daylight exposure.
		# Correct only these sources, once, wherever they are displayed.
		var correction := Color.WHITE
		if key in ["var/bg_beach_summer_night", "var/bg_mountain_summer_night", "var/bg_park_summer_night"]:
			correction = Color(0.61, 0.69, 0.87)
		return {"tex": t, "key": key, "exact": key == tries[0], "time_match": time_match, "tint": tint, "correction": correction}
	return {"tex": null, "key": "", "exact": false, "time_match": false, "tint": Color(0, 0, 0, 0), "correction": Color.WHITE}


static func scene_bg(place: String, room: String, season: int, period: int) -> Dictionary:
	var name := String(DB.PLACES.get(place, {"bg": place})["bg"])
	if place == "home": name = String(DB.ROOMS.get(room, DB.ROOMS["living"])["bg"])
	return place_bg(name, season, period)


static func cg_tex(scene: String, coat: String, original: bool = false) -> Texture2D:
	var base := CGArt.path(scene, coat, original)
	return asset(base) if base != "" else null


static func icon_tex(id: String) -> Texture2D:
	id = String({"scent": "feed", "memory": "plush", "night_walk": "walk", "cafe_evening": "chat", "balcony_night": "balcony_watch", "garden_night": "stargaze", "beach_stars": "stargaze"}.get(id, id))
	return asset("res://assets/icons/" + id)


## 动态背景视频（Ogg Theora）；关闭了「动态背景」或文件不存在时返回 null
static func video(name: String) -> VideoStream:
	if not bool(G.settings.get("motion", true)):
		return null
	var path := "res://assets/video/%s.ogv" % name
	if not FileAccess.file_exists(path):
		return null
	var vs := VideoStreamTheora.new()
	vs.file = path
	return vs


static func box(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 12, bw: int = 0, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = true
	return sb


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_color("font_color", "Label", INK)
	# 按钮
	var paper := asset("res://assets/ui/paper")
	t.set_stylebox("normal", "Button", PaperBox.make(box(Color(1.0, 0.98, 0.94, 0.95), Color(0.62, 0.50, 0.40, 0.7), 10, 2, 8), paper, 0.45))
	t.set_stylebox("hover", "Button", PaperBox.make(box(Color(1.0, 0.94, 0.84, 1.0), ACCENT, 10, 2, 8), paper, 0.35))
	t.set_stylebox("pressed", "Button", box(Color(0.96, 0.86, 0.72, 1.0), ACCENT.darkened(0.2), 10, 2, 8))
	t.set_stylebox("disabled", "Button", box(Color(0.90, 0.87, 0.82, 0.75), Color(0.7, 0.66, 0.6, 0.5), 10, 2, 8))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), ACCENT, 10, 2, 8))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.50, 0.45))
	t.set_color("font_focus_color", "Button", INK)
	# Dropdowns and their popups use the same paper and type scale as other controls.
	for control in ["OptionButton", "CheckButton", "CheckBox"]:
		t.set_font("font", control, font())
		t.set_font_size("font_size", control, 15)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(state, control, INK)
		t.set_color("font_disabled_color", control, INK_SOFT)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(state, "OptionButton", t.get_stylebox(state, "Button"))
	for control in ["CheckButton", "CheckBox"]:
		for state in ["normal", "pressed", "disabled"]:
			t.set_stylebox(state, control, box(Color.TRANSPARENT, Color.TRANSPARENT, 6, 0, 4))
		for state in ["hover", "hover_pressed"]:
			t.set_stylebox(state, control, box(Color(0.93, 0.88, 0.80, 0.5), Color.TRANSPARENT, 6, 0, 4))
	t.set_stylebox("panel", "PopupMenu", PaperBox.make(box(PAPER, Color(0.62, 0.50, 0.40), 8, 1, 8), paper, 0.45))
	t.set_stylebox("hover", "PopupMenu", box(PAPER_DARK, Color.TRANSPARENT, 6, 0, 6))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_font("font", "PopupMenu", font())
	t.set_font_size("font_size", "PopupMenu", 15)
	t.set_constant("v_separation", "PopupMenu", 10)
	# 面板
	t.set_stylebox("panel", "PanelContainer", PaperBox.make(box(Color(0.99, 0.96, 0.90, 0.97), Color(0.62, 0.50, 0.40, 0.55), 16, 2, 18), paper, 0.7))
	t.set_stylebox("panel", "Panel", PaperBox.make(box(Color(0.99, 0.96, 0.90, 0.97), Color(0.62, 0.50, 0.40, 0.55), 16, 2, 0), paper, 0.7))
	# 输入框
	t.set_stylebox("normal", "LineEdit", box(Color(1, 1, 1, 0.95), Color(0.62, 0.50, 0.40, 0.7), 8, 2, 8))
	t.set_stylebox("focus", "LineEdit", box(Color(1, 1, 1, 1), ACCENT, 8, 2, 8))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	# 进度条
	t.set_stylebox("background", "ProgressBar", box(Color(0.85, 0.80, 0.72, 0.6), Color(0, 0, 0, 0), 6, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, Color(0, 0, 0, 0), 6, 0, 0))
	# 滑条
	t.set_stylebox("slider", "HSlider", box(Color(0.85, 0.80, 0.72, 0.8), Color(0, 0, 0, 0), 4, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, Color(0, 0, 0, 0), 4, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT.lightened(0.1), Color(0, 0, 0, 0), 4, 0, 3))
	# 滚动条
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.06), Color(0, 0, 0, 0), 4, 0, 2))
	t.set_stylebox("grabber", "VScrollBar", box(Color(0.62, 0.50, 0.40, 0.5), Color(0, 0, 0, 0), 4, 0, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color(0.62, 0.50, 0.40, 0.7), Color(0, 0, 0, 0), 4, 0, 2))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(Color(0.62, 0.50, 0.40, 0.9), Color(0, 0, 0, 0), 4, 0, 2))
	# 提示
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.30, 0.22, 0.16, 0.95), Color(0, 0, 0, 0), 6, 0, 8))
	t.set_color("font_color", "TooltipLabel", Color(1, 0.97, 0.9))
	_theme = t
	return t


static func label(text: String, size: int = 16, col: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	return l


static func wrap_label(text: String, size: int = 16, col: Color = INK, width: float = 400.0) -> Label:
	var l := label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func button(text: String, size: int = 16, min_w: float = 0.0, min_h: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(min_w, maxf(32, min_h))
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func(): sfx("click"))
	return b


static func sfx(id: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var n := tree.root.get_node_or_null("Sfx")
	if n:
		n.play(id)


static func bg_rect(name: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func dim(alpha: float = 0.35) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.15, 0.10, 0.06, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func centered_panel(parent: Control, w: float, h: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(w, h)
	p.position = Vector2((W - w) * 0.5, (H - h) * 0.5)
	p.size = Vector2(w, h)
	parent.add_child(p)
	return p


static func fade_in(c: CanvasItem, dur: float = 0.25) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 1.0, dur)

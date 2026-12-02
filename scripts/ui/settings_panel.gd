class_name SettingsPanel
extends Modal
## 设置 / 菜单：音量、跳过小游戏、全屏、保存并返回标题。

signal quit_to_title

var in_game := false


func setup(p_in_game: bool) -> void:
	in_game = p_in_game
	build("菜单" if in_game else "设置", 480, 0)
	body.add_child(_slider("音乐音量", "music"))
	body.add_child(_slider("音效音量", "sfx"))
	var skip := CheckButton.new()
	skip.text = "默认跳过小游戏（直接按「不错」结算）"
	skip.button_pressed = bool(G.settings["skip_games"])
	skip.add_theme_color_override("font_color", UI.INK)
	skip.add_theme_color_override("font_hover_color", UI.INK)
	skip.add_theme_color_override("font_pressed_color", UI.INK)
	skip.toggled.connect(_set_setting.bind("skip_games"))
	body.add_child(skip)
	var fs := CheckButton.new()
	fs.text = "全屏"
	fs.button_pressed = bool(G.settings["fullscreen"])
	fs.add_theme_color_override("font_color", UI.INK)
	fs.add_theme_color_override("font_hover_color", UI.INK)
	fs.add_theme_color_override("font_pressed_color", UI.INK)
	fs.toggled.connect(_set_fullscreen)
	body.add_child(fs)
	var mo := CheckButton.new()
	mo.text = "动态背景（标题画面与结局动画）"
	mo.button_pressed = bool(G.settings.get("motion", true))
	mo.add_theme_color_override("font_color", UI.INK)
	mo.add_theme_color_override("font_hover_color", UI.INK)
	mo.add_theme_color_override("font_pressed_color", UI.INK)
	mo.toggled.connect(_set_setting.bind("motion"))
	body.add_child(mo)
	body.add_child(UI.wrap_label("鼠标操作 · Esc 关闭或暂停\n相册：← → 翻页，空格播放或暂停。\n点小狗摸摸它，点心愿贴纸回应需要。", 14, UI.INK_SOFT, 440))
	if in_game:
		var b := UI.button("保存并返回标题", 16, 0, 42)
		b.pressed.connect(_quit)
		body.add_child(b)
	panel.position.y = 120


func _slider(t: String, key: String) -> Control:
	var row := UI.hbox(10)
	var l := UI.label(t, 15)
	l.custom_minimum_size = Vector2(90, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(G.settings[key])
	s.custom_minimum_size = Vector2(300, 24)
	s.value_changed.connect(_set_setting.bind(key))
	row.add_child(s)
	return row


func _set_setting(v, key: String) -> void:
	G.settings[key] = v
	G.save_settings()


func _quit() -> void:
	if G.save_game():
		quit_to_title.emit()
		close()


func _set_fullscreen(v: bool) -> void:
	G.settings["fullscreen"] = v
	G.save_settings()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)

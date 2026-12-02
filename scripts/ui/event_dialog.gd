class_name EventDialog
extends Modal
## 事件 / 里程碑对话框：标题 + 叙述 + 选项 → 结果 → 继续。

var _event: Dictionary
var _milestone := false
var _text: Label
var _opts: VBoxContainer
var _progress: Dictionary = {}
var _receipt := ""
var _chosen := false
var cg_view: CGView


func setup(e: Dictionary, milestone: bool, progress: Dictionary = {}) -> void:
	_event = e
	_milestone = milestone
	_progress = progress
	_receipt = String(progress.get("receipt", "%s|%s|%s" % [G.s["life_id"], G.period_key(), e.get("id", e["title"])]))
	_progress["receipt"] = _receipt
	var tag := "人生事件" if e.get("life", false) else ("成长记录" if milestone else "")
	var illustrated: bool = milestone and (CGArt.SCENES.has(String(e.get("cg", ""))) or e["opts"].any(func(o): return CGArt.SCENES.has(String(o.get("cg", "")))))
	var width := 292.0 if illustrated else 560.0
	build(G.fmt(String(e["title"])), width + 40, 0, false)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if tag != "":
		var tl := UI.label("—— %s ——" % tag, 13, UI.ACCENT)
		body.add_child(tl)
		body.move_child(tl, 0)
	var story := String(e["text"])
	if e.get("id", "") == "friend_dog":
		if not G.has_flag("friend_met"):
			title_label.text = "认识一个新朋友"
			story = "公园里遇见了一只叫「馒头」的柯基。{n}凑近闻了闻，对方也轻轻摇起尾巴。"
		elif G.age_years() >= 10:
			story = "柯基朋友「馒头」也在。它们闻闻彼此，在熟悉的草地上慢慢待了一会儿。"
	if G.age_years() >= 1 and e.get("cg", "") == "first_walk":
		story = "这是你们第一次一起出门。{n}停下来闻了闻路边的草，又回头看看你。你放慢脚步，和它一起往前走。"
	elif G.age_years() >= 1 and e.get("cg", "") == "first_bath":
		story = "这是你第一次为{n}洗澡。你轻轻安抚它，慢慢洗去身上的泡泡。结束后，它安静地靠在你旁边。"
	elif G.age_years() >= 10 and e.get("cg", "") == "first_snow":
		story = "这是你们第一次一起走进雪里。{n}慢慢闻着雪地，你放慢脚步，陪它看了一会儿。"
	elif G.age_years() >= 10 and e.get("cg", "") in ["trip_beach", "trip_mountain"]:
		story = "你们慢慢走，累了就歇一会儿。到这里时，{n}安静地靠在你身旁，你们一起看着眼前的风景。"
	_text = UI.wrap_label(G.fmt(story), 17 if illustrated else 18, UI.INK, width)
	body.add_child(_text)
	body.add_child(Control.new())
	_opts = UI.vbox(8)
	body.add_child(_opts)
	for opt in e["opts"]:
		var option_text := "陪它慢慢走" if G.age_years() >= 1 and e.get("cg", "") == "first_walk" else String(opt["t"])
		var b := UI.button(G.fmt(option_text), 16 if illustrated else 17, width, 44)
		var o: Dictionary = opt
		b.pressed.connect(func(): _choose(o))
		_opts.add_child(b)
	Sfx.play("chime" if milestone else "page")
	panel.position.y = 140
	if CGArt.SCENES.has(String(e.get("cg", ""))):
		_show_cg(String(e["cg"]))
	if bool(_progress.get("chosen", false)) or G.s["event_receipts"].has(_receipt):
		_chosen = true
		var selected_scene := String(_progress.get("option", {}).get("cg", ""))
		if selected_scene != "": _show_cg(selected_scene)
		_show_result(String(G.s["event_receipts"].get(_receipt, _progress.get("say", ""))), _progress.get("option", {}).get("fx", {}))


func _show_cg(id: String) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.clip_contents = true
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	move_child(layer, 1)
	var paper := ColorRect.new()
	paper.color = UI.PAPER
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(paper)
	cg_view = CGView.new()
	cg_view.animated = true
	cg_view.setup(id, String(G.s["coat"]), 740, G.age_years())
	cg_view.position = Vector2(28, 85)
	layer.add_child(cg_view)
	var caption := UI.label("珍贵时刻 · %s · %s" % [G.s["name"], G.age_text()], 16, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	caption.position = Vector2(28, 522)
	caption.size = Vector2(740, 30)
	layer.add_child(caption)
	panel.resized.connect(_dock_bottom)
	_dock_bottom.call_deferred()


func _dock_bottom() -> void:
	panel.position = Vector2(792, clampf((UI.H - panel.size.y) / 2, 30, 100))


static func _bottom_shade() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.12, 0.08, 0.05, 0.55))
	g.set_offset(0, 0.55)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	return t


func _choose(opt: Dictionary) -> void:
	if _chosen:
		return
	_chosen = true
	G.begin_update()
	_progress["option"] = opt.duplicate(true)
	var say := G.apply_option(opt, _milestone, G.fmt(String(_event["title"])), _receipt, String(_event["id"]))
	_progress["chosen"] = true
	_progress["say"] = say
	G.end_update("事件结果与继续按钮")
	if opt.get("cg", "") != "":
		_show_cg(String(opt["cg"]))
	_show_result(say, opt.get("fx", {}))


func _show_result(say: String, fx: Dictionary) -> void:
	for c in _opts.get_children():
		c.queue_free()
	if say != "":
		_text.text = say
	else:
		_text.text += "\n"
	var parts := []
	var names := {"mood": "心情", "hunger": "饱腹", "energy": "体力", "clean": "清洁", "bond": "羁绊", "money": "¥", "health": "健康"}
	for k in names.keys():
		if fx.has(k) and float(fx[k]) != 0.0:
			var v := float(fx[k])
			parts.append("%s %s%d" % [names[k], "+" if v > 0 else "", int(v)])
	if not parts.is_empty():
		_opts.add_child(UI.label("  ".join(parts), 14, UI.INK_SOFT))
	var b := UI.button("继续", 17, 160, 42)
	b.pressed.connect(close)
	_opts.add_child(b)


func _unhandled_input(_event_in: InputEvent) -> void:
	pass

class_name Modal
extends Control
## 模态面板基类：半透明遮罩 + 居中纸张面板 + 标题 + 可选关闭按钮。

signal closed

var panel: PanelContainer
var body: VBoxContainer
var title_label: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func build(title: String, w: float, h: float, closable: bool = true) -> VBoxContainer:
	add_child(UI.dim(0.35))
	panel = UI.centered_panel(self, w, h)
	var outer := UI.vbox(10)
	panel.add_child(outer)
	var head := UI.hbox(8)
	outer.add_child(head)
	title_label = UI.label(title, 24, UI.INK)
	title_label.add_theme_font_override("font", UI.bold())
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.clip_text = true
	title_label.tooltip_text = title
	head.add_child(title_label)
	if closable:
		var x := UI.button("关闭", 15, 72, 34)
		x.pressed.connect(close)
		head.add_child(x)
	body = UI.vbox(8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	panel.resized.connect(_keep_on_page)
	_keep_on_page.call_deferred()
	UI.fade_in(self, 0.18)
	return body


func _keep_on_page() -> void:
	if not is_instance_valid(panel): return
	panel.position.x = clampf(panel.position.x, 12, maxf(12, UI.W - panel.size.x - 12))
	panel.position.y = clampf(panel.position.y, 12, maxf(12, UI.H - panel.size.y - 12))


func close() -> void:
	if is_queued_for_deletion(): return
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if get_children().any(func(c): return c is Modal and c.is_visible_in_tree() and not c.is_queued_for_deletion()): return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

class_name JournalPanel
extends Modal
var records: Array = []
var _days: OptionButton
var _holder: VBoxContainer

func setup(journal: Array) -> void:
	records = journal.duplicate(true)
	build("一起过过的日子", 760, 580)
	if records.is_empty():
		body.add_child(UI.wrap_label("日记从有行动记录的这一天开始保存。旧存档的过去不会补写成未曾记录的生活。", 17, UI.INK_SOFT, 700))
		return
	_days = OptionButton.new()
	for diary in records: _days.add_item("第 %d 天 · %s" % [int(diary["day"]) + 1, diary.get("date", "")])
	_days.select(records.size() - 1)
	_days.item_selected.connect(_show_day)
	body.add_child(_days)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_holder = UI.vbox(8)
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_holder)
	_show_day(records.size() - 1)

func _show_day(index: int) -> void:
	for child in _holder.get_children(): child.free()
	var diary: Dictionary = records[index]
	var view := DiaryView.new()
	_holder.add_child(view)
	view.setup(diary, 690)
	for line in diary.get("warn", []): _holder.add_child(UI.wrap_label(String(line), 14, UI.BAD, 690))

func _unhandled_input(event: InputEvent) -> void:
	if get_children().any(func(c): return c is Modal): return
	super._unhandled_input(event)

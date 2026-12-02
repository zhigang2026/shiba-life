class_name DiaryView
extends VBoxContainer
## Reuses actual daily receipts and photographs, with no invented activities.
func setup(diary: Dictionary, width: float = 440) -> void:
	add_theme_constant_override("separation", 8)
	var photos: Array = diary.get("photos", [])
	if not photos.is_empty():
		var photo := PhotoView.new()
		photo.setup(photos[-1], minf(width - 16, 420), true)
		photo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		add_child(photo)
	var actions: Array = diary.get("actions", [])
	if actions.is_empty(): add_child(UI.wrap_label("这一天没有留下可核对的行动记录。", 15, UI.INK_SOFT, width))
	for action in actions:
		var title := String(DB.ACTIONS.get(String(action.get("id", "")), {}).get("name", "陪伴"))
		var text := "%s · %s · %s" % [DB.PERIODS[clampi(int(action.get("period", 0)), 0, 3)]["name"], PhotoRecord.location(action), title]
		var toy := String(action.get("toy", ""))
		if toy != "": text += "（%s）" % String(DB.ITEMS.get(toy, {}).get("name", toy))
		add_child(UI.wrap_label(text, 15, UI.INK, width))
	var manual := photos.filter(func(p): return p.get("source", "") == "manual").size()
	add_child(UI.label("今日亲手拍摄 %d 张 · 其他留念 %d 张" % [manual, photos.size() - manual], 14, UI.INK_SOFT))
	if photos.size() > 1:
		var all := UI.button("翻看今天的照片", 15, 200, 34)
		all.pressed.connect(func():
			var gallery := PhotoGallery.new()
			var host: Node = self
			while host.get_parent() != null and not host is Modal: host = host.get_parent()
			host.add_child(gallery)
			gallery.setup(PhotoRecord.ordered(photos)))
		add_child(all)

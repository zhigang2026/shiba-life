class_name LifePlanPanel
extends Modal
var content: VBoxContainer

func setup() -> void:
	build("这一段日子的陪伴计划", 700, 540)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	content = UI.vbox(12)
	scroll.add_child(content)
	_refresh()

func _refresh() -> void:
	for c in content.get_children(): c.free()
	var chapter: Dictionary = LifePlans.CHAPTERS[G.stage_index()]
	content.add_child(UI.label("%s · %s" % [G.stage()["name"], chapter["title"]], 23, UI.ACCENT))
	content.add_child(UI.wrap_label(chapter["intro"], 17, UI.INK, 630))
	var record := G.plan_record()
	if record.is_empty():
		content.add_child(UI.wrap_label("从选择后开始记录进度；每个阶段可选一个计划。换地点、看计划都不耗时段。", 14, UI.INK_SOFT, 630))
		for route in chapter["routes"]:
			var route_id := String(route["id"])
			var b := UI.button(route["name"], 18, 630, 42)
			b.pressed.connect(func(): G.choose_plan(route_id); _refresh())
			content.add_child(b)
			var goals := PackedStringArray()
			for goal in route["goals"]: goals.append("%s %d 次" % [goal[2], goal[1]])
			content.add_child(UI.wrap_label("、".join(goals), 14, UI.INK_SOFT, 630))
	else:
		var ready := true
		for goal in G.plan_goals():
			ready = ready and goal["count"] >= goal["target"]
			content.add_child(UI.label("%s  %d / %d" % [goal["title"], mini(goal["count"], goal["target"]), goal["target"]], 18, UI.GOOD if goal["count"] >= goal["target"] else UI.INK))
		var claimed := bool(record["claimed"])
		var b := UI.button("已经完成，继续享受相伴的日常" if claimed else "完成计划：¥180 · 健康 +3 · 羁绊 +8", 17, 630, 44)
		b.disabled = claimed or not ready
		b.pressed.connect(func(): G.claim_plan(); _refresh())
		content.add_child(b)
	content.add_child(UI.wrap_label("请优先照顾它当下的需要。完成计划不会替代喂饭或治疗。下一年龄阶段会开放新的目标和互动。", 14, UI.INK_SOFT, 630))

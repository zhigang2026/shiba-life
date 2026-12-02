class_name SelfTest
## 自检与截图。
##   --selftest  数据完整性 + 用简单策略自动模拟完整一生 + 存档往返，结果写入 selftest_report.txt
##   --shots     依次打开各界面并截图到 shots/ 目录（需要窗口模式运行）

static var out := PackedStringArray()
static var fails := 0


static func wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	return "--selftest" in args or "--shots" in args


static func run(main: Node) -> void:
	G.SAVE_PATH = "res://_selftest_save.json"
	G.MEMORIAL_PATH = "res://_selftest_memorial.json"
	G.memorial = {"lives": [], "achievements": {}, "legacy": {}}
	if "--shots" in OS.get_cmdline_user_args():
		await _shots(main)
	else:
		_selftest()
		_write_report()
	for p in [G.SAVE_PATH, G.MEMORIAL_PATH]:
		G.Store.remove_files(p)
	main.get_tree().quit(1 if fails > 0 else 0)


static func _check(name: String, ok: bool, detail: String = "") -> void:
	out.append(("[OK]   " if ok else "[FAIL] ") + name + ("  " + detail if detail != "" else ""))
	if not ok:
		fails += 1


static func _write_report() -> void:
	out.append("=== 结果：%s（失败 %d 项）===" % ["全部通过" if fails == 0 else "有失败项", fails])
	var text := "\n".join(out)
	print(text)
	var f := FileAccess.open("res://selftest_report.txt", FileAccess.WRITE)
	if f:
		f.store_string(text + "\n")
		f.close()


# ================================================================== 数据与模拟
static func _selftest() -> void:
	out.append("=== 柴犬的一生 · 自检 ===")
	var games := ["timing", "rhythm", "bubbles", "frisbee", "simon", "brush", "scent", "memory", "none"]
	var bad := []
	for aid in DB.ACTIONS.keys():
		var a: Dictionary = DB.ACTIONS[aid]
		if not DB.PLACES.has(a["place"]) or not games.has(a.get("game", "")):
			bad.append(aid)
		if a.has("need_item") and a["need_item"] != "treat" and not DB.ITEMS.has(a["need_item"]):
			bad.append(aid + ":item")
		for k in a.get("fx", {}).keys():
			if not (DB.NEEDS.has(k) or k == "health"):
				bad.append(aid + ":" + k)
	_check("动作表完整（%d 个）" % DB.ACTIONS.size(), bad.is_empty(), str(bad))
	var places_with_actions := {}
	for aid in DB.ACTIONS.keys():
		places_with_actions[DB.ACTIONS[aid]["place"]] = true
	_check("每个地点都有可做的事", places_with_actions.size() == DB.PLACES.size())
	for pid in DB.PLACES.keys():
		_check("背景图 " + String(DB.PLACES[pid]["bg"]), UI.tex(String(DB.PLACES[pid]["bg"])) != null)
	var bad_var := []
	var exact_n := 0
	for pid in DB.PLACES.keys():
		for season in 4:
			for period in 4:
				var r: Dictionary = UI.place_bg(String(DB.PLACES[pid]["bg"]), season, period)
				if r["tex"] == null:
					bad_var.append("%s/%d/%d" % [pid, season, period])
				elif r["exact"]:
					exact_n += 1
	_check("背景变体查找不落空（精确命中 %d / %d）" % [exact_n, DB.PLACES.size() * 16], bad_var.is_empty(), str(bad_var))
	var bad_cg := []
	var cg_n := 0
	for e in DBEvents.MILESTONES:
		if not e.has("cg"):
			continue
		for coat in DB.COATS.keys():
			cg_n += 1
			if UI.cg_tex(String(e["cg"]), String(coat)) == null:
				bad_cg.append(String(e["cg"]) + "_" + String(coat))
	_check("里程碑插画 %d / %d" % [cg_n - bad_cg.size(), cg_n], true, "缺失走无图兜底：" + str(bad_cg.slice(0, 6)))
	var icon_n := 0
	for id in DB.ACTIONS.keys() + DB.ITEMS.keys():
		if UI.icon_tex(String(id)) != null:
			icon_n += 1
	_check("图标 %d / %d（缺失显示毛笔字）" % [icon_n, DB.ACTIONS.size() + DB.ITEMS.size()], true)
	_check("纸张纹理 " + ("已加载" if UI.asset("res://assets/ui/paper") else "缺失，用纯色"), true)
	_check("不存在的视频返回 null", UI.video("__none__") == null)
	var bad_room := []
	var room_acts := {}
	for aid in DB.ACTIONS.keys():
		if DB.ACTIONS[aid]["place"] != "home":
			continue
		var rid := DB.room_of_action(aid)
		if not DB.ROOMS.has(rid):
			bad_room.append(aid)
		room_acts[rid] = int(room_acts.get(rid, 0)) + 1
	for rid in DB.ROOM_KEYS:
		if int(room_acts.get(rid, 0)) == 0:
			bad_room.append("empty:" + rid)
	for iid in DB.ITEM_ROOM.keys():
		if not DB.ITEMS.has(iid) or not DB.ROOMS.has(DB.ITEM_ROOM[iid]):
			bad_room.append("item:" + iid)
	_check("房间数据完整（%s）" % str(room_acts), bad_room.is_empty(), str(bad_room))
	var room_bg := 0
	for rid in DB.ROOM_KEYS:
		if UI.place_bg(String(DB.ROOMS[rid]["bg"]), 3, 3)["tex"] != null:
			room_bg += 1
	_check("房间背景 %d / %d（缺失时退回原图）" % [room_bg, DB.ROOM_KEYS.size()], true)
	var spr_n := 0
	for c in DB.COAT_KEYS:
		for a in ["puppy", "adult", "senior"]:
			for p in DogView.SPRITE_W.keys():
				if UI.asset("res://assets/dog/%s_%s_%s" % [c, a, p]) != null:
					spr_n += 1
	_check("柴犬立绘 %d / %d（缺失的姿势用矢量绘制）" % [spr_n, DB.COAT_KEYS.size() * 3 * DogView.SPRITE_W.size()], true)
	var fx_keys := ["hunger", "energy", "clean", "mood", "health", "bond", "money", "social", "attach", "weight",
		"treats", "item", "cond", "flag", "flag_add", "salary", "photo", "skill"]
	var bad_ev := []
	var ids := {}
	for e in DBEvents.EVENTS + DBEvents.MILESTONES:
		if ids.has(e["id"]):
			bad_ev.append("重复:" + e["id"])
		ids[e["id"]] = true
		if e["opts"].is_empty():
			bad_ev.append(e["id"])
		for o in e["opts"]:
			for k in o.get("fx", {}).keys():
				if not fx_keys.has(k):
					bad_ev.append(e["id"] + ":" + k)
			if o.get("fx", {}).has("item") and not DB.ITEMS.has(o["fx"]["item"]):
				bad_ev.append(e["id"] + ":item")
	_check("事件表完整（随机 %d / 里程碑 %d）" % [DBEvents.EVENTS.size(), DBEvents.MILESTONES.size()], bad_ev.is_empty(), str(bad_ev))
	_check("成就表一致", DB.ACH_KEYS.size() == DB.ACHIEVEMENTS.size())
	# 年龄曲线
	G.new_game({"name": "测试"}, "standard", false)
	var a0 := G.age_at_day(0)
	var a1 := G.age_at_day(G.puppy_days())
	var a15 := G.age_at_day(G.puppy_days() + 14 * G.year_days())
	_check("年龄曲线", absf(a0 - 2.0 / 12.0) < 0.01 and absf(a1 - 1.0) < 0.01 and absf(a15 - 15.0) < 0.01, "%.2f / %.2f / %.2f" % [a0, a1, a15])
	for pace in ["standard", "compact"]:
		_simulate(pace)


static func _simulate(pace: String) -> void:
	seed(20261017 + (1 if pace == "compact" else 0))
	G.rng.seed = 20261017 + (1 if pace == "compact" else 0)
	G.new_game({"name": "小测", "coat": "sesame", "mark": "fold_ear", "quirk": "glutton", "social": 10.0, "attach": 10.0}, pace, false)
	var stages_seen := {}
	var events := 0
	var milestones := 0
	var actions := 0
	var rooms_seen := {}
	var guard := 0
	var saved_mid := false
	while not G.s["final_day"] and guard < 900:
		guard += 1
		stages_seen[G.stage_index()] = true
		# 每个时段：先决定地点，再做事
		_ai_shop()
		var pid := _ai_place()
		if pid != G.s["place"]:
			G.go(pid)
		if G.s["place"] == "home":
			G.go_room(_ai_room())
			rooms_seen[G.s["room"]] = true
		var aid := _ai_action()
		if aid != "":
			var res := G.do_action(aid, randf_range(0.4, 1.0))
			actions += 1
			var m := G.milestone_for(String(res["first"]))
			if not m.is_empty():
				G.apply_option(m["opts"][0], true, String(m["title"]))
				milestones += 1
		var e := G.pick_event("after")
		if not e.is_empty():
			G.apply_option(e["opts"][randi() % e["opts"].size()], false, String(e["title"]))
			events += 1
		if G.is_night():
			var ne := G.pick_event("night")
			if not ne.is_empty():
				G.apply_option(ne["opts"][0], false, String(ne["title"]))
				events += 1
			G.advance_period()
			var sum := G.end_day()
			for trig in sum["new_day"]:
				var mm := G.milestone_for(String(trig))
				if not mm.is_empty():
					G.apply_option(mm["opts"][0], true, String(mm["title"]))
					milestones += 1
			var me := G.pick_event("morning")
			if not me.is_empty():
				G.apply_option(me["opts"][0], false, String(me["title"]))
				events += 1
			if not saved_mid and G.stage_index() == 3:
				saved_mid = true
				var before := G.s.duplicate(true)
				G.save_game()
				var ok := G.load_game()
				var diff := []
				if not ok:
					diff.append("load_failed")
				else:
					for k in ["day", "name", "period", "treats", "vaccine_doses", "place", "room", "food", "wear"]:
						if str(G.s[k]) != str(before[k]):
							diff.append(k)
					for k in ["bond", "money", "health", "weight"]:
						if not is_equal_approx(float(G.s[k]), float(before[k])):
							diff.append(k)
					for k in ["photos", "items", "conds"]:
						if G.s[k].size() != before[k].size():
							diff.append(k)
				_check("[%s] 存档往返（中年期）" % pace, diff.is_empty(), str(diff))
				if not ok:
					G.s = before
		else:
			G.advance_period()
	var age := G.age_years()
	_check("[%s] 走完一生（第 %d 天，%s）" % [pace, int(G.s["day"]), G.age_text()], G.s["final_day"] and age >= 13.4 and age <= 18.5)
	_check("[%s] 经历全部 6 个阶段" % pace, stages_seen.size() == 6, str(stages_seen.keys()))
	_check("[%s] 动作 %d · 事件 %d · 里程碑 %d · 照片 %d" % [pace, actions, events, milestones, G.s["photos"].size()],
		actions > 100 and events > 10 and milestones >= 10)
	_check("[%s] 终章心愿 4 个" % pace, G.final_wishes().size() == 4)
	_check("[%s] 搬家后解锁全部房间，去过 %d 个房间" % [pace, rooms_seen.size()],
		G.has_flag("moved") and G.rooms_open().size() == DB.ROOM_KEYS.size() and rooms_seen.size() == DB.ROOM_KEYS.size(),
		str(rooms_seen.keys()))
	var keep := G.s.duplicate(true)
	G.s.erase("room")
	G.s["flags"].erase("moved")
	G.s["seen"]["y_move"] = 0
	G._fix_types()
	_check("[%s] 旧存档补房间字段" % pace, G.s["room"] == "living" and G.has_flag("moved"))
	G.s = keep
	var sum2 := G.life_summary()
	out.append("    结语：" + String(sum2["epilogue"]))
	out.append("    技能 %d · 公里 %.0f · 羁绊 %s · 平均健康 %.0f · 存款 ¥%d · 寿命 %.1f" % [sum2["skills"].size(), float(sum2["km"]), sum2["bond"], float(sum2["health"]), int(G.s["money"]), float(G.s["lifespan"])])
	G.delete_save()


static func _ai_shop() -> void:
	if G.s["place"] != "store":
		return
	if int(G.s["treats"]) < 3 and float(G.s["money"]) > 200:
		G.buy("treat_dental")
	for it in ["ball", "frisbee", "bed_soft", "rug", "pee_pad", "stairs", "collar_red"]:
		if not G.has_item(it) and float(G.s["money"]) > float(DB.ITEMS[it]["price"]) + 1500:
			G.buy(it)


static func _ai_place() -> String:
	if G.is_night():
		return "home" if G.s["trip"] == "" else String(G.s["place"])
	if G.s["trip"] != "":
		return String(G.s["trip"])
	if G.need("hunger") < 25.0 or (int(G.s["period"]) == 1 and not G.is_weekend()): return "home"
	if not G.needs_treatment().is_empty() and float(G.s["money"]) >= float(G.treatment_cost()):
		return "vet"
	if G.action_state("vaccine")["ok"] or (int(G.s["period"]) == 0 and G.action_state("checkup")["ok"] and int(G.s["day"]) - int(G.s["checkup_day"]) > 16):
		return "vet"
	if G.action_state("pill")["ok"]: return "home"
	var p := int(G.s["period"])
	if p == 0 and G.place_state("beach")["ok"] and float(G.s["money"]) > 8000 and randf() < 0.05:
		return "beach"
	if p == 1 and not G.is_weekend():
		return "home"
	if not G.s["walked_today"] and G.place_state("park")["ok"]:
		return "park"
	if int(G.s["treats"]) < 2 and float(G.s["money"]) > 500:
		return "store"
	return "home"


static func _ai_room() -> String:
	if int(G.s["period"]) == 1 and not G.is_weekend() and G.need("hunger") >= 25:
		return "study" if G.room_unlocked("study") else "living"
	if G.need("hunger") < 45 or G.need("clean") < 35 or G.action_state("pill")["ok"]:
		return "petroom"
	if G.need("energy") < 30:
		return "bedroom"
	if int(G.s["period"]) == 1 and not G.is_weekend():
		return "study" if G.room_unlocked("study") and randf() < 0.3 else "living"
	var open := G.rooms_open()
	return String(open[randi() % open.size()])


static func _ai_action() -> String:
	var here := G.actions_here()
	var ok := []
	for a in here:
		if a["ok"]:
			ok.append(String(a["id"]))
	if ok.is_empty():
		return ""
	if G.need("hunger") < 45 and ok.has("feed"): return "feed"
	if ok.has("work") and int(G.s["period"]) == 1: return "work"
	for pref in ["treat_ill", "vaccine", "checkup", "pill"]:
		if ok.has(pref):
			return pref
	if ok.has("work") and int(G.s["period"]) == 1:
		return "work"
	if G.need("hunger") < 45 and ok.has("feed"):
		return "feed"
	if G.need("energy") < 30 and ok.has("nap"):
		return "nap"
	if G.need("clean") < 35 and ok.has("bath"):
		return "bath"
	for pref in ["walk", "rollball", "potty", "train", "play", "waves", "hike", "sunset"]:
		if ok.has(pref) and randf() < 0.7:
			return pref
	return String(ok[randi() % ok.size()])


# ================================================================== 截图
static func _shot(main: Node, name: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := main.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
	img.save_png("res://shots/%s.png" % name)
	print("shot ", name)


static func _wait(main: Node, t: float) -> void:
	await main.get_tree().create_timer(t).timeout


static func _shots(main: Node) -> void:
	main.show_screen("title")
	await _wait(main, 1.2)
	await _shot(main, "01_title")
	main.show_screen("adopt")
	await _wait(main, 0.6)
	var adopt = main._current
	adopt._choose_ui()
	await _wait(main, 0.8)
	await _shot(main, "02_adopt")
	adopt._chosen = 0
	G.new_game({"name": "栗子", "coat": "red", "mark": "brows", "quirk": "sunny", "social": 20.0, "attach": 20.0}, "standard", false)
	adopt._first_night()
	await _wait(main, 0.8)
	await _shot(main, "02_first_night")
	adopt._views[0].pose = "sleep"
	await _wait(main, 0.4)
	await _shot(main, "02_first_night_sleep")
	# 幼犬期主界面
	G.new_game({"name": "栗子", "coat": "red", "mark": "brows", "quirk": "sunny", "social": 20.0, "attach": 20.0}, "standard", false)
	G.s["seen"]["tutorial"] = 0
	G.s["seen"]["m_first_morning"] = 0
	main.show_screen("play")
	await _wait(main, 1.5)
	await _shot(main, "03_play_puppy")
	# 小游戏
	var play = main._current
	play._on_action("bath")
	await _wait(main, 0.8)
	await _shot(main, "04_minigame_bubbles")
	if play._mini:
		play._mini._finish(0.9)
	await _wait(main, 1.5)
	for c in play._overlay.get_children():
		c.queue_free()
	# 成年期公园
	G.s["day"] = G.puppy_days() + G.year_days() * 3
	G.s["period"] = 1
	G.s["done"] = false
	G.s["last_stage"] = G.stage_index()
	G.set_flag("vaccinated")
	G.s["items"] = ["rug", "bed_soft", "plant", "lamp", "ball", "bandana_sakura"]
	G.s["wear"] = "bandana_sakura"
	G.go("park")
	main.show_screen("play")
	await _wait(main, 1.5)
	await _shot(main, "05_play_adult_park")
	play = main._current
	play._on_action("frisbee")
	G.s["items"].append("frisbee")
	await _wait(main, 0.2)
	for c in play._overlay.get_children():
		c.queue_free()
	play._busy = false
	play._on_action("frisbee")
	await _wait(main, 1.0)
	await _shot(main, "06_minigame_frisbee")
	for c in play._overlay.get_children():
		c.queue_free()
	# 老年期在家
	G.s["day"] = G.puppy_days() + G.year_days() * 12
	G.s["period"] = 2
	G.s["done"] = false
	G.s["place"] = "home"
	G.s["last_stage"] = G.stage_index()
	G.s["conds"]["cataract"] = {"days": 3, "known": true, "managed": true, "diagnosed": true}
	main.show_screen("play")
	await _wait(main, 1.5)
	await _shot(main, "07_play_senior_home")
	G.set_flag("moved")
	for rid in DB.ROOM_KEYS:
		G.s["room"] = rid
		main.show_screen("play")
		await _wait(main, 1.2)
		await _shot(main, "07_room_" + String(rid))
	G.s["room"] = "living"
	main.show_screen("play")
	await _wait(main, 0.5)
	play = main._current
	var mp := MapPanel.new()
	play._overlay.add_child(mp)
	mp.setup()
	await _wait(main, 0.6)
	await _shot(main, "08_map")
	mp.queue_free()
	var pr := ProfilePanel.new()
	play._overlay.add_child(pr)
	pr.setup()
	await _wait(main, 0.6)
	await _shot(main, "09_profile")
	pr.queue_free()
	for i in 6:
		G.s["day"] = i * 15
		G.s["place"] = ["home", "park", "beach", "mountain", "cafe", "store"][i]
		G.take_photo("测试照片 %d" % i, ["sit", "run", "lie", "stand", "sleep", "belly"][i])
	var al := AlbumPanel.new()
	play._overlay.add_child(al)
	al.setup(G.s["photos"])
	await _wait(main, 0.6)
	await _shot(main, "10_album")
	al.queue_free()
	var sh := ShopPanel.new()
	play._overlay.add_child(sh)
	sh.setup("furn")
	await _wait(main, 0.6)
	await _shot(main, "11_shop")
	sh.queue_free()
	var ev := EventDialog.new()
	play._overlay.add_child(ev)
	ev.setup(DBEvents.EVENTS[8], false)
	await _wait(main, 0.6)
	await _shot(main, "12_event")
	ev.queue_free()
	var cg_ms: Dictionary = {}
	for m in DBEvents.MILESTONES:
		if String(m.get("cg", "")) == "first_walk":
			cg_ms = m
	if not cg_ms.is_empty():
		G.s["cg"].append({"scene": "first_walk", "title": String(cg_ms["title"]), "day": 20, "age": 0.3})
		var ev2 := EventDialog.new()
		play._overlay.add_child(ev2)
		ev2.setup(cg_ms, true)
		await _wait(main, 3.0)
		await _shot(main, "12b_event_cg")
		ev2.queue_free()
	for sc in ["first_snow", "birthday5", "senior"]:
		G.s["cg"].append({"scene": sc, "title": sc, "day": 100, "age": 5.0})
	var al2 := AlbumPanel.new()
	play._overlay.add_child(al2)
	al2.setup(G.s["photos"], "相册", G.s["cg"], "red")
	await _wait(main, 0.8)
	await _shot(main, "12c_album_cg")
	al2.queue_free()
	var keep_day := int(G.s["day"])
	G.s["day"] = G.puppy_days() + G.year_days() * 4 + G.season_days() * 3
	G.s["period"] = 3
	G.s["place"] = "park"
	main.show_screen("play")
	await _wait(main, 2.0)
	await _shot(main, "12d_park_winter_night")
	G.s["day"] = keep_day
	G.s["place"] = "home"
	main.show_screen("play")
	await _wait(main, 0.5)
	play = main._current
	# 终章
	G.s["day"] = G.puppy_days() + G.year_days() * 14
	G.s["place"] = "home"
	G.s["final_day"] = true
	main.show_screen("ending")
	await _wait(main, 1.2)
	await _shot(main, "13_ending_intro")
	var ending = main._current
	ending._wish_list()
	await _wait(main, 0.8)
	await _shot(main, "14_ending_wishes")
	ending._do_wish(0)
	await _wait(main, 0.8)
	await _shot(main, "15_ending_wish")
	ending._summary()
	await _wait(main, 0.8)
	await _shot(main, "16_ending_summary")
	G.delete_save()
	main.show_screen("memorial")
	await _wait(main, 0.8)
	await _shot(main, "17_memorial")
	# 各年龄的狗
	var strip := Control.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.add_child(strip)
	var bg := ColorRect.new()
	bg.color = Color(0.96, 0.92, 0.85)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.add_child(bg)
	var ages := [0.4, 5.0, 13.0]
	var poses := [["stand", "sit", "lie", "belly"], ["walk", "stand", "sit", "sleep"], ["stand", "lie", "sit", "walk"]]
	var wears := ["collar_red", "bandana_sakura", "bell", "sweater"]
	for row in 3:
		for i in 4:
			var d := DogView.new()
			d.age = ages[row]
			d.coat = DB.COAT_KEYS[i]
			d.pose = poses[row][i]
			d.expr = "happy"
			d.wear = wears[(i + row) % 4]
			d.interactive = false
			d.position = Vector2(150 + i * 285, 200 + row * 210)
			strip.add_child(d)
	await _wait(main, 0.5)
	await _shot(main, "18_dogs")
	print("shots done")

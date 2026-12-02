extends Node
## 全局游戏状态与规则（自动加载为 G）。
## 所有数值规则都在这里；界面层只负责展示和收集玩家选择。

signal toast(text: String)
signal achievement(id: String)
signal changed
signal persistence_failed(message: String)
signal persistence_ok

const Store = preload("res://scripts/core/save_store.gd")

var SAVE_PATH := "user://life_save.json"
var MEMORIAL_PATH := "user://memorial.json"
const EVENT_COOLDOWN := 8
var SETTINGS_PATH := "user://settings.cfg"
const VERSION := 2
var last_save_error := ""
var _checkpoint_depth := 0
var _memorial_dirty := false
var _memorial_read_ok := true

var s: Dictionary = {}
var memorial: Dictionary = {"lives": [], "achievements": {}, "legacy": {}}
var settings: Dictionary = {"music": 0.6, "sfx": 0.8, "skip_games": false, "fullscreen": false, "motion": true}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	_load_memorial()
	_load_settings()


# ================================================================== 新游戏
func new_game(dog: Dictionary, pace: String, inherit: bool) -> void:
	begin_update()
	var skills := {}
	for sk in DB.SKILLS:
		skills[sk["id"]] = 0.0
	s = {
		"version": VERSION,
		"life_id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"flow": {"queue": [], "active": {}}, "ending": {}, "prologue": "",
		"earned_achievements": [], "event_receipts": {}, "last_action": {}, "request_period": "",
		"name": String(dog.get("name", "豆豆")),
		"coat": String(dog.get("coat", "red")),
		"mark": String(dog.get("mark", "brows")),
		"quirk": String(dog.get("quirk", "sunny")),
		"pace": pace,
		"day": 0, "period": 0, "place": "home", "room": "living", "trip": "",
		"needs": {"hunger": 70.0, "energy": 80.0, "clean": 75.0, "mood": 65.0},
		"health": 78.0, "weight": 45.0, "bond": 0.0,
		"nutrition": _new_nutrition(), "ending_reason": "", "story_events": {}, "plans": {},
		"social": float(dog.get("social", 0.0)), "attach": float(dog.get("attach", 0.0)),
		"money": 3000.0, "salary": 260.0,
		"food": "food_basic", "treats": 3,
		"items": [], "wear": "", "favorite_toy": "", "hidden_furniture": [],
		"skills": skills,
		"flags": {},
		"conds": {},
		"done": false,
		"walked_today": false, "pill_today": false, "treats_today": 0, "pets_today": 0,
		"alone_today": 0, "request": "",
		"photos": [], "photo_day": -1, "cg": [], "journal": [], "day_actions": [],
		"seen": {}, "seasons_seen": [0], "last_stage": 0,
		"vaccine_doses": 0, "vaccine_day": -10, "vaccine_year": 0, "dental_year": 0, "checkup_day": -99,
		"lifespan": 0.0, "final_day": false, "warned": false,
		"health_sum": 0.0, "health_days": 0,
		"stats": {"km": 0.0, "work": 0, "alone": 0, "vet": 0, "cured": 0, "birthdays": 0,
			"min_night_hunger": 100.0, "actions": {}, "places": {}, "rooms": {}, "toy_uses": {}, "trips": 0, "sick": 0},
		"log": [],
	}
	if inherit and memorial.has("legacy"):
		var lg: Dictionary = memorial["legacy"]
		for it in lg.get("items", []):
			if not s["items"].has(it):
				s["items"].append(it)
		s["money"] += float(lg.get("money", 0.0))
	unlock("adopt")
	end_update("领养")


# ================================================================== 时间与年龄
func puppy_season_days() -> int:
	return 2 if s.get("pace", "standard") == "compact" else 3


func season_days() -> int:
	return 1 if s.get("pace", "standard") == "compact" else 2


func puppy_days() -> int:
	return puppy_season_days() * 4


func year_days() -> int:
	return season_days() * 4


func age_at_day(d: int) -> float:
	var pd := puppy_days()
	if d < pd:
		return 2.0 / 12.0 + (10.0 / 12.0) * float(d) / float(pd)
	return 1.0 + float(d - pd) / float(year_days())


func age_years() -> float:
	return age_at_day(int(s["day"]))


static func age_text_for(age: float) -> String:
	var y := int(floor(age))
	var m := int(floor((age - float(y)) * 12.0))
	if y <= 0:
		return "%d 个月" % max(m, 2)
	if m == 0:
		return "%d 岁" % y
	return "%d 岁 %d 个月" % [y, m]


func age_text() -> String:
	return age_text_for(age_years())


func stage_index() -> int:
	return DB.stage_index_for_age(age_years())


func stage() -> Dictionary:
	return DB.STAGES[stage_index()]


func stage_id() -> String:
	return String(stage()["id"])


func stage_group() -> String:
	return String(stage()["g"])


func season_index() -> int:
	var d := int(s["day"])
	var pd := puppy_days()
	if d < pd:
		return int(d / puppy_season_days()) % 4
	return int((d - pd) / season_days()) % 4


func year_number() -> int:
	var d := int(s["day"])
	if d < puppy_days():
		return 1
	return 2 + int((d - puppy_days()) / year_days())


func is_weekend() -> bool:
	return int(s["day"]) % 2 == 1


func date_text() -> String:
	return "第 %d 年 · %s · %s" % [year_number(), DB.SEASONS[season_index()]["name"], "周末" if is_weekend() else "工作日"]


func period_name() -> String:
	return String(DB.PERIODS[int(s["period"])]["name"])


func is_night() -> bool:
	return int(s["period"]) == 3


# ================================================================== 属性
func need(k: String) -> float:
	return float(s["needs"][k])


func energy_cap() -> float:
	var cap := float(DB.ENERGY_CAP[stage_id()])
	if s["health"] < 40.0:
		cap -= 15.0
	return cap


func add_need(k: String, v: float) -> void:
	var cap := energy_cap() if k == "energy" else 100.0
	s["needs"][k] = clampf(need(k) + v, 0.0, cap)


func needs_avg() -> float:
	var t := 0.0
	for k in DB.NEED_KEYS:
		t += need(k)
	return t / 4.0


func has_item(id: String) -> bool:
	return s["items"].has(id)


func has_flag(f: String) -> bool:
	return bool(s["flags"].get(f, false))


func set_flag(f: String, v = true) -> void:
	s["flags"][f] = v


func skill_learned(id: String) -> bool:
	return float(s["skills"].get(id, 0.0)) >= 100.0


func skills_learned() -> int:
	var n := 0
	for sk in DB.SKILLS:
		if skill_learned(sk["id"]):
			n += 1
	return n


func current_skill() -> String:
	for sk in DB.SKILLS:
		if not skill_learned(sk["id"]):
			return String(sk["id"])
	return ""


func toy_count() -> int:
	var n := 0
	for it in s["items"]:
		if DB.ITEMS.has(it) and DB.ITEMS[it]["kind"] == "toy":
			n += 1
	return n


func furn_count() -> int:
	var n := 0
	for it in s["items"]:
		if DB.ITEMS.has(it) and DB.ITEMS[it]["kind"] == "furn":
			n += 1
	return n


func health_word() -> String:
	var h := float(s["health"])
	if h >= 80.0:
		return "很好"
	if h >= 60.0:
		return "良好"
	if h >= 40.0:
		return "一般"
	if h >= 20.0:
		return "较差"
	return "很差"


static func _new_nutrition() -> Dictionary:
	return {"low_periods": 0, "empty_periods": 0, "meals_today": 0,
		"food_health": 0.0, "deficit": 0.0, "critical_days": 0}


func care_warning() -> String:
	if float(s["health"]) <= 10.0:
		return "生命垂危：请尽快就医" + ("、喂饭" if need("hunger") < 20.0 else "")
	if float(s.get("nutrition", {}).get("deficit", 0.0)) >= 2.0:
		return "持续缺食：需要规律喂饭"
	if need("hunger") < 20.0:
		return "肚子饿了：请给它喂饭"
	return ""


func weight_word() -> String:
	var w := float(s["weight"])
	if w > 70.0:
		return "偏胖"
	if w < 25.0:
		return "偏瘦"
	return "标准"


func personality_text() -> String:
	var soc := float(s["social"])
	var att := float(s["attach"])
	var a := "外向" if soc > 30.0 else ("胆小" if soc < -30.0 else "温和")
	var b := "黏人" if att > 30.0 else ("独立" if att < -30.0 else "随性")
	return "%s · %s" % [a, b]


func kg() -> float:
	var base: float = [3.0, 7.5, 10.0, 10.0, 9.6, 8.8][stage_index()]
	if stage_index() == 0:
		base = 1.5 + 7.0 * clampf(age_years(), 0.0, 1.0)
	return base * (0.8 + float(s["weight"]) / 250.0)


func sick_conds(include_hidden: bool = false) -> Array:
	var out := []
	for id in s["conds"].keys():
		var c: Dictionary = s["conds"][id]
		if include_hidden or c.get("known", false):
			out.append(id)
	return out


func needs_treatment() -> Array:
	## 可以在医院处理的病：已发现、且未被控制
	var out := []
	for id in s["conds"].keys():
		var c: Dictionary = s["conds"][id]
		if c.get("known", false) and not c.get("managed", false):
			out.append(id)
	return out


func has_chronic_managed() -> bool:
	for id in s["conds"].keys():
		var c: Dictionary = s["conds"][id]
		if c.get("managed", false) and DB.CONDITIONS[id].get("chronic", false):
			return true
	return false


func treatment_cost() -> int:
	var t := 0
	for id in needs_treatment():
		t += int(DB.CONDITIONS[id]["cost"])
	return t


func looks_unwell() -> bool:
	if float(s["health"]) < 35.0:
		return true
	for id in s["conds"].keys():
		var c: Dictionary = s["conds"][id]
		if not c.get("managed", false) and float(DB.CONDITIONS[id]["loss"]) >= 3.0 and int(c.get("days", 0)) >= 1:
			return true
	return false


# ================================================================== 地点
func place_state(pid: String) -> Dictionary:
	var p: Dictionary = DB.PLACES[pid]
	if s["trip"] != "":
		if pid == s["trip"]:
			return {"ok": true, "reason": ""}
		return {"ok": false, "reason": "正在旅行中"}
	if pid == s["place"]:
		return {"ok": true, "reason": "就在这里"}
	if is_night() and pid != "home":
		var reason := night_outing_reason(pid)
		if reason != "": return {"ok": false, "reason": reason}
	if stage_index() < int(p.get("min_stage", 0)):
		return {"ok": false, "reason": "长大一点再去"}
	if p.has("need_flag") and not has_flag(String(p["need_flag"])):
		return {"ok": false, "reason": "打完疫苗才能去"}
	if p.get("trip", false):
		if stage_index() >= 5:
			return {"ok": false, "reason": "它更适合在家看风景"}
		if int(s["period"]) != 0:
			return {"ok": false, "reason": "旅行要一早出发"}
		if s["done"]:
			return {"ok": false, "reason": "旅行要一早出发"}
		if float(s["money"]) < float(p["cost"]):
			return {"ok": false, "reason": "旅费 ¥%d" % int(p["cost"])}
		if float(s["health"]) < 45.0 or looks_unwell() or not needs_treatment().is_empty():
			return {"ok": false, "reason": "它身体不适"}
		if need("energy") < 30.0:
			return {"ok": false, "reason": "先休息好，再去旅行"}
	return {"ok": true, "reason": ""}


func night_outing_reason(pid: String) -> String:
	if DB.PLACES[pid].get("trip", false): return "旅行需早晨出发"
	if pid not in ["park", "cafe"]: return "夜间休息中 · 夜景见画册"
	if stage_index() == 0: return "幼犬夜里在家更安心"
	if stage_index() >= 5: return "它更适合在家看夜景"
	if float(s["health"]) < 45.0 or looks_unwell() or not needs_treatment().is_empty(): return "身体不适，先在家休息"
	if need("energy") < (18.0 if pid == "park" else 12.0): return "今晚有点累，先在家休息"
	return ""


func go(pid: String) -> bool:
	var st := place_state(pid)
	if not st["ok"]:
		return false
	if pid == s["place"]:
		return true
	begin_update()
	var p: Dictionary = DB.PLACES[pid]
	if p.get("trip", false):
		s["money"] -= float(p["cost"])
		s["trip"] = pid
		s["stats"]["trips"] = int(s["stats"]["trips"]) + 1
		unlock(pid)
		take_photo("和%s去%s旅行" % [s["name"], p["name"]], "stand", pid)
	s["place"] = pid
	if pid == "home":
		s["room"] = "living"
	_count("places", pid)
	end_update("地点与旅行")
	changed.emit()
	return true


# ================================================================== 房间
func room_unlocked(rid: String) -> bool:
	return not DB.ROOMS[rid].get("need_move", false) or has_flag("moved")


func rooms_open() -> Array:
	return DB.ROOM_KEYS.filter(func(r): return room_unlocked(r))


## 在家里换房间，不耗时间
func go_room(rid: String) -> bool:
	if s["place"] != "home" or not DB.ROOMS.has(rid) or not room_unlocked(rid):
		return false
	if rid != s["room"]:
		s["room"] = rid
		checkpoint("换房间")
		changed.emit()
	return true


func pay_rate(aid: String) -> float:
	var a: Dictionary = DB.ACTIONS[aid]
	return float(a.get("pay", 0.6 if a.get("remote", false) else 1.0))


# ================================================================== 动作
func action_state(aid: String) -> Dictionary:
	var a: Dictionary = DB.ACTIONS[aid]
	var si := stage_index()
	if a.has("stages") and not a["stages"].has(si):
		return {"ok": false, "hidden": true, "reason": ""}
	if aid == "memory" and not LifePlans.has_memory(s):
		return {"ok": false, "hidden": false, "reason": "先积累一起生活的回忆"}
	if a.has("need_flag_not") and has_flag(String(a["need_flag_not"])):
		return {"ok": false, "hidden": true, "reason": ""}
	if a.get("need_chronic", false) and not has_chronic_managed():
		return {"ok": false, "hidden": true, "reason": ""}
	if a.has("need_no_cond") and s["conds"].has(a["need_no_cond"]):
		return {"ok": false, "hidden": true, "reason": ""}
	if s["done"]:
		return {"ok": false, "hidden": false, "reason": "本时段已忙过"}
	var periods: Array = a.get("periods", [0, 1, 2])
	if not periods.has(int(s["period"])):
		var reason := "夜里不适合"
		if periods == [3]: reason = "夜晚可选"
		elif periods == [2]: reason = "傍晚可选"
		elif periods == [2, 3]: reason = "傍晚或夜晚可选"
		return {"ok": false, "hidden": false, "reason": reason}
	if a.has("seasons") and not a["seasons"].has(season_index()):
		return {"ok": false, "hidden": false, "reason": "这个季节没有"}
	if a.get("weekday", false) and is_weekend():
		return {"ok": false, "hidden": false, "reason": "今天是周末"}
	if a.get("work", false) and s["trip"] != "":
		return {"ok": false, "hidden": false, "reason": "旅行中"}
	if aid == "pill" and s["pill_today"]:
		return {"ok": false, "hidden": false, "reason": "今天已经吃过药"}
	if a.has("need_item"):
		var ni := String(a["need_item"])
		if ni == "treat":
			if int(s["treats"]) <= 0:
				return {"ok": false, "hidden": false, "reason": "零食吃完了，去宠物店买"}
		elif not has_item(ni):
			return {"ok": false, "hidden": false, "reason": "需要「%s」" % DB.ITEMS[ni]["name"]}
	if a.get("vaccine", false):
		if int(s["vaccine_doses"]) < 3:
			if int(s["day"]) - int(s["vaccine_day"]) < 2:
				return {"ok": false, "hidden": false, "reason": "两针之间要隔一段时间"}
		elif int(floor(age_years())) <= int(s["vaccine_year"]):
			return {"ok": false, "hidden": false, "reason": "今年已经打过了"}
	if a.get("dental", false) and int(floor(age_years())) <= int(s["dental_year"]):
		return {"ok": false, "hidden": false, "reason": "今年已经洗过牙"}
	if a.get("need_sick", false):
		if needs_treatment().is_empty():
			return {"ok": false, "hidden": false, "reason": "现在没有需要治疗的病"}
		if float(s["money"]) < float(treatment_cost()):
			return {"ok": false, "hidden": false, "reason": "需要 ¥%d" % treatment_cost()}
	if a.has("cost") and float(s["money"]) < float(a["cost"]):
		return {"ok": false, "hidden": false, "reason": "需要 ¥%d" % int(a["cost"])}
	if a.has("energy_min") and need("energy") < float(a["energy_min"]):
		return {"ok": false, "hidden": false, "reason": "它太累了"}
	if aid in ["night_walk", "cafe_evening"]:
		var reason := night_outing_reason(String(a["place"]))
		if reason != "": return {"ok": false, "hidden": false, "reason": reason}
	var fx: Dictionary = a.get("fx", {})
	if float(fx.get("energy", 0.0)) < -10.0 and need("energy") < 12.0:
		return {"ok": false, "hidden": false, "reason": "它太累了，先休息"}
	if aid == "walk" and s["conds"].has("arthritis") and si >= 5 and not has_item("wheelchair"):
		return {"ok": false, "hidden": false, "reason": "走不动了（需要轮椅）"}
	return {"ok": true, "hidden": false, "reason": ""}


func actions_here() -> Array:
	var out := []
	for aid in DB.ACTIONS.keys():
		var a: Dictionary = DB.ACTIONS[aid]
		if String(a["place"]) != String(s["place"]):
			continue
		if s["place"] == "home" and DB.room_of_action(aid) != String(s["room"]):
			continue
		var st := action_state(aid)
		if st["hidden"]:
			continue
		out.append({"id": aid, "ok": st["ok"], "reason": st["reason"]})
	return out


func action_cost(aid: String) -> int:
	var a: Dictionary = DB.ACTIONS[aid]
	if aid == "feed":
		var food_id := String(s["food"])
		if float(s["money"]) < float(DB.ITEMS[food_id]["meal_cost"]): food_id = "food_basic"
		return int(DB.ITEMS[food_id]["meal_cost"])
	if a.get("need_sick", false):
		return treatment_cost()
	return int(a.get("cost", 0))


func plan_record() -> Dictionary:
	return s.get("plans", {}).get(str(stage_index()), {})


func choose_plan(route_id: String) -> bool:
	if s["final_day"] or not plan_record().is_empty(): return false
	var chapter: Dictionary = LifePlans.CHAPTERS[stage_index()]
	for route in chapter["routes"]:
		if route["id"] == route_id:
			s["plans"][str(stage_index())] = {"route": route_id, "actions": s["stats"]["actions"].duplicate(true),
				"camera": camera_count(), "trips": int(s["stats"]["trips"]), "claimed": false}
			checkpoint("选择陪伴计划")
			changed.emit()
			return true
	return false


func camera_count() -> int:
	return s["photos"].filter(func(p): return p.get("source", "") == "manual").size()


func plan_goals() -> Array:
	var record := plan_record()
	if record.is_empty(): return []
	var goals := []
	for route in LifePlans.CHAPTERS[stage_index()]["routes"]:
		if route["id"] != record["route"]: continue
		for goal in route["goals"]:
			var key := String(goal[0])
			var count := 0
			if key == "camera": count = camera_count() - int(record["camera"])
			elif key == "trips": count = int(s["stats"]["trips"]) - int(record["trips"])
			else: count = int(s["stats"]["actions"].get(key, 0)) - int(record["actions"].get(key, 0))
			goals.append({"id": key, "title": goal[2], "target": int(goal[1]), "count": maxi(0, count)})
	return goals


func claim_plan() -> bool:
	if s["final_day"]: return false
	var record := plan_record()
	var goals := plan_goals()
	if record.get("claimed", false) or goals.is_empty() or goals.any(func(g): return g["count"] < g["target"]): return false
	begin_update()
	record["claimed"] = true
	s["money"] = float(s["money"]) + 180.0
	s["health"] = minf(100.0, float(s["health"]) + 3.0)
	add_bond(8.0)
	end_update("完成陪伴计划")
	changed.emit()
	return true


## 执行动作，q 为小游戏质量 0~1。返回 {say, notes}
func do_action(aid: String, q: float, expected_slot: String = "") -> Dictionary:
	if (expected_slot != "" and expected_slot != period_key()) or not action_state(aid)["ok"]:
		return {"say": "这个时段已经结算过了。", "notes": [], "first": "", "applied": false}
	begin_update()
	var a: Dictionary = DB.ACTIONS[aid]
	var notes: Array = []
	var mult := 0.6 + 0.6 * clampf(q, 0.0, 1.0)
	var si := stage_index()
	var quirk := String(s["quirk"])
	var hunger_before := need("hunger")
	if aid == "feed" and s["food"] != "food_basic" and float(s["money"]) < float(DB.ITEMS[s["food"]]["meal_cost"]):
		s["food"] = "food_basic"
		notes.append("钱不够了，这一餐换回普通狗粮")
	# 花费
	var cost := action_cost(aid)
	if cost > 0:
		s["money"] -= float(cost)
		notes.append("-¥%d" % cost)
	# 基础效果
	var fx: Dictionary = a.get("fx", {}).duplicate()
	if aid == "play":
		fx["mood"] = float(fx["mood"]) + _best_toy_bonus()
	if aid == "brush" and (season_index() == 0 or season_index() == 2):
		fx["clean"] = float(fx["clean"]) * 2.0
		notes.append("换毛季")
	if aid == "socialize":
		var soc := float(s["social"])
		if soc > 30.0:
			fx["mood"] = float(fx["mood"]) + 6.0
		elif soc < -30.0:
			fx["mood"] = float(fx["mood"]) - 12.0
			notes.append("它有点害怕")
	if (aid == "sunbath" or aid == "sunbath_home") and quirk == "sunny":
		fx["mood"] = float(fx["mood"]) + 8.0
	if aid == "treat" and quirk == "glutton":
		fx["mood"] = float(fx["mood"]) + 6.0
	if aid == "dig" and quirk == "digger":
		fx["mood"] = float(fx["mood"]) + 10.0
	if aid == "cuddle" and quirk == "scream" and si <= 3:
		fx["mood"] = float(fx["mood"]) - 6.0
		notes.append("柴犬尖叫")
	if a["place"] == "vet" and float(s["social"]) < -30.0:
		fx["mood"] = float(fx.get("mood", 0.0)) - 5.0
	if si >= 4 and float(fx.get("energy", 0.0)) < 0.0:
		fx["energy"] = float(fx["energy"]) * 1.4
	for k in fx.keys():
		var v := float(fx[k])
		if v > 0.0:
			v *= mult
		if DB.NEED_KEYS.has(k):
			add_need(k, v)
		elif k == "health":
			s["health"] = clampf(float(s["health"]) + v, 0.0, 100.0)
	if a.has("weight"):
		s["weight"] = clampf(float(s["weight"]) + float(a["weight"]), 0.0, 100.0)
	if a.has("social"):
		var sm := 2.0 if si == 0 else 1.0
		s["social"] = clampf(float(s["social"]) + float(a["social"]) * sm, -100.0, 100.0)
	if aid == "cuddle":
		s["attach"] = clampf(float(s["attach"]) + 1.5, -100.0, 100.0)
	# 羁绊
	var bmul := 1.1 if float(s["attach"]) > 30.0 else 1.0
	add_bond(float(a.get("bond", 0.0)) * mult * bmul)
	# 专门逻辑
	match aid:
		"feed":
			var n: Dictionary = s["nutrition"]
			n["meals_today"] = int(n["meals_today"]) + 1
			# Food quality only helps when eaten; extra meals cannot stack unlimited health.
			if int(n["meals_today"]) <= 2:
				n["food_health"] = float(n["food_health"]) + float(DB.ITEMS[s["food"]]["health"]) * 0.5
			if hunger_before > 65.0:
				s["weight"] = clampf(float(s["weight"]) + 1.2, 0.0, 100.0)
				notes.append("已经吃饱了，这一餐有些多")
		"treat":
			s["treats"] = int(s["treats"]) - 1
			s["treats_today"] = int(s["treats_today"]) + 1
		"potty":
			var pg := float(s["flags"].get("potty_progress", 0.0)) + 22.0 * mult + (12.0 if has_item("pee_pad") else 0.0)
			s["flags"]["potty_progress"] = pg
			if pg >= 100.0:
				set_flag("potty_trained")
				notes.append("学会定点上厕所了！")
				unlock("potty")
				take_photo("%s学会了在尿垫上上厕所" % s["name"], "sit")
		"train":
			notes.append(_train(q))
		"pill":
			s["pill_today"] = true
		"vaccine":
			if int(s["vaccine_doses"]) < 3:
				s["vaccine_doses"] = int(s["vaccine_doses"]) + 1
				s["vaccine_day"] = int(s["day"])
				notes.append("疫苗 %d/3" % int(s["vaccine_doses"]))
				if int(s["vaccine_doses"]) >= 3:
					set_flag("vaccinated")
					s["vaccine_year"] = int(floor(age_years()))
					notes.append("可以去公园了！")
					unlock("vaccinated")
			else:
				s["vaccine_year"] = int(floor(age_years()))
		"dental":
			s["dental_year"] = int(floor(age_years()))
			if s["conds"].has("dental"):
				s["conds"].erase("dental")
				notes.append("牙周病治好了")
		"checkup":
			s["checkup_day"] = int(s["day"])
			notes.append(_checkup())
		"treat_ill":
			notes.append(_treat())
		"neuter":
			set_flag("neutered")
		"work", "remote", "home_office":
			var pay := float(s["salary"]) * pay_rate(aid)
			s["money"] += pay
			s["stats"]["work"] = int(s["stats"]["work"]) + 1
			notes.append("+¥%d" % int(pay))
			if aid == "work":
				_alone_effect(notes)
		"chat":
			notes.append("小知识：" + String(DB.TIPS[rng.randi() % DB.TIPS.size()]))
	if a.has("km"):
		s["stats"]["km"] = float(s["stats"]["km"]) + float(a["km"])
	if a.get("walk", false) or aid in ["frisbee", "rollball", "hike", "waves", "socialize"]:
		s["walked_today"] = true
	if a.get("photo", false) and rng.randf() < 0.6:
		take_photo(_photo_caption(aid), _pose_for(aid))
	if a["place"] == "vet":
		s["stats"]["vet"] = int(s["stats"]["vet"]) + 1
	_count("actions", aid)
	if s["place"] == "home": _count("rooms", String(s["room"]))
	var used_toy := toy_for(aid)
	if used_toy != "":
		_count("toy_uses", used_toy)
		s["favorite_toy"] = favorite_toy_id()
	s["day_actions"].append({"id": aid, "period": int(s["period"]), "place": s["place"], "room": s["room"] if s["place"] == "home" else "", "toy": used_toy})
	s["done"] = true
	var first_key := "first:" + aid
	var say := _pick_line(a)
	_check_progress_achievements()
	var result := {"say": say, "notes": notes, "first": first_key, "applied": true}
	s["last_action"] = result.duplicate(true)
	end_update("动作结算")
	changed.emit()
	return result


func _pick_line(a: Dictionary) -> String:
	var lines: Dictionary = a.get("lines", {})
	var g := stage_group()
	var arr: Array = lines.get(g, [])
	if arr.is_empty():
		for k in ["a", "o", "y"]:
			if lines.has(k):
				arr = lines[k]
				break
	if arr.is_empty():
		return ""
	return String(arr[rng.randi() % arr.size()])


func _best_toy_bonus() -> float:
	var toy := toy_for("play")
	return float(DB.ITEMS[toy].get("play", 0.0)) if toy != "" else 0.0


func _train(q: float) -> String:
	var sid := current_skill()
	if sid == "":
		add_need("mood", 6.0)
		return "它已经学会了所有本领，复习一遍。"
	var sk := DB.skill_def(sid)
	var gain := 40.0 * (0.4 + q) * float(stage()["train"]) / float(sk["diff"])
	if float(s["social"]) < -40.0:
		gain *= 0.85
	s["skills"][sid] = minf(100.0, float(s["skills"][sid]) + gain)
	if skill_learned(sid):
		take_photo("%s学会了「%s」" % [s["name"], sk["name"]], "sit")
		if skills_learned() >= 3:
			unlock("skill3")
		if skills_learned() >= 10:
			unlock("skill10")
		return "学会了「%s」！" % sk["name"]
	return "「%s」进度 %d%%" % [sk["name"], int(s["skills"][sid])]


func _checkup() -> String:
	var found := []
	for id in s["conds"].keys():
		var c: Dictionary = s["conds"][id]
		if not c.get("diagnosed", false):
			c["known"] = true
			c["diagnosed"] = true
			found.append(String(DB.CONDITIONS[id]["name"]))
	if found.is_empty():
		return "体检结果：一切正常（健康%s）" % health_word()
	return "体检发现：" + "、".join(found)


func _treat() -> String:
	var names := []
	for id in needs_treatment():
		var d: Dictionary = DB.CONDITIONS[id]
		var c: Dictionary = s["conds"][id]
		names.append(String(d["name"]))
		if d.get("chronic", false) or d.get("incurable", false):
			c["managed"] = true
			c["diagnosed"] = true
		else:
			s["conds"].erase(id)
			s["stats"]["cured"] = int(s["stats"]["cured"]) + 1
			if float(d["loss"]) >= 3.0:
				unlock("cured")
	s["health"] = clampf(float(s["health"]) + 6.0, 0.0, 100.0)
	var txt := "治疗了：" + "、".join(names)
	if has_chronic_managed():
		txt += "（慢性病需要每天喂药）"
	return txt


func _alone_effect(notes: Array) -> void:
	var loss := 10.0
	var att := float(s["attach"])
	if att > 30.0:
		loss += 5.0
	elif att < -30.0:
		loss -= 4.0
	if has_flag("busy"):
		loss += 3.0
	for it in s["items"]:
		if DB.ITEMS.has(it) and DB.ITEMS[it].get("comfort", false):
			loss -= 3.0
			break
	add_need("mood", -maxf(loss, 2.0))
	s["alone_today"] = int(s["alone_today"]) + 1
	s["stats"]["alone"] = int(s["stats"]["alone"]) + 1
	s["attach"] = clampf(att - 1.0, -100.0, 100.0)
	notes.append("它独自在家")


func add_bond(v: float) -> void:
	var before := DB.bond_level(float(s["bond"]))
	s["bond"] = maxf(0.0, float(s["bond"]) + v)
	var after := DB.bond_level(float(s["bond"]))
	if after > before:
		toast.emit("羁绊提升：「%s」" % DB.BOND_LV[after]["name"])
		if after >= 3:
			unlock("bond_family")
		if after >= 4:
			unlock("bond_max")


func _count(group: String, key: String) -> void:
	var d: Dictionary = s["stats"][group]
	d[key] = int(d.get(key, 0)) + 1


# ================================================================== 抚摸与小心思
func pet(region: String) -> Dictionary:
	begin_update()
	var si := stage_index()
	var quirk := String(s["quirk"])
	var res := {"text": "", "pose": "", "heart": true}
	s["pets_today"] = int(s["pets_today"]) + 1
	var fresh := int(s["pets_today"]) <= 5
	if quirk == "scream" and region == "body" and rng.randf() < 0.35 and si <= 3:
		res["text"] = "它叫了一声，往旁边让了让。先给它一点空间。"
		res["heart"] = false
		add_need("mood", -1.0)
		end_update("抚摸")
		return res
	if fresh:
		add_bond(0.6)
		add_need("mood", 2.0)
	match region:
		"head":
			res["text"] = ["它眯起了眼睛", "它把头往你手心里拱", "耳朵向后贴成了飞机耳"][rng.randi() % 3]
		"belly":
			if float(s["social"]) > 10.0 or float(s["bond"]) > 220.0:
				res["text"] = "它翻过来露出肚皮"
				res["pose"] = "belly"
			else:
				res["text"] = "它躲开了，还不太习惯"
				res["heart"] = false
		_:
			res["text"] = ["尾巴摇了起来", "它舔了舔你的手", "它靠了过来"][rng.randi() % 3]
	if si >= 5:
		res["text"] = ["它慢慢地摇了摇尾巴", "它把下巴放在你手上", "它闻了闻你，安心地闭上眼"][rng.randi() % 3]
	end_update("抚摸")
	return res


func roll_request() -> String:
	## 每个时段开始时，它可能会主动表达需求
	if s["final_day"]:
		return ""
	if s.get("request_period", "") == period_key():
		return String(s["request"])
	var low := ""
	var lowv := 55.0
	for k in DB.NEED_KEYS:
		if need(k) < lowv:
			lowv = need(k)
			low = k
	if low == "" and rng.randf() < 0.25:
		low = "play"
	elif low != "" and rng.randf() > 0.7:
		low = ""
	s["request"] = low
	s["request_period"] = period_key()
	checkpoint("主动请求")
	return low


func answer_request() -> String:
	var r := String(s["request"])
	if r == "":
		return ""
	begin_update()
	s["request"] = ""
	add_bond(1.0)
	add_need("mood", 3.0)
	end_update("回应请求")
	match r:
		"hunger": return "你读懂了：它饿了"
		"energy": return "你读懂了：它困了"
		"clean": return "你读懂了：它身上痒痒"
		"mood": return "你读懂了：它想要你陪"
	return "你读懂了：它想玩"


# ================================================================== 时段推进
## 做完一件事后推进时段；返回 true 表示一天结束
func advance_period() -> bool:
	if int(s["period"]) >= 4:
		return true
	begin_update()
	_period_decay()
	s["done"] = false
	s["period"] = int(s["period"]) + 1
	if int(s["period"]) >= 4:
		end_update("日末等待结算")
		return true
	if is_night() and s["place"] != "home" and s["trip"] == "" and night_outing_reason(String(s["place"])) != "":
		s["place"] = "home"
		s["room"] = "living"
		toast.emit("今晚先回家休息，也可以在家看夜景。")
	s["last_action"] = {}
	end_update("时段切换")
	changed.emit()
	return false


func skip_period() -> bool:
	s["done"] = true
	return advance_period()


func _period_decay() -> void:
	var dec: Dictionary = DB.DECAY[stage_id()]
	for k in DB.NEED_KEYS:
		var v := float(dec[k])
		if k == "mood" and float(s["health"]) < 40.0:
			v += 2.0
		add_need(k, -v)
	# Count only a completed game period, never real time, UI frames or reloads.
	var n: Dictionary = s["nutrition"]
	if need("hunger") <= 0.0:
		n["empty_periods"] = int(n["empty_periods"]) + 1
	elif need("hunger") < 20.0:
		n["low_periods"] = int(n["low_periods"]) + 1


func _nutrition_day(warn: Array) -> float:
	var n: Dictionary = s["nutrition"]
	var stress := clampf((float(n["empty_periods"]) + float(n["low_periods"]) * 0.5) / 4.0, 0.0, 1.0)
	var previous := float(n["deficit"])
	n["deficit"] = minf(6.0, previous + stress) if stress >= 0.5 else maxf(0.0, previous - 0.75)
	var deficit := float(n["deficit"])
	if stress >= 0.25:
		s["weight"] = clampf(float(s["weight"]) - (2.0 + stress * 4.0 + minf(deficit, 4.0)), 0.0, 100.0)
		warn.append("进食不足，体重正在下降；零食不能代替正餐")
	elif int(n["meals_today"]) > 0:
		var w := float(s["weight"])
		var gain := minf(1.5, 45.0 - w) if w < 45.0 else (0.4 if not s["walked_today"] else 0.0)
		if has_flag("neutered"): gain += 0.15
		s["weight"] = clampf(w + gain, 0.0, 100.0)
	if deficit >= 2.0:
		warn.append("持续缺食正在损害健康；继续不喂饭，可能提前失去它")
	var recovery := 2.0 if int(n["meals_today"]) > 0 and stress == 0.0 and previous > 0.0 else 0.0
	return float(n["food_health"]) + recovery - stress * (4.0 + deficit * 4.0)


## 一天结束。返回总结字典，界面据此显示日结算
func end_day() -> Dictionary:
	begin_update()
	var sum := {"lines": [], "warn": [], "day": int(s["day"]), "photo": null,
		"scene": {"place": s["place"], "room": s["room"], "season": season_index(), "period": 3}}
	var lines: Array = sum["lines"]
	var warn: Array = sum["warn"]
	var si := stage_index()
	var nutrition_health := _nutrition_day(warn)
	# 夜间：饥饿检查
	var hunger_night := need("hunger")
	s["stats"]["min_night_hunger"] = minf(float(s["stats"]["min_night_hunger"]), hunger_night)
	if hunger_night < 20.0:
		add_need("mood", -8.0)
		s["health"] = float(s["health"]) - 1.5
		warn.append("它饿着肚子睡着了")
	# 散步
	if not s["walked_today"] and si >= 1 and si <= 4 and s["trip"] == "":
		add_need("mood", -8.0)
		s["health"] = float(s["health"]) - 0.8
		warn.append("今天没出门，它憋坏了")
	elif s["walked_today"]:
		s["weight"] = clampf(float(s["weight"]) - 0.3, 0.0, 100.0)
	if float(s["money"]) < 0.0:
		warn.append("存款见底了，去上班吧")
	# 健康
	var hd := (needs_avg() - 50.0) * 0.05 + nutrition_health
	for it in s["items"]:
		if DB.ITEMS.has(it):
			hd += float(DB.ITEMS[it].get("health", 0.0)) if DB.ITEMS[it]["kind"] == "furn" else 0.0
			if DB.ITEMS[it]["kind"] == "furn":
				add_need("mood", float(DB.ITEMS[it].get("mood", 0.0)))
	var w := float(s["weight"])
	if w > 72.0:
		hd -= 0.8
	elif w < 22.0:
		hd -= 0.5
	hd -= [0.0, 0.0, 0.0, 0.15, 0.4, 0.8][si]
	if int(s["treats_today"]) >= 3:
		s["weight"] = clampf(w + 1.5, 0.0, 100.0)
	# 疾病
	for id in s["conds"].keys():
		var c: Dictionary = s["conds"][id]
		var d: Dictionary = DB.CONDITIONS[id]
		c["days"] = int(c.get("days", 0)) + 1
		var loss := float(d["loss"])
		if c.get("managed", false):
			if d.get("chronic", false) and not s["pill_today"]:
				hd -= loss
				warn.append("今天忘了给它喂药（%s）" % d["name"])
			elif d.get("chronic", false):
				hd -= loss * 0.2
		else:
			var sev := 1.0 + minf(float(c["days"]) * 0.15, 1.5)
			hd -= loss * sev
			if not c.get("known", false) and int(c["days"]) >= 1:
				c["known"] = true
			if c.get("known", false):
				warn.append("症状：" + String(d["sym"]))
	s["health"] = clampf(float(s["health"]) + hd, 0.0, 100.0)
	var nutrition: Dictionary = s["nutrition"]
	nutrition["critical_days"] = int(nutrition["critical_days"]) + 1 if float(s["health"]) <= 10.0 else 0
	if int(nutrition["critical_days"]) > 0:
		warn.append("生命垂危！请尽快就医并恢复进食；继续恶化会提前结束这一生")
	s["health_sum"] = float(s["health_sum"]) + float(s["health"])
	s["health_days"] = int(s["health_days"]) + 1
	_roll_condition()
	# 羁绊日增长
	add_bond(maxf(0.0, needs_avg() - 50.0) * 0.06)
	# 夜间恢复
	var sleep_bonus := 0.0
	for it in s["items"]:
		if DB.ITEMS.has(it):
			sleep_bonus = maxf(sleep_bonus, float(DB.ITEMS[it].get("sleep", 0.0)))
	var sleep_recovery := 12.0 if hunger_night <= 0.0 else (26.0 if hunger_night < 20.0 else 42.0)
	add_need("energy", sleep_recovery + sleep_bonus)
	add_need("hunger", -8.0)
	add_need("clean", -2.0)
	# 总结文本
	lines.append("心情：%s" % _mood_word())
	lines.append("健康：%s   体重：%s（%.1f kg）" % [health_word(), weight_word(), kg()])
	lines.append("羁绊：%s" % DB.bond_name(float(s["bond"])))
	if s["trip"] != "":
		lines.append("从%s回来了，它在车上睡得很香。" % DB.PLACES[s["trip"]]["name"])
	var today: Array = s["photos"].filter(func(p): return int(p.get("day", -1)) == int(s["day"]))
	var diary := {"day": int(s["day"]), "date": date_text(), "actions": s["day_actions"].duplicate(true), "photos": today.duplicate(true), "lines": lines.duplicate(), "warn": warn.duplicate()}
	sum["diary"] = diary
	sum["photo"] = today[-1] if not today.is_empty() else null
	s["journal"].append(diary)
	if s["journal"].size() > 180: s["journal"].pop_front()
	s["day_actions"] = []
	# 推进到第二天
	s["day"] = int(s["day"]) + 1
	s["period"] = 0
	if s["place"] != "home":
		s["room"] = "living"
	s["place"] = "home"
	s["trip"] = ""
	s["done"] = false
	s["walked_today"] = false
	s["pill_today"] = false
	s["treats_today"] = 0
	s["pets_today"] = 0
	s["alone_today"] = 0
	s["request"] = ""
	s["request_period"] = ""
	s["last_action"] = {}
	for key in ["low_periods", "empty_periods", "meals_today"]: nutrition[key] = 0
	nutrition["food_health"] = 0.0
	sum["new_day"] = _on_new_day()
	if s["final_day"] and s["ending_reason"] != "old_age":
		warn.append(("它没能等到暮年。" if stage_index() < 5 else "它的身体没能撑下去。") + "接下来，请陪它走过最后的时光。")
	_check_progress_achievements()
	end_update("日结算")
	changed.emit()
	return sum


func _mood_word() -> String:
	var m := needs_avg()
	if m >= 80.0:
		return "非常开心"
	if m >= 60.0:
		return "不错"
	if m >= 40.0:
		return "有点低落"
	return "很难过"


func _roll_condition() -> void:
	var si := stage_index()
	var cands := []
	for id in DB.CONDITIONS.keys():
		if s["conds"].has(id):
			continue
		var d: Dictionary = DB.CONDITIONS[id]
		if si < int(d["min"]) or si > int(d["max"]):
			continue
		var p := float(d["chance"])
		match id:
			"parvo":
				p = 0.03 if int(s["vaccine_doses"]) < 3 and int(s["day"]) > 3 else 0.0
			"worms":
				p = 0.015 if int(s["checkup_day"]) < 0 else 0.002
			"skin":
				p = 0.2 if need("clean") < 30.0 else (0.02 if need("clean") < 50.0 else 0.002)
			"stomach":
				p = 0.12 if (int(s["treats_today"]) >= 3 or float(s["weight"]) > 78.0) else 0.004
			"ear":
				p = 0.07 if (season_index() == 1 and need("clean") < 45.0) else 0.002
			"dental":
				var yrs: float = floor(age_years()) - float(s["dental_year"])
				p = 0.004 * maxf(0.0, yrs - 1.0)
			"pancreas":
				p = 0.04 if float(s["weight"]) > 75.0 else 0.002
			"arthritis":
				if float(s["weight"]) > 65.0:
					p *= 1.6
				if has_item("stairs"):
					p *= 0.6
		if has_flag("neutered") and id in ["pancreas", "kidney"]:
			p *= 0.8
		if float(s["health"]) > 80.0:
			p *= 0.7
		if p > 0.0:
			cands.append([id, p])
	cands.shuffle()
	for c in cands:
		if rng.randf() < float(c[1]):
			s["conds"][c[0]] = {"days": 0, "known": false, "managed": false, "diagnosed": false}
			s["stats"]["sick"] = int(s["stats"]["sick"]) + 1
			return


## 新的一天开始时的检查：阶段变化、生日、季节、寿命。返回需要弹出的里程碑 id 列表
func _on_new_day() -> Array:
	var out := []
	# A full day of warning and opportunities to recover precedes an early ending.
	if float(s["health"]) <= 0.0 and int(s["nutrition"]["critical_days"]) >= 2:
		s["final_day"] = true
		s["ending_reason"] = "malnutrition" if float(s["nutrition"]["deficit"]) >= 2.0 else "illness"
		return out
	var si := stage_index()
	var age := age_years()
	var prev_age := age_at_day(int(s["day"]) - 1)
	if si != int(s["last_stage"]):
		s["last_stage"] = si
		out.append("stage:%d" % si)
		if si == 5 and float(s["lifespan"]) <= 0.0:
			_decide_lifespan()
	if int(floor(age)) > int(floor(prev_age)) and int(floor(age)) >= 1:
		var y := int(floor(age))
		s["stats"]["birthdays"] = y
		out.append("age:%d" % y)
		out.append("year:%d" % y)
		if y >= 5:
			unlock("birthday5")
		if y >= 10:
			unlock("birthday10")
		if y >= 15:
			unlock("age15")
		if y >= 16:
			unlock("age16")
	var se := season_index()
	if not s["seasons_seen"].has(se):
		s["seasons_seen"].append(se)
		out.append("season_first:%d" % se)
	out.append("day:%d" % int(s["day"]))
	if si == 5 and float(s["lifespan"]) > 0.0:
		if age >= float(s["lifespan"]):
			s["final_day"] = true
			s["ending_reason"] = "old_age"
		elif age >= float(s["lifespan"]) - 0.4 and not s["warned"]:
			s["warned"] = true
			toast.emit("它最近睡得越来越多了……")
	return out


func _decide_lifespan() -> void:
	var avg_h := float(s["health_sum"]) / maxf(1.0, float(s["health_days"]))
	var base := 14.0 + rng.randf() * 1.5
	var bonus := clampf((avg_h - 60.0) / 14.0, -1.5, 1.5)
	s["lifespan"] = maxf(13.5, base + bonus)


func lifetime_health() -> float:
	return float(s["health_sum"]) / maxf(1.0, float(s["health_days"]))


# ================================================================== 事件
func event_cond_ok(cond: String) -> bool:
	if cond == "":
		return true
	if cond.begins_with("quirk:"):
		return s["quirk"] == cond.substr(6)
	if cond.begins_with("has:"):
		return s["conds"].has(cond.substr(4))
	match cond:
		"alone": return int(s["alone_today"]) > 0
		"not_potty": return not has_flag("potty_trained")
		"social_high": return float(s["social"]) > 20.0
		"fat": return float(s["weight"]) > 68.0
		"met_friend": return has_flag("friend_met")
		"has_toy": return toy_count() > 0
		"birthday_week":
			var a := age_years()
			return a >= 1.0 and (a - floor(a)) < 1.0 / float(year_days()) + 0.01
	return true


## 按时机挑一个随机事件（可能返回空字典）
func pick_event(when: String, chance: float = -1.0) -> Dictionary:
	if s["final_day"]:
		return {}
	if chance < 0.0:
		chance = {"after": 0.22, "morning": 0.3, "night": 0.3}.get(when, 0.25)
	if rng.randf() > chance:
		return {}
	var si := stage_index()
	var pool := []
	var total := 0.0
	for e in DBEvents.EVENTS:
		if String(e["when"]) != when:
			continue
		if e.has("place") and String(e["place"]) != String(s["place"]):
			continue
		if e.has("stages") and not e["stages"].has(si):
			continue
		if e.has("seasons") and not e["seasons"].has(season_index()):
			continue
		if e.get("once", false) and s["seen"].has(e["id"]):
			continue
		if not event_cond_ok(String(e.get("cond", ""))):
			continue
		if int(s["day"]) - int(s["seen"].get(e["id"], -99)) < EVENT_COOLDOWN:
			continue
		pool.append(e)
		total += float(e.get("w", 1.0))
	if pool.is_empty():
		return {}
	var r := rng.randf() * total
	for e in pool:
		r -= float(e.get("w", 1.0))
		if r <= 0.0:
			s["seen"][e["id"]] = int(s["day"])
			checkpoint("待选事件")
			return e
	return pool[0]


func milestone_allowed(m: Dictionary) -> bool:
	if m.has("need_flag") and not has_flag(String(m["need_flag"])): return false
	if m.has("need_flag_not") and has_flag(String(m["need_flag_not"])): return false
	if m.has("need_action") and int(s["stats"]["actions"].get(m["need_action"], 0)) == 0: return false
	if m.has("need_place") and s["place"] != m["need_place"]: return false
	if m.has("need_season") and season_index() != int(m["need_season"]): return false
	return true


func milestone_for(trigger: String) -> Dictionary:
	for m in DBEvents.MILESTONES:
		if String(m["trigger"]) != trigger:
			continue
		if s["seen"].has(m["id"]):
			continue
		if not milestone_allowed(m): continue
		s["seen"][m["id"]] = int(s["day"])
		checkpoint("待选里程碑")
		return m
	return {}


func fmt(t: String) -> String:
	return t.replace("{n}", String(s.get("name", "它")))


## 应用事件选项，返回结果描述
func apply_option(opt: Dictionary, is_milestone: bool, title: String, receipt: String = "", event_id: String = "") -> String:
	if receipt != "" and s["event_receipts"].has(receipt):
		return String(s["event_receipts"][receipt])
	begin_update()
	var fx: Dictionary = opt.get("fx", {})
	var say := fmt(String(opt.get("say", "")))
	if opt.has("cond_skill") and not skill_learned(String(opt["cond_skill"])):
		var sk := DB.skill_def(String(opt["cond_skill"]))
		say = "它没反应过来……（还没学会「%s」）" % sk.get("name", "")
		fx = {"mood": -2}
	apply_fx(fx)
	var event: Dictionary = {}
	for e in DBEvents.MILESTONES + DBEvents.EVENTS:
		if (event_id != "" and e["id"] == event_id) or (event_id == "" and fmt(String(e["title"])) == title):
			event = e
			event_id = String(e["id"])
			break
	# Branch state, the actual choice and its illustration commit together.
	for key in opt.get("story", {}):
		s["flags"][key] = bool(opt["story"][key])
	if event_id != "":
		s["story_events"][event_id] = {"day": int(s["day"]), "choice": opt.get("t", ""), "receipt": receipt}
	var scene := String(opt.get("cg", event.get("cg", "")))
	if scene != "": collect_cg(scene, CGArt.title(scene), event_id)
	if (fx.get("photo", false) or is_milestone) and scene == "":
		take_photo(String(opt.get("record_title", title)), "sit", "", "story", event_id)
	if receipt != "":
		s["event_receipts"][receipt] = say
		var active: Dictionary = ensure_flow()["active"]
		if active.get("type", "") == "event" and active.get("receipt", "") == receipt:
			active["chosen"] = true
			active["say"] = say
	end_update("事件选项结算")
	changed.emit()
	return say


func apply_fx(fx: Dictionary) -> void:
	for k in fx.keys():
		var v = fx[k]
		match k:
			"hunger", "energy", "clean", "mood":
				add_need(k, float(v))
			"health":
				s["health"] = clampf(float(s["health"]) + float(v), 0.0, 100.0)
			"bond":
				add_bond(float(v))
			"money":
				s["money"] = float(s["money"]) + float(v)
			"social", "attach":
				s[k] = clampf(float(s[k]) + float(v), -100.0, 100.0)
			"weight":
				s["weight"] = clampf(float(s["weight"]) + float(v), 0.0, 100.0)
			"treats":
				s["treats"] = maxi(0, int(s["treats"]) + int(v))
			"item":
				if not has_item(String(v)):
					s["items"].append(String(v))
			"flag":
				set_flag(String(v))
			"flag_add":
				s["flags"][v] = float(s["flags"].get(v, 0.0)) + 25.0
				if float(s["flags"][v]) >= 100.0 and v == "potty_progress":
					set_flag("potty_trained")
					unlock("potty")
			"salary":
				s["salary"] = float(s["salary"]) * (1.0 + float(v))
			"skill":
				var sid := current_skill()
				if sid != "":
					s["skills"][sid] = minf(100.0, float(s["skills"][sid]) + float(v))
			"cond":
				if not s["conds"].has(String(v)):
					s["conds"][String(v)] = {"days": 0, "known": false, "managed": false}


# ================================================================== 商店
func item_state(id: String) -> Dictionary:
	var it: Dictionary = DB.ITEMS[id]
	var kind := String(it["kind"])
	if kind == "food":
		if s["food"] == id:
			return {"ok": false, "label": "正在使用"}
		return {"ok": true, "label": "换成这个"}
	if kind != "treat" and has_item(id):
		if kind == "wear":
			return {"ok": true, "label": "取下" if s["wear"] == id else "戴上"}
		if kind == "furn":
			return {"ok": true, "label": "收起" if visible_items().has(id) else "摆放"}
		return {"ok": false, "label": "已拥有"}
	if float(s["money"]) < float(it["price"]):
		return {"ok": false, "label": "¥%d" % int(it["price"])}
	return {"ok": true, "label": "¥%d" % int(it["price"])}


func buy(id: String) -> String:
	if not item_state(id)["ok"]:
		return "这件物品现在不能购买。"
	var it: Dictionary = DB.ITEMS[id]
	var kind := String(it["kind"])
	if kind == "furn" and has_item(id):
		var hidden: Array = s.get("hidden_furniture", [])
		if visible_items().has(id): hidden.append(id)
		else:
			hidden.erase(id)
			if id in ["bed_soft", "bed_heated"]:
				var other := "bed_soft" if id == "bed_heated" else "bed_heated"
				if not hidden.has(other): hidden.append(other)
		s["hidden_furniture"] = hidden
		checkpoint("布置家具")
		changed.emit()
		return "布置好了 · " + String(DB.ROOMS[DB.room_of_item(id)]["name"])
	if kind == "food":
		s["food"] = id
		checkpoint("更换狗粮")
		changed.emit()
		return "以后吃%s了" % it["name"]
	if kind == "wear" and has_item(id):
		s["wear"] = "" if s["wear"] == id else id
		checkpoint("更换穿戴")
		changed.emit()
		return "换好了"
	if float(s["money"]) < float(it["price"]):
		return "钱不够"
	begin_update()
	s["money"] -= float(it["price"])
	if kind == "treat":
		s["treats"] = int(s["treats"]) + int(it["qty"])
		if it.get("dental", false):
			s["dental_year"] = maxi(int(s["dental_year"]), int(floor(age_years())) - 1)
	else:
		s["items"].append(id)
		if kind == "furn":
			var hidden: Array = s.get("hidden_furniture", [])
			hidden.erase(id)
			if id in ["bed_soft", "bed_heated"]:
				var other := "bed_soft" if id == "bed_heated" else "bed_heated"
				if not hidden.has(other): hidden.append(other)
			s["hidden_furniture"] = hidden
		if kind == "wear":
			s["wear"] = id
	if toy_count() >= 6:
		unlock("collector")
	if furn_count() >= 6:
		unlock("decorator")
	end_update("购物")
	changed.emit()
	return "买了%s" % it["name"]


func visible_items() -> Array:
	var hidden: Array = s.get("hidden_furniture", [])
	var out: Array = s["items"].filter(func(id): return not hidden.has(id))
	if out.has("bed_heated"): out.erase("bed_soft")
	return out


# ================================================================== 照片
func photo_snapshot(pose: String, place: String = "", room: String = "") -> Dictionary:
	var pid := place if place != "" else String(s["place"])
	var rid := room if room != "" else (String(s["room"]) if pid == "home" else "")
	var at := SceneLayout.anchor(SceneLayout.data(pid, rid), "spawn")
	return {"snapshot_version": PhotoRecord.VERSION, "day": int(s["day"]), "age": age_years(), "place": pid,
		"pose": pose, "coat": s["coat"], "mark": s["mark"], "wear": s["wear"], "room": rid,
		"season": season_index(), "period": clampi(int(s["period"]), 0, 3), "date": date_text(),
		"items": visible_items().duplicate(true), "position": [at.x, at.y], "facing": 1.0, "base_scale": 1.0,
		"energy": need("energy") / 100.0, "health": s["health"], "weight": s["weight"], "conds": s["conds"].duplicate(true), "unwell": looks_unwell(),
		"cloudy": s["conds"].has("cataract") and s["conds"]["cataract"].get("known", false), "expr": "normal"}


func take_photo(caption: String, pose: String, place: String = "", source: String = "automatic", event_id: String = "", snapshot: Dictionary = {}) -> void:
	var p := photo_snapshot(pose, place)
	p.merge(snapshot.duplicate(true), true)
	p["id"] = String(s["life_id"]) + ":photo:" + str(s["photos"].size())
	p["source"] = source
	p["source_event"] = event_id
	p["caption"] = caption
	s["photos"].append(p)
	if camera_count() >= 30: unlock("photo30")
	toast.emit("拍下了：" + caption)
	checkpoint("拍照")


func manual_photo_ok() -> bool:
	return int(s["photo_day"]) != int(s["day"])


func manual_photo(snapshot: Dictionary = {}) -> void:
	if not manual_photo_ok(): return
	s["photo_day"] = int(s["day"])
	var cap := "%s · %s" % [s["name"], PhotoRecord.location(s)]
	take_photo(cap, String(snapshot.get("pose", "stand")), "", "manual", "", snapshot)


func toy_for(aid: String) -> String:
	if aid in ["frisbee", "rollball"]:
		var id := "frisbee" if aid == "frisbee" else "ball"
		return id if has_item(id) else ""
	if aid != "play": return ""
	var result := ""
	var best := -1.0
	for id in s["items"]:
		if DB.ITEMS.has(id) and DB.ITEMS[id]["kind"] == "toy" and float(DB.ITEMS[id].get("play", 0)) > best:
			result = id
			best = float(DB.ITEMS[id].get("play", 0))
	return result


func favorite_toy_id() -> String:
	var uses: Dictionary = s["stats"].get("toy_uses", {}).duplicate()
	for id in uses.keys():
		if not DB.ITEMS.has(id) or DB.ITEMS[id]["kind"] != "toy": uses.erase(id)
	return _most_recorded(uses, "")


func favorite_room() -> String:
	var rooms: Dictionary = s["stats"].get("rooms", {}).duplicate()
	for id in rooms.keys():
		if not DB.ROOMS.has(id): rooms.erase(id)
	var fallback := String(s.get("room", "living"))
	return _most_recorded(rooms, fallback if DB.ROOMS.has(fallback) else "living")


func _most_recorded(counts: Dictionary, fallback: String) -> String:
	var result := fallback
	var best := 0
	var keys := counts.keys()
	keys.sort()
	for id in keys:
		if int(counts[id]) > best:
			result = String(id)
			best = int(counts[id])
	return result


func memory_echoes() -> Array:
	var out := []
	var ordered := PhotoRecord.ordered(s["photos"])
	for photo in ordered:
		if photo.get("memory_tag", "") == "first_night" or String(photo.get("caption", "")).contains("回家的第一夜"):
			out.append({"title": "回家的第一夜", "photo": photo})
			break
	var early := ordered.filter(func(p): return not String(p.get("caption", "")).begins_with("最后一天") and (out.is_empty() or p != out[0]["photo"]))
	if not early.is_empty(): out.append({"title": "早年的一张照片 · " + G.age_text_for(float(early[0].get("age", 0))), "photo": early[0]})
	var naps := ordered.filter(func(p): return p.get("memory_tag", "") == "final_nap")
	if not naps.is_empty(): out.append({"title": "最后的午睡", "photo": naps[-1]})
	return out


func _photo_caption(aid: String) -> String:
	var a: Dictionary = DB.ACTIONS[aid]
	return "%s · %s" % [a["name"], s["name"]]


func _pose_for(aid: String) -> String:
	match aid:
		"walk", "hike":
			return "walk"
		"waves", "frisbee":
			return "walk" if age_years() >= 10 or looks_unwell() else "run"
		"night_walk":
			return "walk"
		"sunset", "stargaze", "sunbath", "beach_stars", "cafe_evening", "balcony_night", "garden_night":
			return "lie"
	return "sit"


# ================================================================== 成就
func unlock(id: String) -> void:
	if not s.is_empty() and not s.get("earned_achievements", []).has(id):
		s["earned_achievements"].append(id)
	if memorial["achievements"].has(id):
		return
	memorial["achievements"][id] = true
	_memorial_dirty = true
	checkpoint("成就收集")
	achievement.emit(id)


func _check_progress_achievements() -> void:
	if s.is_empty():
		return
	var km := float(s["stats"]["km"])
	if km >= 100.0:
		unlock("km100")
	if km >= 300.0:
		unlock("km300")
	if float(s["money"]) >= 20000.0:
		unlock("rich")
	if float(s["social"]) > 60.0:
		unlock("outgoing")
	if float(s["attach"]) > 60.0:
		unlock("clingy")


# ================================================================== 终章
func final_wishes() -> Array:
	var room := favorite_room()
	var terminal: bool = s.get("ending_reason", "") in ["malnutrition", "illness"]
	var wishes: Array = []
	if terminal:
		wishes = [
			{"id": "hold", "place": "home", "title": "把它轻轻抱在怀里", "pose": "lie", "text": "它已经没有力气出门了。你让它靠在怀里，轻轻托住它。"},
			{"id": "pet", "place": "home", "title": "轻轻摸摸它", "pose": "lie", "text": "你的手停在它的头上。它闻到熟悉的气味，轻轻动了一下耳朵。"},
			{"id": "stay", "place": "home", "title": "安静地陪着它", "pose": "lie", "text": "你留在它身边，让它知道这里还有人陪伴。"},
			{"id": "nap", "place": "home", "title": "在它身边守着", "pose": "sleep", "text": "你把毯子轻轻盖好，坐在旁边，听着它的呼吸。"}]
	else:
		var places: Dictionary = s["stats"]["places"].duplicate()
		for id in ["home", "vet", "store", "beach", "mountain"]: places.erase(id)
		var place := _most_recorded(places, "home")
		wishes.append({"id": "place", "place": place, "title": "再在%s待一会儿" % (DB.ROOMS[room]["name"] if place == "home" else DB.PLACES[place]["name"]), "pose": "lie",
			"text": "你们在熟悉的位置停下来。它闻着身边的味道，尾巴轻轻地拍着地面。"})
		var acts: Dictionary = s["stats"]["actions"].duplicate()
		for id in acts.keys():
			if id in ["work", "remote", "home_office", "feed", "pill", "checkup", "vaccine", "treat_ill", "dental", "neuter"]: acts.erase(id)
		var act := _most_recorded(acts, "cuddle")
		var pid := String(DB.ACTIONS[act]["place"])
		if pid in ["beach", "mountain", "vet", "store"]: pid = "home"
		wishes.append({"id": "act", "place": pid, "title": "再陪它安静待一会儿", "pose": "lie",
			"text": "过去你们常常一起%s。今天不着急，你陪它慢慢休息。" % DB.ACTIONS[act]["name"] if int(acts.get(act, 0)) > 0 else "今天不着急，你陪它慢慢休息。"})
		var toy := favorite_toy_id()
		if toy != "" and DB.ITEMS.has(toy):
			wishes.append({"id": "toy", "place": "home", "title": "把%s放在它身边" % DB.ITEMS[toy]["name"], "pose": "lie",
				"text": "你把一起玩过%d次的%s放近一点。它闻了闻，你把手轻轻放在旁边。" % [int(s["stats"]["toy_uses"][toy]), DB.ITEMS[toy]["name"]]})
		else:
			wishes.append({"id": "food", "place": "home", "title": "给它准备一小口食物", "pose": "sit", "text": "你把食物分成小口，放在它身边，安静地等着它。"})
		wishes.append({"id": "nap", "place": "home", "title": "在你身边睡个午觉", "pose": "sleep", "text": "它靠在熟悉的位置睡着了。你坐在旁边，一动不动，听着它的呼吸。"})
	for i in wishes.size():
		wishes[i]["room"] = room if wishes[i]["place"] == "home" else ""
		wishes[i]["period"] = 0 if i == 0 else 1
	return wishes


func epilogue() -> String:
	if s.get("ending_reason", "") == "malnutrition":
		return "长期进食不足让这段陪伴提前结束。规律喂饭、及时就医，本可以给它更多相伴的日子。"
	if s.get("ending_reason", "") == "illness":
		return "疾病让这段陪伴提前结束了。记住它，也记住那些需要及时回应的求助。"
	var conds := []
	if DB.bond_level(float(s["bond"])) >= 4:
		conds.append("bond_max")
	if float(s["stats"]["km"]) >= 300.0:
		conds.append("km300")
	if float(s["social"]) > 40.0:
		conds.append("outgoing")
	if float(s["attach"]) > 40.0:
		conds.append("clingy")
	if float(s["social"]) < -30.0:
		conds.append("shy")
	if float(s["attach"]) < -30.0:
		conds.append("independent")
	if age_years() >= 15.5:
		conds.append("long_life")
	if skills_learned() >= 7:
		conds.append("skills")
	if int(s["stats"]["trips"]) >= 3:
		conds.append("travel")
	if int(s["stats"]["cured"]) >= 2:
		conds.append("sick_brave")
	for e in DBEvents.EPILOGUES:
		if conds.has(e["cond"]):
			return String(e["text"])
	return String(DBEvents.EPILOGUES[DBEvents.EPILOGUES.size() - 1]["text"])


func personal_memory_line() -> String:
	var parts := []
	var room := favorite_room()
	var visits := int(s["stats"].get("rooms", {}).get(room, 0))
	if visits > 0: parts.append("你们在%s一起度过了%d个时段。" % [DB.ROOMS[room]["name"], visits])
	var toy := favorite_toy_id()
	if toy != "": parts.append("一起玩得最多的是%s，留下了%d次陪伴。" % [DB.ITEMS[toy]["name"], int(s["stats"]["toy_uses"][toy])])
	if camera_count() > 0: parts.append("你亲手为它拍下了%d张照片。" % camera_count())
	return "".join(parts) if not parts.is_empty() else epilogue()


func life_summary() -> Dictionary:
	var learned := []
	for sk in DB.SKILLS:
		if skill_learned(sk["id"]):
			learned.append(sk["name"])
	var fav_toy := favorite_toy_id()
	return {
		"name": s["name"], "coat": s["coat"], "mark": s["mark"], "quirk": s["quirk"],
		"age": age_years(), "age_text": age_text(),
		"days": int(s["day"]), "km": float(s["stats"]["km"]),
		"bond": DB.bond_name(float(s["bond"])), "skills": learned,
		"personality": personality_text(),
		"fav_toy": DB.ITEMS[fav_toy]["name"] if DB.ITEMS.has(fav_toy) else "",
		"photos": s["photos"].size(), "trips": int(s["stats"]["trips"]),
		"camera_photos": camera_count(),
		"health": lifetime_health(),
		"ending_reason": s.get("ending_reason", ""),
		"story_events": s.get("story_events", {}).duplicate(true),
		"plans": s.get("plans", {}).duplicate(true),
		"completed_plans": s.get("plans", {}).values().filter(func(p): return p.get("claimed", false)).size(),
		"epilogue": personal_memory_line(), "journal": s.get("journal", []).duplicate(true),
		"favorite_room": favorite_room(), "toy_uses": s["stats"].get("toy_uses", {}).duplicate(true),
	}


## 告别后把这一生写入回忆馆，删除存档
func archive_life() -> bool:
	if s.is_empty():
		return true
	ensure_ending()
	begin_update()
	collect_cg("last_day", "最后一天")
	collect_cg("farewell", "告别")
	s["ending"]["stage"] = "archive"
	unlock("farewell")
	if float(s["stats"]["min_night_hunger"]) >= 20.0:
		unlock("never_hungry")
	var rec := life_summary()
	rec["photo_list"] = s["photos"].duplicate(true)
	rec["cg_list"] = s.get("cg", []).duplicate(true)
	rec["date"] = Time.get_date_string_from_system()
	rec["life_id"] = String(s["life_id"])
	var exists := false
	for life in memorial["lives"]:
		if life.get("life_id", "") == rec["life_id"]:
			exists = true
			break
	if not exists:
		memorial["lives"].append(rec)
	var furn := []
	for it in s["items"]:
		if DB.ITEMS.has(it) and DB.ITEMS[it]["kind"] == "furn":
			furn.append(it)
	memorial["legacy"] = {"items": furn, "money": floor(maxf(0.0, float(s["money"])) * 0.5), "name": s["name"]}
	_memorial_dirty = true
	_checkpoint_depth -= 1
	if not save_game():
		return false
	var written := Store.load_json(MEMORIAL_PATH, "memorial")
	var confirmed := false
	if written["ok"]:
		for life in written["data"]["lives"]:
			if life.get("life_id", "") == rec["life_id"]:
				confirmed = true
				break
	if not confirmed:
		return _save_failure("回忆馆写入尚未确认，当前一生已保留。")
	if not Store.remove_files(SAVE_PATH):
		# The persisted life_id prevents a remaining current-save copy being archived twice.
		_save_failure("回忆已保存，当前存档暂未清理；下次启动将继续核对。")
	s.clear()
	return true


# ================================================================== 存档
func has_save() -> bool:
	return Store.exists(SAVE_PATH)


func begin_update() -> void:
	_checkpoint_depth += 1


func end_update(reason: String = "检查点") -> bool:
	_checkpoint_depth = maxi(0, _checkpoint_depth - 1)
	return checkpoint(reason)


func checkpoint(reason: String = "检查点") -> bool:
	if _checkpoint_depth > 0:
		return true
	if not s.is_empty():
		s["checkpoint"] = reason
	return save_game()


func _save_failure(detail: String) -> bool:
	var message := "这次进度还没有保存成功。\n" + detail
	if last_save_error != message:
		last_save_error = message
		persistence_failed.emit(message)
	return false


func save_game() -> bool:
	if _checkpoint_depth > 0:
		return true
	if not s.is_empty():
		s["version"] = VERSION
		s["rng_state"] = str(rng.state)
		var result := Store.write_json(SAVE_PATH, s, "life")
		if not result["ok"]:
			return _save_failure(String(result["error"]))
	if _memorial_dirty and not _save_memorial():
		return false
	last_save_error = ""
	persistence_ok.emit()
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var result := Store.load_json(SAVE_PATH, "life")
	if not result["ok"]:
		return _save_failure(String(result["error"]))
	s = result["data"]
	_fix_types()
	if s.has("rng_state"):
		rng.state = int(s["rng_state"])
	# Memorial commit may have completed immediately before process termination.
	var persisted_memorial := Store.load_json(MEMORIAL_PATH, "memorial")
	if persisted_memorial["ok"] and persisted_memorial["source"] == MEMORIAL_PATH:
		for life in persisted_memorial["data"]["lives"]:
			if life.get("life_id", "") == s["life_id"]:
				Store.remove_files(SAVE_PATH)
				s.clear()
				return false
	for id in s["earned_achievements"]:
		if not memorial["achievements"].has(id):
			memorial["achievements"][id] = true
			_memorial_dirty = true
	if result["recovered"]:
		toast.emit("已从完整临时存档或安全备份恢复进度。")
	return true


## JSON 读回来的整数都变成了 float，这里把需要整数的字段还原
func _fix_types() -> void:
	s["version"] = VERSION
	# Old saves start tracking now. Do not invent a historical starvation streak.
	if not s.get("nutrition") is Dictionary: s["nutrition"] = {}
	var nutrition: Dictionary = s["nutrition"]
	var defaults := _new_nutrition()
	for key in defaults:
		if typeof(nutrition.get(key)) not in [TYPE_INT, TYPE_FLOAT]: nutrition[key] = defaults[key]
		nutrition[key] = clampf(float(nutrition[key]), -1.0, 1.0) if key == "food_health" else maxf(0.0, float(nutrition[key]))
	for key in ["low_periods", "empty_periods", "meals_today", "critical_days"]: nutrition[key] = int(nutrition[key])
	if not s.has("ending_reason"): s["ending_reason"] = "old_age" if s.get("final_day", false) else ""
	if not s.has("life_id"):
		s["life_id"] = "legacy-" + JSON.stringify([s["name"], s["coat"], s.get("mark", ""), s.get("quirk", ""), s["pace"]]).sha256_text()
	for key in ["earned_achievements", "hidden_furniture", "journal", "day_actions"]:
		if not s.get(key) is Array:
			s[key] = []
	for key in ["event_receipts", "last_action", "ending", "story_events", "plans"]:
		if not s.get(key) is Dictionary:
			s[key] = {}
	if not s.has("request_period"):
		s["request_period"] = ""
	if not s.has("prologue"):
		s["prologue"] = ""
	ensure_flow()
	# Pending pre-choice life events use today's explicit choices and branch guards.
	var flow: Dictionary = s["flow"]
	for item in flow["queue"] + ([flow["active"]] if not flow["active"].is_empty() else []):
		if item.get("type", "") != "event" or item.get("chosen", false): continue
		for event in DBEvents.MILESTONES:
			if item.get("e", {}).get("id", "") == event["id"]: item["e"] = event.duplicate(true); break
	for k in ["day", "period", "treats", "photo_day", "last_stage", "vaccine_doses", "vaccine_day",
			"vaccine_year", "dental_year", "checkup_day", "health_days", "treats_today", "pets_today", "alone_today"]:
		if s.has(k):
			s[k] = int(s[k])
	var ss: Array = []
	for v in s["seasons_seen"]:
		ss.append(int(v))
	s["seasons_seen"] = ss
	for k in ["work", "alone", "vet", "cured", "birthdays", "trips", "sick"]:
		s["stats"][k] = int(s["stats"].get(k, 0))
	for key in ["rooms", "toy_uses"]:
		if not s["stats"].get(key) is Dictionary: s["stats"][key] = {}
	if not s.has("cg"):
		s["cg"] = []
	for c in s["cg"]:
		c["day"] = int(c.get("day", 0))
		if not c.has("coat"): c["coat"] = String(s["coat"])
	if s["seen"].has("y_move"):
		set_flag("moved")
	if not DB.ROOMS.has(String(s.get("room", ""))) or not room_unlocked(String(s["room"])):
		s["room"] = "living"


func delete_save() -> bool:
	return Store.remove_files(SAVE_PATH)


func _load_memorial() -> void:
	_memorial_read_ok = true
	if not Store.exists(MEMORIAL_PATH):
		return
	var result := Store.load_json(MEMORIAL_PATH, "memorial")
	if result["ok"]:
		memorial = result["data"]
		_memorial_dirty = bool(result["recovered"])
		# A memorial life proves the farewell finished, even for pre-checkpoint saves.
		for life in memorial["lives"]:
			if not life.has("cg_list"): life["cg_list"] = []
			for id in ["last_day", "farewell"]:
				var present := false
				for cg in life["cg_list"]:
					if cg.get("scene", "") == id: present = true
				if not present:
					life["cg_list"].append({"scene": id, "title": CGArt.title(id), "age": life.get("age", 15.0), "day": life.get("days", 0), "coat": life.get("coat", "red")})
					_memorial_dirty = true
		if _memorial_dirty: _save_memorial()
	else:
		_memorial_read_ok = false
		_save_failure("回忆馆无法读取，旧文件已保留。")


func _save_memorial() -> bool:
	if not _memorial_read_ok:
		return _save_failure("回忆馆无法读取，旧文件已保留。")
	var result := Store.write_json(MEMORIAL_PATH, memorial, "memorial")
	if not result["ok"]:
		return _save_failure("回忆馆尚未保存。" + String(result["error"]))
	_memorial_dirty = false
	return true


func ensure_flow() -> Dictionary:
	if not s.get("flow") is Dictionary:
		s["flow"] = {}
	var flow: Dictionary = s["flow"]
	if not flow.get("queue") is Array:
		flow["queue"] = []
	if not flow.get("active") is Dictionary:
		flow["active"] = {}
	return flow


func period_key() -> String:
	return "%d:%d" % [int(s["day"]), int(s["period"])]


func ensure_ending() -> Dictionary:
	if not s.get("ending") is Dictionary or s["ending"].is_empty():
		s["ending"] = {"stage": "intro", "wishes": final_wishes(), "done": [], "wish_index": -1,
			"farewell_line": 0, "rainbow_time": 0.0, "rainbow_paused": false, "slide_index": 0, "slide_time": 0.0}
	var ending: Dictionary = s["ending"]
	var done: Array = []
	for index in ending["done"]:
		if not done.has(int(index)):
			done.append(int(index))
	ending["done"] = done
	return ending


func collect_cg(scene: String, title: String, event_id: String = "") -> void:
	for cg in s.get("cg", []):
		if cg.get("scene", "") == scene:
			return
	s["cg"].append({"scene": scene, "title": title, "day": int(s["day"]), "age": age_years(), "coat": String(s["coat"]), "place": s["place"], "room": s["room"], "season": season_index(), "period": int(s["period"]), "source_event": event_id, "choice_confirmed": event_id != "" and s.get("story_events", {}).has(event_id)})
	checkpoint("珍贵时刻")


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for k in settings.keys():
		settings[k] = cfg.get_value("settings", k, settings[k])


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)

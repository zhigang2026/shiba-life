class_name LifePlans
extends RefCounted
## Each chapter starts from the player's current counters, not invented past activity.
static var CHAPTERS: Array = [
	{"title": "熟悉新家", "intro": "建立吃饭、如厕和就医的日常，慢慢让它安心。", "routes": [
		{"id": "settle", "name": "安稳的开始", "goals": [["feed", 3, "喂饭"], ["potty", 2, "如厕训练"], ["vaccine", 1, "打疫苗"]]}]},
	{"title": "学会默契", "intro": "它精力旺盛，也开始有自己的主意。一起学本领、建立出门习惯。", "routes": [
		{"id": "learn", "name": "一起练习", "goals": [["train", 3, "训练"], ["walk", 2, "牵绳散步"], ["camera", 1, "亲手拍照"]]}]},
	{"title": "最好的时光", "intro": "这一段日子，你更想把时间花在哪里？选择会决定这次计划的目标。", "routes": [
		{"id": "explore", "name": "去看更远的地方", "goals": [["walk", 4, "牵绳散步"], ["trips", 1, "旅行"], ["camera", 2, "亲手拍照"]]},
		{"id": "skills", "name": "练出彼此的默契", "goals": [["train", 4, "训练"], ["play", 3, "陪玩"], ["camera", 2, "亲手拍照"]]}]},
	{"title": "慢下来，也有新乐趣", "intro": "七岁后开放「嗅闻寻宝」。观察它的嗅闻线索，找到藏着奖励的碗；也可以把重点放在规律养护上。", "routes": [
		{"id": "nose", "name": "用鼻子继续探索", "goals": [["scent", 3, "嗅闻寻宝"], ["walk", 2, "牵绳散步"], ["feed", 4, "规律喂饭"]]},
		{"id": "care", "name": "建立养护习惯", "goals": [["massage", 3, "轻柔按摩"], ["checkup", 1, "体检"], ["feed", 4, "规律喂饭"]]}]},
	{"title": "换一种方式陪伴", "intro": "十岁后开放「默契回忆」，题目来自这只狗实际喜欢的玩具、行动和去过的地方。它不必再靠奔跑证明开心。", "routes": [
		{"id": "memory", "name": "找回熟悉的默契", "goals": [["memory", 3, "默契回忆"], ["brush", 3, "梳毛"], ["feed", 4, "规律喂饭"]]},
		{"id": "nose", "name": "轻缓的嗅闻时光", "goals": [["scent", 4, "嗅闻寻宝"], ["massage", 2, "轻柔按摩"], ["feed", 4, "规律喂饭"]]}]},
	{"title": "熟悉的每一天", "intro": "把互动放慢，给它熟悉的气味、触碰和陪伴。计划不要求外出，也没有时间限制。", "routes": [
		{"id": "memory", "name": "守住共同的回忆", "goals": [["memory", 3, "默契回忆"], ["cuddle", 3, "依偎"], ["feed", 4, "规律喂饭"]]},
		{"id": "quiet", "name": "安静地陪在身边", "goals": [["massage", 3, "轻柔按摩"], ["cuddle", 3, "依偎"], ["feed", 4, "规律喂饭"]]}]},
]

static func has_memory(state: Dictionary) -> bool:
	if DB.ITEMS.has(String(state.get("favorite_toy", ""))): return true
	for key in state.get("stats", {}).get("actions", {}):
		if DB.ACTIONS.has(key) and key not in ["work", "remote", "home_office", "memory", "checkup", "vaccine", "treat_ill", "pill"]: return true
	return false

static func memory_questions(state: Dictionary) -> Array:
	var questions := []
	var toy := String(state.get("favorite_toy", ""))
	if DB.ITEMS.has(toy):
		questions.append(_question("它最熟悉的玩具是哪一件？", toy, ["ball", "rope", "plush", "chew"], DB.ITEMS, "最喜欢的玩具"))
	var acts: Dictionary = state.get("stats", {}).get("actions", {})
	var best := ""
	for key in acts:
		if DB.ACTIONS.has(key) and key not in ["work", "remote", "home_office", "memory", "checkup", "vaccine", "treat_ill", "pill"]:
			if best == "" or int(acts[key]) > int(acts[best]): best = key
	if best != "":
		var question := _question("你们实际做得最多的事是什么？", best, ["feed", "brush", "walk", "play", "cuddle"], DB.ACTIONS, "一起做过 %d 次" % int(acts[best]))
		question["accepted"] = acts.keys().filter(func(k): return int(acts[k]) == int(acts[best]))
		questions.append(question)
	var places: Dictionary = state.get("stats", {}).get("places", {})
	best = ""
	for key in places:
		if key in ["park", "cafe", "beach", "mountain"] and (best == "" or int(places[key]) > int(places[best])): best = key
	if best != "":
		var question := _question("除了家，它最常去哪里？", best, ["park", "cafe", "beach", "mountain"], DB.PLACES, "实际去过 %d 次" % int(places[best]))
		question["accepted"] = places.keys().filter(func(k): return int(places[k]) == int(places[best]))
		questions.append(question)
	return questions

static func _question(text: String, correct: String, pool: Array, names: Dictionary, evidence: String) -> Dictionary:
	var choices := [{"id": correct, "text": String(names[correct]["name"])}]
	for key in pool:
		if key != correct and choices.size() < 3: choices.append({"id": key, "text": String(names[key]["name"])})
	choices.shuffle()
	return {"text": text, "correct": correct, "choices": choices, "evidence": evidence}

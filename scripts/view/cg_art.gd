class_name CGArt
extends RefCounted
## Narrative illustration slots. Approved revisions never overwrite their masters.
const SCENES := ["first_morning", "first_bath", "first_walk", "first_snow", "junior", "love", "birthday5", "middle", "wedding", "solo", "senior", "baby", "kid", "elder", "trip_beach", "trip_mountain", "last_day", "farewell"]
const TITLES := ["第一个早晨", "第一次洗澡", "第一次出门", "第一场雪", "一岁了", "恋爱", "五岁生日", "第一根白毛", "婚礼", "一个人和一只狗", "老了", "新成员", "小朋友和老狗", "暮年", "第一次看海", "山顶", "最后一天", "告别"]
const AGES := [0.17, 0.3, 0.4, 0.8, 1.0, 4.0, 5.0, 7.0, 8.0, 9.0, 10.0, 10.0, 12.0, 13.0, 3.0, 3.0, 15.0, 15.0]
const REVISIONS := ["birthday5_black", "first_walk_black", "kid_black", "last_day_white", "kid_white", "elder_sesame"]
const BRANCH_SCENES := ["love", "wedding", "baby", "kid", "solo"]
const VERIFIED_SCENES := ["love", "wedding", "baby", "kid", "solo", "first_snow", "trip_beach", "trip_mountain"]

static func personal_records(records: Array) -> Array:
	# Legacy branch art was granted before a choice. Keep its file, but never claim it happened.
	return records.filter(func(c): return SCENES.has(String(c.get("scene", ""))) and (not VERIFIED_SCENES.has(c.get("scene", "")) or bool(c.get("choice_confirmed", false))))

static func title(scene: String) -> String:
	var i := SCENES.find(scene)
	return TITLES[i] if i >= 0 else scene

static func age(scene: String) -> float:
	var i := SCENES.find(scene)
	return float(AGES[i]) if i >= 0 else 5.0

static func path(scene: String, coat: String, original: bool = false) -> String:
	if not SCENES.has(scene) or not DB.COAT_KEYS.has(coat): return ""
	var key := scene + "_" + coat
	# A missing repair must not put the known two-dog/wrong-coat master back in a life.
	return "res://assets/cg/" + ("revised/" if REVISIONS.has(key) and not original else "") + key

static func needs_age_scene(scene: String, actual_age: float) -> bool:
	if scene in ["last_day", "farewell"] and actual_age < 13.0: return true
	if scene in ["trip_beach", "trip_mountain"] and actual_age >= 10.0: return true
	return actual_age >= 1.0 and scene in ["first_morning", "first_bath", "first_walk", "first_snow"]

static func available(personal: Array, complete: bool) -> Array:
	if complete: return SCENES.duplicate()
	var result := []
	for scene in SCENES:
		for record in personal:
			if record.get("scene", "") == scene:
				result.append(scene)
				break
	return result

static func chronological(records: Array) -> Array:
	var result := records.duplicate(true)
	result.sort_custom(func(a, b):
		if not is_equal_approx(float(a.get("age", 0)), float(b.get("age", 0))): return float(a.get("age", 0)) < float(b.get("age", 0))
		if int(a.get("day", 0)) != int(b.get("day", 0)): return int(a.get("day", 0)) < int(b.get("day", 0))
		return SCENES.find(String(a.get("scene", ""))) < SCENES.find(String(b.get("scene", ""))))
	return result

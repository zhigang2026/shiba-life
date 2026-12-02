class_name PhotoRecord
extends RefCounted
## Versioned JSON scene snapshots. Legacy records are never filled from today's dog.
const VERSION := 2

static func pack(value: Variant) -> Variant:
	if value is Vector2: return {"kind": "v2", "v": [value.x, value.y]}
	if value is Vector3: return {"kind": "v3", "v": [value.x, value.y, value.z]}
	if value is Vector4: return {"kind": "v4", "v": [value.x, value.y, value.z, value.w]}
	if value is Color: return {"kind": "color", "v": [value.r, value.g, value.b, value.a]}
	return value

static func unpack(value: Variant) -> Variant:
	if not value is Dictionary: return value
	var v: Array = value.get("v", [])
	match String(value.get("kind", "")):
		"v2": return Vector2(float(v[0]), float(v[1]))
		"v3": return Vector3(float(v[0]), float(v[1]), float(v[2]))
		"v4": return Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
		"color": return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
	return value

static func location(p: Dictionary) -> String:
	var place := String(p.get("place", "home"))
	if place == "home" and DB.ROOMS.has(String(p.get("room", ""))): return "家 · " + String(DB.ROOMS[p["room"]]["name"])
	return String(DB.PLACES.get(place, {}).get("name", "未记录地点"))

static func stage_index(p: Dictionary) -> int:
	return DB.stage_index_for_age(float(p.get("age", 0.0)))

static func exact(p: Dictionary) -> bool:
	return int(p.get("snapshot_version", 0)) >= VERSION and p.get("position") is Array and p["position"].size() == 2

static func note(p: Dictionary) -> String:
	if not exact(p): return "旧照片 · 按已存信息重建，未记录的房间或布置无法还原"
	return "拍摄时的场景记录" if p.get("source", "") == "manual" else "按当次行动或剧情保存的场景留念"

static func ordered(items: Array) -> Array:
	var indexed := []
	for i in items.size(): indexed.append({"record": items[i].duplicate(true), "order": i})
	indexed.sort_custom(func(a, b):
		var first: Dictionary = a["record"]
		var second: Dictionary = b["record"]
		for key in ["age", "day", "period"]:
			if float(first.get(key, 0)) != float(second.get(key, 0)): return float(first.get(key, 0)) < float(second.get(key, 0))
		return int(a["order"]) < int(b["order"]))
	return indexed.map(func(item): return item["record"])

static func matches(p: Dictionary, age_year: int, stage: int, location_key: String) -> bool:
	if age_year >= 0 and int(floor(float(p.get("age", 0.0)))) != age_year: return false
	if stage >= 0 and stage_index(p) != stage: return false
	if location_key != "":
		var key := String(p.get("place", "home"))
		if key == "home": key += ":" + String(p.get("room", ""))
		if key != location_key: return false
	return true

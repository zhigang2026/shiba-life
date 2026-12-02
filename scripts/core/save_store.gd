class_name SaveStore
extends RefCounted
## JSON checkpoints: verified sibling temporary file, last valid backup, atomic rename.

static func valid(data: Variant, kind: String) -> bool:
	if not data is Dictionary:
		return false
	if kind == "memorial":
		if not (data.get("lives") is Array and data.get("achievements") is Dictionary and data.get("legacy") is Dictionary):
			return false
		for life in data["lives"]:
			if not life is Dictionary:
				return false
			for key in ["photo_list", "cg_list"]:
				if life.has(key) and not _dictionary_list(life[key]):
					return false
			if life.has("photo_list") and not _photo_list(life["photo_list"]): return false
			if life.has("journal") and not _dictionary_list(life["journal"]): return false
		return true
	if int(data.get("version", 0)) not in [1, 2]:
		return false
	for key in ["name", "coat", "pace", "place"]:
		if not data.get(key) is String:
			return false
	for key in ["needs", "flags", "stats", "skills", "conds", "seen"]:
		if not data.get(key) is Dictionary:
			return false
	for key in ["items", "photos", "seasons_seen"]:
		if not data.get(key) is Array:
			return false
	if not _photo_list(data["photos"]) or (data.has("cg") and not _dictionary_list(data["cg"])):
		return false
	if data.has("flow"):
		var flow = data["flow"]
		if not flow is Dictionary or not flow.get("active") is Dictionary or not _dictionary_list(flow.get("queue")):
			return false
		for item in flow["queue"] + ([flow["active"]] if not flow["active"].is_empty() else []):
			if not item.get("type") is String:
				return false
	if data.has("ending") and not data["ending"] is Dictionary:
		return false
	for key in ["journal", "day_actions"]:
		if data.has(key) and not _dictionary_list(data[key]): return false
	for key in ["nutrition", "story_events", "plans"]:
		if data.has(key) and not data[key] is Dictionary: return false
	if data.has("nutrition"):
		for key in data["nutrition"]:
			if typeof(data["nutrition"][key]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(data["nutrition"][key])): return false
	if data.has("plans"):
		for plan in data["plans"].values():
			if not plan is Dictionary or not plan.get("route") is String or not plan.get("actions") is Dictionary or not plan.get("claimed") is bool: return false
			for key in ["camera", "trips"]:
				if typeof(plan.get(key)) not in [TYPE_INT, TYPE_FLOAT]: return false
	if data.has("story_events"):
		for event in data["story_events"].values():
			if not event is Dictionary or not event.get("choice") is String: return false
	for key in ["day", "period", "money", "health", "bond", "social", "attach"]:
		if typeof(data.get(key)) not in [TYPE_INT, TYPE_FLOAT]:
			return false
	if int(data["day"]) < 0 or int(data["period"]) not in [0, 1, 2, 3, 4]:
		return false
	for key in ["hunger", "energy", "clean", "mood"]:
		if typeof(data["needs"].get(key)) not in [TYPE_INT, TYPE_FLOAT]:
			return false
	return true


static func _dictionary_list(value: Variant) -> bool:
	if not value is Array:
		return false
	for item in value:
		if not item is Dictionary:
			return false
	return true

static func _photo_list(value: Variant) -> bool:
	if not _dictionary_list(value): return false
	for photo in value:
		if int(photo.get("snapshot_version", 0)) < 2: continue
		if not _finite_tree(photo): return false
		if not photo.get("position") is Array or photo["position"].size() != 2: return false
		for number in photo["position"] + [photo.get("facing"), photo.get("base_scale")]:
			if typeof(number) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(number)): return false
		if not photo.get("items") is Array: return false
		if photo.has("visual") and not photo["visual"] is Dictionary: return false
		for key in ["blend", "timers", "fx"]:
			if photo.has(key) and not photo[key] is Dictionary: return false
		if photo.has("bounds") and (not photo["bounds"] is Array or photo["bounds"].size() != 4): return false
		var blend: Dictionary = photo.get("blend", {})
		if not blend.is_empty():
			if not blend.get("key") is String or not blend.get("transform") is Array or blend["transform"].size() != 6: return false
			if not blend.get("uniforms") is Dictionary or not blend.get("current") is Dictionary or not blend.get("previous") is Dictionary: return false
	return true

static func _finite_tree(value: Variant) -> bool:
	if typeof(value) in [TYPE_FLOAT, TYPE_INT]: return is_finite(float(value))
	if value is Array:
		for child in value:
			if not _finite_tree(child): return false
	if value is Dictionary:
		var dimensions: Dictionary = {"v2": 2, "v3": 3, "v4": 4, "color": 4}
		if dimensions.has(value.get("kind", "")):
			if not value.get("v") is Array or value["v"].size() != int(dimensions[value["kind"]]): return false
		for child in value.values():
			if not _finite_tree(child): return false
	return true


static func read_file(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var content := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(content) != OK:
		return null
	return json.data


static func load_json(path: String, kind: String) -> Dictionary:
	for suffix in ["", ".tmp", ".bak"]:
		var file := path + String(suffix)
		if not FileAccess.file_exists(file):
			continue
		var data = read_file(file)
		# Never silently downgrade a newer save format to an older backup.
		if suffix == "" and kind == "life" and data is Dictionary and int(data.get("version", 0)) > 2:
			return {"ok": false, "error": "存档来自较新的版本，文件已保留。"}
		if valid(data, kind):
			return {"ok": true, "data": data, "source": file, "recovered": suffix != ""}
	return {"ok": false, "error": "存档或备份无法读取，原文件已保留。"}


static func exists(path: String) -> bool:
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + String(suffix)):
			return true
	return false


static func write_json(path: String, data: Dictionary, kind: String) -> Dictionary:
	if not valid(data, kind):
		return {"ok": false, "error": "存档数据未通过校验。"}
	var absolute := ProjectSettings.globalize_path(path)
	var err := DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	if err != OK:
		return {"ok": false, "error": "无法创建保存目录。", "code": err}
	var temp := absolute + ".tmp"
	var text := JSON.stringify(data)
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "无法写入保存目录。", "code": FileAccess.get_open_error()}
	f.store_string(text)
	f.flush()
	err = f.get_error()
	f.close()
	if err != OK or not valid(read_file(temp), kind) or FileAccess.get_file_as_string(temp) != text:
		return {"ok": false, "error": "临时存档写入不完整，上一份存档已保留。", "code": err}
	var old = read_file(absolute)
	var backup_source := absolute if valid(old, kind) else temp
	if kind == "life" and old is Dictionary and old.get("life_id", "") != data.get("life_id", ""):
		backup_source = temp
	# A corrupt main file must not replace a still-valid backup.
	var backup = read_file(absolute + ".bak")
	var other_life: bool = kind == "life" and valid(backup, kind) and backup.get("life_id", "") != data.get("life_id", "")
	if valid(old, kind) or not valid(backup, kind) or other_life:
		var backup_temp := absolute + ".bak.tmp"
		err = DirAccess.copy_absolute(backup_source, backup_temp)
		if err == OK:
			err = DirAccess.rename_absolute(backup_temp, absolute + ".bak")
		if err != OK:
			return {"ok": false, "error": "无法更新安全备份，上一份存档已保留。", "code": err}
	err = DirAccess.rename_absolute(temp, absolute)
	if err != OK:
		return {"ok": false, "error": "无法替换存档，已保留完整临时文件和备份。", "code": err}
	if FileAccess.get_file_as_string(absolute) != text:
		return {"ok": false, "error": "保存后复核失败，备份已保留。"}
	return {"ok": true}


static func remove_files(path: String) -> bool:
	var ok := true
	for suffix in ["", ".tmp", ".bak", ".bak.tmp"]:
		var file := path + String(suffix)
		if FileAccess.file_exists(file):
			ok = DirAccess.remove_absolute(ProjectSettings.globalize_path(file)) == OK and ok
	return ok

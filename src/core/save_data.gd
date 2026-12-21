class_name SaveData
extends RefCounted

# 本地存档：通关进度、最佳成绩、设置项、按键绑定。

const SAVE_PATH := "user://skyroads_save.json"

static var _cache: Dictionary = {}
static var _loaded := false


static func _defaults() -> Dictionary:
	return {
		"unlocked": 1,              # 已解锁到第几关（1 基）
		"completed": [],             # 已通关的关卡 id
		"best_times": {},            # id -> 最快用时（秒）
		"volume": 0.8,
		"show_gravity": true,
		"binds": {},                 # action -> 物理键码
	}


static func get_data() -> Dictionary:
	if _loaded:
		return _cache
	_loaded = true
	_cache = _defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		return _cache
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	if text.is_empty():
		return _cache
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		var d: Dictionary = parsed
		for key in d.keys():
			_cache[key] = d[key]
	return _cache


static func commit() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("无法写入存档: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(get_data(), "  "))
	f.close()


static func is_completed(level_id: String) -> bool:
	var arr: Array = get_data().get("completed", [])
	return arr.has(level_id)


static func mark_completed(level_id: String, time_sec: float) -> void:
	var data := get_data()
	var arr: Array = data.get("completed", [])
	if not arr.has(level_id):
		arr.append(level_id)
	data["completed"] = arr
	var best: Dictionary = data.get("best_times", {})
	var old := float(best.get(level_id, 99999.0))
	if time_sec < old:
		best[level_id] = time_sec
	data["best_times"] = best
	# 解锁下一关
	var idx := _index_of(level_id)
	if idx >= 0 and idx + 2 > int(data.get("unlocked", 1)):
		data["unlocked"] = mini(idx + 2, 30)
	commit()


static func best_time(level_id: String) -> float:
	var best: Dictionary = get_data().get("best_times", {})
	return float(best.get(level_id, 0.0))


static func _index_of(level_id: String) -> int:
	# A01_R01 -> 0
	var parts := level_id.split("_")
	if parts.size() < 2:
		return -1
	var a := int(parts[0].trim_prefix("A"))
	var r := int(parts[1].trim_prefix("R"))
	return (a - 1) * 3 + (r - 1)


static func reset_progress() -> void:
	_cache = _defaults()
	commit()

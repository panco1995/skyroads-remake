class_name LevelLibrary
extends RefCounted

# 加载 res://data/levels/ 下的全部区域文件。
# 区域文件列表写死，避免导出后 DirAccess 读 res:// 的差异。

const AREA_FILES := [
	"area01.json", "area02.json", "area03.json", "area04.json", "area05.json",
	"area06.json", "area07.json", "area08.json", "area09.json", "area10.json",
]

const LEVEL_DIR := "res://data/levels"


static func load_all() -> Array[LevelData]:
	var out: Array[LevelData] = []
	for file_name in AREA_FILES:
		var path := LEVEL_DIR.path_join(file_name)
		if not FileAccess.file_exists(path):
			push_warning("缺少关卡文件: %s" % path)
			continue
		var text := FileAccess.get_file_as_string(path)
		if text.is_empty():
			push_error("关卡文件为空: %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(text)
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("关卡文件格式错误: %s" % path)
			continue
		var dict: Dictionary = parsed
		var area_theme: Dictionary = dict.get("theme", {})
		var levels: Array = dict.get("levels", [])
		for lv_dict in levels:
			var lv := LevelData.from_dict(lv_dict)
			# 区域主题作为默认值，关卡自身可以覆盖
			var merged := area_theme.duplicate(true)
			for k in lv.theme.keys():
				merged[k] = lv.theme[k]
			lv.theme = merged
			out.append(lv)
	out.sort_custom(func(a: LevelData, b: LevelData) -> bool:
		if a.area == b.area:
			return a.road < b.road
		return a.area < b.area)
	return out


## 按 area / road 查找
static func find(levels: Array[LevelData], area: int, road: int) -> LevelData:
	for lv in levels:
		if lv.area == area and lv.road == road:
			return lv
	return null

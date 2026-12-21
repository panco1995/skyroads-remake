class_name LevelData
extends RefCounted

# 单条道路的关卡数据。来源是 res://data/levels/areaXX.json

var id := ""
var area := 1
var road := 1
var title := ""
var gravity := GameConfig.DEFAULT_GRAVITY
var grid_width := GameConfig.ROAD_COLS
var rows: PackedStringArray = PackedStringArray()
var theme := {}
var hint := ""

var runway_rows := 3  # 起飞跑道（自动生成，不占用设计行数）


static func from_dict(d: Dictionary) -> LevelData:
	var lv := LevelData.new()
	lv.id = str(d.get("id", ""))
	lv.area = int(d.get("area", 1))
	lv.road = int(d.get("road", 1))
	lv.title = str(d.get("title", lv.id))
	lv.gravity = float(d.get("gravity", GameConfig.DEFAULT_GRAVITY))
	lv.hint = str(d.get("hint", ""))
	var row_list: Array = d.get("rows", [])
	for r in row_list:
		lv.rows.append(str(r))
	# 网格宽度取所有行里最长的那行
	lv.grid_width = 0
	for r in lv.rows:
		lv.grid_width = max(lv.grid_width, r.length())
	if lv.grid_width <= 0:
		lv.grid_width = GameConfig.ROAD_COLS
	lv.theme = d.get("theme", {})
	return lv


func row_count() -> int:
	return rows.size()


func display_name() -> String:
	return "Area %02d - Road %02d  %s" % [area, road, title]

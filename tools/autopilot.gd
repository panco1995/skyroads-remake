extends SceneTree

# 离线自动通关验证器。
# 用法： godot --headless --path <项目> --script res://tools/autopilot.gd
# 作用：用一套简单策略驾驶飞船跑完每一条道路，验证
#   1) 关卡在物理上确实可通关（缺口宽度与重力/速度匹配）
#   2) 没有被地形卡死的位置
#   3) 资源消耗曲线是否留有余量

const DT := 1.0 / 60.0
const MAX_FRAMES := 60 * 240


func _initialize() -> void:
	var levels := LevelLibrary.load_all()
	if levels.is_empty():
		print("没有加载到关卡")
		quit(1)
		return

	var wins := 0
	var fails := 0
	print("关卡        重力   结果   用时    燃料%  氧气%  说明")
	print("------------------------------------------------------------")
	for lv in levels:
		var res := _run(lv)
		var tag: String = str(res["outcome"])
		if tag == "win":
			wins += 1
		else:
			fails += 1
		print("%-10s %5d  %-6s %6.1fs %5d%% %5d%%  %s" % [
			lv.id, int(lv.gravity), tag, float(res["time"]),
			int(round(float(res["fuel"]) * 100.0)), int(round(float(res["oxygen"]) * 100.0)),
			str(res["reason"])])
	print("------------------------------------------------------------")
	print("通过 %d / %d" % [wins, levels.size()])
	quit(0 if fails == 0 else 2)


func _run(lv: LevelData) -> Dictionary:
	var track := Track.new()
	track.build(lv)
	var ship := Ship.new()
	ship.setup(track)
	ship.active = true

	var bot := AutopilotBot.new()
	bot.track = track
	bot.ship = ship
	ship.input_provider = bot.think

	# GDScript 的 lambda 是按值捕获，状态要放在引用类型里
	var result := {"outcome": "timeout", "reason": ""}
	ship.failed.connect(func(r: String) -> void:
		result["outcome"] = "fail"
		result["reason"] = r)
	ship.won.connect(func() -> void:
		result["outcome"] = "win"
		result["reason"] = "驶入终点隧道")

	var frames := 0
	while ship.active and frames < MAX_FRAMES:
		ship.step(DT)
		frames += 1
	if result["outcome"] == "timeout":
		result["reason"] = "超时未完成"

	return {
		"outcome": result["outcome"],
		"reason": result["reason"],
		"time": ship.resources.elapsed,
		"fuel": ship.resources.fuel_ratio(),
		"oxygen": ship.resources.oxygen_ratio(),
	}

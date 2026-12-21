class_name ResourceManager
extends RefCounted

# 燃料 / 氧气 双资源系统（GDD 第 6 章）。
# 燃料 = 基础消耗 + 速度相关消耗；氧气 = 纯时间消耗。两者独立，耗尽分别判负。

var fuel := GameConfig.MAX_FUEL
var oxygen := GameConfig.MAX_OXYGEN
var elapsed := 0.0
var running := true


func reset() -> void:
	fuel = GameConfig.MAX_FUEL
	oxygen = GameConfig.MAX_OXYGEN
	elapsed = 0.0
	running = true


func tick(delta: float, speed: float) -> void:
	if not running:
		return
	elapsed += delta
	var fuel_drain := GameConfig.FUEL_IDLE_DRAIN + GameConfig.FUEL_PER_SPEED * absf(speed)
	fuel = maxf(0.0, fuel - fuel_drain * delta)
	oxygen = maxf(0.0, oxygen - GameConfig.OXYGEN_DRAIN * delta)


func add_supplies(count: int = 1) -> void:
	fuel = minf(GameConfig.MAX_FUEL, fuel + GameConfig.SUPPLY_FUEL * count)
	oxygen = minf(GameConfig.MAX_OXYGEN, oxygen + GameConfig.SUPPLY_OXYGEN * count)


func fuel_ratio() -> float:
	return fuel / GameConfig.MAX_FUEL


func oxygen_ratio() -> float:
	return oxygen / GameConfig.MAX_OXYGEN


func is_low_fuel() -> bool:
	return fuel_ratio() <= GameConfig.LOW_RESOURCE_RATIO


func is_low_oxygen() -> bool:
	return oxygen_ratio() <= GameConfig.LOW_RESOURCE_RATIO


## 返回耗尽原因，未耗尽返回空串
func exhausted_reason() -> String:
	if fuel <= 0.0:
		return "燃料耗尽"
	if oxygen <= 0.0:
		return "氧气耗尽"
	return ""

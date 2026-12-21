class_name AutopilotBot
extends RefCounted

# 自动驾驶策略：用于离线可通关性验证，以及录制截图。
# 策略很简单，但足以暴露「缺口太宽跳不过去 / 被地形卡死 / 资源不够」这类问题。

var track: Track
var ship: Ship
var frame := 0
var jump_hold := 0


func think() -> Dictionary:
	frame += 1
	var z := ship.position.z
	var r := track.row_of(z)
	var c := track.col_of(ship.position.x)

	var target_col := _pick_column(r, c)
	var target_x := _avoid_fire(r, target_col)

	var airtime := 2.0 * GameConfig.JUMP_IMPULSE / ship.gravity_accel
	var gap := _gap_ahead(r, target_col)
	var want_v := GameConfig.MAX_SPEED
	if gap.has("width"):
		want_v = (float(gap["width"]) * GameConfig.TILE) / airtime + 1.6
	var throttle := 1.0
	if ship.speed > want_v + 0.4:
		throttle = -1.0
	elif ship.speed > want_v:
		throttle = 0.0

	var jump_pressed := false
	if ship.on_ground and gap.has("width"):
		var gap_units := float(gap["width"]) * GameConfig.TILE
		var lead := ship.speed * airtime - gap_units - 0.9
		var edge_z := float(gap["edge_row"]) * GameConfig.TILE + track.start_z
		var dist := edge_z - z
		if lead > 0.0 and dist <= lead and dist > -0.8:
			jump_pressed = true
			jump_hold = 18
	if jump_hold > 0:
		jump_hold -= 1

	# steer 是屏幕空间：+1 = 屏幕右 = 世界 -X
	var steer := clampf((ship.position.x - target_x) / 1.5, -1.0, 1.0)
	return {
		"throttle": throttle,
		"steer": steer,
		"jump_pressed": jump_pressed,
		"jump_held": jump_hold > 0 or ship.vy > 0.0,
	}


func _pick_column(r: int, c: int) -> int:
	var best := c
	var best_score := -1e9
	for cc in range(track.grid_width):
		var trouble := -1
		for k in range(r, mini(r + 24, track.row_count)):
			var s := track.cell_surface(k, cc)
			if s == GameConfig.Surface.GAP or s == GameConfig.Surface.OBSTACLE:
				trouble = k
				break
		var runway := 24
		var blocked := false
		if trouble >= 0:
			runway = trouble - r
			blocked = track.cell_surface(trouble, cc) == GameConfig.Surface.OBSTACLE
		var score := float(runway) - 0.9 * absf(float(cc - c))
		if blocked:
			score -= 8.0
		if score > best_score:
			best_score = score
			best = cc
	return best


func _gap_ahead(r: int, cc: int) -> Dictionary:
	var k := r
	while k < track.row_count and track.cell_surface(k, cc) != GameConfig.Surface.GAP:
		k += 1
	if k >= track.row_count:
		return {}
	var width := 0
	while k + width < track.row_count and track.cell_surface(k + width, cc) == GameConfig.Surface.GAP:
		width += 1
	return {"edge_row": k, "width": width}


func _avoid_fire(r: int, cc: int) -> float:
	for k in range(r, mini(r + 14, track.row_count)):
		if track.cell_surface(k, cc) != GameConfig.Surface.BURNING:
			continue
		var x0 := -track.half_width + cc * GameConfig.TILE
		var safe := GameConfig.BURN_SAFE_EDGE
		var left := x0 + safe - 0.35
		var right := x0 + GameConfig.TILE - safe + 0.35
		return left if absf(left - ship.position.x) < absf(right - ship.position.x) else right
	return -track.half_width + (cc + 0.5) * GameConfig.TILE

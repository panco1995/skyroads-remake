class_name GameSession
extends Node3D

# 一局游戏的运行时：装比赛道、飞船、相机、HUD，并处理暂停 / 重试 / 结算。

signal session_finished(result: Dictionary)
signal next_requested()
signal retry_requested()
signal menu_requested()

const CAM_OFFSET := Vector3(0.0, 10.6, -9.6)
const CAM_LOOK_AHEAD := 13.0

var level: LevelData
var track: Track
var ship: Ship
var scenery: SpaceScenery
var camera: Camera3D
var hud: HUD
var pause_menu: PauseMenu
var result_panel: ResultPanel

var paused := false
var finished := false

var _cam_pos := Vector3.ZERO
var _look_target := Vector3.ZERO


func setup(lv: LevelData, env_node: WorldEnvironment = null) -> void:
	level = lv
	for c in get_children():
		c.queue_free()
	finished = false
	paused = false

	scenery = SpaceScenery.new()
	scenery.name = "Scenery"
	add_child(scenery)
	scenery.setup(lv.theme, env_node, false)

	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.build(lv)

	ship = Ship.new()
	ship.name = "Ship"
	add_child(ship)
	ship.setup(track)
	ship.failed.connect(_on_ship_failed)
	ship.won.connect(_on_ship_won)
	ship.supplied.connect(_on_supplied)
	ship.landed.connect(_on_landed)
	ship.active = true

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 64.0
	camera.near = 0.2
	camera.far = 2200.0
	camera.current = true
	add_child(camera)

	_cam_pos = ship.position + CAM_OFFSET
	_look_target = ship.position + Vector3(0, 1.0, CAM_LOOK_AHEAD)
	camera.position = _cam_pos
	camera.look_at(_look_target, Vector3.UP)

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(lv)

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_resume)
	pause_menu.retry_requested.connect(retry)
	pause_menu.menu_requested.connect(func(): menu_requested.emit())
	pause_menu.settings_requested.connect(func(): hud.show_message("设置在主菜单中提供", UITheme.ACCENT, 1.2))

	result_panel = ResultPanel.new()
	result_panel.name = "ResultPanel"
	add_child(result_panel)
	result_panel.next_requested.connect(func(): next_requested.emit())
	result_panel.retry_requested.connect(retry)
	result_panel.menu_requested.connect(func(): menu_requested.emit())


func _process(delta: float) -> void:
	if ship == null:
		return
	scenery.follow(ship.position.z)
	if paused:
		return
	_update_camera(delta)
	hud.update_state(ship, track, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if finished:
			return
		if paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and not paused:
		retry()
		get_viewport().set_input_as_handled()


func _pause() -> void:
	paused = true
	ship.active = false
	pause_menu.open()


func _resume() -> void:
	paused = false
	pause_menu.close()
	if not finished:
		ship.active = true


func retry() -> void:
	paused = false
	finished = false
	pause_menu.close()
	result_panel.close()
	ship.reset()
	ship.active = true
	_cam_pos = ship.position + CAM_OFFSET
	_look_target = ship.position + Vector3(0, 1.0, CAM_LOOK_AHEAD)
	camera.position = _cam_pos
	camera.look_at(_look_target, Vector3.UP)
	hud.show_message("重新开始", UITheme.ACCENT, 1.0)


func _update_camera(delta: float) -> void:
	var speed_ratio := ship.speed / GameConfig.MAX_SPEED
	var desired := ship.position + CAM_OFFSET
	# 高速时相机稍微拉远，制造速度感
	desired.y += speed_ratio * 0.9
	desired.z -= speed_ratio * 2.0
	var t := 1.0 - exp(-9.0 * delta)
	_cam_pos = _cam_pos.lerp(desired, t)
	camera.position = _cam_pos

	var look := ship.position + Vector3(0, 0.6, CAM_LOOK_AHEAD)
	_look_target = _look_target.lerp(look, 1.0 - exp(-10.0 * delta))
	camera.look_at(_look_target, Vector3.UP)
	camera.fov = lerpf(camera.fov, 64.0 + speed_ratio * 8.0, 1.0 - exp(-6.0 * delta))


func _on_supplied(count: int) -> void:
	hud.show_message("补给 +%d" % count, UITheme.GOOD, 1.0)


func _on_landed(surface: int) -> void:
	if surface == GameConfig.Surface.BOOST:
		hud.show_message("加速带！", UITheme.ACCENT_WARM, 0.8)
	elif surface == GameConfig.Surface.SLIPPERY:
		hud.show_message("冰面：难以刹车", UITheme.ACCENT, 0.9)
	elif surface == GameConfig.Surface.STICKY:
		hud.show_message("粘性地面：减速极快", UITheme.ACCENT, 0.9)
	elif surface == GameConfig.Surface.TRICKY:
		hud.show_message("黑色地面", UITheme.TEXT_DIM, 0.9)


func _on_ship_failed(reason: String) -> void:
	if finished:
		return
	finished = true
	ship.active = false
	_save_result("fail", reason)


func _on_ship_won() -> void:
	if finished:
		return
	finished = true
	ship.active = false
	_save_result("win", "驶入终点隧道")


func _save_result(kind: String, reason: String) -> void:
	var res := {
		"result": kind,
		"reason": reason,
		"time": ship.resources.elapsed,
		"fuel": ship.resources.fuel_ratio(),
		"oxygen": ship.resources.oxygen_ratio(),
		"level_id": level.id,
	}
	if kind == "win":
		SaveData.mark_completed(level.id, ship.resources.elapsed)
		res["best_time"] = SaveData.best_time(level.id)
		# 记录解锁进度后刷新菜单显示
		session_finished.emit(res)
		result_panel.show_result(res, _has_next_level())
	else:
		session_finished.emit(res)
		result_panel.show_result(res, false)


func _has_next_level() -> bool:
	var all := LevelLibrary.load_all()
	for lv in all:
		if lv.area == level.area and lv.road == level.road + 1:
			return true
	return false

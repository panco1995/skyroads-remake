class_name Ship
extends Node3D

# 飞船运动模型（GDD 第 2、5 章）。
# 纵向速度由玩家输入控制，横向有惯性与摩擦，跳跃高度由关卡重力决定。
# 碰撞完全基于赛道网格查询，不使用物理引擎。

signal failed(reason: String)
signal won()
signal jumped()
signal landed(surface: int)
signal supplied(count: int)
signal boosted()

const PROBE_FRONT := 1.5     # 前方探针（用于提前判定撞墙）
const LEDGE_FRONT := 1.2    # 前方落点探针（用于边缘宽容）

var track: Track
var resources := ResourceManager.new()

var speed := 0.0
var lateral := 0.0
var vy := 0.0
var on_ground := true
var active := false
var gravity_accel := GameConfig.DEFAULT_GRAVITY * GameConfig.GRAVITY_SCALE

var current_surface := GameConfig.Surface.NORMAL
var _coyote := 0.0
var _jump_buffer := 0.0
var _jump_held := false
var _tunnel_entered := false
var _wins := false
var _bank := 0.0
var _engine: MeshInstance3D

## 可选的输入提供者（离线测试注入）。返回 {throttle, steer, jump_pressed, jump_held}
var input_provider := Callable()


func setup(t: Track) -> void:
	track = t
	gravity_accel = t.level.gravity * GameConfig.GRAVITY_SCALE
	reset()


func reset() -> void:
	speed = 0.0
	lateral = 0.0
	vy = 0.0
	on_ground = true
	_coyote = 0.0
	_jump_buffer = 0.0
	_tunnel_entered = false
	_wins = false
	resources.reset()
	if track != null:
		position = Vector3(0.0, 0.0, track.spawn_z)
	rotation = Vector3.ZERO


func _ready() -> void:
	_build_visual()


# ---------------------------------------------------------------- 视觉

func _build_visual() -> void:
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.86, 0.22, 0.16)
	hull_mat.roughness = 0.42
	hull_mat.metallic = 0.25

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.93, 0.93, 0.96)
	trim_mat.roughness = 0.35

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.25, 0.85, 0.95)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.25, 0.85, 0.95)
	glass_mat.emission_energy_multiplier = 1.4
	glass_mat.roughness = 0.1

	# 主体
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(GameConfig.SHIP_WIDTH, 0.85, GameConfig.SHIP_LENGTH * 0.78)
	body.mesh = bm
	body.material_override = hull_mat
	body.position = Vector3(0, 0.5, 0)
	visual.add_child(body)

	# 座舱
	var cockpit := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(GameConfig.SHIP_WIDTH * 0.52, 0.55, GameConfig.SHIP_LENGTH * 0.30)
	cockpit.mesh = cm
	cockpit.material_override = glass_mat
	cockpit.position = Vector3(0, 1.05, 0.35)
	visual.add_child(cockpit)

	# 机首
	var nose := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(GameConfig.SHIP_WIDTH * 0.46, 0.55, GameConfig.SHIP_LENGTH * 0.3)
	nose.mesh = nm
	nose.material_override = trim_mat
	nose.position = Vector3(0, 0.52, GameConfig.SHIP_LENGTH * 0.48)
	visual.add_child(nose)

	# 两侧短翼
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.5, 0.3, GameConfig.SHIP_LENGTH * 0.45)
		wing.mesh = wm
		wing.material_override = trim_mat
		wing.position = Vector3(side * (GameConfig.SHIP_WIDTH * 0.5 + 0.2), 0.35, -0.2)
		visual.add_child(wing)

	# 引擎尾焰
	_engine = MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(GameConfig.SHIP_WIDTH * 0.6, 0.4, 0.5)
	_engine.mesh = em
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(1.0, 0.72, 0.25)
	emat.emission_enabled = true
	emat.emission = Color(1.0, 0.62, 0.15)
	emat.emission_energy_multiplier = 2.4
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_engine.material_override = emat
	_engine.position = Vector3(0, 0.5, -GameConfig.SHIP_LENGTH * 0.44)
	visual.add_child(_engine)


# ---------------------------------------------------------------- 主循环

func _physics_process(delta: float) -> void:
	step(delta)


## 单帧物理步进。拆出来是为了让离线自动通关测试可以直接驱动飞船。
func step(delta: float) -> void:
	if not active or track == null:
		return

	var inp := _read_input()
	_jump_held = inp["jump_held"]
	if inp["jump_pressed"]:
		_jump_buffer = GameConfig.JUMP_BUFFER
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	current_surface = track.surface_at(position.x, position.z)

	_move_longitudinal(delta, inp["throttle"])
	_move_lateral(delta, inp["steer"])
	_move_vertical(delta)
	if not active:
		return

	_check_environment()
	if not active:
		return

	resources.tick(delta, speed)
	var ex := resources.exhausted_reason()
	if ex != "":
		_fail(ex)
		return

	_check_tunnel()
	_animate(delta)


## 输入来源。默认读键盘；离线测试可以注入自定义输入。
func _read_input() -> Dictionary:
	if input_provider.is_valid():
		return input_provider.call()
	return {
		"throttle": Input.get_action_strength("accelerate") - Input.get_action_strength("brake"),
		"steer": Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		"jump_pressed": Input.is_action_just_pressed("jump"),
		"jump_held": Input.is_action_pressed("jump"),
	}


func _move_longitudinal(delta: float, throttle: float) -> void:
	var accel_mult := SurfaceBehavior.accel_mult(current_surface)
	var brake_mult := SurfaceBehavior.brake_mult(current_surface)

	if throttle > 0.01:
		speed += GameConfig.ACCEL * accel_mult * throttle * delta
	elif throttle < -0.01:
		speed -= GameConfig.BRAKE * brake_mult * (-throttle) * delta
	else:
		speed = move_toward(speed, 0.0, GameConfig.IDLE_DRAG * delta)

	var push := SurfaceBehavior.boost_push(current_surface)
	if push > 0.0:
		speed += push * delta
		boosted.emit()

	speed = clampf(speed, 0.0, GameConfig.MAX_SPEED)
	position.z += speed * delta


func _move_lateral(delta: float, steer: float) -> void:
	if absf(steer) > 0.01:
		lateral = move_toward(lateral, steer * GameConfig.LATERAL_MAX, GameConfig.LATERAL_ACCEL * delta)
	else:
		lateral = move_toward(lateral, 0.0, SurfaceBehavior.friction(current_surface) * delta)

	# lateral > 0 表示玩家想往屏幕右侧移动 = 世界 -X
	position.x += lateral * delta * GameConfig.SCREEN_RIGHT_X
	var limit := track.half_width - GameConfig.SHIP_WIDTH * 0.5
	if position.x > limit:
		position.x = limit
		lateral = maxf(lateral, 0.0)
	elif position.x < -limit:
		position.x = -limit
		lateral = minf(lateral, 0.0)


func _move_vertical(delta: float) -> void:
	var g_center := track.ground_at(position.x, position.z)
	var g_front := track.ground_at(position.x, position.z + PROBE_FRONT)

	# 撞墙检测：正前方或脚下格子的顶面高过船底 → 正面撞击
	if not is_nan(g_front) and g_front > position.y + 0.05:
		_fail("撞上了障碍")
		return

	if on_ground:
		if is_nan(g_center):
			on_ground = false
			vy = 0.0
			_coyote = GameConfig.COYOTE_TIME
		elif g_center > position.y + 0.05:
			_fail("撞上了障碍")
			return
		elif g_center < position.y - 0.8:
			on_ground = false
			vy = 0.0
			_coyote = GameConfig.COYOTE_TIME
		else:
			position.y = g_center
			_coyote = GameConfig.COYOTE_TIME
	else:
		_coyote = maxf(0.0, _coyote - delta)
		var prev_y := position.y
		vy -= gravity_accel * delta
		if vy > 0.0 and not _jump_held:
			vy -= gravity_accel * (GameConfig.JUMP_CUT_MULT - 1.0) * delta
		position.y += vy * delta

		# 起跳
		if _jump_buffer > 0.0 and (_coyote > 0.0 or GameConfig.AUTO_REJUMP_WHILE_HELD):
			if _coyote > 0.0:
				vy = GameConfig.JUMP_IMPULSE
				on_ground = false
				_coyote = 0.0
				_jump_buffer = 0.0
				jumped.emit()

		# 落地判定：取所有不高于起跳前高度的地面里最高的一个
		var landing := NAN
		for probe in [g_center, track.ground_at(position.x, position.z + LEDGE_FRONT)]:
			if is_nan(probe):
				continue
			if probe <= prev_y + 0.05:
				landing = probe if is_nan(landing) else maxf(landing, probe)
		if not is_nan(landing) and vy <= 0.0 and position.y <= landing:
			position.y = landing
			vy = 0.0
			on_ground = true
			landed.emit(current_surface)
		elif position.y < GameConfig.FALL_DEATH_Y:
			_fail("坠入了缺口")
			return

	# 地面高度跟随
	if on_ground:
		var g := track.ground_at(position.x, position.z)
		if not is_nan(g):
			position.y = g


func _check_environment() -> void:
	if track.burning_hazard(position.x, position.z):
		_fail("触碰到了燃烧地面")
		return
	var got := track.take_supplies(position.x, position.z)
	if got > 0:
		resources.add_supplies(got)
		supplied.emit(got)


func _check_tunnel() -> void:
	var row := track.row_of(position.z)
	if row == track.finish_row:
		# 必须真的开进隧道开口里，跳过隧道顶不算完成
		if position.y >= -0.2 and position.y <= GameConfig.TUNNEL_OPENING - 0.3 \
				and absf(position.x) < track.half_width - 1.6:
			_tunnel_entered = true
		return
	if row > track.finish_row:
		if _tunnel_entered and not _wins:
			_wins = true
			active = false
			won.emit()
		else:
			_fail("冲过了终点隧道")


func _fail(reason: String) -> void:
	if not active:
		return
	active = false
	failed.emit(reason)


func _animate(delta: float) -> void:
	var target_bank := lateral * 0.035
	_bank = lerpf(_bank, target_bank, clampf(delta * 8.0, 0.0, 1.0))
	var visual := get_node_or_null("Visual")
	if visual != null:
		visual.rotation.z = _bank
		visual.rotation.x = lerpf(visual.rotation.x, -speed * 0.004, clampf(delta * 6.0, 0.0, 1.0))
	if _engine != null:
		var s := 0.55 + speed / GameConfig.MAX_SPEED * 0.9
		_engine.scale = Vector3(1.0, 1.0, s)
		_engine.position.z = -GameConfig.SHIP_LENGTH * 0.44 - (s - 1.0) * 0.25

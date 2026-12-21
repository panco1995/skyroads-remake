extends SceneTree

# 自检：验证关卡数据、主题合并、物理基准值、按键重映射与存档读写。
# 用法： godot --headless --path <项目> --script res://tools/selftest.gd

var failures := 0
var checks := 0


func _initialize() -> void:
	_test_levels()
	_test_theme_merge()
	_test_physics_baseline()
	_test_direction()
	_test_rebind()
	_test_save()

	print("--------------------------------------------")
	if failures == 0:
		print("✅ 全部 %d 项自检通过" % checks)
		quit(0)
	else:
		print("❌ %d / %d 项自检失败" % [failures, checks])
		quit(1)


func ok(cond: bool, label: String, detail: String = "") -> void:
	checks += 1
	if cond:
		print("  ✓ %s %s" % [label, detail])
	else:
		failures += 1
		print("  ✗ %s %s" % [label, detail])


func _test_levels() -> void:
	print("[关卡数据]")
	var levels := LevelLibrary.load_all()
	ok(levels.size() == 30, "加载到 30 条道路", "实际 %d" % levels.size())
	var bad_rows := 0
	var bad_tunnel := 0
	var ids := {}
	for lv in levels:
		if lv.rows.is_empty():
			bad_rows += 1
			continue
		for r in lv.rows:
			if r.length() != 5:
				bad_rows += 1
		if lv.rows[lv.rows.size() - 1].replace("T", "") != "":
			bad_tunnel += 1
		ids[lv.id] = true
	ok(bad_rows == 0, "所有行宽为 5", "异常 %d" % bad_rows)
	ok(bad_tunnel == 0, "每关末行都是终点隧道", "异常 %d" % bad_tunnel)
	ok(ids.size() == 30, "关卡 id 无重复", "唯一 id %d" % ids.size())


func _test_theme_merge() -> void:
	print("[区域主题]")
	var levels := LevelLibrary.load_all()
	var themed := 0
	for lv in levels:
		if lv.theme.has("sky_top") and lv.theme.has("sky_horizon"):
			themed += 1
	ok(themed == 30, "每个关卡都拿到了区域主题", "%d / 30" % themed)
	# 不同区域应该有不同主题
	var a1: Array = levels[0].theme.get("sky_horizon", [])
	var a2: Array = levels[3].theme.get("sky_horizon", [])
	ok(a1 != a2, "不同区域天空色不同", "%s vs %s" % [a1, a2])


func _test_physics_baseline() -> void:
	print("[物理基准]")
	var g := 500.0 * GameConfig.GRAVITY_SCALE
	var airtime := 2.0 * GameConfig.JUMP_IMPULSE / g
	var height := GameConfig.JUMP_IMPULSE * GameConfig.JUMP_IMPULSE / (2.0 * g)
	ok(absf(airtime - 0.9) < 0.02, "重力 500 滞空时间 ≈ 0.90s", "%.3fs" % airtime)
	ok(absf(height - 3.0) < 0.1, "重力 500 跳高 ≈ 3.0m", "%.2fm" % height)
	var dist := GameConfig.MAX_SPEED * airtime
	ok(dist > 16.0, "最高速跳远 > 16m (4 格)", "%.1fm" % dist)
	ok(absf(GameConfig.MAX_SPEED - 18.0) < 0.001, "最高速 18 m/s")

	# 重力越大跳得越低、滞空越短
	var g_hi := 900.0 * GameConfig.GRAVITY_SCALE
	var at_hi := 2.0 * GameConfig.JUMP_IMPULSE / g_hi
	var h_hi := GameConfig.JUMP_IMPULSE * GameConfig.JUMP_IMPULSE / (2.0 * g_hi)
	ok(at_hi < airtime and h_hi < height, "重力越大跳得越低滞空越短",
		"900: %.3fs / %.2fm" % [at_hi, h_hi])

	# 地面行为
	ok(SurfaceBehavior.friction(GameConfig.Surface.SLIPPERY) < SurfaceBehavior.friction(GameConfig.Surface.NORMAL),
		"冰面横向摩擦低于普通地面")
	ok(SurfaceBehavior.accel_mult(GameConfig.Surface.STICKY) < 1.0, "粘性地面加速更慢")
	ok(SurfaceBehavior.brake_mult(GameConfig.Surface.STICKY) > 1.0, "粘性地面刹车更快")
	ok(SurfaceBehavior.boost_push(GameConfig.Surface.BOOST) > 0.0, "加速带有额外推力")
	ok(SurfaceBehavior.friction(GameConfig.Surface.TRICKY) == SurfaceBehavior.friction(GameConfig.Surface.NORMAL),
		"黑色地面只做视觉伪装，不改变物理")


func _test_direction() -> void:
	print("[左右方向]")
	# 摄像机朝 +Z 俯视 → 屏幕右 = 世界 -X。按右键必须让世界 X 变小。
	var levels := LevelLibrary.load_all()
	var track := Track.new()
	track.build(levels[0])
	var ship := Ship.new()
	ship.setup(track)
	ship.active = true
	var x0 := ship.position.x
	ship.input_provider = func() -> Dictionary:
		return {"throttle": 0.0, "steer": 1.0, "jump_pressed": false, "jump_held": false}
	for i in range(40):
		ship.step(1.0 / 60.0)
	var x1 := ship.position.x
	ok(x1 < x0 - 0.5, "按右键 → 屏幕右侧（世界 X 减小）", "x %.2f → %.2f" % [x0, x1])

	ship.reset()
	ship.active = true
	var x2 := ship.position.x
	ship.input_provider = func() -> Dictionary:
		return {"throttle": 0.0, "steer": -1.0, "jump_pressed": false, "jump_held": false}
	for i in range(40):
		ship.step(1.0 / 60.0)
	ok(ship.position.x > x2 + 0.5, "按左键 → 屏幕左侧（世界 X 增大）",
		"x %.2f → %.2f" % [x2, ship.position.x])


func _test_rebind() -> void:
	print("[按键]")
	InputSetup.install()
	ok(InputMap.has_action("move_left"), "注册了 move_left")
	InputSetup.rebind("move_left", KEY_Q)
	ok(InputSetup.primary_key("move_left") == KEY_Q, "重映射生效")
	InputSetup.rebind("move_left", KEY_LEFT)
	ok(InputSetup.primary_key("move_left") == KEY_LEFT, "可以改回去")


func _test_save() -> void:
	print("[存档]")
	SaveData.reset_progress()
	ok(SaveData.get_data().get("unlocked", 0) == 1, "初始只解锁第一关")
	SaveData.mark_completed("A01_R01", 12.5)
	ok(SaveData.is_completed("A01_R01"), "记录通关状态")
	ok(SaveData.best_time("A01_R01") == 12.5, "记录最佳成绩")
	ok(int(SaveData.get_data().get("unlocked", 1)) >= 2, "通关后解锁下一关")
	SaveData.mark_completed("A01_R01", 20.0)
	ok(SaveData.best_time("A01_R01") == 12.5, "更慢的成绩不会覆盖最佳")
	SaveData.reset_progress()
	ok(not SaveData.is_completed("A01_R01"), "清除进度生效")

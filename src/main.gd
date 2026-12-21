extends Node

# 应用入口：主菜单 ⇄ 游戏会话之间的调度。

var levels: Array[LevelData] = []
var menu: MenuScreen
var session: GameSession
var menu_backdrop: SpaceScenery
var menu_camera: Camera3D
var preview_env: WorldEnvironment

var _capture_timer := -1.0
var _capture_path := ""
var _pause_at := -1.0
var _bot: AutopilotBot = null


func _ready() -> void:
	InputSetup.install()
	levels = LevelLibrary.load_all()
	if levels.is_empty():
		push_error("没有加载到任何关卡，请检查 res://data/levels/")
	print("已加载 %d 条道路" % levels.size())

	# 菜单用的太空背景：让主菜单和编辑器视口都有画面，而不是一片灰
	menu_backdrop = SpaceScenery.new()
	menu_backdrop.name = "MenuBackdrop"
	add_child(menu_backdrop)
	preview_env = get_node_or_null("PreviewEnv") as WorldEnvironment
	menu_backdrop.setup({
		"sky_top": [0.02, 0.025, 0.08],
		"sky_horizon": [0.32, 0.15, 0.30],
		"fog": [0.15, 0.09, 0.20],
		"planet": [0.62, 0.38, 0.24],
		"sun": [1.0, 0.92, 0.80],
	}, preview_env, false)
	menu_camera = get_node_or_null("PreviewCamera") as Camera3D
	if menu_camera != null:
		menu_camera.current = true

	menu = MenuScreen.new()
	menu.name = "Menu"
	add_child(menu)
	menu.set_levels(levels)
	menu.level_chosen.connect(_start_level)
	menu.quit_requested.connect(func(): get_tree().quit())
	if levels.is_empty():
		menu.show_error("关卡数据加载失败", "请检查 res://data/levels/ 下是否有 area01..area10.json")

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_start_capture(arg.substr(10))


func _process(delta: float) -> void:
	# 菜单背景缓慢自转，制造一点视差
	if menu_backdrop != null and (session == null or not is_instance_valid(session)):
		menu_backdrop.rotate_y(delta * 0.02)
	if _pause_at > 0.0:
		_pause_at -= delta
		if _pause_at <= 0.0:
			_pause_at = -1.0
			if session != null:
				session._pause()
	if _capture_timer < 0.0:
		return
	_capture_timer -= delta
	if _capture_timer <= 0.0:
		_capture_timer = -1.0
		_capture_frame()


func _start_level(lv: LevelData) -> void:
	menu.visible = false
	if session != null:
		session.queue_free()
	session = GameSession.new()
	session.name = "Session"
	add_child(session)
	session.setup(lv, preview_env)
	if menu_backdrop != null:
		menu_backdrop.set_active(false)
	session.next_requested.connect(_next_level)
	session.retry_requested.connect(_on_retry)
	session.menu_requested.connect(_back_to_menu)


func _on_retry() -> void:
	if session != null:
		session.retry()


func _next_level() -> void:
	if session == null or session.level == null:
		return
	var next_lv := _find_next(session.level)
	if next_lv == null:
		_back_to_menu()
		return
	_start_level(next_lv)


func _find_next(lv: LevelData) -> LevelData:
	for l in levels:
		if l.area == lv.area and l.road == lv.road + 1:
			return l
	for l in levels:
		if l.area == lv.area + 1 and l.road == 1:
			return l
	return null


func _back_to_menu() -> void:
	if session != null:
		session.queue_free()
		session = null
	if menu_camera != null:
		menu_camera.current = true
	if menu_backdrop != null:
		menu_backdrop.set_active(true)
	menu.visible = true
	menu.set_levels(levels)
	menu.show_main()


# ---------------------------------------------------------------- 截图调试
# 用法： godot --path <项目> -- --capture="A01_R01|5.0|res://shots/a01r01.png"
# 启动对应关卡并让机器人自动驾驶，到指定时间后截图退出。

func _start_capture(spec: String) -> void:
	var parts := spec.split("|")
	var raw := parts[0]
	var delay := 5.0
	if parts.size() > 1:
		delay = float(parts[1])
	_capture_path = "res://shots/shot.png"
	if parts.size() > 2:
		_capture_path = parts[2]

	var mode := ""
	var lid := raw
	if raw.contains(":"):
		var seg := raw.split(":")
		mode = seg[0]
		lid = seg[1]

	if mode == "" and lid == "menu":
		_capture_timer = delay
		return
	if mode == "" and lid == "levels":
		menu.show_levels()
		_capture_timer = delay
		return
	if mode == "" and lid == "settings":
		menu.show_settings()
		_capture_timer = delay
		return

	for lv in levels:
		if lv.id != lid:
			continue
		_start_level(lv)
		# 注意：RefCounted 局部变量离开作用域会被回收，Callable 会失效，必须持有成员引用
		_bot = AutopilotBot.new()
		_bot.track = session.track
		_bot.ship = session.ship
		session.ship.input_provider = _bot.think
		match mode:
			"result":
				session.session_finished.connect(func(_res: Dictionary) -> void:
					_capture_timer = 0.7)
			"pause":
				_pause_at = delay
				_capture_timer = delay + 0.4
			"xpos":
				# 诊断用：把飞船放到指定世界坐标，验证屏幕左右与世界 X 的对应关系
				session.ship.position.x = float(parts[3]) if parts.size() > 3 else 6.0
				session.ship.active = false
				_capture_timer = delay
			_:
				_capture_timer = delay
		return
	push_error("截图关卡不存在: %s" % raw)


func _capture_frame() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(_capture_path)
	if err == OK:
		print("截图已保存: %s" % _capture_path)
	else:
		push_error("截图保存失败: %s" % _capture_path)
	get_tree().quit()

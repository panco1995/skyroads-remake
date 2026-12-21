class_name MenuScreen
extends CanvasLayer

# 主菜单 / 关卡选择 / 设置。全部用代码搭建。

signal level_chosen(level: LevelData)
signal quit_requested()

var _root: Control
var _main_panel: Control
var _level_panel: Control
var _level_list: VBoxContainer
var _progress_label: Label
var _levels: Array[LevelData] = []
var _settings: SettingsPanel


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.make_theme()
	add_child(_root)
	_build_background()
	_build_main()
	_build_levels()
	_build_settings()
	show_main()


# ---------------------------------------------------------------- 背景

func _build_background() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.03, 0.09, 0.55))
	grad.set_color(1, Color(0.14, 0.07, 0.18, 0.80))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 32
	tex.height = 512
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	# 星空用 3D 场景里的真实星场，这里不再叠加 2D 假星


# ---------------------------------------------------------------- 主菜单

func _build_main() -> void:
	_main_panel = Control.new()
	_main_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_main_panel)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_panel.add_child(center_wrap)

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 6)
	center.custom_minimum_size = Vector2(380, 0)
	center_wrap.add_child(center)

	var title := Label.new()
	title.text = "SKYROADS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.35, 0.75))
	title.add_theme_constant_override("outline_size", 8)
	center.add_child(title)

	var sub := Label.new()
	sub.text = "核心玩法复刻  ·  1993"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	center.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 26)
	center.add_child(spacer)

	var start_btn := _menu_button("开始游戏", 21)
	start_btn.pressed.connect(_on_start_pressed)
	center.add_child(start_btn)

	var level_btn := _menu_button("关卡选择", 19)
	level_btn.pressed.connect(show_levels)
	center.add_child(level_btn)

	var set_btn := _menu_button("设置", 19)
	set_btn.pressed.connect(show_settings)
	center.add_child(set_btn)

	var quit_btn := _menu_button("退出", 19)
	quit_btn.pressed.connect(func(): quit_requested.emit())
	center.add_child(quit_btn)

	_progress_label = Label.new()
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_label.add_theme_font_size_override("font_size", 14)
	_progress_label.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 18)
	center.add_child(pad)
	center.add_child(_progress_label)


func _on_start_pressed() -> void:
	# 从已解锁的最后一关开始
	var unlocked := int(SaveData.get_data().get("unlocked", 1))
	var idx := clampi(unlocked - 1, 0, maxi(0, _levels.size() - 1))
	if _levels.is_empty():
		return
	level_chosen.emit(_levels[idx])


func _menu_button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 48)
	b.add_theme_font_size_override("font_size", font_size)
	return b


# ---------------------------------------------------------------- 关卡选择

func _build_levels() -> void:
	_level_panel = Control.new()
	_level_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_panel.visible = false
	_root.add_child(_level_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.93)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_panel.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 90)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 30)
	_level_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var title := Label.new()
	title.text = "选择道路"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.TEXT)
	root.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	_level_list = VBoxContainer.new()
	_level_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_level_list)

	var back := _menu_button("返回", 17)
	back.custom_minimum_size = Vector2(140, 42)
	back.pressed.connect(show_main)
	root.add_child(back)


func set_levels(levels: Array[LevelData]) -> void:
	_levels = levels
	if _level_list == null:
		return
	for c in _level_list.get_children():
		c.queue_free()

	var unlocked := int(SaveData.get_data().get("unlocked", 1))
	var current_area := -1
	for lv in levels:
		if lv.area != current_area:
			current_area = lv.area
			var head := Label.new()
			head.text = "区域 %02d" % lv.area
			head.add_theme_font_size_override("font_size", 20)
			head.add_theme_color_override("font_color", UITheme.ACCENT)
			head.add_theme_constant_override("margin_top", 10)
			_level_list.add_child(head)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_level_list.add_child(row)

		var idx := (lv.area - 1) * 3 + (lv.road - 1)
		var is_unlocked := idx < unlocked
		var done := SaveData.is_completed(lv.id)

		var b := Button.new()
		b.text = "道路 %02d   %s" % [lv.road, lv.title]
		b.custom_minimum_size = Vector2(360, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = not is_unlocked
		if done:
			b.add_theme_color_override("font_color", UITheme.GOOD)
		elif not is_unlocked:
			b.add_theme_color_override("font_color", Color(0.45, 0.45, 0.5))
		b.pressed.connect(func(): level_chosen.emit(lv))
		row.add_child(b)

		var info := Label.new()
		var best := SaveData.best_time(lv.id)
		if done:
			info.text = "已通关  最佳 %.1fs" % best
			info.add_theme_color_override("font_color", UITheme.GOOD)
		elif is_unlocked:
			info.text = "重力 %d" % int(lv.gravity)
			info.add_theme_color_override("font_color", UITheme.TEXT_DIM)
		else:
			info.text = "未解锁"
			info.add_theme_color_override("font_color", Color(0.45, 0.45, 0.5))
		info.add_theme_font_size_override("font_size", 13)
		info.custom_minimum_size = Vector2(150, 0)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(info)


# ---------------------------------------------------------------- 设置

func _build_settings() -> void:
	_settings = SettingsPanel.new()
	_settings.name = "SettingsPanel"
	add_child(_settings)
	_settings.closed.connect(func() -> void: show_main())


# ---------------------------------------------------------------- 切换

## 关卡数据缺失等致命问题时的可见提示，避免只看到一片空白
func show_error(title: String, detail: String) -> void:
	show_main()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.16, 0.05, 0.06, 0.95), Color(0.8, 0.2, 0.2, 0.5)))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-240, 80)
	panel.custom_minimum_size = Vector2(480, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", UITheme.DANGER)
	box.add_child(t)
	var d := Label.new()
	d.text = detail
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_font_size_override("font_size", 14)
	d.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	box.add_child(d)


func show_main() -> void:
	_main_panel.visible = true
	_level_panel.visible = false
	if _settings != null:
		_settings.hide_panel()
	_refresh_progress()


func show_levels() -> void:
	_main_panel.visible = false
	_level_panel.visible = true
	if _settings != null:
		_settings.hide_panel()
	set_levels(_levels)


func show_settings() -> void:
	_main_panel.visible = false
	_level_panel.visible = false
	_settings.show_panel()


func _refresh_progress() -> void:
	var data := SaveData.get_data()
	var done: Array = data.get("completed", [])
	_progress_label.text = "已通关 %d / 30 条道路" % done.size()

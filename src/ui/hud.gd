class_name HUD
extends CanvasLayer

# 游戏内 HUD：速度、Fuel、Oxygen、Progress、Gravity（GDD 第 8 章）。
# 全部用代码搭建，方便和游戏逻辑保持同步。

var _gauge: Control
var _speed_value: Label
var _speed_hint: Label
var _gravity_value: Label
var _level_label: Label
var _fuel_bar: Dictionary = {}
var _fuel_fill: ColorRect
var _fuel_value: Label
var _oxygen_bar: Dictionary = {}
var _oxygen_fill: ColorRect
var _oxygen_value: Label
var _progress_fill: ColorRect
var _progress_value: Label
var _message: Label
var _message_timer := 0.0
var _blink := 0.0

var show_gravity := true


func _ready() -> void:
	layer = 10
	_build()


func setup(level: LevelData) -> void:
	_level_label.text = "%02d-%02d  %s" % [level.area, level.road, level.title]
	_gravity_value.text = "%d" % int(level.gravity)
	_message.text = ""
	_message_timer = 0.0


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ---------- 左上：速度表 ----------
	var speed_panel := PanelContainer.new()
	speed_panel.add_theme_stylebox_override("panel", UITheme.panel_style())
	speed_panel.position = Vector2(22, 20)
	speed_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(speed_panel)

	var speed_box := VBoxContainer.new()
	speed_box.add_theme_constant_override("separation", 0)
	speed_panel.add_child(speed_box)

	_gauge = Control.new()
	_gauge.custom_minimum_size = Vector2(148, 118)
	_gauge.draw.connect(_draw_gauge)
	speed_box.add_child(_gauge)

	_speed_value = Label.new()
	_speed_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_value.add_theme_font_size_override("font_size", 30)
	_speed_value.add_theme_color_override("font_color", UITheme.TEXT)
	_speed_value.set_anchors_preset(Control.PRESET_CENTER)
	_gauge.add_child(_speed_value)

	_speed_hint = Label.new()
	_speed_hint.text = "速度"
	_speed_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_hint.add_theme_font_size_override("font_size", 12)
	_speed_hint.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	speed_box.add_child(_speed_hint)

	# ---------- 右上：关卡与重力 ----------
	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", UITheme.panel_style())
	info_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info_panel.position = Vector2(-248, 20)
	info_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(info_panel)

	var info_box := VBoxContainer.new()
	info_box.alignment = BoxContainer.ALIGNMENT_END
	info_panel.add_child(info_box)

	_level_label = Label.new()
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level_label.add_theme_font_size_override("font_size", 18)
	_level_label.add_theme_color_override("font_color", UITheme.TEXT)
	info_box.add_child(_level_label)

	var grav_row := HBoxContainer.new()
	grav_row.alignment = BoxContainer.ALIGNMENT_END
	grav_row.add_theme_constant_override("separation", 8)
	info_box.add_child(grav_row)

	var grav_label := Label.new()
	grav_label.text = "重力"
	grav_label.add_theme_font_size_override("font_size", 13)
	grav_label.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	grav_row.add_child(grav_label)

	_gravity_value = Label.new()
	_gravity_value.add_theme_font_size_override("font_size", 18)
	_gravity_value.add_theme_color_override("font_color", UITheme.ACCENT)
	grav_row.add_child(_gravity_value)

	# ---------- 左下：Fuel / Oxygen ----------
	var res_panel := PanelContainer.new()
	res_panel.add_theme_stylebox_override("panel", UITheme.panel_style())
	res_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	res_panel.position = Vector2(22, -104)
	res_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	res_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(res_panel)

	var res_box := VBoxContainer.new()
	res_box.add_theme_constant_override("separation", 7)
	res_panel.add_child(res_box)

	_fuel_bar = _add_bar(res_box, "燃料 FUEL", UITheme.ACCENT_WARM)
	_fuel_fill = _fuel_bar["fill"]
	_fuel_value = _fuel_bar["value"]
	_oxygen_bar = _add_bar(res_box, "氧气 OXYGEN", UITheme.ACCENT)
	_oxygen_fill = _oxygen_bar["fill"]
	_oxygen_value = _oxygen_bar["value"]

	# ---------- 右下：进度 ----------
	var prog_panel := PanelContainer.new()
	prog_panel.add_theme_stylebox_override("panel", UITheme.panel_style())
	prog_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	prog_panel.position = Vector2(-248, -72)
	prog_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	prog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prog_panel)

	var prog_box := VBoxContainer.new()
	prog_box.add_theme_constant_override("separation", 6)
	prog_panel.add_child(prog_box)

	var prog_head := HBoxContainer.new()
	prog_box.add_child(prog_head)
	var prog_label := Label.new()
	prog_label.text = "进度"
	prog_label.add_theme_font_size_override("font_size", 13)
	prog_label.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	prog_head.add_child(prog_label)
	_progress_value = Label.new()
	_progress_value.add_theme_font_size_override("font_size", 15)
	_progress_value.add_theme_color_override("font_color", UITheme.TEXT)
	prog_head.add_child(_progress_value)

	var prog_track := Control.new()
	prog_track.custom_minimum_size = Vector2(210, 8)
	prog_box.add_child(prog_track)
	var prog_bg := ColorRect.new()
	prog_bg.color = Color(1, 1, 1, 0.10)
	prog_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	prog_track.add_child(prog_bg)
	_progress_fill = ColorRect.new()
	_progress_fill.color = UITheme.GOOD
	_progress_fill.position = Vector2.ZERO
	_progress_fill.size = Vector2(0, 8)
	prog_track.add_child(_progress_fill)

	# ---------- 中央提示 ----------
	_message = Label.new()
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.add_theme_font_size_override("font_size", 40)
	_message.add_theme_color_override("font_color", UITheme.DANGER)
	_message.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_message.add_theme_constant_override("outline_size", 6)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.size = Vector2(700, 70)
	_message.position = Vector2(-350, -110)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_message)


func _add_bar(parent: VBoxContainer, title: String, color: Color) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var name_label := Label.new()
	name_label.text = title
	name_label.custom_minimum_size = Vector2(108, 0)
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	row.add_child(name_label)

	var track := Control.new()
	track.custom_minimum_size = Vector2(150, 14)
	row.add_child(track)

	var bg := ColorRect.new()
	bg.color = Color(1, 1, 1, 0.10)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	track.add_child(bg)

	var fill := ColorRect.new()
	fill.color = color
	fill.size = Vector2(150, 14)
	track.add_child(fill)

	var value := Label.new()
	value.text = "100%"
	value.custom_minimum_size = Vector2(46, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 13)
	value.add_theme_color_override("font_color", UITheme.TEXT)
	row.add_child(value)

	return {"fill": fill, "value": value}


func show_message(text: String, color: Color = UITheme.DANGER, duration := 1.6) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	_message.modulate = Color(1, 1, 1, 1)
	_message_timer = duration


func update_state(ship: Ship, track: Track, delta: float) -> void:
	var speed := ship.speed
	_speed_value.text = "%d" % int(round(speed))
	var ratio := clampf(speed / GameConfig.MAX_SPEED, 0.0, 1.0)
	_gauge.queue_redraw()

	_fuel_fill.size.x = 150.0 * ship.resources.fuel_ratio()
	_fuel_value.text = "%d%%" % int(round(ship.resources.fuel_ratio() * 100.0))
	_oxygen_fill.size.x = 150.0 * ship.resources.oxygen_ratio()
	_oxygen_value.text = "%d%%" % int(round(ship.resources.oxygen_ratio() * 100.0))

	var prog := track.progress_of(ship.position.z)
	_progress_fill.size.x = 210.0 * prog
	_progress_value.text = "%d%%" % int(round(prog * 100.0))

	_blink += delta
	var blink_on := fmod(_blink, 0.8) < 0.4
	if ship.resources.is_low_fuel():
		_fuel_fill.color = UITheme.DANGER if blink_on else UITheme.ACCENT_WARM
	else:
		_fuel_fill.color = UITheme.ACCENT_WARM
	if ship.resources.is_low_oxygen():
		_oxygen_fill.color = UITheme.DANGER if blink_on else UITheme.ACCENT
	else:
		_oxygen_fill.color = UITheme.ACCENT

	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			_message.text = ""


func _draw_gauge() -> void:
	var size := _gauge.size
	var center := Vector2(size.x * 0.5, size.y * 0.82)
	var radius := minf(size.x, size.y * 1.35) * 0.46
	var start_a := PI * 0.82
	var end_a := PI * 2.18
	_gauge.draw_arc(center, radius, start_a, end_a, 48, Color(1, 1, 1, 0.12), 8.0, true)
	var ratio := clampf(_speed_value.text.to_float() / GameConfig.MAX_SPEED, 0.0, 1.0)
	_gauge.draw_arc(center, radius, start_a, start_a + (end_a - start_a) * ratio, 48, UITheme.ACCENT, 8.0, true)
	for i in range(0, 6):
		var a: float = start_a + (end_a - start_a) * (float(i) / 5.0)
		var inner := center + Vector2(cos(a), sin(a)) * (radius - 14.0)
		var outer := center + Vector2(cos(a), sin(a)) * (radius - 4.0)
		_gauge.draw_line(inner, outer, Color(1, 1, 1, 0.30), 2.0)
	_speed_value.position = Vector2(0, center.y - 58.0)
	_speed_value.size = Vector2(size.x, 36)

class_name SettingsPanel
extends CanvasLayer

# 设置面板：音量、按键重映射、清除进度。
# 独立成类，主菜单和暂停菜单共用同一份实现。

signal closed()

var _capturing := ""
var _buttons: Array = []


func _ready() -> void:
	layer = 30
	_build()
	visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.94)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(wrap)

	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 12)
	center.custom_minimum_size = Vector2(460, 0)
	wrap.add_child(center)

	var title := Label.new()
	title.text = "设置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.TEXT)
	center.add_child(title)

	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 14)
	center.add_child(pad)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	center.add_child(vol_row)
	var vol_label := Label.new()
	vol_label.text = "音量"
	vol_label.custom_minimum_size = Vector2(80, 0)
	vol_label.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	vol_row.add_child(vol_label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(SaveData.get_data().get("volume", 0.8))
	slider.custom_minimum_size = Vector2(320, 24)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		SaveData.get_data()["volume"] = v
		SaveData.commit())
	vol_row.add_child(slider)

	var keys_title := Label.new()
	keys_title.text = "按键"
	keys_title.add_theme_font_size_override("font_size", 18)
	keys_title.add_theme_color_override("font_color", UITheme.ACCENT)
	center.add_child(keys_title)

	for action in ["move_left", "move_right", "accelerate", "brake", "jump", "pause", "restart"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		center.add_child(row)
		var l := Label.new()
		l.text = String(InputSetup.ACTION_LABELS.get(action, action))
		l.custom_minimum_size = Vector2(100, 0)
		l.add_theme_color_override("font_color", UITheme.TEXT_DIM)
		row.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(220, 36)
		b.pressed.connect(_on_rebind_pressed.bind(StringName(action)))
		row.add_child(b)
		_buttons.append(b)
		_refresh_key_button(b, StringName(action))

	var pad2 := Control.new()
	pad2.custom_minimum_size = Vector2(0, 10)
	center.add_child(pad2)

	var reset_btn := Button.new()
	reset_btn.text = "清除通关进度"
	reset_btn.custom_minimum_size = Vector2(0, 40)
	reset_btn.pressed.connect(func() -> void:
		SaveData.reset_progress()
		_refresh_all())
	center.add_child(reset_btn)

	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(0, 42)
	back.add_theme_font_size_override("font_size", 17)
	back.pressed.connect(func() -> void:
		hide_panel()
		closed.emit())
	center.add_child(back)


func _refresh_key_button(btn: Button, action: StringName) -> void:
	if _capturing == String(action):
		btn.text = "请按下新的按键…"
		return
	var key := InputSetup.primary_key(action)
	var txt := OS.get_keycode_string(key) if key != KEY_NONE else "未绑定"
	btn.text = txt


func _on_rebind_pressed(action: StringName) -> void:
	_capturing = String(action)
	_refresh_all()


func _refresh_all() -> void:
	var actions := ["move_left", "move_right", "accelerate", "brake", "jump", "pause", "restart"]
	for i in _buttons.size():
		if i < actions.size():
			_refresh_key_button(_buttons[i], StringName(actions[i]))


func _input(event: InputEvent) -> void:
	if _capturing == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var action := StringName(_capturing)
		_capturing = ""
		InputSetup.rebind(action, (event as InputEventKey).physical_keycode)
		SaveData.commit()
		_refresh_all()
		get_viewport().set_input_as_handled()


func show_panel() -> void:
	_capturing = ""
	_refresh_all()
	visible = true


func hide_panel() -> void:
	_capturing = ""
	visible = false

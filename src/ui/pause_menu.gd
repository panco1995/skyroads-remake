class_name PauseMenu
extends CanvasLayer

# 暂停界面：继续 / 重试 / 设置 / 退出道路（GDD 第 8 章）。

signal resume_requested()
signal retry_requested()
signal settings_requested()
signal menu_requested()

var _panel: Control
var _settings: SettingsPanel


func _ready() -> void:
	layer = 20
	_build()
	visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.06, 0.08, 0.13, 0.96)))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(300, 0)
	_panel.position = Vector2(-150, -170)
	_panel.size = Vector2(300, 340)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	var title := Label.new()
	title.text = "已暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.TEXT)
	box.add_child(title)

	var hint := Label.new()
	hint.text = "方向键/WASD 驾驶 · 空格跳跃\nEsc / P 继续"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	box.add_child(hint)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	box.add_child(spacer)

	box.add_child(_make_button("继续游戏", func(): resume_requested.emit()))
	box.add_child(_make_button("重新开始", func(): retry_requested.emit()))
	var settings_btn := _make_button("设置", func(): _open_settings())
	box.add_child(settings_btn)
	box.add_child(_make_button("返回选关", func(): menu_requested.emit()))


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(cb)
	return b


func _open_settings() -> void:
	if _settings == null:
		_settings = SettingsPanel.new()
		add_child(_settings)
		_settings.closed.connect(func() -> void:
			visible = true)
	_settings.show_panel()
	visible = false


func open() -> void:
	visible = true


func close() -> void:
	visible = false

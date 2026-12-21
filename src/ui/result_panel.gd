class_name ResultPanel
extends CanvasLayer

# 结算界面：通关 / 失败原因 + 下一关 / 重试 / 返回选关。

signal next_requested()
signal retry_requested()
signal menu_requested()

var _title: Label
var _reason: Label
var _stats: Label
var _next_btn: Button
var _panel: PanelContainer


func _ready() -> void:
	layer = 21
	_build()
	visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.06, 0.08, 0.13, 0.97)))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(380, 0)
	_panel.position = Vector2(-190, -190)
	_panel.size = Vector2(380, 380)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 34)
	box.add_child(_title)

	_reason = Label.new()
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason.add_theme_font_size_override("font_size", 19)
	box.add_child(_reason)

	_stats = Label.new()
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_font_size_override("font_size", 14)
	_stats.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	box.add_child(_stats)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)

	_next_btn = _make_button("下一关", func(): next_requested.emit())
	box.add_child(_next_btn)
	box.add_child(_make_button("再来一次", func(): retry_requested.emit()))
	box.add_child(_make_button("返回选关", func(): menu_requested.emit()))


func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(cb)
	return b


func show_result(result: Dictionary, has_next: bool) -> void:
	var ok: bool = result.get("result", "fail") == "win"
	_title.text = "通 关" if ok else "失 败"
	_title.add_theme_color_override("font_color", UITheme.GOOD if ok else UITheme.DANGER)
	_reason.text = str(result.get("reason", ""))
	_reason.add_theme_color_override("font_color", UITheme.TEXT if ok else UITheme.DANGER)

	var lines := PackedStringArray()
	lines.append("用时 %.1f 秒" % float(result.get("time", 0.0)))
	if ok:
		var best := float(result.get("best_time", 0.0))
		if best > 0.0:
			lines.append("最佳 %.1f 秒" % best)
	lines.append("剩余燃料 %d%%  氧气 %d%%" % [
		int(round(float(result.get("fuel", 0.0)) * 100.0)),
		int(round(float(result.get("oxygen", 0.0)) * 100.0)),
	])
	_stats.text = "\n".join(lines)

	_next_btn.visible = ok and has_next
	visible = true


func close() -> void:
	visible = false

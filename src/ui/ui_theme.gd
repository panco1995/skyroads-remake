class_name UITheme
extends RefCounted

# 统一字体与配色。Godot 内置字体不含中日韩字形，
# 这里显式挂系统字体（macOS 苹方 / Windows 微软雅黑）避免出现豆腐块。

const FONT_CANDIDATES := [
	"PingFang SC", "Hiragino Sans GB", "Heiti SC", "Songti SC",
	"Microsoft YaHei", "Noto Sans CJK SC", "Noto Sans SC", "Source Han Sans SC",
	"WenQuanYi Micro Hei", "Arial Unicode MS", "sans-serif",
]

const BG_DEEP := Color(0.04, 0.05, 0.09)
const BG_PANEL := Color(0.07, 0.09, 0.15, 0.78)
const ACCENT := Color(0.35, 0.80, 1.0)
const ACCENT_WARM := Color(1.0, 0.72, 0.25)
const DANGER := Color(1.0, 0.34, 0.30)
const GOOD := Color(0.42, 0.88, 0.45)
const TEXT := Color(0.90, 0.93, 0.98)
const TEXT_DIM := Color(0.60, 0.66, 0.76)


static func make_theme() -> Theme:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(FONT_CANDIDATES)
	sf.allow_system_fallback = true
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	var theme := Theme.new()
	theme.default_font = sf
	theme.default_font_size = 16
	return theme


static func panel_style(color: Color = BG_PANEL, border: Color = Color(1, 1, 1, 0.10)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func flat_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb

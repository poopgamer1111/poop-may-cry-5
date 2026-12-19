class_name GothicUiTheme
extends RefCounted

# VHS Analog Horror x Devil May Cry 5 UI Palette
const COL_BG := Color("#0D0D10")
const COL_BG_ALPHA := Color(0.051, 0.051, 0.063, 0.90)
const COL_BG_CRIMSON := Color(0.094, 0.031, 0.047, 0.92)
const COL_RED := Color("#E6192E")
const COL_RED_NEON := Color("#FF1E38")
const COL_WHITE := Color("#F5F5F5")
const COL_MUTED := Color("#A8A8B2")
const COL_DISABLED_TXT := Color("#6E6E78")

static func _flat_box(bg: Color, border: Color, bw: int, cm_l: int, cm_t: int, cm_r: int, cm_b: int, rad: int = 2, shadow_a: float = 0.35) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = cm_l
	sb.content_margin_right = cm_r
	sb.content_margin_top = cm_t
	sb.content_margin_bottom = cm_b
	if shadow_a > 0.01:
		sb.shadow_color = Color(0.90, 0.10, 0.18, shadow_a)
		sb.shadow_size = 3
	return sb

static func panel_dark(pad_x: int = 14, pad_y: int = 10) -> StyleBox:
	return _flat_box(COL_BG_ALPHA, COL_RED, 2, pad_x, pad_y, pad_x, pad_y, 2, 0.28)

static func panel_crimson(pad_x: int = 14, pad_y: int = 10) -> StyleBox:
	return _flat_box(COL_BG_CRIMSON, COL_RED_NEON, 2, pad_x, pad_y, pad_x, pad_y, 2, 0.42)

static func btn_normal() -> StyleBox:
	return _flat_box(Color(0.063, 0.063, 0.082, 0.94), COL_RED, 1, 12, 7, 12, 7, 2, 0.18)

static func btn_hover() -> StyleBox:
	return _flat_box(Color(0.165, 0.043, 0.071, 0.96), COL_RED_NEON, 2, 12, 7, 12, 7, 2, 0.42)

static func btn_pressed() -> StyleBox:
	return _flat_box(Color(0.32, 0.05, 0.09, 0.98), COL_WHITE, 2, 12, 7, 12, 7, 2, 0.48)

static func btn_disabled() -> StyleBox:
	return _flat_box(Color(0.078, 0.078, 0.094, 0.80), Color("#484852"), 1, 12, 7, 12, 7, 2, 0.0)

static func bar_frame() -> StyleBox:
	return _flat_box(COL_BG, COL_RED, 1, 2, 2, 2, 2, 1, 0.0)

static func make_divider(height_px: int = 6) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, maxi(4, height_px))
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var red_ln := ColorRect.new()
	red_ln.color = COL_RED_NEON
	red_ln.anchor_left = 0.0; red_ln.anchor_right = 1.0
	red_ln.anchor_top = 0.5; red_ln.anchor_bottom = 0.5
	red_ln.offset_top = -1.0; red_ln.offset_bottom = 1.0
	red_ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(red_ln)
	var white_tick := ColorRect.new()
	white_tick.color = COL_WHITE
	white_tick.anchor_left = 0.0; white_tick.anchor_right = 0.22
	white_tick.anchor_top = 0.5; white_tick.anchor_bottom = 0.5
	white_tick.offset_top = -1.0; white_tick.offset_bottom = 1.0
	white_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(white_tick)
	return wrap

static func build_theme() -> Theme:
	var t := Theme.new()
	t.set_color("font_color", "Label", COL_WHITE)
	t.set_color("font_color", "Button", COL_WHITE)
	t.set_color("font_hover_color", "Button", Color("#FF384E"))
	t.set_color("font_pressed_color", "Button", Color("#FFFFFF"))
	t.set_color("font_disabled_color", "Button", COL_DISABLED_TXT)
	t.set_stylebox("panel", "PanelContainer", panel_dark(12, 8))
	t.set_stylebox("normal", "Button", btn_normal())
	t.set_stylebox("hover", "Button", btn_hover())
	t.set_stylebox("pressed", "Button", btn_pressed())
	t.set_stylebox("focus", "Button", btn_hover())
	t.set_stylebox("disabled", "Button", btn_disabled())
	t.set_font_size("font_size", "Label", 15)
	t.set_font_size("font_size", "Button", 14)
	return t

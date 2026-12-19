extends Control

signal open_divinity_requested(tab_idx: int)
signal open_pause_requested

# === VHS ANALOG HORROR x DEVIL MAY CRY 5 PALETTE ===
const C_BG := Color(0.051, 0.051, 0.063, 0.88)
const C_RED := Color("#E6192E")
const C_RED_NEON := Color("#FF1E38")
const C_WHITE := Color("#F5F5F5")
const C_CYAN := Color("#00E6FF")
const C_MUTED := Color("#A8A8B4")
const C_LOCK := Color("#545460")

# === 1. LOCK-ON RETICLE (Sharp crimson/white diamond) ===
class DiamondReticle extends Control:
	var rot_angle: float = 0.0
	func _ready() -> void:
		custom_minimum_size = Vector2(48, 48)
		size = Vector2(48, 48)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		if visible:
			rot_angle += delta * 2.4
			queue_redraw()
	func _draw() -> void:
		var c := Vector2(24, 24)
		var r: float = 17.0
		for i in range(4):
			var a: float = rot_angle + float(i) * PI * 0.5
			var p := c + Vector2(cos(a), sin(a)) * r
			var t := Vector2(-sin(a), cos(a)) * 6.0
			draw_line(p - t, p + Vector2(cos(a), sin(a)) * 5.0, Color("#FF1E38"), 2.4, true)
			draw_line(p + t, p + Vector2(cos(a), sin(a)) * 5.0, Color("#F5F5F5"), 1.6, true)
		draw_circle(c, 2.8, Color("#FF1E38"))

# === 2. SKEWED PANEL BOX (No plain rectangles!) ===
class SkewBox extends Control:
	var skew_px: float = 20.0
	var fill_col: Color = Color(0.051, 0.051, 0.063, 0.88)
	var border_col: Color = Color("#E6192E")
	var accent_left: bool = false
	var glow_outer: bool = false
	var header_height: float = 0.0
	var header_col: Color = Color(0.90, 0.10, 0.18, 0.86)
	var show_white_ticks: bool = true

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sl: float = clampf(skew_px, 0.0, w * 0.35)
		var pts := PackedVector2Array([
			Vector2(sl, 0.0),
			Vector2(w, 0.0),
			Vector2(w - sl, h),
			Vector2(0.0, h),
		])
		if glow_outer:
			for g in [8.0, 4.0]:
				var gpts := PackedVector2Array([
					Vector2(sl - g * 0.5, -g * 0.5),
					Vector2(w + g * 0.5, -g * 0.5),
					Vector2(w - sl + g * 0.5, h + g * 0.5),
					Vector2(-g * 0.5, h + g * 0.5),
				])
				draw_colored_polygon(gpts, Color(1.0, 0.10, 0.20, 0.12 if g > 5.0 else 0.22))
		draw_colored_polygon(pts, fill_col)
		if header_height > 0.0 and header_height < h:
			var hs: float = sl * (1.0 - header_height / h)
			var hpts := PackedVector2Array([
				Vector2(sl, 0.0),
				Vector2(w, 0.0),
				Vector2(w - sl + hs, header_height),
				Vector2(hs, header_height),
			])
			draw_colored_polygon(hpts, header_col)
		if accent_left:
			var aw: float = 6.0
			var apts := PackedVector2Array([
				Vector2(sl, 0.0),
				Vector2(sl + aw, 0.0),
				Vector2(aw, h),
				Vector2(0.0, h),
			])
			draw_colored_polygon(apts, Color("#FF1E38"))
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		draw_polyline(ol, border_col, 2.0, true)
		if show_white_ticks:
			draw_line(Vector2(sl, 0.0), Vector2(sl + 24.0, 0.0), Color(0.96, 0.96, 0.98, 0.90), 2.2, true)
			draw_line(Vector2(w - sl, h), Vector2(w - sl - 24.0, h), Color(0.96, 0.96, 0.98, 0.80), 2.0, true)

# === 3. SKEWED GLOWING PROGRESS BAR ===
class SkewBar extends Control:
	var skew_px: float = 10.0
	var fill_ratio: float = 1.0
	var trail_ratio: float = 1.0
	var track_col: Color = Color(0.051, 0.051, 0.063, 0.90)
	var fill_col: Color = Color("#FF1E38")
	var trail_col: Color = Color(1.0, 0.78, 0.82, 0.88)
	var border_col: Color = Color("#E6192E")
	var glow_outer: bool = false
	var show_sheen: bool = true
	var notch_ratios: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _poly_slice(x0_r: float, x1_r: float, w: float, h: float, sl: float) -> PackedVector2Array:
		var inner_w: float = maxf(0.0, w - sl)
		var x0: float = inner_w * clampf(x0_r, 0.0, 1.0)
		var x1: float = inner_w * clampf(x1_r, 0.0, 1.0)
		return PackedVector2Array([
			Vector2(sl + x0, 1.0),
			Vector2(sl + x1, 1.0),
			Vector2(x1, h - 1.0),
			Vector2(x0, h - 1.0),
		])

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sl: float = clampf(skew_px, 0.0, w * 0.25)
		var bg := PackedVector2Array([Vector2(sl, 0.0), Vector2(w, 0.0), Vector2(w - sl, h), Vector2(0.0, h)])
		if glow_outer:
			for g in [9.0, 4.5]:
				var gp := PackedVector2Array([
					Vector2(sl - g * 0.5, -g * 0.5),
					Vector2(w + g * 0.5, -g * 0.5),
					Vector2(w - sl + g * 0.5, h + g * 0.5),
					Vector2(-g * 0.5, h + g * 0.5),
				])
				draw_colored_polygon(gp, Color(fill_col.r, fill_col.g, fill_col.b, 0.14 if g > 6.0 else 0.26))
		draw_colored_polygon(bg, track_col)
		if trail_ratio > fill_ratio + 0.004:
			draw_colored_polygon(_poly_slice(0.0, trail_ratio, w, h, sl), trail_col)
		if fill_ratio > 0.004:
			var fp := _poly_slice(0.0, fill_ratio, w, h, sl)
			draw_colored_polygon(fp, fill_col)
			if show_sheen and h >= 10.0:
				var top_sheen := PackedVector2Array([
					fp[0],
					fp[1],
					fp[1].lerp(fp[2], 0.34),
					fp[0].lerp(fp[3], 0.34),
				])
				draw_colored_polygon(top_sheen, Color(1.0, 1.0, 1.0, 0.24))
				var cur_r: float = 0.08
				while cur_r < fill_ratio - 0.02:
					var sp := _poly_slice(cur_r, minf(fill_ratio, cur_r + 0.012), w, h, sl)
					draw_colored_polygon(sp, Color(1.0, 1.0, 1.0, 0.16))
					cur_r += 0.14
		for nr in notch_ratios:
			var inner_w: float = maxf(0.0, w - sl)
			var nx: float = inner_w * nr
			draw_line(Vector2(sl + nx, 0.0), Vector2(nx, h), Color("#F5F5F5"), 2.0, true)
		var ol := PackedVector2Array([bg[0], bg[1], bg[2], bg[3], bg[0]])
		draw_polyline(ol, border_col, 1.8, true)
		draw_line(Vector2(sl, 0.0), Vector2(sl + 20.0, 0.0), Color(0.98, 0.98, 1.0, 0.92), 2.0, true)
		draw_line(Vector2(w - sl, h), Vector2(w - sl - 20.0, h), Color(0.98, 0.98, 1.0, 0.80), 1.8, true)

# === 4. VHS CAMCORDER TELEMETRY ROW (REC ● PLAY ▶ SP TRACKING AUTO) ===
class VhsTelemetryRow extends Control:
	var blink_t: float = 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		blink_t += delta
		queue_redraw()
	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var blink_on: bool = fmod(blink_t, 1.1) < 0.72
		draw_circle(Vector2(8.0, 11.0), 4.2, Color("#FF1E38") if blink_on else Color("#4A0D16"))
		draw_string(font, Vector2(18.0, 15.0), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#FF1E38"))
		draw_string(font, Vector2(54.0, 15.0), "PLAY ▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#F5F5F5"))
		draw_string(font, Vector2(114.0, 15.0), "SP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#D8D8E0"))
		draw_string(font, Vector2(146.0, 15.0), "TRACKING AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#C4C4CE"))
		for i in range(18):
			var tx: float = 258.0 + float(i) * 5.0
			var bh: float = 6.0 + fmod(sin(float(i) * 1.9 + blink_t * 3.0) * 0.5 + 0.5, 1.0) * 5.0
			draw_line(Vector2(tx, 16.0), Vector2(tx + 2.0, 16.0 - bh), Color(0.95, 0.95, 0.98, 0.45 if i < 12 else 0.22), 1.6, true)

# === 5. MINIMALIST TOP-RIGHT CORNER BRACKET BUTTON ===
class CornerBracketButton extends Button:
	var bracket_hover: bool = false
	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(func(): bracket_hover = true; queue_redraw())
		mouse_exited.connect(func(): bracket_hover = false; queue_redraw())
		add_theme_font_size_override("font_size", 12)
		add_theme_color_override("font_color", Color("#F5F5F5"))
		add_theme_color_override("font_hover_color", Color("#FF384E"))
		add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
		for sb_k in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(sb_k, StyleBoxEmpty.new())
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var bg := Color(0.06, 0.02, 0.03, 0.68) if bracket_hover else Color(0.05, 0.05, 0.065, 0.52)
		draw_rect(Rect2(2, 2, w - 4, h - 4), bg, true)
		var bc := Color("#FF1E38") if bracket_hover else Color(0.95, 0.95, 0.98, 0.85)
		var ln: float = 9.0
		var bw: float = 2.0
		# Top-left ┌
		draw_line(Vector2(1, 1), Vector2(1 + ln, 1), bc, bw, true)
		draw_line(Vector2(1, 1), Vector2(1, 1 + ln), bc, bw, true)
		# Top-right ┐
		draw_line(Vector2(w - 1, 1), Vector2(w - 1 - ln, 1), bc, bw, true)
		draw_line(Vector2(w - 1, 1), Vector2(w - 1, 1 + ln), bc, bw, true)
		# Bottom-left └
		draw_line(Vector2(1, h - 1), Vector2(1 + ln, h - 1), bc, bw, true)
		draw_line(Vector2(1, h - 1), Vector2(1, h - 1 - ln), bc, bw, true)
		# Bottom-right ┘
		draw_line(Vector2(w - 1, h - 1), Vector2(w - 1 - ln, h - 1), bc, bw, true)
		draw_line(Vector2(w - 1, h - 1), Vector2(w - 1, h - 1 - ln), bc, bw, true)

# === 6. SKEWED VHS SKILL CARD WITH VECTOR ICONS & PADLOCK ===
class SkillCardVhs extends Button:
	var icon_kind: String = "dagger"
	var card_caption: String = ""
	var cd_ratio: float = 0.0
	var is_locked_card: bool = false
	var is_featured_dt: bool = false
	var is_dt_ready: bool = false
	var is_dt_active: bool = false
	var _hovered: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		text = ""
		clip_contents = false
		mouse_entered.connect(func(): _hovered = true; queue_redraw())
		mouse_exited.connect(func(): _hovered = false; queue_redraw())
		for sb_k in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(sb_k, StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		_t += delta
		if is_featured_dt or cd_ratio > 0.001 or _hovered:
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sl: float = 15.0
		var pts := PackedVector2Array([
			Vector2(sl, 0.0),
			Vector2(w, 0.0),
			Vector2(w - sl, h),
			Vector2(0.0, h),
		])
		var active_glow: bool = is_featured_dt and (is_dt_ready or is_dt_active)
		if active_glow:
			var pulse: float = 0.22 + 0.14 * (0.5 + 0.5 * sin(_t * 9.0))
			for g in [10.0, 5.0]:
				var gp := PackedVector2Array([
					Vector2(sl - g * 0.6, -g * 0.6),
					Vector2(w + g * 0.6, -g * 0.6),
					Vector2(w - sl + g * 0.6, h + g * 0.6),
					Vector2(-g * 0.6, h + g * 0.6),
				])
				draw_colored_polygon(gp, Color(1.0, 0.18, 0.08, pulse * (0.45 if g > 6.0 else 0.90)))
		elif _hovered and not is_locked_card:
			draw_colored_polygon(pts, Color(0.95, 0.12, 0.22, 0.18))

		var bg := Color(0.08, 0.08, 0.095, 0.78) if is_locked_card else (Color(0.22, 0.035, 0.045, 0.94) if active_glow else (Color(0.14, 0.025, 0.04, 0.92) if is_featured_dt else Color(0.055, 0.055, 0.072, 0.90)))
		draw_colored_polygon(pts, bg)

		# Diagonal crimson inner wash for non-locked cards
		if not is_locked_card:
			var wash := PackedVector2Array([
				Vector2(sl + 4.0, 4.0),
				Vector2(w - 4.0, 4.0),
				Vector2(w - sl - 4.0, h - 24.0),
				Vector2(8.0, h - 24.0),
			])
			draw_colored_polygon(wash, Color(0.92, 0.16, 0.10, 0.34 if active_glow else 0.16))

		# Cooldown wipe overlay
		if cd_ratio > 0.01 and not is_locked_card:
			var cy: float = h * (1.0 - clampf(cd_ratio, 0.0, 1.0))
			var s_off: float = sl * (1.0 - cy / h)
			var cpts := PackedVector2Array([
				Vector2(s_off, cy),
				Vector2(w - sl + s_off, cy),
				Vector2(w - sl, h),
				Vector2(0.0, h),
			])
			draw_colored_polygon(cpts, Color(0.95, 0.12, 0.20, 0.42))

		# Bottom caption strip
		var cap_h: float = 22.0
		var c_s: float = sl * (cap_h / h)
		var strip_pts := PackedVector2Array([
			Vector2(c_s, h - cap_h),
			Vector2(w - sl + c_s, h - cap_h),
			Vector2(w - sl, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(strip_pts, Color(0.03, 0.03, 0.04, 0.92) if not is_featured_dt else Color(0.45, 0.04, 0.08, 0.94))

		# Draw crisp procedural vector icon centered in upper area
		var ic := Vector2(w * 0.52, (h - cap_h) * 0.52)
		var ic_col := Color("#888894") if is_locked_card else (Color("#FFE6C8") if active_glow else Color("#F5F5F5"))
		var ic_accent := Color("#545460") if is_locked_card else Color("#FF1E38")
		_draw_icon(ic, icon_kind, ic_col, ic_accent)

		# Border outline
		var bc := Color("#5A5A66") if is_locked_card else (Color("#FFE6E8") if active_glow else (Color("#FF1E38") if (_hovered or is_featured_dt) else Color("#E6192E")))
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		draw_polyline(ol, bc, 2.6 if active_glow else 1.8, true)
		if not is_locked_card:
			draw_line(Vector2(sl, 0.0), Vector2(sl + 18.0, 0.0), Color("#F5F5F5"), 2.0, true)

		# Bottom caption text centered inside skewed strip
		var font: Font = ThemeDB.fallback_font
		var txt_col := Color("#9A9AA6") if is_locked_card else (Color("#FFFFFF") if active_glow else Color("#F5F5F5"))
		draw_string(font, Vector2(0.0, h - 6.0), card_caption, HORIZONTAL_ALIGNMENT_CENTER, w - 10.0, 11, txt_col)

	func _draw_icon(c: Vector2, kind: String, col: Color, acc: Color) -> void:
		match kind:
			"lock":
				draw_arc(c + Vector2(0, -5), 8.0, PI, TAU, 18, col, 2.8, true)
				draw_rect(Rect2(c.x - 10, c.y - 4, 20, 16), col, true)
				draw_circle(c + Vector2(0, 3), 2.5, Color("#141418"))
				draw_line(c + Vector2(0, 4), c + Vector2(0, 9), Color("#141418"), 2.4, true)
			"claw":
				for i in [-1, 0, 1]:
					var off := Vector2(float(i) * 9.0, float(i) * 1.5)
					draw_line(c + off + Vector2(-10, 14), c + off + Vector2(12, -14), acc, 4.4, true)
					draw_line(c + off + Vector2(-10, 14), c + off + Vector2(12, -14), col, 2.1, true)
			"dagger":
				draw_line(c + Vector2(-13, 14), c + Vector2(14, -15), acc, 5.2, true)
				draw_line(c + Vector2(-13, 14), c + Vector2(14, -15), col, 2.6, true)
				draw_line(c + Vector2(-12, 2), Vector2(0, 12) + c, col, 2.6, true)
				draw_line(c + Vector2(-14, 15), c + Vector2(-6, 7), Color("#B8B8C4"), 3.8, true)
			"vortex":
				draw_arc(c, 16.0, 0.2, 2.3, 18, acc, 3.8, true)
				draw_arc(c, 16.0, 3.3, 5.4, 18, col, 2.6, true)
				draw_arc(c, 9.0, 1.4, 4.0, 16, col, 2.2, true)
				draw_line(c + Vector2(-12, 10), c + Vector2(12, -10), col, 2.4, true)
			"tornado":
				draw_line(c + Vector2(-16, -13), c + Vector2(16, -13), acc, 3.8, true)
				draw_line(c + Vector2(-12, -5), c + Vector2(12, -5), col, 2.8, true)
				draw_line(c + Vector2(-8, 3), c + Vector2(8, 3), acc, 2.8, true)
				draw_line(c + Vector2(-4, 11), c + Vector2(4, 11), col, 2.4, true)
				draw_line(c + Vector2(0, 16), c + Vector2(0, -17), Color(col.r, col.g, col.b, 0.45), 1.8, true)
			"bow":
				draw_arc(c + Vector2(-6, 0), 17.0, -1.15, 1.15, 22, acc, 4.2, true)
				draw_arc(c + Vector2(-6, 0), 17.0, -1.15, 1.15, 22, col, 1.8, true)
				draw_line(c + Vector2(1, -15), c + Vector2(1, 15), Color(col.r, col.g, col.b, 0.85), 1.6, true)
				draw_line(c + Vector2(-12, 0), c + Vector2(16, 0), col, 2.8, true)
				draw_line(c + Vector2(10, -5), c + Vector2(16, 0), acc, 2.6, true)
				draw_line(c + Vector2(10, 5), c + Vector2(16, 0), acc, 2.6, true)
			"rend":
				for s in [-1.0, 1.0]:
					draw_line(c + Vector2(-14 * s, 14), c + Vector2(14 * s, -14), acc, 4.2, true)
					draw_line(c + Vector2(-14 * s, 14), c + Vector2(14 * s, -14), col, 2.0, true)
				draw_line(c + Vector2(-18, 0), c + Vector2(18, 0), acc, 1.8, true)
			"rain":
				for ox in [-10.0, 0.0, 10.0]:
					draw_line(c + Vector2(ox + 4, -15), c + Vector2(ox - 4, 13), acc, 3.4, true)
					draw_line(c + Vector2(ox + 4, -15), c + Vector2(ox - 4, 13), col, 1.6, true)
			"apoc":
				draw_circle(c, 13.0, Color(acc.r, acc.g, acc.b, 0.45))
				draw_arc(c, 16.0, 0.0, TAU, 24, col, 2.0, true)
				for a_i in range(6):
					var ang: float = float(a_i) * PI / 3.0
					draw_line(c, c + Vector2(cos(ang), sin(ang)) * 18.0, col, 2.0, true)
			"parry":
				var sp := PackedVector2Array([
					c + Vector2(0, -16), c + Vector2(13, -10), c + Vector2(11, 6),
					c + Vector2(0, 16), c + Vector2(-11, 6), c + Vector2(-13, -10),
				])
				draw_colored_polygon(sp, Color(acc.r, acc.g, acc.b, 0.35))
				sp.append(sp[0])
				draw_polyline(sp, col, 2.6, true)
				draw_line(c + Vector2(0, -11), c + Vector2(0, 11), acc, 2.4, true)
			"taunt":
				draw_arc(c, 14.0, 0.3, PI * 1.85, 22, acc, 3.0, true)
				draw_line(c + Vector2(-11, 12), c + Vector2(12, -11), col, 2.4, true)
				draw_circle(c + Vector2(0, 0), 4.2, col)
			"devil":
				var fl1 := PackedVector2Array([
					c + Vector2(0, -21), c + Vector2(13, -2), c + Vector2(16, 12),
					c + Vector2(0, 17), c + Vector2(-16, 12), c + Vector2(-13, -2),
				])
				draw_colored_polygon(fl1, Color("#FF4628") if is_dt_ready or is_dt_active else acc)
				var fl2 := PackedVector2Array([
					c + Vector2(0, -13), c + Vector2(7, 2), c + Vector2(6, 12),
					c + Vector2(0, 15), c + Vector2(-6, 12), c + Vector2(-7, 2),
				])
				draw_colored_polygon(fl2, Color("#FFF0C8") if (is_dt_ready or is_dt_active) else col)
				draw_line(c + Vector2(-18, -14), c + Vector2(-8, -4), Color("#FFFFFF"), 1.6, true)
				draw_line(c + Vector2(18, -12), c + Vector2(10, -3), Color("#FFFFFF"), 1.6, true)

# === 7. FRAMELESS METALLIC-CRIMSON DMC5 x VHS STYLE RANK ===
class StyleRankVhs extends Control:
	var rank_letter: String = "S"
	var rank_title: String = "Super Kupsztal!"
	var rank_col: Color = Color("#FF1E38")
	var hits_count: int = 0
	var dmg_mult: float = 1.0
	var bar_ratio: float = 0.0
	var ticker_text: String = ""
	var pop_scale: float = 1.0
	var _t: float = 0.0
	var _glitch_x: float = 0.0
	var _glitch_y: float = 0.0
	var _glitch_on: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func trigger_pop() -> void:
		pop_scale = 1.30
		_glitch_on = true
		_glitch_x = randf_range(-5.0, 5.0)
		_glitch_y = randf_range(-2.0, 2.0)

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		pop_scale = maxf(1.0, pop_scale - delta * 2.5)
		var pulse_wave: float = fmod(_t, 2.2)
		if rank_letter == "S" and pulse_wave > 2.04:
			_glitch_on = true
			_glitch_x = sin(_t * 110.0) * 3.8
			_glitch_y = cos(_t * 95.0) * 1.4
		elif pop_scale <= 1.02:
			_glitch_on = false
			_glitch_x = lerpf(_glitch_x, 0.0, clampf(delta * 20.0, 0.0, 1.0))
			_glitch_y = lerpf(_glitch_y, 0.0, clampf(delta * 20.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var font: Font = ThemeDB.fallback_font
		var gx: float = _glitch_x
		var gy: float = _glitch_y
		var lc := Vector2(w * 0.60 + gx, 134.0 + gy)

		# Radiating white/crimson glitch sparks behind rank emblem
		for i in range(14):
			var ang: float = float(i) * (TAU / 14.0) + sin(_t * 0.8 + float(i)) * 0.06
			var r0: float = 48.0 + (float(i % 3) * 8.0)
			var r1: float = 86.0 + (float((i + 1) % 4) * 16.0) + (10.0 if _glitch_on else 0.0)
			var p0 := lc + Vector2(cos(ang), sin(ang)) * r0
			var p1 := lc + Vector2(cos(ang), sin(ang)) * r1
			draw_line(p0, p1, Color("#FF1E38") if i % 2 == 0 else Color(1.0, 1.0, 1.0, 0.82), 1.8 if i % 3 == 0 else 1.2, true)
		# Crisp diagonal metallic slash through rank S
		draw_line(lc + Vector2(-78, 56), lc + Vector2(82, -88), Color(1.0, 0.16, 0.28, 0.55), 5.0, true)
		draw_line(lc + Vector2(-78, 56), lc + Vector2(82, -88), Color(1.0, 1.0, 1.0, 0.90), 2.0, true)

		# Big slanted metallic-crimson rank letter with chromatic aberration ghosts
		var fsize: int = int(round(138.0 * pop_scale))
		var base_xform := Transform2D(Vector2(1.0, -0.06), Vector2(-0.22, 1.0), Vector2(lc.x - 42.0, lc.y + 42.0))
		var ab: float = 2.6 if _glitch_on else 1.2
		draw_set_transform_matrix(base_xform.translated(Vector2(-ab, 0.0)))
		draw_string_outline(font, Vector2.ZERO, rank_letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 8, Color(0.0, 0.90, 1.0, 0.58))
		draw_set_transform_matrix(base_xform.translated(Vector2(ab, 0.0)))
		draw_string_outline(font, Vector2.ZERO, rank_letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 8, Color(1.0, 0.08, 0.18, 0.78))
		draw_set_transform_matrix(base_xform)
		draw_string_outline(font, Vector2.ZERO, rank_letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 12, Color("#FFFFFF"))
		draw_string(font, Vector2.ZERO, rank_letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, rank_col)
		draw_set_transform_matrix(Transform2D.IDENTITY)

		# Crisp slanted title ("Super Kupsztal!") with red/cyan micro split
		var tx: float = w - 20.0 + gx * 0.6
		var ty: float = 198.0
		draw_string_outline(font, Vector2(tx - 340.0 - 1.5, ty), rank_title, HORIZONTAL_ALIGNMENT_RIGHT, 340.0, 26, 6, Color(0.0, 0.90, 1.0, 0.45))
		draw_string_outline(font, Vector2(tx - 340.0 + 1.5, ty), rank_title, HORIZONTAL_ALIGNMENT_RIGHT, 340.0, 26, 6, Color(1.0, 0.12, 0.22, 0.75))
		draw_string(font, Vector2(tx - 340.0, ty), rank_title, HORIZONTAL_ALIGNMENT_RIGHT, 340.0, 26, Color("#F5F5F5"))

		# Thin glowing red decay line
		var bw: float = 276.0
		var bx: float = w - 20.0 - bw
		var by: float = 210.0
		var b_pts := PackedVector2Array([Vector2(bx + 8, by), Vector2(bx + bw, by), Vector2(bx + bw - 8, by + 6), Vector2(bx, by + 6)])
		draw_colored_polygon(b_pts, Color(0.05, 0.05, 0.07, 0.86))
		if bar_ratio > 0.01:
			var fw: float = (bw - 8.0) * clampf(bar_ratio, 0.0, 1.0)
			var f_pts := PackedVector2Array([Vector2(bx + 8, by + 1), Vector2(bx + 8 + fw, by + 1), Vector2(bx + fw, by + 5), Vector2(bx, by + 5)])
			draw_colored_polygon(f_pts, rank_col)
		var b_ol := PackedVector2Array([b_pts[0], b_pts[1], b_pts[2], b_pts[3], b_pts[0]])
		draw_polyline(b_ol, Color("#F5F5F5"), 1.0, true)

		# "44 HITS   x2.00 DMG"
		var hy: float = 246.0
		draw_string_outline(font, Vector2(w - 280.0, hy), str(hits_count), HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 34, 6, Color("#0D0D10"))
		draw_string(font, Vector2(w - 280.0, hy), str(hits_count), HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 34, Color("#FFFFFF"))
		draw_string_outline(font, Vector2(w - 166.0, hy), "HITS", HORIZONTAL_ALIGNMENT_LEFT, 70.0, 17, 5, Color("#0D0D10"))
		draw_string(font, Vector2(w - 166.0, hy), "HITS", HORIZONTAL_ALIGNMENT_LEFT, 70.0, 17, Color("#F5F5F5"))
		draw_string_outline(font, Vector2(w - 110.0, hy), "x%.2f DMG" % dmg_mult, HORIZONTAL_ALIGNMENT_RIGHT, 92.0, 15, 5, Color("#0D0D10"))
		draw_string(font, Vector2(w - 110.0, hy), "x%.2f DMG" % dmg_mult, HORIZONTAL_ALIGNMENT_RIGHT, 92.0, 15, Color("#FF465A"))

		# Skewed combo move ticker strip
		if ticker_text != "":
			var tw: float = 286.0
			var tx0: float = w - 20.0 - tw
			var ty0: float = 258.0
			var th: float = 24.0
			var tpts := PackedVector2Array([Vector2(tx0 + 8, ty0), Vector2(tx0 + tw, ty0), Vector2(tx0 + tw - 8, ty0 + th), Vector2(tx0, ty0 + th)])
			draw_colored_polygon(tpts, Color(0.05, 0.05, 0.065, 0.86))
			var t_ol := PackedVector2Array([tpts[0], tpts[1], tpts[2], tpts[3], tpts[0]])
			draw_polyline(t_ol, Color("#E6192E"), 1.5, true)
			draw_string(font, Vector2(tx0 + 8, ty0 + 16), ticker_text, HORIZONTAL_ALIGNMENT_CENTER, tw - 16.0, 11, Color("#F5F5F5"))

# === HUD NODES ===
var vhs_overlay: ColorRect
var vhs_mat: ShaderMaterial
var _aberration_flash: float = 0.0
var _glitch_flash: float = 0.0
var _prev_hp: float = -1.0
var _prev_hits: int = 0

var hp_bar: SkewBar
var hp_lbl: Label
var stam_bar: SkewBar
var poise_bar: SkewBar
var dt_fill: ColorRect
var dt_lbl: Label

var dt_overhead_root: Control
var dt_overhead_fire: ColorRect
var dt_overhead_box: SkewBox
var dt_overhead_fill: ColorRect
var dt_overhead_lbl: Label
var ppm_cd_panel: SkewBox
var ppm_cd_fill: ColorRect
var ppm_cd_lbl: Label
var ppm_btn_fill: ColorRect
var _overhead_pos_smooth: Vector2 = Vector2(-500, -500)
var _overhead_scale_smooth: float = 1.0
var _ui_t: float = 0.0

var orbs_lbl: Label
var weapon_lbl: Label
var royal_lbl: Label
var wave_lbl: Label
var combo_step_lbl: Label

var dmc_panel: Control
var style_vhs: StyleRankVhs
var dmc_letter: Label
var dmc_title: Label
var dmc_hits: Label
var dmc_mult: Label
var dmc_bar: ColorRect
var dmc_ticker: Label

var boss_panel: SkewBox
var boss_name_lbl: Label
var boss_hp_bar: SkewBar
var boss_poise_bar: SkewBar
var charge_panel: SkewBox
var charge_bar: SkewBar

var statue_prompt: SkewBox
var statue_prompt_lbl: Label
var prog_panel: Control
var prog_bar: SkewBar
var prog_lbl: Label
var riposte_prompt: SkewBox
var guard_counter_panel: SkewBox
var top_right_bar: HBoxContainer
var weapon_dock: HBoxContainer
var bottom_dock: Control
var skill_btns: Dictionary = {}
var weapon_btns: Dictionary = {}
var dt_btn: SkillCardVhs

var world_overlay: Control
var lock_reticle: DiamondReticle
var toast_panel: SkewBox
var toast_lbl: Label
var callout_lbl: Label
var _toast_t: float = 0.0
var _callout_t: float = 0.0
var _callout_pop: float = 1.0
var _popups: Array[Dictionary] = []
var _enemy_bars: Dictionary = {}

var _hp_trail_ratio: float = 1.0
var _stam_trail_ratio: float = 1.0
var _boss_trail_ratio: float = 1.0

var tip_root: Control
var tip_box: SkewBox
var tip_tag_lbl: Label
var tip_title_lbl: Label
var tip_body_lbl: Label
var tip_timer_bar: ColorRect
var _tip_visible_t: float = 0.0
var _tip_dur: float = 6.8
var _tip_next_cd: float = 3.5
var _tip_queue_idx: int = 0
var _tip_last_idx: int = -1
var _tip_dt_ready_shown: bool = false
var _tip_slide_x: float = -360.0

const TIP_POOL: Array[Dictionary] = [
	{"title": "ŁADOWANIE DEMONA", "body": "Atakuj wrogów sztyletami [LPM], aby nabijać pasek Kupsztal Triggera nad głową bohatera."},
	{"title": "FORMA DIABŁA [E]", "body": "Przy 100% paska naciśnij [E], by aktywować Formę Diabła: +50% obrażeń, ogniste cięcia i regeneracja HP."},
	{"title": "SZYBKI DASH [SHIFT]", "body": "Naciśnij [SHIFT], aby wykonać długi dash z nietykalnością (i-frames) i prześlizgnąć się przez ataki."},
	{"title": "COMBO I DOSKOK [LPM]", "body": "Sztylety mają 5-ciosowe combo z automatycznym doskokiem do najbliższego kible-potwora."},
	{"title": "FALE PAZURÓW [PPM]", "body": "Prawy przycisk myszy wysyła 3 ogniste fale pazurów przebijające wrogów (cooldown 2.5s)."},
	{"title": "RANGA S: x2.00 DMG", "body": "Mieszaj ciosy, pazury i uniki, aby wbić rangę Super Kupsztal! (S) i podwajać swoje obrażenia."},
	{"title": "PAROWANIE [G]", "body": "Wciśnij [G] w chwili uderzenia wroga, by zablokować cios i otworzyć Złotą Kontrę (Guard Counter)."},
	{"title": "EGZEKUCJA [F]", "body": "Gdy wróg ma przełamaną postawę, podejdź i wciśnij [F], aby wykonać filmową egzekucję."},
	{"title": "SANKTUARIUM I SKLEP", "body": "Wydawaj monety z pokonanych kibli w Sanktuarium [B] na ulepszenia sztyletów i nowe skille."},
	{"title": "NAMIERZANIE [TAB]", "body": "Naciśnij [TAB] lub kółko myszy, aby zablokować kamerę na bossie albo wybranym przeciwniku."},
]

var player_ref: DmcPlayer3D
var wave_dir_ref: WaveDirector

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	world_overlay = Control.new()
	add_child(world_overlay)
	world_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	lock_reticle = DiamondReticle.new()
	lock_reticle.visible = false
	world_overlay.add_child(lock_reticle)

	_build_top()
	_build_bottom_left_stats()
	_build_dmc_meter()
	_build_bottom_right_skills()
	_build_world_prompts()
	_build_tip_card()
	_build_vhs_overlay()

	PmcState.state_changed.connect(_refresh)
	PmcState.style_changed.connect(_on_style_changed)
	PmcState.move_performed.connect(func(_m): _refresh_ticker())
	PmcState.toast_requested.connect(show_toast)
	PmcState.callout_requested.connect(show_callout)
	PmcState.weapon_changed.connect(func(_w): _refresh())
	PmcState.progress_changed.connect(func(_k, _n, _b): _refresh_progress())
	_refresh()
	_refresh_progress()

func bind_refs(pl: DmcPlayer3D, wd: WaveDirector) -> void:
	player_ref = pl
	wave_dir_ref = wd
	wd.enemy_spawned.connect(func(en: DmcToiletEnemy3D):
		if not en.damaged.is_connected(_on_enemy_damaged):
			en.damaged.connect(_on_enemy_damaged)
	)
	wd.wave_started.connect(func(_n: int, title_txt: String):
		if wave_lbl != null:
			wave_lbl.text = title_txt.to_upper()
		_boss_trail_ratio = 1.0
	)

func _build_vhs_overlay() -> void:
	vhs_overlay = ColorRect.new()
	vhs_overlay.name = "VhsOverlay"
	vhs_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vhs_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_overlay.z_index = 40
	vhs_mat = ShaderMaterial.new()
	vhs_mat.shader = load("res://assets/shaders/vhs_hud_overlay.gdshader")
	vhs_mat.set_shader_parameter("scanline_strength", 0.036)
	vhs_mat.set_shader_parameter("aberration_amount", 0.00035)
	vhs_mat.set_shader_parameter("glitch_tear", 0.0)
	vhs_mat.set_shader_parameter("vignette_strength", 0.16)
	vhs_overlay.material = vhs_mat
	add_child(vhs_overlay)

func _build_top() -> void:
	# Top-Center Minimalist Progress Bar (No heavy background box!)
	prog_panel = Control.new()
	prog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prog_panel)
	prog_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	prog_panel.offset_left = -280
	prog_panel.offset_right = 280
	prog_panel.offset_top = 10
	prog_panel.offset_bottom = 54

	prog_lbl = Label.new()
	prog_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	prog_lbl.offset_bottom = 24
	prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prog_lbl.add_theme_font_size_override("font_size", 14)
	prog_lbl.add_theme_color_override("font_color", C_WHITE)
	prog_lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	prog_lbl.add_theme_constant_override("outline_size", 5)
	prog_panel.add_child(prog_lbl)

	prog_bar = SkewBar.new()
	prog_bar.position = Vector2(56, 26)
	prog_bar.size = Vector2(448, 10)
	prog_bar.skew_px = 10.0
	prog_bar.fill_col = C_RED_NEON
	prog_bar.border_col = C_WHITE
	prog_bar.glow_outer = true
	prog_panel.add_child(prog_bar)

	# Top-Right Minimalist Corner-Bracket Menu Buttons
	var tr := HBoxContainer.new()
	top_right_bar = tr
	add_child(tr)
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -456
	tr.offset_right = -18
	tr.offset_top = 12
	tr.offset_bottom = 44
	tr.add_theme_constant_override("separation", 8)

	var b_stat := CornerBracketButton.new()
	b_stat.text = "[B] POSĄG / BOSSY"
	b_stat.custom_minimum_size = Vector2(158, 30)
	b_stat.pressed.connect(func(): emit_signal("open_divinity_requested", 0))
	tr.add_child(b_stat)

	var b_mov := CornerBracketButton.new()
	b_mov.text = "[H] LISTA CIOSÓW"
	b_mov.custom_minimum_size = Vector2(142, 30)
	b_mov.pressed.connect(func(): emit_signal("open_divinity_requested", 1))
	tr.add_child(b_mov)

	var b_pau := CornerBracketButton.new()
	b_pau.text = "[ESC] MENU"
	b_pau.custom_minimum_size = Vector2(114, 30)
	b_pau.pressed.connect(func(): emit_signal("open_pause_requested"))
	tr.add_child(b_pau)

	# Skewed Toast Banner
	toast_panel = SkewBox.new()
	toast_panel.visible = false
	toast_panel.skew_px = 16.0
	toast_panel.fill_col = Color(0.06, 0.02, 0.03, 0.90)
	toast_panel.border_col = C_RED_NEON
	toast_panel.accent_left = true
	toast_panel.glow_outer = true
	add_child(toast_panel)
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -320
	toast_panel.offset_right = 320
	toast_panel.offset_top = 60
	toast_panel.offset_bottom = 96
	toast_lbl = Label.new()
	toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 13)
	toast_lbl.add_theme_color_override("font_color", C_WHITE)
	toast_panel.add_child(toast_lbl)

	callout_lbl = Label.new()
	add_child(callout_lbl)
	callout_lbl.visible = false
	callout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	callout_lbl.offset_left = -320
	callout_lbl.offset_right = 320
	callout_lbl.offset_top = 104
	callout_lbl.offset_bottom = 148
	callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	callout_lbl.add_theme_font_size_override("font_size", 28)
	callout_lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	callout_lbl.add_theme_constant_override("outline_size", 8)

func _build_bottom_left_stats() -> void:
	var bl := Control.new()
	bl.name = "BottomLeftVhsBlock"
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bl)
	bl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = 24
	bl.offset_right = 524
	bl.offset_top = -224
	bl.offset_bottom = -14

	var vhs_row := VhsTelemetryRow.new()
	vhs_row.position = Vector2(12, 0)
	vhs_row.size = Vector2(360, 20)
	bl.add_child(vhs_row)

	# Aggressive Neon-Red Skewed HP Bar
	hp_bar = SkewBar.new()
	hp_bar.position = Vector2(10, 22)
	hp_bar.size = Vector2(436, 36)
	hp_bar.skew_px = 14.0
	hp_bar.fill_col = C_RED_NEON
	hp_bar.border_col = C_WHITE
	hp_bar.glow_outer = true
	bl.add_child(hp_bar)

	hp_lbl = Label.new()
	hp_lbl.position = Vector2(26, 23)
	hp_lbl.size = Vector2(400, 34)
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", 20)
	hp_lbl.add_theme_color_override("font_color", C_WHITE)
	hp_lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	hp_lbl.add_theme_constant_override("outline_size", 5)
	bl.add_child(hp_lbl)

	# Thin Skewed Stamina & Poise Bars
	stam_bar = SkewBar.new()
	stam_bar.position = Vector2(6, 62)
	stam_bar.size = Vector2(406, 6)
	stam_bar.skew_px = 4.0
	stam_bar.fill_col = Color("#34D87E")
	stam_bar.border_col = Color(0.95, 0.95, 0.98, 0.55)
	stam_bar.show_sheen = false
	bl.add_child(stam_bar)

	poise_bar = SkewBar.new()
	poise_bar.position = Vector2(4, 71)
	poise_bar.size = Vector2(376, 4)
	poise_bar.skew_px = 3.0
	poise_bar.fill_col = Color("#B8D4F8")
	poise_bar.border_col = Color(0.95, 0.95, 0.98, 0.35)
	poise_bar.show_sheen = false
	bl.add_child(poise_bar)

	# Hidden legacy dt_lbl/dt_fill kept for API safety
	dt_fill = ColorRect.new(); dt_fill.visible = false; bl.add_child(dt_fill)
	dt_lbl = Label.new(); dt_lbl.visible = false; bl.add_child(dt_lbl)

	# Skewed Stats Panel
	var stats_box := SkewBox.new()
	stats_box.position = Vector2(0, 81)
	stats_box.size = Vector2(492, 124)
	stats_box.skew_px = 20.0
	stats_box.fill_col = C_BG
	stats_box.border_col = C_RED
	stats_box.accent_left = true
	stats_box.header_height = 24.0
	stats_box.header_col = Color(0.82, 0.08, 0.16, 0.88)
	bl.add_child(stats_box)

	var svb := VBoxContainer.new()
	svb.position = Vector2(24, 3)
	svb.size = Vector2(448, 118)
	svb.add_theme_constant_override("separation", 3)
	stats_box.add_child(svb)

	wave_lbl = Label.new()
	wave_lbl.text = "DROGA POPIELNEJ KATEDRY — 6 OBOZOWISK I BOSS W KATEDRZE!"
	wave_lbl.clip_text = true
	wave_lbl.add_theme_font_size_override("font_size", 11)
	wave_lbl.add_theme_color_override("font_color", C_WHITE)
	svb.add_child(wave_lbl)

	orbs_lbl = Label.new()
	orbs_lbl.add_theme_font_size_override("font_size", 12)
	orbs_lbl.add_theme_color_override("font_color", C_WHITE)
	svb.add_child(orbs_lbl)

	weapon_lbl = Label.new()
	weapon_lbl.add_theme_font_size_override("font_size", 11)
	weapon_lbl.add_theme_color_override("font_color", Color("#E4E4EC"))
	svb.add_child(weapon_lbl)

	royal_lbl = Label.new()
	royal_lbl.add_theme_font_size_override("font_size", 12)
	royal_lbl.add_theme_color_override("font_color", Color("#FF5668"))
	svb.add_child(royal_lbl)

	combo_step_lbl = Label.new()
	combo_step_lbl.add_theme_font_size_override("font_size", 11)
	combo_step_lbl.add_theme_color_override("font_color", Color("#D2D2DC"))
	combo_step_lbl.text = "COMBO SZTYLETÓW: 0 / 5"
	svb.add_child(combo_step_lbl)

func _build_dmc_meter() -> void:
	dmc_panel = Control.new()
	dmc_panel.name = "StyleRankPanel"
	dmc_panel.visible = false
	dmc_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dmc_panel)
	dmc_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	dmc_panel.offset_left = -356
	dmc_panel.offset_right = -18
	dmc_panel.offset_top = -175
	dmc_panel.offset_bottom = 145

	style_vhs = StyleRankVhs.new()
	style_vhs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dmc_panel.add_child(style_vhs)

	# Compatibility dummy nodes kept hidden
	dmc_letter = Label.new(); dmc_letter.visible = false; dmc_panel.add_child(dmc_letter)
	dmc_title = Label.new(); dmc_title.visible = false; dmc_panel.add_child(dmc_title)
	dmc_hits = Label.new(); dmc_hits.visible = false; dmc_panel.add_child(dmc_hits)
	dmc_mult = Label.new(); dmc_mult.visible = false; dmc_panel.add_child(dmc_mult)
	dmc_bar = ColorRect.new(); dmc_bar.visible = false; dmc_panel.add_child(dmc_bar)
	dmc_ticker = Label.new(); dmc_ticker.visible = false; dmc_panel.add_child(dmc_ticker)

func _build_bottom_right_skills() -> void:
	# Legacy weapon dock kept hidden (single weapon build)
	weapon_dock = HBoxContainer.new()
	weapon_dock.visible = false
	add_child(weapon_dock)

	# Staggered 2-Row Skewed Skill Card Cluster
	bottom_dock = Control.new()
	bottom_dock.name = "SkillClusterVhs"
	bottom_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_dock)
	bottom_dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom_dock.offset_left = -548
	bottom_dock.offset_right = -16
	bottom_dock.offset_top = -220
	bottom_dock.offset_bottom = -16

	# Top row (shifted right): [R] Łuk, [C] Rozdarcie, [T] Abyss, [E] DIABEŁ!
	_add_skill_card("crimson_vortex", "bow", Vector2(126, 4), Vector2(92, 92))
	_add_skill_card("dimension_rend", "rend", Vector2(224, 4), Vector2(92, 92))
	_add_skill_card("abyss_rain", "rain", Vector2(322, 4), Vector2(92, 92))

	dt_btn = SkillCardVhs.new()
	dt_btn.name = "SkillCard_devil"
	dt_btn.icon_kind = "devil"
	dt_btn.is_featured_dt = true
	dt_btn.card_caption = "[E] DIABEŁ!"
	dt_btn.position = Vector2(420, 0)
	dt_btn.size = Vector2(102, 98)
	dt_btn.pressed.connect(func(): PmcState.toggle_devil_trigger())
	bottom_dock.add_child(dt_btn)

	# Bottom row (shifted left): [PPM] Pazury, [Q] Widmowe, [X] Apokalipsa, [G] Paruj, [Z] Zaczep
	var claw_card := _add_skill_card("claw_waves", "claw", Vector2(22, 106), Vector2(92, 92))
	ppm_btn_fill = ColorRect.new()
	ppm_btn_fill.visible = false
	claw_card.add_child(ppm_btn_fill)
	_add_skill_card("phantom_stinger", "tornado", Vector2(120, 106), Vector2(92, 92))
	_add_skill_card("apocalypse_judgment", "apoc", Vector2(218, 106), Vector2(92, 92))

	var parry_card := SkillCardVhs.new()
	parry_card.name = "SkillCard_parry"
	parry_card.icon_kind = "parry"
	parry_card.card_caption = "[G] Paruj"
	parry_card.position = Vector2(316, 106)
	parry_card.size = Vector2(92, 92)
	parry_card.pressed.connect(func(): if player_ref != null: player_ref.action_royal_parry())
	bottom_dock.add_child(parry_card)

	var taunt_card := SkillCardVhs.new()
	taunt_card.name = "SkillCard_taunt"
	taunt_card.icon_kind = "taunt"
	taunt_card.card_caption = "[Z] Zaczep"
	taunt_card.position = Vector2(414, 106)
	taunt_card.size = Vector2(92, 92)
	taunt_card.pressed.connect(func(): if player_ref != null: player_ref.action_taunt())
	bottom_dock.add_child(taunt_card)

	# Compact Centered Boss Bar (sits cleanly between HP block and skill cluster!)
	boss_panel = SkewBox.new()
	boss_panel.visible = false
	boss_panel.skew_px = 14.0
	boss_panel.fill_col = Color(0.06, 0.02, 0.03, 0.90)
	boss_panel.border_col = C_RED_NEON
	boss_panel.glow_outer = true
	add_child(boss_panel)
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	boss_panel.offset_left = -252
	boss_panel.offset_right = 252
	boss_panel.offset_top = -104
	boss_panel.offset_bottom = -28

	boss_name_lbl = Label.new()
	boss_name_lbl.position = Vector2(18, 6)
	boss_name_lbl.size = Vector2(468, 22)
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_lbl.add_theme_font_size_override("font_size", 13)
	boss_name_lbl.add_theme_color_override("font_color", C_WHITE)
	boss_panel.add_child(boss_name_lbl)

	boss_hp_bar = SkewBar.new()
	boss_hp_bar.position = Vector2(20, 32)
	boss_hp_bar.size = Vector2(464, 18)
	boss_hp_bar.skew_px = 8.0
	boss_hp_bar.fill_col = C_RED_NEON
	boss_hp_bar.border_col = C_WHITE
	boss_hp_bar.glow_outer = true
	boss_panel.add_child(boss_hp_bar)

	boss_poise_bar = SkewBar.new()
	boss_poise_bar.position = Vector2(24, 54)
	boss_poise_bar.size = Vector2(456, 7)
	boss_poise_bar.skew_px = 4.0
	boss_poise_bar.fill_col = Color("#F5F5F5")
	boss_poise_bar.border_col = C_RED
	boss_poise_bar.show_sheen = false
	boss_panel.add_child(boss_poise_bar)

	# Charged Attack Gauge above Boss bar
	charge_panel = SkewBox.new()
	charge_panel.visible = false
	charge_panel.skew_px = 8.0
	charge_panel.fill_col = C_BG
	charge_panel.border_col = C_RED_NEON
	add_child(charge_panel)
	charge_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	charge_panel.offset_left = -160
	charge_panel.offset_right = 160
	charge_panel.offset_top = -126
	charge_panel.offset_bottom = -112
	charge_bar = SkewBar.new()
	charge_bar.position = Vector2(2, 2)
	charge_bar.size = Vector2(316, 10)
	charge_bar.skew_px = 5.0
	charge_bar.fill_col = C_RED_NEON
	charge_bar.border_col = C_WHITE
	charge_panel.add_child(charge_bar)

	guard_counter_panel = SkewBox.new()
	guard_counter_panel.visible = false
	guard_counter_panel.skew_px = 12.0
	guard_counter_panel.fill_col = Color(0.18, 0.04, 0.06, 0.94)
	guard_counter_panel.border_col = C_WHITE
	guard_counter_panel.glow_outer = true
	add_child(guard_counter_panel)
	guard_counter_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	guard_counter_panel.offset_left = -210
	guard_counter_panel.offset_right = 210
	guard_counter_panel.offset_top = -164
	guard_counter_panel.offset_bottom = -132
	var gc_l := Label.new()
	gc_l.text = "KONTRA Z BLOKU GOTOWA! [LPM / PPM]"
	gc_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gc_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gc_l.add_theme_font_size_override("font_size", 13)
	gc_l.add_theme_color_override("font_color", C_WHITE)
	guard_counter_panel.add_child(gc_l)

func _add_skill_card(sid: String, icon_k: String, pos: Vector2, sz: Vector2) -> SkillCardVhs:
	var c := SkillCardVhs.new()
	c.name = "SkillCard_" + sid
	c.icon_kind = icon_k
	c.set_meta("base_icon", icon_k)
	c.position = pos
	c.size = sz
	var k: String = sid
	c.pressed.connect(func(): if player_ref != null: player_ref.action_skill(k))
	bottom_dock.add_child(c)
	skill_btns[sid] = c
	return c

func _build_world_prompts() -> void:
	statue_prompt = SkewBox.new()
	statue_prompt.visible = false
	statue_prompt.skew_px = 12.0
	statue_prompt.fill_col = C_BG
	statue_prompt.border_col = C_RED_NEON
	statue_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	statue_prompt.offset_left = -210
	statue_prompt.offset_right = 210
	statue_prompt.offset_top = -152
	statue_prompt.offset_bottom = -114
	add_child(statue_prompt)
	statue_prompt_lbl = Label.new()
	statue_prompt_lbl.text = "[E] POSĄG BOSKOŚCI"
	statue_prompt_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	statue_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	statue_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	statue_prompt_lbl.add_theme_font_size_override("font_size", 13)
	statue_prompt_lbl.add_theme_color_override("font_color", C_WHITE)
	statue_prompt.add_child(statue_prompt_lbl)

	riposte_prompt = SkewBox.new()
	riposte_prompt.visible = false
	riposte_prompt.z_index = 15
	riposte_prompt.skew_px = 12.0
	riposte_prompt.fill_col = Color(0.20, 0.03, 0.05, 0.94)
	riposte_prompt.border_col = C_WHITE
	riposte_prompt.glow_outer = true
	riposte_prompt.size = Vector2(226, 30)
	world_overlay.add_child(riposte_prompt)
	var rp_l := Label.new()
	rp_l.text = "[F] EGZEKUCJA KRYTYCZNA!"
	rp_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rp_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rp_l.add_theme_font_size_override("font_size", 12)
	rp_l.add_theme_color_override("font_color", C_WHITE)
	riposte_prompt.add_child(rp_l)

	# === SLIM SKEWED OVERHEAD KUPSZTAL TRIGGER PROMPT + PPM COOLDOWN ===
	dt_overhead_root = Control.new()
	dt_overhead_root.name = "DtOverheadRoot"
	dt_overhead_root.z_index = 20
	dt_overhead_root.size = Vector2(208, 56)
	dt_overhead_root.pivot_offset = Vector2(104, 18)
	dt_overhead_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_overlay.add_child(dt_overhead_root)

	dt_overhead_fire = ColorRect.new()
	dt_overhead_fire.name = "DtOverheadFire"
	dt_overhead_fire.position = Vector2(-18, -32)
	dt_overhead_fire.size = Vector2(244, 62)
	dt_overhead_fire.modulate = Color(1.0, 0.24, 0.30, 0.95)
	dt_overhead_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dt_overhead_fire.visible = false
	var fire_mat := ShaderMaterial.new()
	fire_mat.shader = load("res://assets/shaders/ui_fire_bar.gdshader")
	fire_mat.set_shader_parameter("fire_intensity", 1.75)
	dt_overhead_fire.material = fire_mat
	dt_overhead_root.add_child(dt_overhead_fire)

	dt_overhead_box = SkewBox.new()
	dt_overhead_box.position = Vector2(0, 6)
	dt_overhead_box.size = Vector2(208, 28)
	dt_overhead_box.skew_px = 12.0
	dt_overhead_box.fill_col = Color(0.06, 0.02, 0.03, 0.90)
	dt_overhead_box.border_col = C_RED_NEON
	dt_overhead_box.glow_outer = true
	dt_overhead_root.add_child(dt_overhead_box)

	dt_overhead_fill = ColorRect.new()
	dt_overhead_fill.position = Vector2(8, 2)
	dt_overhead_fill.size = Vector2(192, 24)
	dt_overhead_fill.color = Color(0.90, 0.10, 0.18, 0.55)
	dt_overhead_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dt_overhead_box.add_child(dt_overhead_fill)

	dt_overhead_lbl = Label.new()
	dt_overhead_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dt_overhead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dt_overhead_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dt_overhead_lbl.add_theme_font_size_override("font_size", 13)
	dt_overhead_lbl.add_theme_color_override("font_color", C_WHITE)
	dt_overhead_lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	dt_overhead_lbl.add_theme_constant_override("outline_size", 4)
	dt_overhead_box.add_child(dt_overhead_lbl)

	ppm_cd_panel = SkewBox.new()
	ppm_cd_panel.position = Vector2(24, 37)
	ppm_cd_panel.size = Vector2(160, 14)
	ppm_cd_panel.skew_px = 6.0
	ppm_cd_panel.fill_col = Color(0.05, 0.03, 0.04, 0.90)
	ppm_cd_panel.border_col = C_RED
	ppm_cd_panel.visible = false
	dt_overhead_root.add_child(ppm_cd_panel)

	ppm_cd_fill = ColorRect.new()
	ppm_cd_fill.color = Color(1.0, 0.16, 0.24, 0.72)
	ppm_cd_fill.anchor_bottom = 1.0
	ppm_cd_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ppm_cd_panel.add_child(ppm_cd_fill)

	ppm_cd_lbl = Label.new()
	ppm_cd_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ppm_cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ppm_cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ppm_cd_lbl.add_theme_font_size_override("font_size", 10)
	ppm_cd_lbl.add_theme_color_override("font_color", C_WHITE)
	ppm_cd_lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	ppm_cd_lbl.add_theme_constant_override("outline_size", 3)
	ppm_cd_panel.add_child(ppm_cd_lbl)

func _on_style_changed(rank_idx: int, pts: float, hits: int) -> void:
	if hits <= 0 and pts <= 0.1:
		dmc_panel.visible = false
		_prev_hits = 0
		return
	if hits > _prev_hits:
		_aberration_flash = maxf(_aberration_flash, 0.0012)
		_glitch_flash = maxf(_glitch_flash, 0.18 if rank_idx >= 4 else 0.09)
	_prev_hits = hits
	dmc_panel.visible = true
	var rk: Dictionary = PmcData.STYLE_RANKS[rank_idx]
	var cur_th: float = float(rk["threshold"])
	var nxt_th: float = PmcState.max_style_points if rank_idx >= 4 else float(PmcData.STYLE_RANKS[rank_idx + 1]["threshold"])
	var r_col: Color = C_RED_NEON if rank_idx >= 4 else (rk["color"] as Color)
	style_vhs.rank_letter = String(rk["letter"])
	style_vhs.rank_title = String(rk["title"])
	style_vhs.rank_col = r_col
	style_vhs.hits_count = hits
	style_vhs.dmg_mult = float(rk["mult"])
	style_vhs.bar_ratio = clampf((pts - cur_th) / maxf(1.0, nxt_th - cur_th), 0.0, 1.0)
	style_vhs.trigger_pop()

func _refresh_ticker() -> void:
	if style_vhs != null:
		style_vhs.ticker_text = " > ".join(PmcState.recent_moves)

func _on_enemy_damaged(en: DmcToiletEnemy3D, amount: float, pos: Vector3) -> void:
	var lbl := Label.new()
	var is_crit: bool = (en != null and en.is_poise_broken)
	lbl.text = "%d%s" % [int(round(amount)), "!" if is_crit else ""]
	lbl.add_theme_font_size_override("font_size", 26 if (is_crit or PmcState.style_rank >= 3) else 19)
	lbl.add_theme_color_override("font_color", Color("#FF384E") if is_crit else C_WHITE)
	lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	lbl.add_theme_constant_override("outline_size", 5)
	world_overlay.add_child(lbl)
	_popups.append({"node": lbl, "pos": pos + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), "life": 0.85, "dy": 0.0})

func _build_tip_card() -> void:
	tip_root = Control.new()
	tip_root.name = "TipCardRoot"
	tip_root.visible = false
	tip_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_root.z_index = 26
	add_child(tip_root)
	tip_root.position = Vector2(-360.0, 14.0)
	tip_root.size = Vector2(332.0, 96.0)

	tip_box = SkewBox.new()
	tip_box.position = Vector2.ZERO
	tip_box.size = Vector2(332.0, 96.0)
	tip_box.skew_px = 14.0
	tip_box.fill_col = Color(0.045, 0.042, 0.058, 0.90)
	tip_box.border_col = C_RED_NEON
	tip_box.accent_left = true
	tip_box.glow_outer = true
	tip_root.add_child(tip_box)

	var hdr_strip := ColorRect.new()
	hdr_strip.color = Color(0.90, 0.10, 0.18, 0.92)
	hdr_strip.position = Vector2(18.0, 6.0)
	hdr_strip.size = Vector2(300.0, 19.0)
	tip_box.add_child(hdr_strip)

	tip_tag_lbl = Label.new()
	tip_tag_lbl.position = Vector2(6.0, 0.0)
	tip_tag_lbl.size = Vector2(138.0, 19.0)
	tip_tag_lbl.text = "TIP // WSKAZÓWKA"
	tip_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip_tag_lbl.add_theme_font_size_override("font_size", 10)
	tip_tag_lbl.add_theme_color_override("font_color", Color("#FFF2F2"))
	hdr_strip.add_child(tip_tag_lbl)

	tip_title_lbl = Label.new()
	tip_title_lbl.position = Vector2(138.0, 0.0)
	tip_title_lbl.size = Vector2(156.0, 19.0)
	tip_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip_title_lbl.add_theme_font_size_override("font_size", 10)
	tip_title_lbl.add_theme_color_override("font_color", Color("#FFE89C"))
	hdr_strip.add_child(tip_title_lbl)

	tip_body_lbl = Label.new()
	tip_body_lbl.position = Vector2(20.0, 30.0)
	tip_body_lbl.size = Vector2(292.0, 52.0)
	tip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_body_lbl.add_theme_font_size_override("font_size", 12)
	tip_body_lbl.add_theme_color_override("font_color", C_WHITE)
	tip_body_lbl.add_theme_color_override("font_outline_color", Color("#0D0D10"))
	tip_body_lbl.add_theme_constant_override("outline_size", 3)
	tip_box.add_child(tip_body_lbl)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.16, 0.04, 0.06, 0.85)
	bar_bg.position = Vector2(14.0, 86.0)
	bar_bg.size = Vector2(298.0, 4.0)
	tip_box.add_child(bar_bg)

	tip_timer_bar = ColorRect.new()
	tip_timer_bar.color = C_RED_NEON
	tip_timer_bar.position = Vector2(14.0, 86.0)
	tip_timer_bar.size = Vector2(298.0, 4.0)
	tip_box.add_child(tip_timer_bar)

func show_tip(title: String, body: String, duration: float = 6.8) -> void:
	if tip_root == null:
		return
	tip_title_lbl.text = title.to_upper()
	tip_body_lbl.text = body
	_tip_dur = maxf(1.5, duration)
	_tip_visible_t = _tip_dur
	tip_root.visible = true
	tip_timer_bar.size.x = 298.0
	if PmcState.is_capture_mode() or PmcState.is_smoke_mode():
		_tip_slide_x = 18.0
		tip_root.position.x = 18.0

func _pick_next_tip() -> Dictionary:
	var idx: int = _tip_queue_idx % TIP_POOL.size()
	if idx == _tip_last_idx and TIP_POOL.size() > 1:
		idx = (idx + 1) % TIP_POOL.size()
	_tip_last_idx = idx
	_tip_queue_idx = (idx + 1) % TIP_POOL.size()
	return TIP_POOL[idx]

func show_toast(msg: String) -> void:
	toast_lbl.text = msg.to_upper()
	toast_panel.visible = true
	_toast_t = 3.2

func show_callout(text: String, col: Color) -> void:
	callout_lbl.text = text.to_upper()
	callout_lbl.add_theme_color_override("font_color", C_RED_NEON if col.r > 0.8 and col.g < 0.5 else C_WHITE)
	callout_lbl.visible = true
	_callout_t = 1.45
	_callout_pop = 1.28

func clear_callouts() -> void:
	if callout_lbl != null:
		callout_lbl.visible = false
	_callout_t = 0.0
	for p in _popups:
		var l: Label = p.get("node")
		if is_instance_valid(l):
			l.queue_free()
	_popups.clear()

func _refresh_progress() -> void:
	if prog_lbl == null or prog_bar == null:
		return
	if PmcState.in_hub:
		prog_lbl.text = "BEZPIECZNE SANKTUARIUM — Ulepsz EQ i wejdź w Portal"
		prog_bar.fill_ratio = 1.0
		prog_bar.fill_col = Color("#F5F5F5")
		if wave_lbl != null:
			wave_lbl.text = "SANKTUARIUM KUPSZTALA — STREFA BEZPIECZNA"
	elif PmcState.boss_active_now:
		prog_lbl.text = "BOSS AKTYWNY — POKONAJ WŁADCĘ (100%)"
		prog_bar.fill_ratio = 1.0
		prog_bar.fill_col = C_RED_NEON
	elif wave_dir_ref != null and wave_dir_ref.expedition_mode:
		var ek: int = clampi(wave_dir_ref.expedition_kills, 0, wave_dir_ref.expedition_total_mobs)
		var etot: int = maxi(1, wave_dir_ref.expedition_total_mobs)
		var epct: int = int(round((float(ek) / float(etot)) * 100.0))
		if ek >= etot:
			prog_lbl.text = "OBOZOWISKA OCZYSZCZONE — WEJDŹ DO KATEDRY"
			prog_bar.fill_ratio = 1.0
			prog_bar.fill_col = C_WHITE
		else:
			prog_lbl.text = "Obozowiska: %d / %d (%d%%) — Droga do Katedry" % [ek, etot, epct]
			prog_bar.fill_ratio = float(ek) / float(etot)
			prog_bar.fill_col = C_RED_NEON
	else:
		var k: int = clampi(PmcState.kills_for_boss, 0, PmcState.KILLS_TO_BOSS)
		var pct: int = int(round((float(k) / float(PmcState.KILLS_TO_BOSS)) * 100.0))
		prog_lbl.text = "Postęp do Bossa: %d / %d (%d%%)" % [k, PmcState.KILLS_TO_BOSS, pct]
		prog_bar.fill_ratio = float(k) / float(PmcState.KILLS_TO_BOSS)
		prog_bar.fill_col = C_RED_NEON
	prog_bar.queue_redraw()

func _refresh() -> void:
	orbs_lbl.text = "MONETY: %d   SZTYLETY Lv.%d   SKILLS Lv.%d   PAROWANIA: %d" % [PmcState.orbs, PmcState.dual_lv, PmcState.skill_lv, PmcState.parry_count]
	weapon_lbl.text = "BROŃ: SZTYLETY OTCHŁANI ([LPM] Combo 5x | [PPM] 3 Pazury | [E] Diabeł)"
	var pips: String = ""
	for i in range(PmcState.max_royal_charges):
		pips += "◆ " if i < PmcState.royal_charges else "◇ "
	royal_lbl.text = "ROYAL GUARD: %s%s" % [pips, "→ [G] UWOLNIENIE!" if PmcState.royal_charges >= PmcState.max_royal_charges else "(%d/3)" % PmcState.royal_charges]
	_refresh_progress()

func _process(delta: float) -> void:
	_ui_t += delta

	# Detect HP change for reactive VHS chromatic aberration flash (subtle & crisp!)
	if _prev_hp >= 0.0 and absf(PmcState.hp - _prev_hp) > 0.5:
		_aberration_flash = maxf(_aberration_flash, 0.0022 if PmcState.hp < _prev_hp else 0.0012)
		_glitch_flash = maxf(_glitch_flash, 0.28 if PmcState.hp < _prev_hp else 0.10)
	_prev_hp = PmcState.hp

	if vhs_mat != null:
		_aberration_flash = maxf(0.0, _aberration_flash - delta * 0.014)
		_glitch_flash = maxf(0.0, _glitch_flash - delta * 2.2)
		var base_ab: float = 0.00055 if PmcState.dt_active else 0.00035
		vhs_mat.set_shader_parameter("aberration_amount", base_ab + _aberration_flash)
		vhs_mat.set_shader_parameter("glitch_tear", _glitch_flash)

	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0: toast_panel.visible = false
	if tip_root != null:
		var dt_ready_now: bool = (PmcState.dt_gauge >= PmcState.max_dt - 0.1 and not PmcState.dt_active)
		if not dt_ready_now:
			_tip_dt_ready_shown = false
		if visible and PmcState.tips_enabled and not PmcState.is_smoke_mode():
			if dt_ready_now and not _tip_dt_ready_shown and not PmcState.in_hub:
				_tip_dt_ready_shown = true
				show_tip("FORMA DIABŁA GOTOWA!", "Pasek demona osiągnął 100%! Wciśnij [E], by przemienić się w Diabła (+50% DMG).", 7.2)
			elif _tip_visible_t <= 0.0:
				_tip_next_cd -= delta
				if _tip_next_cd <= 0.0:
					_tip_next_cd = 20.0
					if PmcState.in_hub:
						show_tip("SANKTUARIUM", "Podejdź do kowala lub ołtarza [E], aby ulepszyć sztylety i kupić nowe skille.", 6.8)
					else:
						var nt: Dictionary = _pick_next_tip()
						show_tip(String(nt["title"]), String(nt["body"]), 6.8)
		if _tip_visible_t > 0.0:
			_tip_visible_t -= delta
			_tip_slide_x = lerpf(_tip_slide_x, 18.0, 1.0 - exp(-12.0 * delta))
			tip_root.position.x = _tip_slide_x
			tip_timer_bar.size.x = 298.0 * clampf(_tip_visible_t / maxf(0.1, _tip_dur), 0.0, 1.0)
			tip_root.modulate.a = clampf(_tip_visible_t * 2.5, 0.0, 1.0)
			if _tip_visible_t <= 0.0:
				tip_root.visible = false
				_tip_slide_x = -360.0
		elif tip_root.visible:
			_tip_slide_x = lerpf(_tip_slide_x, -360.0, 1.0 - exp(-12.0 * delta))
			tip_root.position.x = _tip_slide_x
			if _tip_slide_x <= -340.0:
				tip_root.visible = false
	if _callout_t > 0.0:
		_callout_t -= delta
		_callout_pop = maxf(1.0, _callout_pop - delta * 2.2)
		callout_lbl.scale = Vector2(_callout_pop, _callout_pop)
		callout_lbl.modulate.a = clampf(_callout_t * 2.0, 0.0, 1.0)
		if _callout_t <= 0.0: callout_lbl.visible = false

	# Skewed HP, Stamina, Poise bars
	var hp_ratio: float = clampf(PmcState.hp / maxf(1.0, PmcState.max_hp), 0.0, 1.0)
	_hp_trail_ratio = lerpf(_hp_trail_ratio, hp_ratio, clampf(delta * 2.8, 0.0, 1.0))
	if _hp_trail_ratio < hp_ratio: _hp_trail_ratio = hp_ratio
	hp_bar.fill_ratio = hp_ratio
	hp_bar.trail_ratio = _hp_trail_ratio
	hp_bar.queue_redraw()
	hp_lbl.text = "HP: %d / %d" % [int(ceil(PmcState.hp)), int(PmcState.max_hp)]

	var stam_ratio: float = clampf(PmcState.stamina / maxf(1.0, PmcState.max_stamina), 0.0, 1.0)
	_stam_trail_ratio = lerpf(_stam_trail_ratio, stam_ratio, clampf(delta * 4.2, 0.0, 1.0))
	if _stam_trail_ratio < stam_ratio: _stam_trail_ratio = stam_ratio
	stam_bar.fill_ratio = stam_ratio
	stam_bar.trail_ratio = _stam_trail_ratio
	stam_bar.queue_redraw()

	var poise_ratio: float = clampf(PmcState.player_poise / maxf(1.0, PmcState.max_player_poise), 0.0, 1.0)
	poise_bar.fill_ratio = poise_ratio
	poise_bar.modulate.a = lerpf(poise_bar.modulate.a, 1.0 if (poise_ratio < 0.99 or PmcState.in_combat_timer > 0.0) else 0.42, clampf(delta * 6.0, 0.0, 1.0))
	poise_bar.queue_redraw()

	guard_counter_panel.visible = (PmcState.guard_counter_window > 0.0)

	# Kupsztal Trigger Overhead Prompt (sleek skewed crimson bar + micro-glitch!)
	var dt_ratio: float = clampf(PmcState.dt_gauge / maxf(1.0, PmcState.max_dt), 0.0, 1.0)
	var dt_ready: bool = (dt_ratio >= 0.999 and not PmcState.dt_active)
	var claw_cd: float = float(PmcState.skill_cooldowns.get("claw_waves", 0.0))
	if ppm_cd_panel != null:
		ppm_cd_panel.visible = (claw_cd > 0.02)
		ppm_cd_fill.anchor_right = clampf(claw_cd / 2.5, 0.0, 1.0)
		ppm_cd_lbl.text = "PPM PAZURY: %.1fs" % claw_cd

	if dt_overhead_root != null:
		dt_overhead_fire.visible = (dt_ready or PmcState.dt_active)
		dt_overhead_fill.size.x = 192.0 * dt_ratio
		if PmcState.dt_active:
			dt_overhead_fill.color = Color(1.0, 0.14, 0.22, 0.80).lerp(Color(1.0, 0.42, 0.18, 0.90), 0.5 + 0.5 * sin(_ui_t * 12.0))
			dt_overhead_box.border_col = C_WHITE
			dt_overhead_lbl.text = "DIABEŁ AKTYWNY! %d%%" % int(round(dt_ratio * 100.0))
			_overhead_scale_smooth = 1.04 + sin(_ui_t * 10.0) * 0.03
		elif dt_ready:
			dt_overhead_fill.color = Color(0.90, 0.10, 0.18, 0.84)
			dt_overhead_box.border_col = C_WHITE if fmod(_ui_t, 0.55) < 0.28 else C_RED_NEON
			dt_overhead_lbl.text = "[E] DIABEŁ GOTOWY!"
			_overhead_scale_smooth = 1.0 + sin(_ui_t * 8.0) * 0.05
		else:
			dt_overhead_fill.color = Color(0.62, 0.10, 0.24, 0.65)
			dt_overhead_box.border_col = C_RED
			dt_overhead_lbl.text = "TRIGGER: %d%%" % int(round(dt_ratio * 100.0))
			_overhead_scale_smooth = lerpf(_overhead_scale_smooth, 1.0, 1.0 - exp(-10.0 * delta))
		dt_overhead_box.queue_redraw()
		dt_overhead_root.scale = Vector2(_overhead_scale_smooth, _overhead_scale_smooth)

	charge_panel.visible = (PmcState.charge_ratio > 0.02)
	if charge_panel.visible:
		charge_bar.fill_ratio = PmcState.charge_ratio
		charge_bar.queue_redraw()

	# Update 2-row staggered skewed skill cards
	for sid in PmcData.SKILL_ORDER:
		var sk: Dictionary = PmcData.SKILLS[sid]
		var card: SkillCardVhs = skill_btns[sid] as SkillCardVhs
		if card == null:
			continue
		var unlocked: bool = PmcState.is_skill_unlocked(sid)
		card.is_locked_card = not unlocked
		card.disabled = not unlocked
		if not unlocked:
			card.icon_kind = "lock"
			card.card_caption = "[%s] ZABL." % String(sk["key"])
			card.cd_ratio = 0.0
			card.queue_redraw()
			continue
		card.icon_kind = String(card.get_meta("base_icon", "dagger"))
		var cd: float = float(PmcState.skill_cooldowns.get(sid, 0.0))
		var base_cd: float = maxf(0.1, float(sk["cd"]))
		card.cd_ratio = clampf(cd / base_cd, 0.0, 1.0)
		card.disabled = (cd > 0.05)
		if cd > 0.05:
			card.card_caption = "[%s] %.1fs" % [String(sk["key"]), cd]
		else:
			card.card_caption = "[%s] %s" % [String(sk["key"]), String(sk["name"]).split(" ")[0].split("-")[0]]
		card.queue_redraw()

	if dt_btn != null:
		dt_btn.disabled = (not PmcState.dt_active and PmcState.dt_gauge < PmcState.max_dt - 0.1)
		dt_btn.is_dt_ready = dt_ready
		dt_btn.is_dt_active = PmcState.dt_active
		dt_btn.card_caption = "[E] WYŁĄCZ" if PmcState.dt_active else ("[E] DIABEŁ!" if dt_ready else ("[E] %d%%" % int(round(dt_ratio * 100.0))))

	if player_ref != null:
		if combo_step_lbl != null:
			var c_now: int = 0
			if player_ref.combat_fsm != null and player_ref.combat_fsm.current_state != CombatStateMachine.State.IDLE and player_ref.combat_fsm.current_attack != null:
				c_now = clampi(player_ref._last_dagger_step, 1, 5)
			combo_step_lbl.text = "COMBO SZTYLETÓW: %d / 5  ([PPM] 3 Pazury | [E] Diabeł)" % c_now
		if PmcState.in_hub:
			var hi: Dictionary = player_ref.get_hub_interactable()
			statue_prompt.visible = not hi.is_empty()
			if not hi.is_empty() and statue_prompt_lbl != null:
				statue_prompt_lbl.text = "[E] " + String(hi["label"]).to_upper()
		else:
			statue_prompt.visible = player_ref.is_near_statue()
			if statue_prompt_lbl != null:
				statue_prompt_lbl.text = "[E] POSĄG BOSKOŚCI — ULEPSZ / BOSSY"

		var cam: Camera3D = player_ref.camera
		if cam != null:
			if player_ref.locked_enemy != null and is_instance_valid(player_ref.locked_enemy) and not cam.is_position_behind(player_ref.locked_enemy.global_position + Vector3(0, 1.3, 0)):
				lock_reticle.visible = true
				lock_reticle.position = cam.unproject_position(player_ref.locked_enemy.global_position + Vector3(0, 1.3, 0)) - Vector2(24, 24)
			else:
				lock_reticle.visible = false

			# Overhead Kupsztal Trigger prompt with subtle periodic glitch jitter when ready!
			if dt_overhead_root != null:
				var head_wp: Vector3 = player_ref.global_position + Vector3(0.0, 2.85, 0.0)
				var show_oh: bool = (not cam.is_position_behind(head_wp)) and ((not PmcState.in_hub) or dt_ready or PmcState.dt_active)
				dt_overhead_root.visible = show_oh
				if show_oh:
					var target_pos: Vector2 = cam.unproject_position(head_wp) - Vector2(104.0, 34.0)
					if _overhead_pos_smooth.x < -100.0:
						_overhead_pos_smooth = target_pos
					else:
						_overhead_pos_smooth = _overhead_pos_smooth.lerp(target_pos, 1.0 - exp(-22.0 * delta))
					var jx: float = sin(_ui_t * 120.0) * 2.6 if (dt_ready and fmod(_ui_t, 2.4) > 2.26) else 0.0
					dt_overhead_root.position = _overhead_pos_smooth + Vector2(jx, 0.0)

			var rip_en: DmcToiletEnemy3D = player_ref.get_riposte_target()
			if rip_en != null and player_ref.active_move != "critical_riposte" and not cam.is_position_behind(rip_en.global_position + Vector3(0, 1.8 * rip_en.enemy_scale, 0)):
				riposte_prompt.visible = true
				riposte_prompt.position = cam.unproject_position(rip_en.global_position + Vector3(0, 1.8 * rip_en.enemy_scale, 0)) - Vector2(113, 38)
			else:
				riposte_prompt.visible = false

			var to_erase: Array = []
			for k in _enemy_bars.keys():
				if not is_instance_valid(k) or wave_dir_ref == null or not (k in wave_dir_ref.active_enemies):
					var rec_old: Dictionary = _enemy_bars[k]
					if is_instance_valid(rec_old.get("bg")): (rec_old["bg"] as Control).queue_free()
					to_erase.append(k)
			for k in to_erase:
				_enemy_bars.erase(k)

			var boss_on: bool = false
			if wave_dir_ref != null:
				for en in wave_dir_ref.active_enemies:
					if not is_instance_valid(en): continue
					if en.is_boss and en.is_alive():
						var show_boss: bool = (not wave_dir_ref.expedition_mode) or en.is_aggroed or (player_ref.global_position.distance_to(en.global_position) < 42.0)
						if show_boss:
							boss_on = true
							var ph_txt: String = " [FAZA %s]" % ("III" if en.boss_phase >= 3 else ("II" if en.boss_phase == 2 else "I"))
							var st_txt: String = " — OGŁUSZONY (1.5x DMG!)" if en.is_poise_broken else ""
							boss_name_lbl.text = (en.display_name + ph_txt + st_txt).to_upper()
							var br: float = clampf(en.hp / en.max_hp, 0.0, 1.0)
							_boss_trail_ratio = lerpf(_boss_trail_ratio, br, clampf(delta * 2.5, 0.0, 1.0))
							if _boss_trail_ratio < br: _boss_trail_ratio = br
							boss_hp_bar.fill_ratio = br
							boss_hp_bar.trail_ratio = _boss_trail_ratio
							var is_arch: bool = (en.kind == "boss_archtoilet")
							boss_hp_bar.notch_ratios = [0.30, 0.65] if is_arch else [0.50]
							boss_hp_bar.queue_redraw()
							boss_poise_bar.fill_ratio = clampf(en.poise / maxf(1.0, en.max_poise), 0.0, 1.0)
							boss_poise_bar.queue_redraw()
					_update_enemy_bar(en, cam)
			boss_panel.visible = boss_on

			for i in range(_popups.size() - 1, -1, -1):
				var p: Dictionary = _popups[i]
				p["life"] = float(p["life"]) - delta; p["dy"] = float(p["dy"]) + delta * 1.5
				var l: Label = p["node"]
				var wp: Vector3 = (p["pos"] as Vector3) + Vector3(0, float(p["dy"]), 0)
				if not cam.is_position_behind(wp) and float(p["life"]) > 0.0:
					l.visible = true; l.position = cam.unproject_position(wp) - Vector2(14, 12)
					l.modulate.a = clampf(float(p["life"]) * 1.5, 0.0, 1.0)
				else:
					l.visible = false
				if float(p["life"]) <= 0.0:
					l.queue_free(); _popups.remove_at(i)

func _update_enemy_bar(en: DmcToiletEnemy3D, cam: Camera3D) -> void:
	if not en.is_alive() or en.is_boss or en.hp >= en.max_hp - 0.1:
		if _enemy_bars.has(en): (_enemy_bars[en]["bg"] as Control).visible = false
		return
	var wp: Vector3 = en.global_position + Vector3(0, 2.4 * en.enemy_scale, 0)
	if cam.is_position_behind(wp):
		if _enemy_bars.has(en): (_enemy_bars[en]["bg"] as Control).visible = false
		return
	if not _enemy_bars.has(en):
		var bg := SkewBar.new()
		bg.size = Vector2(92, 9)
		bg.skew_px = 4.0
		bg.fill_col = C_RED_NEON
		bg.border_col = C_WHITE
		bg.show_sheen = false
		world_overlay.add_child(bg)
		_enemy_bars[en] = {"bg": bg}
	var rec: Dictionary = _enemy_bars[en]
	var bar_n: SkewBar = rec["bg"] as SkewBar
	bar_n.visible = true
	bar_n.position = cam.unproject_position(wp) - Vector2(46, 5)
	bar_n.fill_ratio = clampf(en.hp / en.max_hp, 0.0, 1.0)
	bar_n.queue_redraw()

class_name TitleScreenOverlay
extends Control

## Full-screen VHS Analog Horror x DMC5 Title Screen floating over the live 3D Gothic road.

signal start_game_requested
signal enter_hub_requested

const C_BG := Color("#0D0D10")
const C_RED := Color("#E6192E")
const C_RED_NEON := Color("#FF1E38")
const C_WHITE := Color("#F5F5F5")
const C_CYAN := Color("#2BE8FF")

class TitleLogoVhs extends Control:
	var _t: float = 0.0
	var _glitch_on: bool = false
	var _gx: float = 0.0
	var _gy: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		var pw: float = fmod(_t, 2.8)
		if pw > 2.66:
			_glitch_on = true
			_gx = sin(_t * 95.0) * 5.0
			_gy = cos(_t * 112.0) * 2.0
		else:
			_glitch_on = false
			_gx = 0.0
			_gy = 0.0
		queue_redraw()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		if font == null:
			return
		var base := Vector2(18.0, 96.0)
		var title_top := "POOP MAY CRY"
		var big_5 := "5"

		# Subtle crimson ambient glow behind logo
		var glow_pts := PackedVector2Array([
			Vector2(18.0, 26.0), Vector2(560.0, 18.0),
			Vector2(540.0, 128.0), Vector2(0.0, 136.0),
		])
		draw_colored_polygon(glow_pts, Color(0.90, 0.08, 0.16, 0.14 + 0.05 * sin(_t * 3.0)))

		# Diagonal blade slash behind typography
		var sl_col := Color(1.0, 0.12, 0.24, 0.85)
		draw_line(Vector2(-12.0, 128.0), Vector2(610.0, 10.0), sl_col, 7.0, true)
		draw_line(Vector2(-8.0, 126.0), Vector2(614.0, 8.0), Color(1.0, 0.96, 0.96, 0.92), 2.2, true)

		# Small floating sparks around slash
		for i in range(10):
			var sp_p: float = fmod(_t * 0.45 + float(i) * 0.13, 1.0)
			var sx: float = lerpf(40.0, 580.0, sp_p) + sin(_t * 4.0 + float(i)) * 8.0
			var sy: float = lerpf(118.0, 18.0, sp_p) + cos(_t * 5.0 + float(i) * 2.1) * 14.0
			var sr: float = 1.6 + 1.4 * sin(_t * 8.0 + float(i))
			draw_circle(Vector2(sx, sy), sr, Color(1.0, 0.30, 0.38, (1.0 - sp_p) * 0.85))

		# Slanted transform matrix for aggressive DMC5 look
		draw_set_transform(Vector2(0.0, 0.0), -0.055, Vector2(1.0, 1.0))

		# Chromatic aberration split (cyan left, crimson right)
		var ab_shift: float = 4.5 if _glitch_on else 2.2
		draw_string(font, base + Vector2(-ab_shift + _gx, _gy), title_top, HORIZONTAL_ALIGNMENT_LEFT, -1, 66, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.55))
		draw_string(font, base + Vector2(ab_shift - _gx * 0.5, -_gy), title_top, HORIZONTAL_ALIGNMENT_LEFT, -1, 66, Color(C_RED_NEON.r, C_RED_NEON.g, C_RED_NEON.b, 0.72))
		# Heavy black outline shadow
		draw_string(font, base + Vector2(4.0, 4.0), title_top, HORIZONTAL_ALIGNMENT_LEFT, -1, 66, Color(0.02, 0.02, 0.03, 0.96))
		# Main crisp white-metallic face
		draw_string(font, base + Vector2(_gx * 0.4, 0.0), title_top, HORIZONTAL_ALIGNMENT_LEFT, -1, 66, C_WHITE)

		# Giant crimson metallic "5"
		var pos_5 := Vector2(526.0, 114.0)
		draw_string(font, pos_5 + Vector2(-ab_shift, 0.0), big_5, HORIZONTAL_ALIGNMENT_LEFT, -1, 118, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.45))
		draw_string(font, pos_5 + Vector2(6.0, 6.0), big_5, HORIZONTAL_ALIGNMENT_LEFT, -1, 118, Color(0.03, 0.01, 0.02, 0.98))
		draw_string(font, pos_5 + Vector2(2.0, 2.0), big_5, HORIZONTAL_ALIGNMENT_LEFT, -1, 118, Color("#8E0B1A"))
		draw_string(font, pos_5 + Vector2(_gx, _gy), big_5, HORIZONTAL_ALIGNMENT_LEFT, -1, 118, C_RED_NEON)
		draw_string(font, pos_5 + Vector2(-1.5 + _gx * 0.5, -1.5), big_5, HORIZONTAL_ALIGNMENT_LEFT, -1, 118, Color(1.0, 0.85, 0.88, 0.45))

		# Glitch horizontal slice flash
		if _glitch_on:
			draw_rect(Rect2(12.0, 58.0 + sin(_t * 60.0) * 18.0, 560.0, 5.0), Color(1.0, 0.96, 0.96, 0.55), true)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

class TitleSkewButton extends BaseButton:
	var label_text: String = "START"
	var sub_tag: String = ""
	var primary: bool = false
	var skew_px: float = 18.0
	var _hovered: bool = false
	var _hover_t: float = 0.0

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _hovered = true; queue_redraw())
		mouse_exited.connect(func(): _hovered = false; queue_redraw())
		pressed.connect(func(): AudioManager.play_sfx("ui_confirm", 0.03))

	func _process(delta: float) -> void:
		var tgt: float = 1.0 if (_hovered or has_focus()) else 0.0
		if absf(_hover_t - tgt) > 0.005:
			_hover_t = lerpf(_hover_t, tgt, 1.0 - exp(-16.0 * delta))
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sl: float = minf(skew_px, h * 0.5)
		var shift: float = _hover_t * 10.0

		var pts := PackedVector2Array([
			Vector2(sl + shift, 0.0),
			Vector2(w + shift, 0.0),
			Vector2(w - sl + shift, h),
			Vector2(shift, h),
		])

		# Outer neon glow on hover or primary
		if primary or _hover_t > 0.05:
			var g_alpha: float = (0.28 if primary else 0.14) + _hover_t * 0.24
			var gp := PackedVector2Array([
				Vector2(sl + shift - 4.0, -4.0),
				Vector2(w + shift + 4.0, -4.0),
				Vector2(w - sl + shift + 4.0, h + 4.0),
				Vector2(shift - 4.0, h + 4.0),
			])
			draw_colored_polygon(gp, Color(0.95, 0.10, 0.22, g_alpha))

		# Background fill
		var bg: Color = Color(0.76, 0.07, 0.14, 0.94) if primary else Color(0.055, 0.052, 0.070, 0.88)
		if _hover_t > 0.02:
			bg = bg.lerp(Color(0.95, 0.12, 0.22, 0.96) if primary else Color(0.24, 0.04, 0.07, 0.95), _hover_t)
		draw_colored_polygon(pts, bg)

		# Left crimson-white slash bar
		var stripe := PackedVector2Array([
			Vector2(sl + shift, 0.0),
			Vector2(sl + shift + 8.0, 0.0),
			Vector2(shift + 8.0, h),
			Vector2(shift, h),
		])
		draw_colored_polygon(stripe, C_WHITE if primary else C_RED_NEON)

		# Crisp border
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		draw_polyline(ol, C_WHITE if (_hover_t > 0.4 or primary) else C_RED_NEON, 2.0, true)

		var font: Font = ThemeDB.fallback_font
		if font == null:
			return
		var fsize: int = 18 if primary else 15
		draw_string(font, Vector2(sl + 20.0 + shift, h * 0.5 + float(fsize) * 0.34), label_text, HORIZONTAL_ALIGNMENT_LEFT, w - sl - 72.0, fsize, C_WHITE)
		if sub_tag != "":
			draw_string(font, Vector2(w - 78.0 + shift, h * 0.5 + 5.0), sub_tag, HORIZONTAL_ALIGNMENT_RIGHT, 62.0, 11, Color("#FFE2A8") if primary else Color("#C8C8D4"))

class TitleBackdropVignette extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		# Soft multi-layer diagonal shadow wedge on the left (no harsh line cutting the hero!)
		for step in range(4):
			var frac: float = float(step + 1) / 4.0
			var x_top: float = w * lerpf(0.56, 0.36, frac)
			var x_bot: float = w * lerpf(0.42, 0.24, frac)
			var wedge := PackedVector2Array([
				Vector2(0.0, 0.0),
				Vector2(x_top, 0.0),
				Vector2(x_bot, h),
				Vector2(0.0, h),
			])
			draw_colored_polygon(wedge, Color(0.032, 0.026, 0.044, 0.20))
		# Bottom thin cinematic strip
		draw_rect(Rect2(0.0, h - 38.0, w, 38.0), Color(0.03, 0.025, 0.04, 0.78), true)
		draw_line(Vector2(0.0, h - 38.0), Vector2(w, h - 38.0), Color(0.90, 0.10, 0.20, 0.65), 1.5, true)

class TitleSkewStrip extends Control:
	var strip_text: String = ""
	var skew_px: float = 14.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sl: float = minf(skew_px, h * 0.55)
		var pts := PackedVector2Array([
			Vector2(sl, 0.0), Vector2(w, 0.0),
			Vector2(w - sl, h), Vector2(0.0, h),
		])
		draw_colored_polygon(pts, Color(0.90, 0.10, 0.18, 0.92))
		draw_line(Vector2(0.0, h + 1.5), Vector2(w - sl, h + 1.5), C_WHITE, 2.0, true)
		var font: Font = ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(sl + 12.0, h * 0.5 + 5.0), strip_text, HORIZONTAL_ALIGNMENT_LEFT, w - sl - 20.0, 14, C_WHITE)

var logo_node: TitleLogoVhs
var btn_play: TitleSkewButton
var btn_hub: TitleSkewButton
var btn_controls: TitleSkewButton
var btn_quit: TitleSkewButton
var controls_panel: Control
var vhs_rec_lbl: Label
var vhs_shader_rect: ColorRect
var _t: float = 0.0
var _fading_out: bool = false

func _ready() -> void:
	name = "TitleScreenOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 35
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var bg := TitleBackdropVignette.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Top-left analog VHS telemetry bar
	vhs_rec_lbl = Label.new()
	vhs_rec_lbl.position = Vector2(28.0, 20.0)
	vhs_rec_lbl.size = Vector2(460.0, 24.0)
	vhs_rec_lbl.text = "REC ●   00:00:00   PLAY ▶   SP   VHS-HQ"
	vhs_rec_lbl.add_theme_font_size_override("font_size", 14)
	vhs_rec_lbl.add_theme_color_override("font_color", C_WHITE)
	vhs_rec_lbl.add_theme_color_override("font_outline_color", C_BG)
	vhs_rec_lbl.add_theme_constant_override("outline_size", 4)
	add_child(vhs_rec_lbl)

	var tape_tag := Label.new()
	tape_tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tape_tag.offset_left = -280.0
	tape_tag.offset_right = -24.0
	tape_tag.offset_top = 20.0
	tape_tag.offset_bottom = 44.0
	tape_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tape_tag.text = "TRACKING AUTO  //  CH-05"
	tape_tag.add_theme_font_size_override("font_size", 13)
	tape_tag.add_theme_color_override("font_color", Color("#D8D8E4"))
	tape_tag.add_theme_color_override("font_outline_color", C_BG)
	tape_tag.add_theme_constant_override("outline_size", 3)
	add_child(tape_tag)

	# Main slanted DMC5 x VHS Logo
	logo_node = TitleLogoVhs.new()
	logo_node.position = Vector2(44.0, 92.0)
	logo_node.size = Vector2(650.0, 142.0)
	add_child(logo_node)

	# Subtitle Skewed Strip
	var sub_bg := TitleSkewStrip.new()
	sub_bg.strip_text = "KUPSZTAL TRIGGER  //  VHS EDITION"
	sub_bg.position = Vector2(54.0, 236.0)
	sub_bg.size = Vector2(468.0, 28.0)
	add_child(sub_bg)

	# Menu Buttons Stack
	var menu_x: float = 56.0
	var menu_y: float = 304.0
	var bw: float = 412.0

	btn_play = TitleSkewButton.new()
	btn_play.name = "BtnPlay"
	btn_play.position = Vector2(menu_x, menu_y)
	btn_play.size = Vector2(bw + 24.0, 56.0)
	btn_play.primary = true
	btn_play.label_text = _get_play_label()
	btn_play.sub_tag = "ENTER"
	btn_play.pressed.connect(func():
		if not _fading_out:
			start_game_requested.emit()
	)
	add_child(btn_play)

	btn_hub = TitleSkewButton.new()
	btn_hub.name = "BtnHub"
	btn_hub.position = Vector2(menu_x - 8.0, menu_y + 68.0)
	btn_hub.size = Vector2(bw, 44.0)
	btn_hub.label_text = "SANKTUARIUM (LOBBY / SKLEP)"
	btn_hub.sub_tag = "LOBBY"
	btn_hub.pressed.connect(func():
		if not _fading_out:
			enter_hub_requested.emit()
	)
	add_child(btn_hub)

	btn_controls = TitleSkewButton.new()
	btn_controls.name = "BtnControls"
	btn_controls.position = Vector2(menu_x - 16.0, menu_y + 124.0)
	btn_controls.size = Vector2(bw - 14.0, 44.0)
	btn_controls.label_text = "STEROWANIE I PORADY"
	btn_controls.sub_tag = "INFO"
	btn_controls.pressed.connect(func():
		controls_panel.visible = not controls_panel.visible
	)
	add_child(btn_controls)

	btn_quit = TitleSkewButton.new()
	btn_quit.name = "BtnQuit"
	btn_quit.position = Vector2(menu_x - 24.0, menu_y + 180.0)
	btn_quit.size = Vector2(bw - 28.0, 42.0)
	btn_quit.label_text = "WYJDŹ Z GRY"
	btn_quit.sub_tag = "EXIT"
	btn_quit.pressed.connect(func():
		get_tree().quit(0)
	)
	add_child(btn_quit)

	# Inline Controls & Tips Card (toggled by button)
	controls_panel = PanelContainer.new()
	controls_panel.visible = false
	controls_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	controls_panel.offset_left = -490.0
	controls_panel.offset_right = -36.0
	controls_panel.offset_top = -170.0
	controls_panel.offset_bottom = 175.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.042, 0.060, 0.92)
	sb.border_color = C_RED_NEON
	sb.set_border_width_all(2)
	sb.border_width_left = 5
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	controls_panel.add_theme_stylebox_override("panel", sb)
	add_child(controls_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	controls_panel.add_child(cv)

	var ct := Label.new()
	ct.text = "STEROWANIE // PODSTAWY WALKI"
	ct.add_theme_font_size_override("font_size", 16)
	ct.add_theme_color_override("font_color", C_RED_NEON)
	cv.add_child(ct)

	var lines: Array[String] = [
		"•  [WASD]  —  Ruch po Drodze Popielnej Katedry",
		"•  [LPM]  —  Szybkie 5-ciosowe Combo Sztyletami (doskok)",
		"•  [PPM]  —  3 Fale Pazurów (cooldown 2.5s)",
		"•  [SHIFT]  —  Szybki Dash z nietykalnością (i-frames)",
		"•  [CTRL]  —  Przetoczenie (Dodge Roll)",
		"•  [SPACJA]  —  Skok / Podwójny Skok",
		"•  [E]  —  FORMA DIABŁA przy 100% (+50% DMG & ogień)",
		"•  [F]  —  Egzekucja krytyczna (na ogłuszonym wrogu)",
		"•  [G]  —  Parowanie / Złota Kontra (Guard Counter)",
		"•  [TAB / ŚPM]  —  Namierzanie celu (Lock-On)",
		"•  [B]  —  Posąg / Sklep i Lista Ciosów ([H])",
		"•  [ESC]  —  Pauza, Ustawienia i Wyłączenie Wskazówek",
	]
	for ln in lines:
		var ll := Label.new()
		ll.text = ln
		ll.add_theme_font_size_override("font_size", 13)
		ll.add_theme_color_override("font_color", C_WHITE)
		cv.add_child(ll)

	# Bottom footer bar
	var foot_l := Label.new()
	foot_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot_l.offset_left = 28.0
	foot_l.offset_top = -30.0
	foot_l.offset_right = 680.0
	foot_l.offset_bottom = -6.0
	foot_l.text = "ENTER / SPACJA — START   •   GODOT 4.4 VULKAN FORWARD+"
	foot_l.add_theme_font_size_override("font_size", 12)
	foot_l.add_theme_color_override("font_color", Color("#E4E4EE"))
	add_child(foot_l)

	var foot_r := Label.new()
	foot_r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	foot_r.offset_left = -320.0
	foot_r.offset_top = -30.0
	foot_r.offset_right = -24.0
	foot_r.offset_bottom = -6.0
	foot_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot_r.text = "© ASHEN CATHEDRAL TAPE #05"
	foot_r.add_theme_font_size_override("font_size", 12)
	foot_r.add_theme_color_override("font_color", Color("#FF8A98"))
	add_child(foot_r)

	# Subtle VHS CRT scanline & chromatic overlay on top of title screen
	vhs_shader_rect = ColorRect.new()
	vhs_shader_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vhs_shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_shader_rect.z_index = 45
	if ResourceLoader.exists("res://assets/shaders/vhs_hud_overlay.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/vhs_hud_overlay.gdshader")
		sm.set_shader_parameter("scanline_strength", 0.042)
		sm.set_shader_parameter("aberration_amount", 0.00045)
		sm.set_shader_parameter("glitch_tear", 0.0)
		sm.set_shader_parameter("vignette_strength", 0.22)
		vhs_shader_rect.material = sm
	else:
		vhs_shader_rect.visible = false
	add_child(vhs_shader_rect)

func _get_play_label() -> String:
	var has_prog: bool = (PmcState.kills_total > 0 or PmcState.orbs > 0 or PmcState.boss_tier > 1)
	return "KONTYNUUJ WYPRAWĘ" if has_prog else "GRAJ — ROZPOCZNIJ WYPRAWĘ"

func refresh_labels() -> void:
	if btn_play != null:
		btn_play.label_text = _get_play_label()
		btn_play.queue_redraw()

func show_title() -> void:
	_fading_out = false
	modulate.a = 1.0
	visible = true
	controls_panel.visible = false
	refresh_labels()
	if btn_play != null:
		btn_play.grab_focus()

func dismiss_with_fade() -> void:
	if _fading_out or not visible:
		return
	_fading_out = true
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		visible = false
		_fading_out = false
		modulate.a = 1.0
	)

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if vhs_rec_lbl != null:
		var secs: int = int(_t) % 60
		var mins: int = (int(_t) / 60) % 60
		var hrs: int = (int(_t) / 3600)
		var dot: String = "●" if fmod(_t, 1.0) < 0.6 else "○"
		vhs_rec_lbl.text = "REC %s   %02d:%02d:%02d   PLAY ▶   SP   VHS-HQ" % [dot, hrs, mins, secs]

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _fading_out:
		return
	if event is InputEventKey:
		var ek := event as InputEventKey
		if ek.pressed and not ek.echo:
			if ek.keycode == KEY_ENTER or ek.keycode == KEY_KP_ENTER or ek.keycode == KEY_SPACE:
				get_viewport().set_input_as_handled()
				AudioManager.play_sfx("ui_confirm", 0.03)
				start_game_requested.emit()
			elif ek.keycode == KEY_ESCAPE and controls_panel.visible:
				get_viewport().set_input_as_handled()
				controls_panel.visible = false

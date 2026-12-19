class_name TouchControlsOverlay
extends Control

class VirtualJoystickControl extends Control:
	var output_vec: Vector2 = Vector2.ZERO
	var deadzone: float = 0.12
	var base_radius: float = 86.0
	var knob_radius: float = 34.0
	var _touch_idx: int = -1
	var _mouse_active: bool = false
	var _knob_offset: Vector2 = Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(210, 210)
		size = Vector2(210, 210)

	func reset_input() -> void:
		_touch_idx = -1
		_mouse_active = false
		_knob_offset = Vector2.ZERO
		output_vec = Vector2.ZERO
		queue_redraw()

	func _update_from_local(local_pos: Vector2) -> void:
		var center: Vector2 = size * 0.5
		var delta_v: Vector2 = local_pos - center
		var max_r: float = base_radius - 10.0
		var len_v: float = delta_v.length()
		if len_v > max_r:
			delta_v = delta_v * (max_r / len_v)
		_knob_offset = delta_v
		var norm: Vector2 = delta_v / maxf(1.0, max_r)
		if norm.length() < deadzone:
			output_vec = Vector2.ZERO
		else:
			output_vec = norm.normalized() * clampf((norm.length() - deadzone) / (1.0 - deadzone), 0.0, 1.0)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed and _touch_idx == -1:
				_touch_idx = st.index
				_update_from_local(st.position)
				accept_event()
			elif not st.pressed and st.index == _touch_idx:
				reset_input()
				accept_event()
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.index == _touch_idx:
				_update_from_local(sd.position)
				accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_mouse_active = true
					_update_from_local(mb.position)
					accept_event()
				elif _mouse_active:
					reset_input()
					accept_event()
		elif event is InputEventMouseMotion and _mouse_active:
			_update_from_local((event as InputEventMouseMotion).position)
			accept_event()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var active: bool = (_touch_idx != -1 or _mouse_active)
		draw_circle(c, base_radius + 4.0, Color(0.05, 0.03, 0.06, 0.34))
		draw_circle(c, base_radius, Color(0.07, 0.05, 0.09, 0.58))
		draw_arc(c, base_radius, 0.0, TAU, 48, Color("#E8B85C") if active else Color("#C89B4C"), 3.0 if active else 2.2, true)
		draw_arc(c, base_radius * 0.56, 0.0, TAU, 36, Color(0.82, 0.66, 0.36, 0.25), 1.4, true)

		# 4 cardinal gothic diamond ticks
		var tick_col: Color = Color(0.95, 0.78, 0.44, 0.78)
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var p0: Vector2 = c + dir * (base_radius - 18.0)
			var p1: Vector2 = c + dir * (base_radius - 6.0)
			draw_line(p0, p1, tick_col, 2.4, true)

		var kp: Vector2 = c + _knob_offset
		draw_circle(kp + Vector2(0, 3), knob_radius, Color(0.0, 0.0, 0.0, 0.42))
		draw_circle(kp, knob_radius, Color("#8A5828") if active else Color("#3A2B24"))
		draw_circle(kp, knob_radius - 5.0, Color("#E8B85C") if active else Color("#6E5636"))
		draw_arc(kp, knob_radius, 0.0, TAU, 32, Color("#FFE288") if active else Color("#C89B4C"), 2.4, true)

class TouchActionButton extends Panel:
	var action_cb: Callable
	var cd_fill: ColorRect
	var lbl: Label
	var base_bg: Color
	var base_border: Color
	var _touch_idx: int = -1
	var _pressed_style: bool = false

	func setup(txt: String, sz: Vector2, bg_col: Color, border_col: Color, radius: int, font_sz: int, cb: Callable) -> void:
		custom_minimum_size = sz
		size = sz
		base_bg = bg_col
		base_border = border_col
		action_cb = cb
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		_apply_style(bg_col, border_col, radius)

		cd_fill = ColorRect.new()
		cd_fill.color = Color(1.0, 0.38, 0.14, 0.50)
		cd_fill.anchor_top = 0.78
		cd_fill.anchor_bottom = 0.90
		cd_fill.anchor_left = 0.16
		cd_fill.anchor_right = 0.16
		cd_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cd_fill)

		lbl = Label.new()
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.text = txt
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", font_sz)
		lbl.add_theme_color_override("font_color", Color("#F8EFE0"))
		lbl.add_theme_color_override("font_outline_color", Color("#12080A"))
		lbl.add_theme_constant_override("outline_size", 4)
		add_child(lbl)

	func _apply_style(bg_col: Color, border_col: Color, radius: int) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg_col
		sb.border_color = border_col
		sb.set_border_width_all(3 if _pressed_style else 2)
		sb.set_corner_radius_all(radius)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = 4
		add_theme_stylebox_override("panel", sb)

	func _set_pressed_visual(on: bool) -> void:
		_pressed_style = on
		var r: int = int(round(minf(size.x, size.y) * 0.5))
		_apply_style(base_bg.lightened(0.24) if on else base_bg, base_border.lightened(0.22) if on else base_border, r)
		scale = Vector2(0.93, 0.93) if on else Vector2.ONE
		pivot_offset = size * 0.5

	func _fire() -> void:
		if action_cb.is_valid():
			action_cb.call()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed and _touch_idx == -1:
				_touch_idx = st.index
				_set_pressed_visual(true)
				_fire()
				accept_event()
			elif not st.pressed and st.index == _touch_idx:
				_touch_idx = -1
				_set_pressed_visual(false)
				accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_set_pressed_visual(true)
					_fire()
					accept_event()
				else:
					_set_pressed_visual(false)
					accept_event()

var player_ref: DmcPlayer3D
var hud_ref: Control
var joystick: VirtualJoystickControl
var cam_drag_zone: Control
var right_pad: Control
var skill_bar: HBoxContainer

var btn_attack: TouchActionButton
var btn_claw: TouchActionButton
var btn_dt: TouchActionButton
var btn_dodge: TouchActionButton
var btn_jump: TouchActionButton
var btn_parry: TouchActionButton
var btn_context: TouchActionButton

var _skill_buttons: Dictionary = {}
var _cli_force_touch: bool = false
var _ui_blocked: bool = false
var _cam_touch_idx: int = -1
var _ui_t: float = 0.0

func _ready() -> void:
	name = "TouchControlsOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25

	# Full-screen camera drag background sitting behind pads
	cam_drag_zone = Control.new()
	cam_drag_zone.name = "TouchCameraDragZone"
	cam_drag_zone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cam_drag_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	cam_drag_zone.gui_input.connect(_on_cam_drag_input)
	add_child(cam_drag_zone)

	# Left virtual analog joystick
	joystick = VirtualJoystickControl.new()
	joystick.name = "VirtualJoystick"
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 34
	joystick.offset_right = 244
	joystick.offset_top = -244
	joystick.offset_bottom = -34
	add_child(joystick)

	# Dynamic purchased skills strip right above right combat pad
	skill_bar = HBoxContainer.new()
	skill_bar.name = "PurchasedSkillsStrip"
	skill_bar.alignment = BoxContainer.ALIGNMENT_END
	skill_bar.add_theme_constant_override("separation", 8)
	skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skill_bar.offset_left = -460
	skill_bar.offset_right = -24
	skill_bar.offset_top = -402
	skill_bar.offset_bottom = -336
	add_child(skill_bar)

	# Right combat action pad
	right_pad = Control.new()
	right_pad.name = "TouchActionPad"
	right_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	right_pad.offset_left = -424
	right_pad.offset_right = -24
	right_pad.offset_top = -340
	right_pad.offset_bottom = -20
	add_child(right_pad)

	btn_attack = _make_touch_btn("BtnAttack", "ATAK", Vector2(104, 104), Vector2(276, 198), Color(0.29, 0.08, 0.10, 0.84), Color("#F0B84C"), 18, func():
		if player_ref != null: player_ref.action_touch_attack()
	)
	btn_claw = _make_touch_btn("BtnClaw", "PAZURY\n2.5s", Vector2(86, 86), Vector2(158, 148), Color(0.24, 0.09, 0.08, 0.84), Color("#FF7834"), 13, func():
		if player_ref != null: player_ref.action_touch_claw()
	)
	btn_dt = _make_touch_btn("BtnDevilTrigger", "DIABEŁ", Vector2(86, 86), Vector2(284, 96), Color(0.15, 0.07, 0.22, 0.86), Color("#C468FF"), 13, func():
		if player_ref != null: player_ref.trigger_dt_toggle()
	)
	btn_dodge = _make_touch_btn("BtnDodge", "UNIK", Vector2(76, 76), Vector2(174, 244), Color(0.08, 0.15, 0.19, 0.84), Color("#64C8E8"), 13, func():
		if player_ref != null: player_ref.action_touch_dodge()
	)
	btn_jump = _make_touch_btn("BtnJump", "SKOK", Vector2(72, 72), Vector2(316, 10), Color(0.09, 0.13, 0.17, 0.84), Color("#8AB8E4"), 13, func():
		if player_ref != null: player_ref.action_jump()
	)
	btn_parry = _make_touch_btn("BtnParry", "PARUJ", Vector2(68, 68), Vector2(198, 56), Color(0.16, 0.12, 0.08, 0.84), Color("#E0B458"), 12, func():
		if player_ref != null: player_ref.action_royal_parry()
	)

	# Context Interact / Riposte pill
	btn_context = TouchActionButton.new()
	btn_context.name = "BtnContext"
	btn_context.setup("[E] INTERAKCJA", Vector2(210, 52), Color(0.16, 0.09, 0.04, 0.90), Color("#FFE26A"), 14, 14, func():
		if player_ref != null: player_ref.action_touch_interact_or_dt()
	)
	btn_context.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	btn_context.offset_left = -105
	btn_context.offset_right = 105
	btn_context.offset_top = -148
	btn_context.offset_bottom = -96
	btn_context.visible = false
	add_child(btn_context)

	PmcState.state_changed.connect(_rebuild_purchased_skills)
	_rebuild_purchased_skills()
	visible = false

func _make_touch_btn(node_name: String, txt: String, sz: Vector2, pos: Vector2, bg_col: Color, border_col: Color, font_sz: int, cb: Callable) -> TouchActionButton:
	var b := TouchActionButton.new()
	b.name = node_name
	b.position = pos
	b.setup(txt, sz, bg_col, border_col, int(round(minf(sz.x, sz.y) * 0.5)), font_sz, cb)
	right_pad.add_child(b)
	return b

func bind_refs(pl: DmcPlayer3D, hud_node: Control, force_cli_touch: bool = false) -> void:
	player_ref = pl
	hud_ref = hud_node
	_cli_force_touch = force_cli_touch
	_rebuild_purchased_skills()
	refresh_visibility()

func should_show() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available() or PmcState.touch_ui_debug or _cli_force_touch

func set_debug_enabled(on: bool) -> void:
	PmcState.touch_ui_debug = on
	refresh_visibility()

func set_ui_blocked(blocked: bool) -> void:
	_ui_blocked = blocked
	if blocked and joystick != null:
		joystick.reset_input()
	refresh_visibility()

func refresh_visibility() -> void:
	var want: bool = should_show()
	visible = want and not _ui_blocked
	if player_ref != null:
		player_ref.touch_ui_active = want
		if not visible:
			player_ref.touch_move_vec = Vector2.ZERO
	if hud_ref != null and "bottom_dock" in hud_ref and hud_ref.bottom_dock != null:
		hud_ref.bottom_dock.visible = not want
	if not visible and joystick != null:
		joystick.reset_input()

func _rebuild_purchased_skills() -> void:
	if skill_bar == null:
		return
	for c in skill_bar.get_children():
		c.queue_free()
	_skill_buttons.clear()
	for sid in PmcData.SHOP_SKILL_ORDER:
		if not PmcState.is_skill_unlocked(sid):
			continue
		var sk: Dictionary = PmcData.SKILLS[sid]
		var short_name: String = String(sk["name"]).split(" ")[0].left(8)
		var b := TouchActionButton.new()
		b.name = "SkillBtn_" + sid
		var key_cap: String = String(sk["key"])
		var sid_cap: String = sid
		b.setup("[%s]\n%s" % [key_cap, short_name], Vector2(82, 62), Color(0.14, 0.08, 0.22, 0.86), Color("#B87CFF"), 12, 11, func():
			if player_ref != null: player_ref.action_skill(sid_cap)
		)
		skill_bar.add_child(b)
		_skill_buttons[sid] = b

func get_visible_skill_buttons() -> Array[Control]:
	var out: Array[Control] = []
	for sid in _skill_buttons.keys():
		var ctrl: Control = _skill_buttons[sid] as Control
		if is_instance_valid(ctrl):
			out.append(ctrl)
	return out

func _on_cam_drag_input(event: InputEvent) -> void:
	if not visible or player_ref == null:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _cam_touch_idx == -1:
			_cam_touch_idx = st.index
		elif not st.pressed and st.index == _cam_touch_idx:
			_cam_touch_idx = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _cam_touch_idx:
			player_ref.apply_touch_camera_drag(sd.relative)

func _process(delta: float) -> void:
	if not visible or player_ref == null:
		return
	_ui_t += delta
	if joystick != null:
		player_ref.touch_move_vec = joystick.output_vec

	# Update Pazury (PPM / 2.5s CD)
	var claw_cd: float = float(PmcState.skill_cooldowns.get("claw_waves", 0.0))
	if btn_claw != null:
		btn_claw.cd_fill.anchor_right = lerpf(0.16, 0.84, clampf(claw_cd / 2.5, 0.0, 1.0))
		btn_claw.lbl.text = ("PAZURY\n%.1fs" % claw_cd) if claw_cd > 0.05 else "PAZURY\nGOTOWE"
		btn_claw.modulate = Color(0.90, 0.82, 0.80, 0.94) if claw_cd > 0.05 else Color.WHITE

	# Update Kupsztal Trigger (E)
	var dt_ratio: float = clampf(PmcState.dt_gauge / maxf(1.0, PmcState.max_dt), 0.0, 1.0)
	var dt_ready: bool = (dt_ratio >= 0.999 and not PmcState.dt_active)
	if btn_dt != null:
		if PmcState.dt_active:
			btn_dt.lbl.text = "AKTYWNY\n%d%%" % int(round(dt_ratio * 100.0))
			btn_dt.base_bg = Color(0.46, 0.12, 0.06, 0.92)
			btn_dt.base_border = Color("#FF6A14")
			btn_dt.scale = Vector2.ONE * (1.03 + sin(_ui_t * 10.0) * 0.04)
		elif dt_ready:
			btn_dt.lbl.text = "DIABEŁ!\n[E]"
			btn_dt.base_bg = Color(0.42, 0.22, 0.04, 0.94)
			btn_dt.base_border = Color("#FFE26A")
			btn_dt.scale = Vector2.ONE * (1.02 + sin(_ui_t * 8.0) * 0.07)
		else:
			btn_dt.lbl.text = "DIABEŁ\n%d%%" % int(round(dt_ratio * 100.0))
			btn_dt.base_bg = Color(0.15, 0.07, 0.22, 0.86)
			btn_dt.base_border = Color("#C468FF")
			btn_dt.scale = Vector2.ONE
		btn_dt.pivot_offset = btn_dt.size * 0.5
		btn_dt._apply_style(btn_dt.base_bg, btn_dt.base_border, 43)

	# Update purchased skill cooldowns
	for sid in _skill_buttons.keys():
		var sb_ctrl: TouchActionButton = _skill_buttons[sid] as TouchActionButton
		if not is_instance_valid(sb_ctrl):
			continue
		var sk: Dictionary = PmcData.SKILLS[sid]
		var cd: float = float(PmcState.skill_cooldowns.get(sid, 0.0))
		var base_cd: float = maxf(0.1, float(sk["cd"]))
		sb_ctrl.cd_fill.anchor_right = lerpf(0.16, 0.84, clampf(cd / base_cd, 0.0, 1.0))
		var short_name: String = String(sk["name"]).split(" ")[0].left(8)
		sb_ctrl.lbl.text = ("[%s]\n%.1fs" % [String(sk["key"]), cd]) if cd > 0.05 else ("[%s]\n%s" % [String(sk["key"]), short_name])

	# Context button for Hub NPCs/Portal, Divinity Statue, or Critical Riposte
	if btn_context != null:
		if PmcState.in_hub:
			var hi: Dictionary = player_ref.get_hub_interactable()
			btn_context.visible = not hi.is_empty()
			if btn_context.visible:
				btn_context.lbl.text = "[E] " + String(hi["label"]).left(20)
		else:
			var rip := player_ref.get_riposte_target()
			if rip != null:
				btn_context.visible = true
				btn_context.lbl.text = "[F] EGZEKUCJA!"
			elif player_ref.is_near_statue():
				btn_context.visible = true
				btn_context.lbl.text = "[E] POSĄG BOSKOŚCI"
			else:
				btn_context.visible = false

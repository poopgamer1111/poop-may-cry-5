extends Control

const DmcHudScript := preload("res://scripts/ui/DmcHud.gd")
const DivinityModalScript := preload("res://scripts/ui/DivinityModal.gd")
const HubShopModalScript := preload("res://scripts/ui/HubShopModal.gd")
const TouchControlsOverlayScript := preload("res://scripts/ui/TouchControlsOverlay.gd")
const TitleScreenOverlayScript := preload("res://scripts/ui/TitleScreenOverlay.gd")

var arena: GothicWorldBuilder
var hub: SanctuaryHubBuilder
var player: DmcPlayer3D
var wave_dir: WaveDirector
var hud: Control
var touch_controls: TouchControlsOverlay
var title_screen: TitleScreenOverlay
var divinity_modal: ColorRect
var hub_shop: ColorRect
var pause_modal: ColorRect

var _is_smoke_test: bool = false
var _smoke_frames: int = 0
var _smoke_hb_fsm: CombatStateMachine = null
var _smoke_hb_box: Hitbox3D = null
var _smoke_hb_shape: CollisionShape3D = null
var _smoke_hb_atk: AttackData = null
var _smoke_hb_targets: Array[Node3D] = []
var _capture_dir: String = ""
var _capture_etap1_dir: String = ""
var _capture_final_dir: String = ""
var _capture_ds3_dir: String = ""
var _capture_touch_dir: String = ""
var _capture_hud_dir: String = ""
var _capture_title_dir: String = ""
var _capture_update_dir: String = ""
var _capture_frames: int = 0
var _smoke_dash_start: Vector3 = Vector3.ZERO
var _smoke_dash_max_spd: float = 0.0
var _smoke_dash_done: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = _build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	_is_smoke_test = "--smoke-test" in args
	for a in args:
		var s: String = String(a)
		if s.begins_with("--capture-shot="):
			_capture_dir = s.substr("--capture-shot=".length())
		elif s.begins_with("--capture-etap1="):
			_capture_etap1_dir = s.substr("--capture-etap1=".length())
		elif s.begins_with("--capture-final="):
			_capture_final_dir = s.substr("--capture-final=".length())
		elif s.begins_with("--capture-ds3="):
			_capture_ds3_dir = s.substr("--capture-ds3=".length())
		elif s.begins_with("--capture-touch="):
			_capture_touch_dir = s.substr("--capture-touch=".length())
		elif s.begins_with("--capture-hud="):
			_capture_hud_dir = s.substr("--capture-hud=".length())
		elif s.begins_with("--capture-title="):
			_capture_title_dir = s.substr("--capture-title=".length())
		elif s.begins_with("--capture-update="):
			_capture_update_dir = s.substr("--capture-update=".length())

	arena = GothicWorldBuilder.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	arena.build_world()
	add_child(arena)

	hub = SanctuaryHubBuilder.new()
	hub.process_mode = Node.PROCESS_MODE_DISABLED
	hub.visible = false
	hub.build_hub(arena.mats)
	add_child(hub)

	player = DmcPlayer3D.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.setup(arena.mats)
	arena.add_child(player)

	wave_dir = WaveDirector.new()
	wave_dir.process_mode = Node.PROCESS_MODE_PAUSABLE
	wave_dir.setup(arena)
	add_child(wave_dir)

	hud = Control.new()
	hud.set_script(DmcHudScript)
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(hud)
	hud.call("bind_refs", player, wave_dir)

	touch_controls = TouchControlsOverlayScript.new()
	touch_controls.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(touch_controls)
	touch_controls.bind_refs(player, hud, "--touch-ui" in args)

	divinity_modal = ColorRect.new()
	divinity_modal.set_script(DivinityModalScript)
	divinity_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(divinity_modal)

	hub_shop = ColorRect.new()
	hub_shop.set_script(HubShopModalScript)
	hub_shop.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hub_shop)

	_build_pause_modal()

	title_screen = TitleScreenOverlayScript.new()
	title_screen.visible = false
	add_child(title_screen)
	title_screen.start_game_requested.connect(_on_title_start_game)
	title_screen.enter_hub_requested.connect(_on_title_enter_hub)

	player.open_divinity_requested.connect(func():
		if PmcState.in_hub: _open_hub_shop(0)
		else: _open_divinity(0)
	)
	player.interact_hub_requested.connect(_on_hub_interact)
	wave_dir.wave_cleared.connect(player.trigger_victory_flourish)
	wave_dir.boss_defeated.connect(_on_boss_defeated)
	PmcState.player_died.connect(_on_player_died)
	hud.connect("open_divinity_requested", func(t: int):
		if PmcState.in_hub: _open_hub_shop(0)
		else: _open_divinity(t)
	)
	hud.connect("open_pause_requested", _toggle_pause)
	divinity_modal.connect("modal_closed", _on_modal_closed)
	divinity_modal.connect("jump_to_wave_requested", func(w: int):
		if PmcState.in_hub: _switch_location(false)
		wave_dir.start_wave(w)
	)
	hub_shop.connect("modal_closed", _on_modal_closed)
	hub_shop.connect("enter_arena_requested", enter_arena)

	if _is_smoke_test or _capture_dir != "" or _capture_etap1_dir != "" or _capture_final_dir != "" or _capture_ds3_dir != "" or _capture_touch_dir != "" or _capture_hud_dir != "" or _capture_title_dir != "" or _capture_update_dir != "":
		wave_dir.start_wave(PmcState.wave)
	else:
		enter_arena()
		_show_title_screen()

func _build_theme() -> Theme:
	return GothicUiTheme.build_theme()

func _build_pause_modal() -> void:
	pause_modal = ColorRect.new()
	pause_modal.visible = false
	pause_modal.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	pause_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_modal.color = Color(0.03, 0.02, 0.03, 0.82)
	add_child(pause_modal)

	var c := CenterContainer.new(); pause_modal.add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pc := PanelContainer.new(); pc.custom_minimum_size = Vector2(460, 520); pc.add_theme_stylebox_override("panel", GothicUiTheme.panel_dark(20, 16)); c.add_child(pc)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 8); pc.add_child(vb)

	var tl := Label.new(); tl.text = "PAUZA — POOP MAY CRY 5"; tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 22); tl.add_theme_color_override("font_color", Color("#FFD046")); vb.add_child(tl)
	vb.add_child(GothicUiTheme.make_divider(12))

	var res := Button.new(); res.text = "Wznów walkę"; res.custom_minimum_size = Vector2(0, 40); res.pressed.connect(_toggle_pause); vb.add_child(res)
	var mov := Button.new(); mov.text = "Lista Ciosów / Wybór Bossów"; mov.custom_minimum_size = Vector2(0, 38)
	mov.pressed.connect(func(): _toggle_pause(); _open_divinity(1)); vb.add_child(mov)

	var s_l := Label.new(); s_l.text = "Głośność Efektów (SFX)"; vb.add_child(s_l)
	var s_s := HSlider.new(); s_s.min_value = 0.0; s_s.max_value = 1.0; s_s.step = 0.05; s_s.value = AudioManager.sfx_volume
	s_s.value_changed.connect(func(v): AudioManager.set_sfx_volume(v)); vb.add_child(s_s)

	var m_l := Label.new(); m_l.text = "Głośność Muzyki"; vb.add_child(m_l)
	var m_s := HSlider.new(); m_s.min_value = 0.0; m_s.max_value = 1.0; m_s.step = 0.05; m_s.value = AudioManager.music_volume
	m_s.value_changed.connect(func(v): AudioManager.set_music_volume(v)); vb.add_child(m_s)

	var sens_l := Label.new(); sens_l.text = "Czułość Myszy: %.2fx" % PmcState.mouse_sens; vb.add_child(sens_l)
	var sens_s := HSlider.new(); sens_s.min_value = 0.25; sens_s.max_value = 2.50; sens_s.step = 0.05; sens_s.value = PmcState.mouse_sens
	sens_s.value_changed.connect(func(v): PmcState.mouse_sens = float(v); sens_l.text = "Czułość Myszy: %.2fx" % float(v)); vb.add_child(sens_s)

	var fov_l := Label.new(); fov_l.text = "Pole Widzenia (FOV): %d°" % int(PmcState.camera_fov); vb.add_child(fov_l)
	var fov_s := HSlider.new(); fov_s.min_value = 50.0; fov_s.max_value = 80.0; fov_s.step = 2.0; fov_s.value = PmcState.camera_fov
	fov_s.value_changed.connect(func(v): PmcState.camera_fov = float(v); fov_l.text = "Pole Widzenia (FOV): %d°" % int(v)); vb.add_child(fov_s)

	var af_btn := CheckButton.new(); af_btn.text = "Auto-śledzenie kamery za ruchem"
	af_btn.button_pressed = PmcState.cam_auto_follow
	af_btn.toggled.connect(func(on): PmcState.cam_auto_follow = on); vb.add_child(af_btn)

	var touch_btn := CheckButton.new(); touch_btn.text = "Sterowanie dotykowe (Android / Debug F9)"
	touch_btn.button_pressed = PmcState.touch_ui_debug
	touch_btn.toggled.connect(func(on):
		if touch_controls != null: touch_controls.set_debug_enabled(on)
	); vb.add_child(touch_btn)

	var tips_btn := CheckButton.new(); tips_btn.text = "Wskazówki w trakcie gry (Podpowiedzi)"
	tips_btn.button_pressed = PmcState.tips_enabled
	tips_btn.toggled.connect(func(on):
		PmcState.tips_enabled = on
		if not on and hud != null and hud.get("tip_root") != null:
			hud.set("_tip_visible_t", 0.0)
			(hud.get("tip_root") as Control).visible = false
	); vb.add_child(tips_btn)

	var rst := Button.new(); rst.text = "Resetuj postęp (Arena 0/35)"; rst.custom_minimum_size = Vector2(0, 38)
	rst.pressed.connect(func():
		PmcState.reset_all(); _toggle_pause(); enter_arena()
	); vb.add_child(rst)

func _switch_location(to_hub: bool) -> void:
	if player.get_parent() != null:
		player.get_parent().remove_child(player)
	if to_hub:
		arena.visible = false
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		if arena.nav_region != null: arena.nav_region.enabled = false
		hub.visible = true
		hub.process_mode = Node.PROCESS_MODE_PAUSABLE
		hub.add_child(player)
		PmcState.in_hub = true
	else:
		hub.visible = false
		hub.process_mode = Node.PROCESS_MODE_DISABLED
		arena.visible = true
		arena.process_mode = Node.PROCESS_MODE_PAUSABLE
		if arena.nav_region != null: arena.nav_region.enabled = true
		arena.add_child(player)
		PmcState.in_hub = false

func enter_hub(reason: String = "SANKTUARIUM KUPSZTALA") -> void:
	for c in get_tree().get_nodes_in_group("coins"):
		if is_instance_valid(c) and c.has_method("force_collect"):
			c.call("force_collect")
	wave_dir._clear_enemies()
	player.locked_enemy = null
	player.active_move = ""
	player.is_dodging = false
	divinity_modal.visible = false
	hub_shop.visible = false
	_switch_location(true)
	PmcState.boss_active_now = false
	PmcState.style_points = 0.0
	PmcState.combo_hits = 0
	PmcState._update_style_rank()
	PmcState.emit_signal("style_changed", 0, 0.0, 0)
	if hud != null:
		hud.call("clear_callouts")
	PmcState.recalc_stats(true)
	PmcState.emit_signal("progress_changed", PmcState.kills_for_boss, PmcState.KILLS_TO_BOSS, false)
	player.position = Vector3(0.0, 0.0, 6.5)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.cam_yaw = 0.0
	player.cam_pitch = -0.14
	AudioManager.play_bgm("hub")
	PmcState.emit_signal("toast_requested", reason)
	PmcState.emit_signal("state_changed")
	PmcState.save_to_disk()

func enter_arena() -> void:
	hub_shop.visible = false
	divinity_modal.visible = false
	player.ui_blocking = false
	_switch_location(false)
	PmcState.recalc_stats(true)
	player.position = arena.PLAYER_SPAWN_POS
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.cam_yaw = 0.0
	player.cam_pitch = -0.14
	AudioManager.play_bgm("combat")
	wave_dir.start_expedition_map()

func _on_hub_interact(target_id: String) -> void:
	match target_id:
		"npc_eq": _open_hub_shop(0)
		"npc_forge": _open_hub_shop(1)
		"npc_skills": _open_hub_shop(2)
		"arena_portal": enter_arena()

func _on_boss_defeated(_boss_kind: String, reward: int) -> void:
	if _is_smoke_test or _capture_dir != "" or _capture_etap1_dir != "" or _capture_final_dir != "" or _capture_ds3_dir != "":
		return
	PmcState.emit_signal("toast_requested", "BOSS POKONANY (+%d Monet)! Przenoszenie do Sanktuarium..." % reward)
	get_tree().create_timer(2.6).timeout.connect(func():
		if is_instance_valid(self) and not PmcState.in_hub:
			enter_hub("WITAMY W SANKTUARIUM! Wydaj zdobyte monety i ulepsz EQ!")
	)

func _on_player_died() -> void:
	if _is_smoke_test or _capture_dir != "" or _capture_etap1_dir != "" or _capture_final_dir != "" or _capture_ds3_dir != "":
		return
	enter_hub("POLEGŁEŚ! Odrodzenie w Sanktuarium — ulepsz EQ i wróć przez Portal!")

func _open_hub_shop(tab_i: int) -> void:
	player.ui_blocking = true
	if touch_controls != null: touch_controls.set_ui_blocked(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hub_shop.call("open_tab", tab_i)

func _open_divinity(tab_i: int) -> void:
	player.ui_blocking = true
	if touch_controls != null: touch_controls.set_ui_blocked(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	divinity_modal.call("open_tab", tab_i)

func _on_modal_closed() -> void:
	player.ui_blocking = false
	if touch_controls != null: touch_controls.set_ui_blocked(false)

func _toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	pause_modal.visible = get_tree().paused
	player.ui_blocking = get_tree().paused
	if touch_controls != null: touch_controls.set_ui_blocked(get_tree().paused)
	if get_tree().paused:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		PmcState.save_to_disk()

func _show_title_screen() -> void:
	if title_screen == null:
		return
	hud.visible = false
	player.ui_blocking = true
	if touch_controls != null: touch_controls.set_ui_blocked(true)
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	title_screen.show_title()

func _on_title_start_game() -> void:
	get_tree().paused = false
	hud.visible = true
	player.ui_blocking = false
	if touch_controls != null: touch_controls.set_ui_blocked(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if title_screen != null:
		title_screen.dismiss_with_fade()
	PmcState.emit_signal("toast_requested", "DROGA POPIELNEJ KATEDRY — LPM: Combo 5x | SHIFT: Dash | PPM: 3 Pazury | E: Diabeł!")
	if hud != null and PmcState.tips_enabled:
		hud.set("_tip_next_cd", 2.8)

func _on_title_enter_hub() -> void:
	get_tree().paused = false
	hud.visible = true
	if title_screen != null:
		title_screen.dismiss_with_fade()
	enter_hub("SANKTUARIUM KUPSZTALA — Ulepsz EQ i ruszaj na wyprawę!")
	player.ui_blocking = false
	if touch_controls != null: touch_controls.set_ui_blocked(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if title_screen != null and title_screen.visible:
		return
	if event is InputEventKey:
		var ek := event as InputEventKey
		if ek.pressed and not ek.echo:
			match ek.keycode:
				KEY_ESCAPE:
					if hub_shop.visible: hub_shop.call("close_modal")
					elif divinity_modal.visible: divinity_modal.call("close_modal")
					else: _toggle_pause()
				KEY_B:
					if not get_tree().paused:
						if PmcState.in_hub: _open_hub_shop(0)
						else: _open_divinity(0)
				KEY_TAB:
					if not get_tree().paused and PmcState.in_hub:
						_open_hub_shop(0)
				KEY_H:
					if not get_tree().paused: _open_divinity(1)
				KEY_F9:
					if touch_controls != null:
						var next_t: bool = not PmcState.touch_ui_debug
						touch_controls.set_debug_enabled(next_t)
						PmcState.emit_signal("toast_requested", "Sterowanie dotykowe: " + ("WŁĄCZONE" if next_t else "WYŁĄCZONE"))
				KEY_F11:
					var w := get_window()
					w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _process(_delta: float) -> void:
	if _is_smoke_test:
		_run_smoke()
	elif _capture_update_dir != "":
		_run_capture_update()
	elif _capture_title_dir != "":
		_run_capture_title()
	elif _capture_hud_dir != "":
		_run_capture_hud()
	elif _capture_touch_dir != "":
		_run_capture_touch()
	elif _capture_ds3_dir != "":
		_run_capture_ds3()
	elif _capture_final_dir != "":
		_run_capture_final()
	elif _capture_etap1_dir != "":
		_run_capture_etap1()
	elif _capture_dir != "":
		_run_capture()

func _run_capture_update() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		# Shot 1: Dense halved-size horde in Camp 1 performing continuous 1.0s windup swing!
		wave_dir.start_expedition_map()
		PmcState.orbs = 300
		PmcState.unlocked_skills = ["claw_waves", "phantom_stinger", "crimson_vortex"]
		PmcState.emit_signal("state_changed")
		var c1_count: int = 0
		for en in wave_dir.active_enemies:
			if en.camp_id == 1:
				en.is_aggroed = true
				if c1_count < 4:
					en.position = Vector3(float(c1_count - 1.5) * 2.2, 0.0, 74.0)
					en.rotation.y = PI
					en.attack_kind = "punch" if c1_count % 2 == 0 else "slam"
					en._windup(1.0, 2.5, true)
					en.state_timer = 0.34
				c1_count += 1
		player.position = Vector3(0.0, 0.0, 81.5)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.18
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
	elif _capture_frames == 12:
		get_viewport().get_texture().get_image().save_png(_capture_update_dir.path_join("upd_1_dense_small_horde_swing.png"))
		# Shot 2: [Q] Tornado Air-Juggle suspending dense small toilets in mid-air!
		player.position = Vector3(0.0, 0.0, 76.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.14; player.cam_pitch = -0.12
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.65, 0.0)
		SlashVfx3D.spawn_tornado_vortex(arena, Vector3(0.0, 0.0, 72.5), 5.2, 1.75)
		var lifted: int = 0
		for en in wave_dir.active_enemies:
			if en.camp_id == 1 and lifted < 6:
				var ang: float = float(lifted) * (TAU / 6.0)
				en.position = Vector3(cos(ang) * 2.4, 2.25 + float(lifted % 2) * 0.45, 72.5 + sin(ang) * 2.4)
				en.suspend_in_air(4.0, 1.75)
				lifted += 1
		PmcState.push_callout("TORNADO! WYSKOCZ I BIJ W POWIETRZU!", Color("#FF9E38"))
	elif _capture_frames == 19:
		get_viewport().get_texture().get_image().save_png(_capture_update_dir.path_join("upd_2_tornado_air_juggle.png"))
		# Shot 3: [R] Summoned Magic Bow fully drawn (aiming from hero's side)!
		player.position = Vector3(0.0, 0.0, 82.0)
		player.rotation.y = 0.0; player.cam_yaw = -0.82; player.cam_pitch = -0.10
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.48, 0.0)
		player.skill_anim_name = "crimson_vortex"
		player.skill_anim_dur = 1.50
		player.skill_anim_timer = 0.56
		player.pending_skill_id = ""
		HeroAnimator.apply_pose(player.rig, "crimson_vortex", 0.62, 1.0, 0.0, 0.05, "dual", 0.0, 0.0)
		SculptedMeshes.update_magic_bow_visual(player.rig, true, 0.62)
	elif _capture_frames == 25:
		get_viewport().get_texture().get_image().save_png(_capture_update_dir.path_join("upd_3_magic_bow_draw.png"))
		# Shot 4: Magic Bow Arrow Detonation AoE explosion!
		player.skill_anim_timer = 0.0
		SculptedMeshes.update_magic_bow_visual(player.rig, false, 0.0)
		player.cam_yaw = 0.0; player.cam_pitch = -0.18
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		SlashVfx3D.spawn_magic_arrow_explosion(arena, Vector3(0.0, 1.2, 72.5), 7.2)
	elif _capture_frames == 30:
		get_viewport().get_texture().get_image().save_png(_capture_update_dir.path_join("upd_4_magic_arrow_explosion.png"))
		print("UPD_SHOTS_SAVED")
		get_tree().quit(0)

func _run_capture_ds3() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		# Shot 1: Expanded DS3 Gothic Road & Camp 1 (barricades, tents, campfire, scouts, skyline)
		wave_dir.start_expedition_map()
		PmcState.orbs = 120
		player.position = Vector3(0.0, 0.0, 88.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.14
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
	elif _capture_frames == 14:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_1_road_camp1.png"))
		# Shot 2: Widened Ash Bridge & Camp 3 Barricade Blockade looking north toward Camp 4 & Cathedral
		player.position = Vector3(0.0, 0.0, 21.0)
		player.cam_yaw = 0.0; player.cam_pitch = -0.15
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
	elif _capture_frames == 24:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_2_bridge_and_camp2.png"))
		# Shot 3: Camp 4 Graveyard (soul-fire campfires, tombs, mosaic dais) + weighty finisher
		var en_c: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		en_c.position = Vector3(0.0, 0.0, -25.5)
		player.position = Vector3(0.0, 0.0, -22.5)
		player.rotation.y = 0.0; player.locked_enemy = en_c
		player.cam_yaw = -0.26; player.cam_pitch = -0.18
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		player.active_move = "combo_10"; player.move_total_dur = 0.62; player.move_timer = 0.30
		player.combo_idx = 10; player._arc_pending = false
		HeroAnimator.apply_pose(player.rig, "dual_5", 0.72, 1.0, 0.6, 0.05, "dual", 0.0, 0.0)
		player._spawn_move_slash_arc("dual_5", true)
	elif _capture_frames == 28:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_3_combo10_weighty_slash.png"))
		# Shot 4: Camp 4 PPM 3 Claw Waves + 100% Burning Overhead Trigger Bar + PPM 2.5s Cooldown Bar!
		player.active_move = ""; player.position = Vector3(0.0, 0.0, -21.0)
		player.rotation.y = 0.0; player.cam_yaw = -0.10; player.cam_pitch = -0.16
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		PmcState.dt_active = false; PmcState.dt_gauge = PmcState.max_dt
		PmcState.skill_cooldowns["claw_waves"] = 1.9
		player._release_skill_effect("claw_waves")
	elif _capture_frames == 34:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_4_q_claw_waves_aligned.png"))
		# Shot 5: Camp 5 Garrison (stone bunkers, forge fires, siege crates) + Active Devil Form ([E])!
		var flank: DmcToiletEnemy3D = wave_dir.active_enemies[26]
		flank.position = Vector3(-1.2, 0.0, -67.5)
		flank.is_aggroed = true
		player.position = Vector3(0.4, 0.0, -64.0); player.locked_enemy = flank
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		player.cam_yaw = 0.14; player.cam_pitch = -0.15
		PmcState.dt_gauge = PmcState.max_dt; PmcState.dt_active = false
		player.trigger_dt_toggle()
		player.dt_transform_timer = 0.0
		var parent3d := arena as Node3D
		SlashVfx3D.spawn_slash_arc(parent3d, player.global_position + Vector3(0, 1.15, 0), player.rotation.y, Vector3(0, 0, 26), 3.4, 180.0, true, 0.25, Color("#FFE474"), Color("#FF2A04"))
		player.juice_controller.spawn_devil_fire_burst(parent3d, player.global_position + Vector3(0, 1.2, -1.5), Vector3.FORWARD, true)
	elif _capture_frames == 40:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_5_enemy_1s_windup_interrupt.png"))
		PmcState.dt_active = false; PmcState.emit_signal("dt_changed", false)
		# Shot 6: Expanded Boss Cathedral Arena with Rose Window God-Ray & Gothic Boss Bar!
		arena.set_fog_gate_open(true)
		var b_en: DmcToiletEnemy3D = wave_dir.active_enemies[wave_dir.active_enemies.size() - 1]
		b_en.is_aggroed = true
		player.position = Vector3(0.0, 0.0, -148.0); player.locked_enemy = b_en
		player.cam_yaw = 0.0; player.cam_pitch = -0.16
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
	elif _capture_frames == 50:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_6_boss_cathedral_fog_gate.png"))
		# Shot 7: Redesigned DS3 Gothic Sanctuary Lobby & Sculpted .glb NPCs!
		PmcState.orbs = 350
		enter_hub("SANKTUARIUM POPIOŁÓW")
		player.position = Vector3(0.0, 0.0, 7.6)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.15
	elif _capture_frames == 62:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_7_gothic_lobby_npcs.png"))
		# Shot 8: Ornate 9-slice Gothic Shop UI!
		_open_hub_shop(2)
	elif _capture_frames == 72:
		get_viewport().get_texture().get_image().save_png(_capture_ds3_dir.path_join("ds3_8_gothic_ui_shop.png"))
		print("DS3_8SHOTS_SAVED")
		get_tree().quit(0)

func _run_capture_touch() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		wave_dir.start_expedition_map()
		PmcState.orbs = 600
		PmcState.buy_skill("phantom_stinger")
		PmcState.buy_skill("crimson_vortex")
		PmcState.dt_active = false
		PmcState.dt_gauge = PmcState.max_dt
		PmcState.skill_cooldowns["claw_waves"] = 1.6
		player.position = Vector3(0.0, 0.0, 86.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.14
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		if touch_controls != null:
			touch_controls.set_debug_enabled(true)
			touch_controls.joystick._update_from_local(Vector2(105.0, 52.0))
	elif _capture_frames == 14:
		get_viewport().get_texture().get_image().save_png(_capture_touch_dir.path_join("android_touch_ui.png"))
		print("TOUCH_SHOT_SAVED")
		get_tree().quit(0)

func _run_capture_hud() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		wave_dir.start_expedition_map()
		wave_dir.expedition_kills = 6
		PmcState.orbs = 268
		PmcState.hp = 51.0
		PmcState.max_hp = 220.0
		PmcState.unlocked_skills = ["claw_waves", "phantom_stinger", "crimson_vortex", "dimension_rend"]
		PmcState.dt_active = false
		PmcState.dt_gauge = PmcState.max_dt
		PmcState.style_points = 172.0
		PmcState.style_rank = 4
		PmcState.combo_hits = 44
		PmcState.recent_moves = ["Nożyce Otchłani", "Lewy Kieł", "Cięcie Żmii"]
		PmcState.emit_signal("style_changed", 4, 172.0, 44)
		PmcState.emit_signal("move_performed", "Nożyce Otchłani")
		PmcState.emit_signal("progress_changed", 6, wave_dir.expedition_total_mobs, false)
		PmcState.emit_signal("state_changed")
		player.position = Vector3(0.0, 0.0, 50.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.14
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		if hud != null:
			hud.set("_hp_trail_ratio", 0.36)
			hud.set("_aberration_flash", 0.0004)
	elif _capture_frames == 14:
		get_viewport().get_texture().get_image().save_png(_capture_hud_dir.path_join("vhs_hud_showcase.png"))
		print("HUD_SHOT_SAVED")
		get_tree().quit(0)

func _run_capture_title() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		wave_dir.start_expedition_map()
		PmcState.orbs = 180
		PmcState.kills_total = 12
		player.position = Vector3(0.0, 0.0, 88.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.14; player.cam_pitch = -0.14
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		_show_title_screen()
	elif _capture_frames == 12:
		get_viewport().get_texture().get_image().save_png(_capture_title_dir.path_join("title_screen_vhs.png"))
		get_tree().paused = false
		title_screen.visible = false
		hud.visible = true
		player.ui_blocking = false
		PmcState.dt_gauge = 68.0
		PmcState.dt_active = false
		PmcState.style_points = 128.0
		PmcState.style_rank = 3
		PmcState.combo_hits = 18
		PmcState.recent_moves = ["Lewy Kieł", "Cięcie Żmii", "Pazury Otchłani"]
		PmcState.emit_signal("style_changed", 3, 128.0, 18)
		PmcState.emit_signal("move_performed", "Lewy Kieł")
		PmcState.emit_signal("progress_changed", 6, wave_dir.expedition_total_mobs, false)
		wave_dir.expedition_kills = 6
		hud.call("_refresh_progress")
		player.position = Vector3(0.0, 0.0, 56.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.15
		player.camera_pivot.global_position = player.position + Vector3(0.0, 1.54, 0.0)
		hud.call("show_tip", "ŁADOWANIE DEMONA", "Atakuj wrogów sztyletami [LPM], aby nabijać pasek Kupsztal Triggera nad głową bohatera.", 8.0)
		hud.set("_tip_slide_x", 18.0)
		(hud.get("tip_root") as Control).position.x = 18.0
		(hud.get("tip_root") as Control).modulate.a = 1.0
		# Trigger crisp Shift dash mid-frame so screenshot shows live dash speed & ghost trail!
		player.action_fsm_dodge(false)
	elif _capture_frames == 17:
		get_viewport().get_texture().get_image().save_png(_capture_title_dir.path_join("vhs_hud_with_tip.png"))
		print("TITLE_SHOTS_SAVED")
		get_tree().quit(0)

func _run_capture_final() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		# Shot 1: Dark Gothic Fantasy Arena + Starter Q (3 Claw Waves AoE!)
		PmcState.orbs = 220
		PmcState.kills_for_boss = 14
		PmcState.emit_signal("progress_changed", 14, PmcState.KILLS_TO_BOSS, false)
		wave_dir.spawn_showcase_enemies(["frost_bidet", "butcher", "plunger_lancer", "berserker_flush"])
		player.position = Vector3(0.0, 0.0, 4.2)
		player.rotation.y = 0.0
		player.cam_yaw = -0.18; player.cam_pitch = -0.18
		player._release_skill_effect("claw_waves")
	elif _capture_frames == 10:
		get_viewport().get_texture().get_image().save_png(_capture_final_dir.path_join("final_1_dark_fantasy_arena_claw_q.png"))
		# Shot 2: RMB Sword Whirlwind 360° AoE (grounded!)
		player.position = Vector3(0.0, 0.0, -3.5)
		player.active_move = "sword_whirlwind"
		player.move_total_dur = 0.34; player.move_timer = 0.18; player._arc_pending = false
		player._spawn_move_slash_arc("sword_whirlwind", false)
		SlashVfx3D.spawn_shockwave(arena, player.global_position, 4.6, Color("#D86228"))
	elif _capture_frames == 16:
		get_viewport().get_texture().get_image().save_png(_capture_final_dir.path_join("final_2_rmb_whirlwind_360.png"))
		# Shot 3: Shop Skill III — Dimension Rend (20 dimensional slashes!)
		player.active_move = ""
		for sid in PmcData.SHOP_SKILL_ORDER:
			if not PmcState.is_skill_unlocked(sid):
				PmcState.unlocked_skills.append(sid)
		PmcState.emit_signal("state_changed")
		player.locked_enemy = wave_dir.active_enemies[1]
		player._release_skill_effect("dimension_rend")
		player.position = Vector3(0.0, 0.0, 3.8)
		player.cam_yaw = -0.10; player.cam_pitch = -0.18
	elif _capture_frames == 22:
		get_viewport().get_texture().get_image().save_png(_capture_final_dir.path_join("final_3_epic_dimension_rend.png"))
		# Shot 4: Shop Skill V (ULTIMATE 300 coins) — Apocalypse Judgment Nova!
		SlashVfx3D.spawn_apocalypse_nova(arena, Vector3(0.0, 0.0, -5.2))
		player.position = Vector3(0.0, 0.0, 5.2)
		player.cam_yaw = 0.0; player.cam_pitch = -0.16
	elif _capture_frames == 28:
		get_viewport().get_texture().get_image().save_png(_capture_final_dir.path_join("final_4_epic_apocalypse.png"))
		# Shot 5: Cohesive Dark Gothic Fantasy Sanctuary Hub!
		PmcState.orbs = 350
		PmcState.unlocked_skills = ["claw_waves"]
		enter_hub("WITAMY W SANKTUARIUM KUPSZTALA!")
		player.position = Vector3(0.0, 0.0, 7.6)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.cam_pitch = -0.15
	elif _capture_frames == 40:
		get_viewport().get_texture().get_image().save_png(_capture_final_dir.path_join("final_5_dark_fantasy_hub.png"))
		# Shot 6: Skill Shop showing EXACTLY 5 epic DMC5 skills (100, 150, 200, 250, 300)!
		_open_hub_shop(2)
	elif _capture_frames == 50:
		get_viewport().get_texture().get_image().save_png(_capture_final_dir.path_join("final_6_skill_shop_5_epics.png"))
		print("FINAL_6SHOTS_SAVED")
		get_tree().quit(0)

func _setup_etap1_hit(mid: String, en: DmcToiletEnemy3D, p_prog: float, second_arc: bool = false) -> void:
	player.active_move = mid
	player._move_meta = PmcData.get_move_meta(mid)
	var mv: Dictionary = PmcData.MOVES[mid]
	player.move_total_dur = float(mv["dur"])
	player.move_timer = player.move_total_dur * (1.0 - p_prog)
	player.hits_remaining = 0
	player._arc_pending = false
	player._hitstop = 0.0
	player.position = Vector3(en.global_position.x, 0.0, en.global_position.z + 2.4)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	player.locked_enemy = en
	player.cam_yaw = -0.32
	player.cam_pitch = -0.18
	if player.sword_trail != null:
		player.sword_trail.clear_trail()
		player.sword_trail.set_emitting(true, false)
	# Seed realistic motion arc for the blade ribbon in a single screenshot frame
	for k in range(8):
		var kp: float = clampf(p_prog - float(7 - k) * 0.045, 0.05, p_prog)
		HeroAnimator.apply_pose(player.rig, mid, kp, float(_capture_frames) * 0.016, 0.8, 0.05, "dual", 0.0, 0.0)
		if player.sword_trail != null:
			player.sword_trail._process(0.016)
	player._spawn_move_slash_arc(mid, second_arc)

func _run_capture_etap1() -> void:
	_capture_frames += 1
	if _capture_frames == 4:
		PmcState.active_weapon = "dual"
		wave_dir.spawn_showcase_enemies(["butcher", "shieldbearer", "titan"])
		_setup_etap1_hit("combo_1", wave_dir.active_enemies[0], 0.46, false)
	elif _capture_frames == 10:
		get_viewport().get_texture().get_image().save_png(_capture_etap1_dir.path_join("etap1_hit1_forehand.png"))
		_setup_etap1_hit("combo_2", wave_dir.active_enemies[0], 0.48, false)
	elif _capture_frames == 16:
		get_viewport().get_texture().get_image().save_png(_capture_etap1_dir.path_join("etap1_hit2_rising.png"))
		_setup_etap1_hit("combo_3", wave_dir.active_enemies[0], 0.50, false)
	elif _capture_frames == 22:
		get_viewport().get_texture().get_image().save_png(_capture_etap1_dir.path_join("etap1_hit3_pivot_spin.png"))
		_setup_etap1_hit("combo_4", wave_dir.active_enemies[0], 0.54, false)
	elif _capture_frames == 28:
		get_viewport().get_texture().get_image().save_png(_capture_etap1_dir.path_join("etap1_hit4_overhead_cleave.png"))
		_setup_etap1_hit("combo_5", wave_dir.active_enemies[0], 0.72, true)
	elif _capture_frames == 34:
		get_viewport().get_texture().get_image().save_png(_capture_etap1_dir.path_join("etap1_hit5_finisher.png"))
		print("ETAP1_5SHOTS_SAVED")
		get_tree().quit(0)

func _run_capture() -> void:
	_capture_frames += 1
	if _capture_frames == 6:
		# Shot 1: 5-hit Sword combo finale + Top Progress Bar (12 / 35)
		PmcState.orbs = 420
		PmcState.kills_for_boss = 12
		PmcState.boss_active_now = false
		PmcState.emit_signal("progress_changed", 12, PmcState.KILLS_TO_BOSS, false)
		wave_dir.spawn_showcase_enemies(["butcher", "plunger_lancer", "frost_bidet"])
		var en1: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		player.position = en1.global_position + Vector3(0.0, 0.2, 2.8)
		player.rotation.y = 0.0
		player.locked_enemy = en1
		player.cam_yaw = -0.20; player.cam_pitch = -0.18
		PmcState.style_points = 104.0; PmcState.combo_hits = 14
		PmcState._update_style_rank()
		PmcState.emit_signal("style_changed", PmcState.style_rank, PmcState.style_points, PmcState.combo_hits)
		player.active_move = "combo_5"
		player.move_total_dur = 0.44; player.move_timer = 0.26; player.hits_remaining = 1; player.next_hit_timer = 0.01
		player._move_meta = PmcData.get_move_meta("combo_5")
		SlashVfx3D.spawn_slash_arc(arena, player.global_position + Vector3(0, 1.3, 0), player.rotation.y, Vector3(0, 0, -14), 3.9, 320.0, true, 0.34)
		SlashVfx3D.spawn_shockwave(arena, player.global_position, 4.8, Color("#FF8222"))
	elif _capture_frames == 18:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_1_combo5_action.png"))
		# Shot 2: Dense 8-mob Horde showcasing ALL 6 NEW sculpted toilet archetypes!
		player.active_move = ""; player.hits_remaining = 0
		var showcase6: Array[String] = ["frost_bidet", "plunger_lancer", "mortar_cistern", "berserker_flush", "vortex_drain", "mirror_porcelain", "shieldbearer", "titan"]
		wave_dir.spawn_showcase_enemies(showcase6)
		PmcState.kills_for_boss = 22
		PmcState.emit_signal("progress_changed", 22, PmcState.KILLS_TO_BOSS, false)
		player.position = Vector3(0.0, 0.2, 6.2)
		player.rotation.y = 0.0
		player.locked_enemy = null
		player.cam_yaw = 0.0; player.cam_pitch = -0.22
	elif _capture_frames == 32:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_2_dense_horde_new_mobs.png"))
		# Shot 3: Golden 3D Coin Burst + 34/35 Progress Bar!
		PmcState.kills_for_boss = 34
		PmcState.emit_signal("progress_changed", 34, PmcState.KILLS_TO_BOSS, false)
		for i in range(3):
			CoinPickup3D.spawn_burst(arena, Vector3(-2.5 + float(i) * 2.5, 0.2, -3.5), 40, 8, false)
		player.position = Vector3(0.0, 0.2, 3.2)
		player.cam_yaw = -0.10; player.cam_pitch = -0.24
	elif _capture_frames == 46:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_3_coins_and_progress.png"))
		# Shot 4: Boss triggered at 35/35 (100%)!
		wave_dir._clear_coins()
		wave_dir.run_mode_35 = true
		wave_dir.boss_active = false
		PmcState.boss_tier = 1
		wave_dir._trigger_boss_encounter()
		var b_en: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		b_en.attack_kind = "warden_delayed_cleave"
		b_en._windup(1.12, 5.8, true)
		b_en.state_timer = 0.20
		player.position = b_en.global_position + Vector3(-1.4, 0.2, 6.8)
		player.rotation.y = 0.0
		player.locked_enemy = b_en
		player.cam_yaw = -0.14; player.cam_pitch = -0.18
	elif _capture_frames == 62:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_4_boss_battle_100pct.png"))
		# Shot 5: Safe Sanctuary Hub with all 3 NPCs + Portal Walki!
		PmcState.orbs = 680
		enter_hub("WITAMY W SANKTUARIUM KUPSZTALA!")
		player.position = Vector3(0.0, 0.25, 7.6)
		player.rotation.y = 0.0
		player.cam_yaw = 0.0; player.cam_pitch = -0.16
	elif _capture_frames == 78:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_5_hub_sanctuary_npcs.png"))
		# Shot 6: Hub Shop UI — Handlarz EQ
		_open_hub_shop(0)
	elif _capture_frames == 88:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_6_hub_shop_eq.png"))
		# Shot 7: Hub Shop UI — Kowal Ulepszeń
		_open_hub_shop(1)
	elif _capture_frames == 98:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_7_hub_shop_forge.png"))
		# Shot 8: Hub Shop UI — Mistrz Skilli
		_open_hub_shop(2)
	elif _capture_frames == 108:
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("shot_8_hub_shop_skills.png"))
		print("PMC5_8SHOTS_SAVED")
		get_tree().quit(0)

func _run_smoke() -> void:
	_smoke_frames += 1
	PmcState.tick_pmc(0.05)
	if _smoke_frames == 3:
		# 1. Verify Dual Daggers ONLY starter kit (0 coins, dual only, ONLY Q claw_waves unlocked!)
		PmcState.reset_all()
		assert(PmcState.orbs == 0, "Expected 0 starting coins")
		assert(PmcData.WEAPON_ORDER == ["dual"] and PmcData.WEAPONS.size() == 1, "Only dual daggers may exist")
		assert(PmcState.owned_weapons == ["dual"] and PmcState.active_weapon == "dual", "Expected only dual daggers owned & active")
		assert(PmcState.unlocked_skills == ["claw_waves"], "Expected ONLY starter claw_waves unlocked")
		assert(String(PmcData.SKILLS["claw_waves"]["key"]) == "PPM", "Expected claw_waves moved to PPM")
		assert(is_equal_approx(float(PmcData.SKILLS["claw_waves"]["cd"]), 2.5), "Expected PPM claw_waves cooldown 2.5s")
		assert(PmcState.consume_skill_cd("claw_waves") and is_equal_approx(float(PmcState.skill_cooldowns["claw_waves"]), 2.5), "Expected exact 2.5s CD on claw_waves")
		PmcState.skill_cooldowns["claw_waves"] = 0.0
		assert(float(PmcData.SKILLS["claw_waves"]["mult"]) >= 2.0 and float(PmcData.SKILLS["claw_waves"]["mult"]) <= 3.0, "Expected PPM claw_waves 2-3x autoattack damage")

		# 2. Verify Etap 3 Skill Shop: EXACTLY 5 skills priced 100, 150, 200, 250, 300 with ascending power!
		assert(PmcData.SHOP_SKILL_ORDER.size() == 5, "Skill shop must have EXACTLY 5 purchasable skills")
		var expected_prices := [100, 150, 200, 250, 300]
		var prev_mult: float = 0.0
		for i in range(5):
			var sk_id: String = PmcData.SHOP_SKILL_ORDER[i]
			var sk_cfg: Dictionary = PmcData.SKILLS[sk_id]
			assert(int(sk_cfg["cost"]) == expected_prices[i], "Skill %s price mismatch" % sk_id)
			assert(float(sk_cfg["mult"]) > prev_mult, "Skill %s power must strictly exceed previous tier" % sk_id)
			prev_mult = float(sk_cfg["mult"])

		# Other weapons blocked / locked skill enforcement
		player.action_switch_weapon("sword")
		assert(PmcState.active_weapon == "dual", "Non-dagger weapons must stay disabled")
		player.action_switch_weapon("hammer")
		assert(PmcState.active_weapon == "dual", "Non-dagger weapons must stay disabled")
		player.action_skill("dimension_rend")
		assert(player.skill_anim_timer <= 0.0, "Locked skill must be blocked")

		# 3. Verify ALL 16 normal (3-5 coins) + 3 boss (100-120 coins) archetypes!
		var all_kinds: Array[String] = []
		all_kinds.append_array(PmcData.NORMAL_ENEMY_POOL)
		all_kinds.append("boss_warden")
		all_kinds.append("boss_matriarch")
		all_kinds.append("boss_archtoilet")
		wave_dir.spawn_showcase_enemies(all_kinds)
		assert(wave_dir.active_enemies.size() == 19, "Expected 16 normal + 3 boss archetypes (19 total)")
		for i in range(16):
			var mob_r: int = wave_dir.active_enemies[i].orbs_reward
			assert(mob_r >= 3 and mob_r <= 5, "Normal toilet drop must be 3-5 coins, got %d" % mob_r)
		for i in range(16, 19):
			var boss_r: int = wave_dir.active_enemies[i].orbs_reward
			assert(boss_r >= 100 and boss_r <= 120, "Boss drop must be 100-120 coins, got %d" % boss_r)

		# 4. Verify Attack Token System (max 5 regular attackers for dense hordes)
		DmcToiletEnemy3D.clear_all_tokens()
		var tok_count: int = 0
		for i in range(8):
			if wave_dir.active_enemies[i].request_attack_token():
				tok_count += 1
		assert(tok_count == 5 and DmcToiletEnemy3D.active_token_count() == 5, "Attack Token system must cap minions at 5, got %d" % tok_count)
		DmcToiletEnemy3D.clear_all_tokens()

	elif _smoke_frames == 7:
		# 5. Buy all 5 epic skills + armor/charm, verify dual-dagger poses & 2x doubled mob HP!
		PmcState.orbs = 5000
		assert(not PmcState.buy_weapon("sword") and not PmcState.buy_weapon("hammer"), "Sword & hammer must not be purchasable")
		assert(PmcState.buy_or_equip_armor("armor_iron_sewer"), "Buy armor failed")
		assert(PmcState.buy_or_equip_charm("charm_fury"), "Buy charm failed")
		for sk in PmcData.SHOP_SKILL_ORDER:
			assert(PmcState.buy_skill(sk), "Buy epic skill %s failed" % sk)

		# Verify halved HP (no *2.0 multiplier) & halved normal scale!
		assert(is_equal_approx(float(PmcData.ENEMIES["butcher"]["max_hp"]), 240.0), "Expected butcher base HP 240.0")
		assert(is_equal_approx(float(PmcData.ENEMIES["boss_warden"]["max_hp"]), 1920.0), "Expected boss_warden base HP 1920.0")
		assert(float(PmcData.ENEMIES["butcher"]["scale"]) <= 0.55 and float(PmcData.ENEMIES["golem"]["scale"]) <= 0.75, "Expected halved normal enemy scales")

		for i in range(1, 6):
			HeroAnimator.apply_pose(player.rig, "dual_%d" % i, 0.5, 1.0, 0.016, false, "dual", false)
		for cid in ["sword_whirlwind", "claw_waves", "phantom_stinger", "crimson_vortex", "dimension_rend", "abyss_rain", "apocalypse_judgment"]:
			HeroAnimator.apply_pose(player.rig, cid, 0.5, 1.0, 0.016, false, "dual", false)

		# Verify halved live Enemy HP, Hit-Stun Interrupt, 1.0s continuous Flanker Swing (no floor AoE) & Combo Break!
		var test_en: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		var expected_hp: float = float(PmcData.ENEMIES[test_en.kind]["max_hp"])
		assert(is_equal_approx(test_en.max_hp, expected_hp), "Expected halved live enemy HP (%f vs %f)" % [test_en.max_hp, expected_hp])
		test_en._windup(0.45, 3.0, false)
		assert(test_en.windup_total >= 1.00 and not test_en.telegraph_ring.visible, "Regular mob must have >=1.0s continuous swing with NO floor AoE ring")
		test_en._anim_windup(0.50, 0.016)
		test_en.take_hit(10.0, 10.0, Vector3.FORWARD, 0.0, false)
		assert(test_en.ai_state == DmcToiletEnemy3D.State.STAGGER, "Hit-Stun Lock must cancel windup into STAGGER")

		player.combo_idx = 4; player.hurt_timer = 0.0; player.parry_timer = 0.0; player.iframe_timer = 0.0
		player.active_move = "combo_4"; player._move_meta = {"hyper_armor": 1.0}
		player.try_hit_player(18.0, test_en)
		assert(player.combo_idx == 0 and player.hurt_timer > 0.0, "Flanker swing must break player combo")

		# Verify expanded DS3 Linear Gothic Map Expedition (6 dense camps = ~103 mobs + Boss in Cathedral!) + NavigationRegion3D
		wave_dir.start_expedition_map()
		assert(arena.map_bounds.size.y >= 260.0, "Expected 260m+ expanded DS3 linear gothic map")
		assert(arena.nav_region is NavigationRegion3D and arena.nav_region.navigation_mesh != null and arena.nav_region.navigation_mesh.get_polygon_count() > 0, "Expected baked NavigationRegion3D with >0 polygons")
		assert(wave_dir.camp_count == 6 and wave_dir.expedition_total_mobs >= 90 and wave_dir.active_enemies.size() == wave_dir.expedition_total_mobs + 1, "Expected 6 dense camps (>=90 mobs) + 1 Boss in Cathedral, got %d" % wave_dir.active_enemies.size())
		var found_camps: Dictionary = {}
		for en_chk in wave_dir.active_enemies:
			found_camps[en_chk.camp_id] = true
			assert(arena.map_bounds.has_point(Vector2(en_chk.position.x, en_chk.position.z)), "Enemy %s spawned out of bounds at %s" % [en_chk.kind, str(en_chk.position)])
		for cid_req in [1, 2, 3, 4, 5, 6, 99]:
			assert(found_camps.has(cid_req), "Missing required camp_id=%d in expedition map" % cid_req)

		# Test starter Q (3 claw waves) & RMB (sword_whirlwind 360°)
		player.action_switch_weapon("sword")
		player.active_move = ""; player.hurt_timer = 0.0; player.parry_timer = 0.0; player.is_dodging = false
		player.position = Vector3(0.0, 0.0, 6.0)
		player._release_skill_effect("claw_waves")
		player.action_sword_whirlwind()
		assert(player.active_move == "sword_whirlwind", "Expected RMB 360° sword_whirlwind")
		player.active_move = ""
		# Test reworked Shop Skill #1 [Q] Tornado Air-Juggle & Shop Skill #2 [R] Magic Bow (1.5s anim, 5.0s CD, explosive arrow)!
		var torn_en: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		torn_en.position = Vector3(0.0, 0.0, 74.0)
		torn_en.air_suspend_timer = 0.0
		torn_en.velocity = Vector3.ZERO
		torn_en.suspend_in_air(9.2, 1.75)
		assert(torn_en.air_suspend_timer >= 1.5 and torn_en.velocity.y >= 8.0, "Expected Tornado suspend_in_air to lift and hold enemy")

		var bow_cd: float = float(PmcData.SKILLS["crimson_vortex"]["cd"])
		var bow_dur: float = float(PmcData.SKILLS["crimson_vortex"]["anim_dur"])
		assert(is_equal_approx(bow_cd, 5.0) and is_equal_approx(bow_dur, 1.5), "Expected Magic Bow 5.0s CD and 1.5s anim")
		PmcState.skill_cooldowns["crimson_vortex"] = 0.0
		player.active_move = ""; player.is_dodging = false; player.hurt_timer = 0.0; player.dt_transform_timer = 0.0
		if player.combat_fsm != null: player.combat_fsm.reset_to_idle()
		player.action_skill("crimson_vortex")
		assert(is_equal_approx(player.skill_anim_timer, 1.5), "Expected Magic Bow skill_anim_timer == 1.5")
		assert(is_equal_approx(float(PmcState.skill_cooldowns["crimson_vortex"]), 5.0), "Expected exact 5.0s Magic Bow cooldown")
		SculptedMeshes.update_magic_bow_visual(player.rig, true, 0.50)
		assert((player.rig["magic_bow"]["root"] as Node3D).visible, "Expected Magic Bow prop visible during draw")
		player._release_skill_effect("crimson_vortex")
		var spawned_arrow: Node = arena.get_node_or_null("MagicBowArrow")
		assert(spawned_arrow != null and String(spawned_arrow.get("move_id")) == "magic_arrow", "Expected MagicBowArrow projectile spawned")
		if spawned_arrow != null:
			spawned_arrow.call("_detonate_magic_arrow")
		player.skill_anim_timer = 0.0; player.pending_skill_id = ""
		SculptedMeshes.update_magic_bow_visual(player.rig, false, 0.0)
		PmcState.skill_cooldowns["crimson_vortex"] = 0.0

		# Verify Riposte is strictly under [F] and NOT [E]
		var b_rip_chk: DmcToiletEnemy3D = wave_dir.active_enemies[wave_dir.active_enemies.size() - 1]
		b_rip_chk.is_poise_broken = true
		player.position = b_rip_chk.global_position + Vector3(0.0, 0.0, 1.8)
		player.active_move = ""
		PmcState.dt_active = false; PmcState.dt_gauge = PmcState.max_dt
		var ev_e := InputEventKey.new(); ev_e.keycode = KEY_E; ev_e.pressed = true; ev_e.echo = false
		player._input(ev_e)
		assert(player.active_move != "critical_riposte", "KEY_E must NOT trigger Riposte — must trigger Kupsztal Trigger only!")
		assert(PmcState.dt_active, "Expected KEY_E to activate Kupsztal Trigger even near poise-broken enemy")
		player.dt_transform_timer = 0.0; player.hurt_timer = 0.0
		PmcState.dt_active = false; PmcState.emit_signal("dt_changed", false)
		b_rip_chk.is_poise_broken = false

		# Test remaining epic shop skills execute cleanly
		for epic_id in ["dimension_rend", "abyss_rain", "apocalypse_judgment"]:
			player._release_skill_effect(epic_id)
		player.action_trickster_dash(true)
		assert(player.is_dodging and player.dodge_is_roll, "Expected Dodge Roll")
		player.is_dodging = false; player.dodge_is_roll = false
		player.action_royal_parry()
		player.try_hit_player(20.0, wave_dir.active_enemies[0])
		assert(PmcState.guard_counter_window > 0.0, "Expected Guard Counter window")
		player.action_light_attack()
		assert(player.active_move == "guard_counter", "Expected Guard Counter move")
		player.active_move = ""

	elif _smoke_frames == 9:
		# Verify NavigationServer3D sync: all ground camp spawns lie on NavMesh (<=1.6m) + unbroken path from Start to Boss!
		var nav_map: RID = arena.nav_region.get_navigation_map()
		assert(NavigationServer3D.map_get_iteration_id(nav_map) > 0, "NavigationServer3D map must have synced iteration > 0")
		for en_nv in wave_dir.active_enemies:
			if en_nv._is_flier():
				continue
			var cp: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, en_nv.global_position)
			var xz_err: float = Vector2(cp.x - en_nv.global_position.x, cp.z - en_nv.global_position.z).length()
			assert(xz_err <= 1.6, "Ground enemy %s (camp %d) spawned off NavMesh at %s (closest=%s, err=%.2f)" % [en_nv.kind, en_nv.camp_id, str(en_nv.global_position), str(cp), xz_err])
		var nav_path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, arena.PLAYER_SPAWN_POS, arena.boss_spawn_pos, true)
		assert(nav_path.size() >= 2, "Expected valid NavMesh path from Start to Boss")
		var path_end: Vector3 = nav_path[nav_path.size() - 1]
		var end_err: float = Vector2(path_end.x - arena.boss_spawn_pos.x, path_end.z - arena.boss_spawn_pos.z).length()
		assert(end_err <= 3.0, "Start-to-Boss path broke before Cathedral Boss (end=%s, boss=%s, err=%.2f)" % [str(path_end), str(arena.boss_spawn_pos), end_err])

		# Verify AGENTS.md Combat Foundation: AttackData .tres + CombatStateMachine + 120ms Input Buffer
		assert(player.combat_fsm != null, "Expected player.combat_fsm attached")
		assert(player.weapon_hitbox_area != null, "Expected player.weapon_hitbox_area attached")
		assert(player.weapon_hitbox_shape != null and player.weapon_hitbox_shape.disabled, "Right dagger hitbox must start disabled")
		assert(player.weapon_hitbox_l != null and player.weapon_hitbox_shape_l != null and player.weapon_hitbox_shape_l.disabled, "Left dagger hitbox must start disabled")
		assert(player.starter_attacks.size() == 5, "Expected 5 starter dual-dagger AttackData .tres resources loaded")

		var a1: AttackData = load("res://resources/attacks/dagger_1.tres") as AttackData
		var a2: AttackData = load("res://resources/attacks/dagger_2.tres") as AttackData
		var a3: AttackData = load("res://resources/attacks/dagger_5.tres") as AttackData
		assert(a1 != null and a2 != null and a3 != null, "Failed to load dagger AttackData .tres files")
		assert(a1.name == "Cięcie Żmii" and a1.hitstop_duration >= 0.040 and a1.hitstop_duration <= 0.065 and a1.animation_name == &"dagger_1", "AttackData dagger_1 mismatch")
		assert(a2.name == "Lewy Kieł" and a2.hitstop_duration >= 0.040 and a2.hitstop_duration <= 0.065 and a2.animation_name == &"dagger_2", "AttackData dagger_2 mismatch")
		assert(a3.name == "Rozprucie Cienia" and a3.hitstop_duration >= 0.040 and a3.hitstop_duration <= 0.065 and a3.animation_name == &"dagger_5", "AttackData dagger_5 mismatch")

		# Isolated deterministic FSM instance
		var test_area := Area3D.new()
		var test_shape := CollisionShape3D.new()
		test_shape.disabled = true
		test_area.add_child(test_shape)
		add_child(test_area)

		var fsm := CombatStateMachine.new()
		fsm.set_physics_process(false)
		fsm.weapon_hitbox_shape = test_shape
		add_child(fsm)

		var hb_events: Array[bool] = []
		var consumed_events: Array[StringName] = []
		fsm.hitbox_state_changed.connect(func(enabled: bool, _atk: AttackData): hb_events.append(enabled))
		fsm.buffered_action_consumed.connect(func(act: StringName): consumed_events.append(act))

		# 1. 3-phase cycle + localized hitstop (no global Engine.time_scale mutation)
		assert(fsm.current_state == CombatStateMachine.State.IDLE, "FSM must start IDLE")
		assert(fsm.request_attack(a1), "Attack from IDLE should start immediately")
		assert(fsm.current_state == CombatStateMachine.State.WINDUP and not fsm.is_hitbox_active(), "WINDUP must keep hitbox OFF")
		fsm.step(a1.windup_time + 0.005)
		assert(fsm.current_state == CombatStateMachine.State.ACTIVE and fsm.is_hitbox_active(), "ACTIVE must turn hitbox ON")
		assert(hb_events.size() == 1 and hb_events[0] == true, "Expected hitbox_state_changed(true) on ACTIVE")

		var prev_ts: float = Engine.time_scale
		fsm.trigger_hitstop(a1.hitstop_duration, a1.shake_trauma)
		assert(is_equal_approx(Engine.time_scale, prev_ts), "Localized hitstop must NOT alter Engine.time_scale")
		fsm.step(a1.hitstop_duration * 0.5)
		assert(fsm.current_state == CombatStateMachine.State.ACTIVE, "FSM must remain frozen during local hitstop")
		fsm.step(a1.hitstop_duration * 0.6)
		assert(fsm.current_state == CombatStateMachine.State.ACTIVE, "FSM resumes ACTIVE after hitstop expires")

		# 2. 120ms input buffer chains attack at combo_cancel_ratio in RECOVERY
		fsm.step(a1.active_time + 0.005)
		assert(fsm.current_state == CombatStateMachine.State.RECOVERY and not fsm.is_hitbox_active(), "RECOVERY must turn hitbox OFF")
		assert(not fsm.request_attack(a2), "Early RECOVERY attack must buffer instead of snapping")
		assert(fsm.has_buffered_input() and fsm.get_buffered_action() == CombatStateMachine.ACTION_ATTACK, "Expected attack buffered")
		fsm.step(a1.recovery_time * a1.combo_cancel_ratio + 0.005)
		assert(fsm.current_state == CombatStateMachine.State.WINDUP and fsm.current_attack == a2, "Buffered attack must auto-fire at combo cancel window")
		assert(consumed_events.has(CombatStateMachine.ACTION_ATTACK), "Expected buffered_action_consumed(&'attack')")

		# 3. Buffer expires after > 120ms without opening cancel window
		fsm.reset_to_idle()
		fsm.request_attack(a3)
		assert(not fsm.request_dodge(Vector3.RIGHT, true), "Dodge during WINDUP must buffer")
		fsm.step(0.13)
		assert(not fsm.has_buffered_input(), "Input buffer must expire after 120ms")

		# 4. Late-recovery dodge cancel & dodge i-frames vs HITSTUN
		fsm.reset_to_idle()
		fsm.request_attack(a1)
		fsm.step(a1.windup_time + 0.005)
		fsm.step(a1.active_time + 0.005)
		assert(fsm.current_state == CombatStateMachine.State.RECOVERY, "Expected RECOVERY state")
		assert(not fsm.request_dodge(Vector3.LEFT, false), "Early RECOVERY dodge must buffer")
		fsm.step(a1.recovery_time * a1.dodge_cancel_ratio + 0.005)
		assert(fsm.current_state == CombatStateMachine.State.DODGE, "Buffered dodge must fire at dodge_cancel_ratio")
		assert(fsm.is_invulnerable(), "Dodge must start with i-frames")
		assert(not fsm.apply_hitstun(0.30), "HITSTUN must be ignored during dodge i-frames")
		assert(fsm.current_state == CombatStateMachine.State.DODGE, "Must stay in DODGE during i-frames")

		# 5. HITSTUN cancels ACTIVE immediately (hitbox OFF) & buffers dodge out of HITSTUN
		fsm.reset_to_idle()
		fsm.request_attack(a1)
		fsm.step(a1.windup_time + 0.005)
		assert(fsm.is_hitbox_active(), "Expected hitbox active before HITSTUN")
		assert(fsm.apply_hitstun(0.25), "HITSTUN must interrupt ACTIVE attack")
		assert(fsm.current_state == CombatStateMachine.State.HITSTUN and not fsm.is_hitbox_active(), "HITSTUN must disable hitbox immediately")
		fsm.step(0.19)
		assert(not fsm.request_dodge(Vector3.BACK, true), "Dodge during HITSTUN must buffer")
		fsm.step(0.07)
		assert(fsm.current_state == CombatStateMachine.State.DODGE, "Buffered dodge must auto-fire on HITSTUN exit")

		fsm.queue_free()
		test_area.queue_free()

		# 6. Verify Hitbox3D / Hurtbox3D dedicated Physics Layers + per-swing hit_targets dedup + deferred flush
		assert(player.weapon_hitbox is Hitbox3D, "Expected player.weapon_hitbox to be Hitbox3D")
		assert(player.weapon_hitbox.collision_layer == 8 and player.weapon_hitbox.collision_mask == 32, "Player Hitbox3D layers must be 8->32")
		assert(player.weapon_hitbox_shape.disabled, "Player WeaponHitboxShape must start disabled")
		assert(player.body_hurtbox is Hurtbox3D, "Expected player.body_hurtbox to be Hurtbox3D")
		assert(player.body_hurtbox.collision_layer == 16 and player.body_hurtbox.collision_mask == 64, "Player Hurtbox3D layers must be 16->64")
		assert(wave_dir.active_enemies.size() > 0 and wave_dir.active_enemies[0].body_hurtbox is Hurtbox3D, "Expected enemy passive Hurtbox3D")
		assert(wave_dir.active_enemies[0].body_hurtbox.collision_layer == 32 and wave_dir.active_enemies[0].body_hurtbox.collision_mask == 8, "Enemy Hurtbox3D layers must be 32->8")

		var attacker_node := Node3D.new()
		add_child(attacker_node)
		var hb := Hitbox3D.new()
		hb.owner_actor = attacker_node
		hb.configure_layers(8, 32)
		var hb_shape := CollisionShape3D.new()
		hb_shape.disabled = true
		hb.add_child(hb_shape)
		hb.collision_shape = hb_shape
		attacker_node.add_child(hb)

		var target_a := Node3D.new(); target_a.position = Vector3(1.0, 0.0, 0.0); add_child(target_a)
		var hurt_a := Hurtbox3D.new(); hurt_a.owner_actor = target_a; hurt_a.configure_layers(32, 8); target_a.add_child(hurt_a)
		var target_b := Node3D.new(); target_b.position = Vector3(-1.0, 0.0, 0.0); add_child(target_b)
		var hurt_b := Hurtbox3D.new(); hurt_b.owner_actor = target_b; hurt_b.configure_layers(32, 8); target_b.add_child(hurt_b)

		var counts: Dictionary = {"a": 0, "b": 0}
		hurt_a.hurt.connect(func(_atk: AttackData, _src: Node3D, _dir: Vector3): counts["a"] = int(counts["a"]) + 1)
		hurt_b.hurt.connect(func(_atk: AttackData, _src: Node3D, _dir: Vector3): counts["b"] = int(counts["b"]) + 1)

		var dfsm := CombatStateMachine.new()
		dfsm.set_physics_process(false)
		dfsm.weapon_hitbox = hb
		dfsm.weapon_hitbox_shape = hb_shape
		add_child(dfsm)

		# IDLE / WINDUP cannot hit
		assert(not hb.is_active() and not hb.process_overlap(hurt_a), "IDLE must not hit")
		dfsm.request_attack(a1)
		assert(not hb.is_active() and not hb.process_overlap(hurt_a), "WINDUP must not hit")

		# ACTIVE enables hitbox and deduplicates per-swing hit_targets
		dfsm.step(a1.windup_time + 0.005)
		assert(hb.is_active() and hb.hit_targets.is_empty(), "ACTIVE start must clear hit_targets")
		assert(hb.process_overlap(hurt_a) and int(counts["a"]) == 1, "First overlap with target_a must hit once")
		assert(not hb.process_overlap(hurt_a) and int(counts["a"]) == 1, "Duplicate overlap with target_a must be blocked")
		assert(not hb.process_overlap(hurt_a) and int(counts["a"]) == 1, "Third overlap with target_a must be blocked")
		assert(hb.process_overlap(hurt_b) and int(counts["b"]) == 1 and hb.hit_targets.size() == 2, "Different target_b must hit once")

		# RECOVERY disables hitbox and blocks hits
		dfsm.step(a1.active_time + 0.005)
		assert(not hb.is_active() and not hb.process_overlap(hurt_a), "RECOVERY must block hits")

		# Next swing clears hit_targets on ACTIVE start and can hit target_a again
		dfsm.step(a1.recovery_time + 0.005)
		dfsm.request_attack(a2)
		dfsm.step(a2.windup_time + 0.005)
		assert(hb.is_active() and hb.hit_targets.is_empty(), "Second swing ACTIVE start must clear hit_targets")
		assert(hb.process_overlap(hurt_a) and int(counts["a"]) == 2, "target_a must be hittable again on second swing")

		# Hurtbox3D respects DODGE i-frames
		hurt_a.combat_fsm = dfsm
		dfsm.reset_to_idle()
		dfsm.request_dodge(Vector3.FORWARD, true)
		assert(dfsm.is_invulnerable() and not hurt_a.receive_hit(a1, attacker_node, Vector3.FORWARD), "Hurtbox3D must reject hits during dodge i-frames")
		hurt_a.combat_fsm = null

		# Stage deferred disabled=false verification across frames 9 -> 10 -> 11
		dfsm.reset_to_idle()
		dfsm.request_attack(a1)
		dfsm.step(a1.windup_time + 0.005)
		_smoke_hb_fsm = dfsm
		_smoke_hb_box = hb
		_smoke_hb_shape = hb_shape
		_smoke_hb_atk = a1
		_smoke_hb_targets = [attacker_node, target_a, target_b]

	elif _smoke_frames == 10:
		# Deferred set_deferred("disabled", false) from frame 9 ACTIVE must now be flushed!
		assert(_smoke_hb_box != null and _smoke_hb_box.is_active(), "Deferred test hitbox should be active on frame 10")
		assert(not _smoke_hb_shape.disabled, "CollisionShape3D.disabled must be false after deferred ACTIVE flush")
		_smoke_hb_fsm.step(_smoke_hb_atk.active_time + 0.005)
		assert(_smoke_hb_fsm.current_state == CombatStateMachine.State.RECOVERY and not _smoke_hb_box.is_active(), "Expected transition to RECOVERY")

	elif _smoke_frames == 11:
		# Deferred set_deferred("disabled", true) from frame 10 RECOVERY must now be flushed!
		assert(_smoke_hb_shape.disabled, "CollisionShape3D.disabled must be true after deferred RECOVERY flush")
		if is_instance_valid(_smoke_hb_fsm): _smoke_hb_fsm.queue_free()
		for n in _smoke_hb_targets:
			if is_instance_valid(n): n.queue_free()
		_smoke_hb_targets.clear()
		_smoke_hb_fsm = null; _smoke_hb_box = null; _smoke_hb_shape = null; _smoke_hb_atk = null

		# 7. Verify AnimationTree + 8-point synced BlendSpace2D + 5-hit dagger combo + Root Motion + TimeScale hitstop
		assert(player.anim_controller != null, "Expected player.anim_controller attached")
		assert(player.anim_controller.anim_player != null, "Expected CombatAnimationPlayer created")
		assert(player.anim_controller.anim_tree != null, "Expected CombatAnimationTree created")
		var sm_node: AnimationNodeStateMachine = player.anim_controller.state_machine_node
		assert(sm_node != null, "Expected AnimationNodeStateMachine")
		var bs_node: AnimationNodeBlendSpace2D = player.anim_controller.loco_blend_space
		assert(bs_node != null and bs_node.sync and bs_node.get_blend_point_count() == 8, "Expected synchronized 8-point BlendSpace2D")
		for st_n in [&"Attack1", &"Attack2", &"Attack3", &"Attack4", &"Attack5", &"Dodge", &"Hitstun"]:
			assert(sm_node.has_node(st_n), "StateMachine missing node: %s" % st_n)
		assert(sm_node.has_transition(&"Locomotion", &"Attack1"), "Missing Locomotion -> Attack1 transition")
		assert(sm_node.get_transition(sm_node.get_transition_count() - 1).xfade_time > 0.0, "Transitions must use smooth xfade_time")

		var ap: AnimationPlayer = player.anim_controller.anim_player
		for req_clip in [&"loco_idle", &"loco_walk_fwd", &"loco_run_fwd", &"loco_run_back", &"loco_strafe_l", &"loco_strafe_r", &"loco_run_fwd_l", &"loco_run_fwd_r", &"dagger_1", &"dagger_2", &"dagger_3", &"dagger_4", &"dagger_5", &"combat_dodge", &"combat_hitstun"]:
			assert(ap.has_animation(req_clip), "AnimationPlayer missing clip: %s" % req_clip)
		var d1_anim: Animation = ap.get_animation(&"dagger_1")
		var rm_track: int = d1_anim.find_track(NodePath("HeroRig/RootMotion"), Animation.TYPE_POSITION_3D)
		assert(rm_track >= 0, "dagger_1 must have HeroRig/RootMotion position track")
		assert(d1_anim.track_get_key_transition(rm_track, 1) < 1.0, "Active strike key must use ease-out (< 1.0)")
		assert(d1_anim.track_get_key_transition(rm_track, 2) < 0.0, "Recovery key must use ease-in-out (< 0.0)")

		# Verify 5-hit dual-dagger .tres combo chaining (1 -> 2 -> 3 -> 4 -> 5 -> wrap 0) & Dodge cancel reset
		var cfsm: CombatStateMachine = player.combat_fsm
		cfsm.set_physics_process(false)
		cfsm.reset_to_idle()
		var ca1: AttackData = player.starter_attacks[0]
		var ca2: AttackData = player.starter_attacks[1]
		var ca3: AttackData = player.starter_attacks[2]
		var ca4: AttackData = player.starter_attacks[3]
		var ca5: AttackData = player.starter_attacks[4]
		assert(cfsm.request_combo_attack() and cfsm.current_attack == ca1 and cfsm.get_combo_step() == 1, "Dagger combo step 1 failed")
		var steps_arr: Array[AttackData] = [ca1, ca2, ca3, ca4, ca5]
		for si in range(4):
			var cur_a: AttackData = steps_arr[si]
			var nxt_a: AttackData = steps_arr[si + 1]
			cfsm.step(cur_a.windup_time + 0.005)
			cfsm.step(cur_a.active_time + 0.005)
			assert(not cfsm.request_combo_attack(), "Early recovery dagger step %d must buffer" % (si + 2))
			cfsm.step(cur_a.recovery_time * cur_a.combo_cancel_ratio + 0.005)
			assert(cfsm.current_attack == nxt_a, "Buffered dagger combo failed to advance to step %d" % (si + 2))
		assert(cfsm.get_combo_step() == 0, "Step 5 must wrap combo_step back to 0")

		# Verify late-Recovery dodge cancel resets combo_step back to 0
		cfsm.step(ca5.windup_time + 0.005)
		cfsm.step(ca5.active_time + 0.005)
		cfsm.step(ca5.recovery_time * 0.15)
		assert(not cfsm.request_dodge(Vector3.FORWARD, true), "Mid recovery dodge must buffer")
		cfsm.step(ca5.recovery_time * (ca5.dodge_cancel_ratio - 0.15) + 0.005)
		assert(cfsm.current_state == CombatStateMachine.State.DODGE and cfsm.get_combo_step() == 0, "Dodge cancel must fire and reset combo_step")

		# Verify dual hitbox (R + L) shared per-swing deduplication
		var d_target := Node3D.new(); d_target.position = Vector3(0.0, 0.0, -1.0); add_child(d_target)
		var d_hurt := Hurtbox3D.new(); d_hurt.owner_actor = d_target; d_hurt.configure_layers(32, 8); d_target.add_child(d_hurt)
		var shared_hits: Array[int] = [0]
		d_hurt.hurt.connect(func(_a: AttackData, _s: Node3D, _d: Vector3): shared_hits[0] = shared_hits[0] + 1)
		cfsm.reset_to_idle()
		cfsm.request_combo_attack()
		cfsm.step(ca1.windup_time + 0.005)
		assert(player.weapon_hitbox.process_overlap(d_hurt) and shared_hits[0] == 1, "Right dagger hit failed")
		assert(not player.weapon_hitbox_l.process_overlap(d_hurt) and shared_hits[0] == 1, "Left dagger must share per-swing hit_targets dedup!")
		d_target.queue_free()

		# Verify AnimationTree TimeScale hitstop sync & Root Motion horizontal velocity (y == 0.0)
		cfsm.reset_to_idle()
		player.anim_controller.set_tree_active(true)
		player.anim_controller.sync_time_scale()
		assert(is_equal_approx(float(player.anim_controller.anim_tree.get(&"parameters/TimeScale/scale")), 1.0), "TimeScale should be 1.0 outside hitstop")
		cfsm.request_combo_attack()
		player.anim_controller.playback.start(&"Attack1")
		player.anim_controller.anim_tree.advance(0.06)
		player.anim_controller.anim_tree.advance(0.06)
		var rm_test: Vector3 = player.anim_controller.consume_root_motion_velocity(Basis.IDENTITY, 0.06)
		assert(absf(rm_test.y) < 0.0001 and Vector2(rm_test.x, rm_test.z).length() > 0.01, "Root motion must move horizontally with y == 0.0, got %s" % str(rm_test))
		cfsm.trigger_hitstop(0.045, 0.2)
		player.anim_controller.sync_time_scale()
		assert(is_equal_approx(float(player.anim_controller.anim_tree.get(&"parameters/TimeScale/scale")), 0.0), "TimeScale must freeze to 0.0 during local hitstop")
		cfsm.reset_to_idle()
		player.anim_controller.sync_time_scale()
		cfsm.set_physics_process(true)

		# 8. Verify Game Feel (Juice) layer wired to hit_landed (45ms light / 80ms heavy)
		var jc: CombatJuiceController = player.juice_controller
		assert(jc != null, "Expected player.juice_controller attached")
		jc.set_physics_process(false)
		jc.trauma = 0.0

		var dummy := CharacterBody3D.new()
		dummy.position = player.global_position + Vector3(0.0, 0.0, -2.0)
		add_child(dummy)
		var orig_mat := StandardMaterial3D.new()
		orig_mat.albedo_color = Color("#445566")
		var dmesh := MeshInstance3D.new()
		dmesh.mesh = BoxMesh.new()
		dmesh.material_override = orig_mat
		dummy.add_child(dmesh)
		var vtree := AnimationTree.new()
		var vbt := AnimationNodeBlendTree.new()
		var vts := AnimationNodeTimeScale.new()
		vbt.add_node(&"TimeScale", vts, Vector2.ZERO)
		vbt.connect_node(&"output", 0, &"TimeScale")
		vtree.tree_root = vbt
		vtree.set(&"parameters/TimeScale/scale", 1.0)
		dummy.add_child(vtree)
		var dhurt := Hurtbox3D.new()
		dhurt.owner_actor = dummy
		dhurt.configure_layers(32, 8)
		dummy.add_child(dhurt)

		# Light dagger hit (42ms): attacker & victim TimeScale freeze, trauma shake, material_override flash, 16 sparks + 14 blood, knockback
		var prev_engine_ts: float = Engine.time_scale
		player.weapon_hitbox.activate(ca1)
		assert(player.weapon_hitbox.process_overlap(dhurt), "Expected light hit_landed on dummy")
		assert(is_equal_approx(Engine.time_scale, prev_engine_ts), "Juice hitstop must NOT freeze Engine.time_scale")
		assert(cfsm.hitstop_timer >= 0.040 and cfsm.hitstop_timer <= 0.045, "Expected ~42ms light hitstop, got %f" % cfsm.hitstop_timer)
		assert(is_equal_approx(float(player.anim_controller.anim_tree.get(&"parameters/TimeScale/scale")), 0.0), "Attacker TimeScale must freeze to 0.0")
		assert(is_equal_approx(float(vtree.get(&"parameters/TimeScale/scale")), 0.0), "Victim TimeScale must freeze to 0.0")
		assert(jc.trauma >= ca1.shake_trauma - 0.01, "Expected trauma added on light hit")
		assert(dmesh.material_override != orig_mat, "Expected hit-flash material_override applied")
		assert(jc.last_sparks_node is GPUParticles3D and jc.last_sparks_node.one_shot and jc.last_sparks_node.amount == 16, "Expected 16 one-shot light GPUParticles3D sparks")
		assert(jc.last_blood_node is GPUParticles3D and jc.last_blood_node.one_shot and jc.last_blood_node.amount == 14, "Expected 14 one-shot light GPUParticles3D blood drops")
		assert(Vector2(dummy.velocity.x, dummy.velocity.z).length() <= 0.05 and is_equal_approx(dummy.velocity.y, 0.0), "Expected zero horizontal knockback on light hit")

		jc.step(0.016)
		assert(jc.last_shake_offset.length() > 0.001, "Expected non-zero directional camera shake offset")
		jc.step(0.10)
		assert(is_equal_approx(float(vtree.get(&"parameters/TimeScale/scale")), 1.0), "Victim TimeScale must restore to 1.0 after hitstop")
		assert(dmesh.material_override == orig_mat, "Hit-flash must restore original material_override")
		player.weapon_hitbox.deactivate()
		cfsm.reset_to_idle()
		player.anim_controller.sync_time_scale()

		# Heavy dagger finisher hit (64ms) on live enemy (shader mesh + local_hitstop_timer + 28 sparks + 24 blood + knockback)
		var live_en: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		live_en.velocity = Vector3.ZERO
		live_en.local_hitstop_timer = 0.0
		player.weapon_hitbox.activate(ca5)
		assert(player.weapon_hitbox.process_overlap(live_en.body_hurtbox), "Expected heavy dagger hit_landed on live enemy")
		assert(cfsm.hitstop_timer >= 0.060 and cfsm.hitstop_timer <= 0.065, "Expected 64ms heavy hitstop on attacker, got %f" % cfsm.hitstop_timer)
		assert(live_en.local_hitstop_timer >= 0.060, "Expected 64ms local hitstop on enemy, got %f" % live_en.local_hitstop_timer)
		assert(jc.last_sparks_node is GPUParticles3D and jc.last_sparks_node.amount == 28, "Expected 28 heavy GPUParticles3D sparks")
		assert(jc.last_blood_node is GPUParticles3D and jc.last_blood_node.amount == 24, "Expected 24 heavy GPUParticles3D blood drops")
		assert(Vector2(live_en.velocity.x, live_en.velocity.z).length() <= 0.05, "Expected zero horizontal knockback on heavy hit")

		player.weapon_hitbox.deactivate()
		cfsm.reset_to_idle()
		player.anim_controller.sync_time_scale()
		live_en.local_hitstop_timer = 0.0
		var base_kb_len: float = Vector2(live_en.velocity.x, live_en.velocity.z).length()
		live_en.velocity = Vector3.ZERO

		# 9. Verify Kupsztal Trigger (Devil Form under [E]): requires 100%, +50% DMG, burning overhead bar, fire particles, stronger knockback
		assert(hud.get("dt_overhead_root") != null and hud.get("dt_overhead_fire") != null and hud.get("ppm_cd_panel") != null, "Expected overhead Trigger & PPM cooldown UI nodes")
		PmcState.dt_active = false
		PmcState.dt_gauge = 60.0
		assert(not PmcState.toggle_devil_trigger(), "Devil Form must require 100% charge")
		PmcState.dt_gauge = PmcState.max_dt
		var dmg_before_dt: float = PmcState.get_base_sword_dmg()
		assert(PmcState.toggle_devil_trigger() and PmcState.dt_active, "Expected Devil Form activation at 100%")
		var dmg_in_dt: float = PmcState.get_base_sword_dmg()
		assert(is_equal_approx(dmg_in_dt / maxf(0.01, dmg_before_dt), 1.50), "Expected exact +50%% DMG in Devil Form, got ratio %f" % (dmg_in_dt / dmg_before_dt))

		jc.last_devil_fire_node = null
		player.weapon_hitbox.activate(ca5)
		assert(player.weapon_hitbox.process_overlap(live_en.body_hurtbox), "Expected devil fiery hit_landed on enemy")
		assert(jc.last_devil_fire_node is GPUParticles3D, "Expected fiery GPUParticles3D burst in Devil Form")
		var devil_kb_len: float = Vector2(live_en.velocity.x, live_en.velocity.z).length()
		assert(devil_kb_len <= 0.05, "Expected zero horizontal knockback in Devil Form (got %f)" % devil_kb_len)
		# Verify auto-attack gap-close lunge ("doskakiwanie") snaps toward fresh live enemy 5.0m away
		var lunge_en: DmcToiletEnemy3D = wave_dir.active_enemies[1]
		assert(lunge_en != null and lunge_en.is_alive(), "Expected live enemy for gap-close test")
		lunge_en.position = Vector3(0.0, 0.0, -155.0)
		player.position = Vector3(0.0, 0.0, -150.0)
		player.rotation.y = 0.0
		player.locked_enemy = lunge_en
		player.active_move = ""; player.is_dodging = false; player.skill_anim_timer = 0.0; player.velocity = Vector3.ZERO
		if player.combat_fsm != null: player.combat_fsm.reset_to_idle()
		assert(player.action_fsm_combo_attack(), "Expected gap-close combo attack to start")
		assert(player._lunge_timer > 0.0 and player._lunge_speed > 8.0, "Expected snappy auto-attack gap-close lunge (timer=%f, speed=%f, en_alive=%s)" % [player._lunge_timer, player._lunge_speed, str(lunge_en.is_alive())])
		player.locked_enemy = null
		player._lunge_timer = 0.0; player._lunge_target = null
		PmcState.dt_active = false
		PmcState.emit_signal("dt_changed", false)

		player.weapon_hitbox.deactivate()
		cfsm.reset_to_idle()
		player.anim_controller.sync_time_scale()
		live_en.local_hitstop_timer = 0.0
		live_en.velocity = Vector3.ZERO
		jc.trauma = 0.0
		jc.last_shake_offset = Vector2.ZERO
		jc.set_physics_process(true)
		dummy.queue_free()

	elif _smoke_frames == 12:
		# 6. Verify CoinPickup3D + 35-kill Boss trigger + Hub + Save/Load persistence!
		var coins_before: int = PmcState.orbs
		CoinPickup3D.spawn_burst(arena, Vector3.ZERO, 4, 4, false)
		var coin_nodes: Array = get_tree().get_nodes_in_group("coins")
		assert(coin_nodes.size() >= 4, "Expected physical 3D coin pickups")
		for c in coin_nodes:
			c.call("force_collect")
		assert(PmcState.orbs >= coins_before + 4, "Expected coins collected into PmcState.orbs")

		wave_dir.start_arena_run()
		assert(wave_dir.active_enemies.size() >= 8, "Expected 8 simultaneous mobs on Arena start")
		var triggered: bool = false
		for _k in range(35):
			if PmcState.register_mob_kill():
				triggered = true
		assert(triggered and PmcState.kills_for_boss == 35, "Expected 35/35 kills to trigger Boss")
		wave_dir._trigger_boss_encounter()
		assert(wave_dir.boss_active and wave_dir.active_enemies[0].is_boss, "Expected Boss spawned at 100%")
		var b_ward: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		b_ward.take_hit(40.0, 220.0, Vector3.ZERO, 0.0, true)
		assert(b_ward.is_poise_broken, "Boss Poise Break failed")
		player.position = b_ward.global_position + Vector3(0, 0, 2.0)
		player.action_critical_riposte(b_ward)
		assert(player.active_move == "critical_riposte", "Critical Riposte failed")
		player.active_move = ""; player._riposte_cam_timer = 0.0
		player._slowmo = 0.0; Engine.time_scale = 1.0

		enter_hub("SMOKE HUB")
		assert(PmcState.in_hub and hub.visible and not arena.visible, "Expected Sanctuary Hub active")
		assert(get_tree().get_nodes_in_group("hub_interactables").size() >= 4, "Expected 3 NPCs + Portal in Hub")
		assert(PmcState.upgrade_eq("dual"), "Forge upgrade failed")
		PmcState.mouse_sens = 1.45
		PmcState.save_to_disk()
		var ld: Dictionary = SaveManager.load_state()
		assert(int(ld.get("dual_lv", 1)) >= 2, "Save/Load dual_lv failed")
		assert(ld.get("owned_weapons", []) == ["dual"], "Save/Load owned_weapons must be dual only")
		assert("apocalypse_judgment" in ld.get("unlocked_skills", []), "Save/Load epic skill failed")
		assert(String(ld.get("equipped_armor", "")) == "armor_iron_sewer", "Save/Load armor failed")
		assert(is_equal_approx(float(ld.get("mouse_sens", 1.0)), 1.45), "Save/Load camera settings failed")
		SaveManager.wipe_save()

		enter_arena()
		assert(not PmcState.in_hub and arena.visible and not hub.visible, "Expected return to Arena")

		# 10. Verify Android TouchControlsOverlay (hidden by default on desktop, debug toggle, joystick, purchased skills strip, callbacks)
		assert(touch_controls != null, "Expected TouchControlsOverlay node attached")
		assert(not touch_controls.visible and hud.bottom_dock.visible, "Touch UI must stay hidden on desktop by default")
		touch_controls.set_debug_enabled(true)
		assert(touch_controls.visible and not hud.bottom_dock.visible, "Debug toggle must show Touch UI and hide desktop bottom_dock")
		assert(touch_controls.get_visible_skill_buttons().size() == PmcData.SHOP_SKILL_ORDER.size(), "All purchased shop skills must appear on touch skill bar")
		player.touch_move_vec = Vector2(0.0, -1.0)
		assert(player._move_vec().y <= -0.9, "Virtual joystick input must drive player._move_vec()")
		player.action_touch_attack()
		player.action_touch_claw()
		player.action_touch_dodge()
		player.action_jump()
		PmcState.dt_gauge = PmcState.max_dt
		PmcState.dt_active = false
		player.trigger_dt_toggle()
		PmcState.dt_active = false
		PmcState.emit_signal("dt_changed", false)
		touch_controls.set_debug_enabled(false)
		assert(not touch_controls.visible and hud.bottom_dock.visible and player.touch_move_vec == Vector2.ZERO, "Disabling Touch UI must restore desktop bottom_dock and zero joystick")
		player.active_move = ""; player.is_dodging = false; player.velocity = Vector3.ZERO; player.position.y = 0.0
		if player.combat_fsm != null: player.combat_fsm.reset_to_idle()
	elif _smoke_frames == 14:
		# 6. STRICT ETAP 1 ANTI-LEVITATION TEST: 5-hit grounded dual-dagger combo directly facing enemies!
		wave_dir.spawn_showcase_enemies(["butcher", "shieldbearer", "titan"])
		var target_en: DmcToiletEnemy3D = wave_dir.active_enemies[0]
		player.action_switch_weapon("dual")
		player.position = Vector3(target_en.global_position.x, 0.0, target_en.global_position.z + 1.45)
		player.velocity = Vector3.ZERO
		player.locked_enemy = target_en
		player.combo_idx = 0; player.pause_stage = 0; player.active_move = ""
		player.action_light_attack()
	elif _smoke_frames in [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28]:
		if player.active_move == "":
			player.action_light_attack()
		assert(player.position.y <= 0.05, "LEVITATION BUG: player.position.y=%f during %s" % [player.position.y, player.active_move])
		assert(player.velocity.y <= 0.05, "LEVITATION BUG: player.velocity.y=%f during %s" % [player.velocity.y, player.active_move])
		var py: float = (player.rig["pelvis"] as Node3D).position.y
		assert(py <= 0.96, "FOOT FLOAT BUG: pelvis.y=%f during %s" % [py, player.active_move])
	elif _smoke_frames == 29:
		# 11. Verify Shift dash responsiveness, high burst speed, ~5-6m distance, and grounded Y
		player.locked_enemy = null
		player.active_move = ""; player.is_dodging = false; player.skill_anim_timer = 0.0
		if player.combat_fsm != null: player.combat_fsm.reset_to_idle()
		wave_dir._clear_enemies()
		player.position = Vector3(0.0, 0.0, 88.0)
		player.rotation.y = 0.0; player.cam_yaw = 0.0; player.velocity = Vector3.ZERO
		PmcState.stamina = PmcState.max_stamina
		_smoke_dash_start = player.position
		_smoke_dash_max_spd = 0.0
		_smoke_dash_done = false
		var dodge_ok: bool = player.action_fsm_dodge(false)
		assert(dodge_ok, "Expected Shift action_fsm_dodge(false) to start")
		assert(player.combat_fsm.current_state == CombatStateMachine.State.DODGE, "Expected FSM state DODGE on Shift")
		if not dodge_ok or player.combat_fsm.current_state != CombatStateMachine.State.DODGE:
			push_error("Shift dash failed to start: dodge_ok=%s state=%d" % [str(dodge_ok), int(player.combat_fsm.current_state)])
			get_tree().quit(2)
			return
	elif _smoke_frames >= 30 and not _smoke_dash_done:
		var spd_now: float = Vector2(player.velocity.x, player.velocity.z).length()
		_smoke_dash_max_spd = maxf(_smoke_dash_max_spd, spd_now)
		assert(player.position.y <= 0.05, "Shift dash levitation bug: y=%f" % player.position.y)
		if player.combat_fsm.current_state != CombatStateMachine.State.DODGE or _smoke_frames >= 120:
			_smoke_dash_done = true
			var dash_dist: float = Vector2(player.position.x - _smoke_dash_start.x, player.position.z - _smoke_dash_start.z).length()
			print("DASH_DIAG: dist=%.2f max_spd=%.2f state=%d end_pos=%s ts=%.2f frames=%d" % [dash_dist, _smoke_dash_max_spd, int(player.combat_fsm.current_state), str(player.position), Engine.time_scale, _smoke_frames])
			if _smoke_dash_max_spd < 24.0 or dash_dist < 4.5:
				push_error("Shift dash check failed: dist=%.2f max_spd=%.2f" % [dash_dist, _smoke_dash_max_spd])
				get_tree().quit(2)
				return
			# 12. Verify Title Screen overlay & all 4 buttons + HUD Tip popup card
			assert(title_screen != null and title_screen.btn_play != null and title_screen.btn_hub != null and title_screen.btn_controls != null and title_screen.btn_quit != null, "Expected TitleScreenOverlay with all 4 buttons")
			hud.call("show_tip", "TEST TIP", "Atakuj wrogów sztyletami [LPM], aby nabijać pasek demona.", 5.0)
			assert((hud.get("tip_root") as Control).visible, "Expected HUD Tip Card visible after show_tip()")
			print("SMOKE_TEST_OK")
			get_tree().quit(0)

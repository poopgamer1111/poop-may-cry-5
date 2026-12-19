class_name DmcPlayer3D
extends CharacterBody3D

signal open_divinity_requested
signal interact_hub_requested(target_id: String)

var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var rig: Dictionary = {}
var combat_fsm: CombatStateMachine = null
var anim_controller: CombatAnimationController = null
var juice_controller: CombatJuiceController = null
var weapon_hitbox: Hitbox3D = null
var weapon_hitbox_l: Hitbox3D = null
var weapon_hitbox_area: Area3D = null
var weapon_hitbox_shape: CollisionShape3D = null
var weapon_hitbox_shape_l: CollisionShape3D = null
var body_hurtbox: Hurtbox3D = null
var body_hurtbox_shape: CollisionShape3D = null
var starter_attacks: Array[AttackData] = []
var _last_dagger_step: int = 0
var mats_ref: Dictionary = {}
var coil_mesh_ref: Mesh
var sword_trail: SwordTrail3D
var sword_trail_l: SwordTrail3D

var cam_yaw: float = 0.0
var cam_pitch: float = -0.26
var _cam_yaw_smooth: float = 0.0
var _cam_pitch_smooth: float = -0.26
var _last_manual_cam_t: float = -10.0
var _lock_flick_cd: float = 0.0
var locked_enemy: DmcToiletEnemy3D = null
var ui_blocking: bool = false

var move_speed: float = 9.8
var jumps_left: int = 2
var air_hang_timer: float = 0.0
var _coyote_timer: float = 0.0
var _was_on_floor: bool = true
var _prev_vel_y: float = 0.0
var _ripple_cd: float = 0.0
var _air_lifts_used: int = 0
var _arc_pending: bool = false
var _arc_delay: float = 0.0
var _arc_move_id: String = ""

# Combat State Machine (Elden Ring Weight & Posture x DMC5 Fluidity)
var active_move: String = ""
var move_timer: float = 0.0
var move_total_dur: float = 0.25
var _move_meta: Dictionary = {}
var hits_remaining: int = 0
var next_hit_timer: float = 0.0
var queued_light: bool = false
var _buf_action: String = ""
var _buf_timer: float = 0.0
var helm_plunging: bool = false
var _riposte_cam_timer: float = 0.0

var charging_heavy: bool = false
var charge_timer: float = 0.0
var charge_flash_done: bool = false

var combo_idx: int = 0
var pause_elapsed: float = 0.0
var pause_stage: int = 0
var _pause_glint_done: bool = false
var combo_c_step: int = 0
var air_combo_idx: int = 0

var parry_timer: float = 0.0
var perfect_parry_window: float = 0.0
var parry_counter_timer: float = 0.0
var taunt_timer: float = 0.0
var _taunt_anim: String = "taunt"
var weapon_switch_anim: float = 0.0
var land_soft_timer: float = 0.0
var land_heavy_timer: float = 0.0
var hurt_timer: float = 0.0
var _hurt_anim: String = "hurt"
var _hurt_dur: float = 0.22
var double_jump_timer: float = 0.0
var enemy_step_timer: float = 0.0
var air_trick_timer: float = 0.0
var dt_transform_timer: float = 0.0
var victory_timer: float = 0.0
var idle_flourish_timer: float = 0.0
var _idle_hold_timer: float = 0.0
var _run_hold_timer: float = 0.0

var pending_skill_id: String = ""
var skill_anim_name: String = ""
var skill_anim_timer: float = 0.0
var skill_anim_dur: float = 0.35
var skill_release_timer: float = 0.0

var is_dodging: bool = false
var dodge_is_roll: bool = false
var dodge_timer: float = 0.0
var dodge_total_dur: float = 0.24
var dodge_anim: String = "dodge_fwd"
var _last_dodge_press_t: float = -10.0
var iframe_timer: float = 0.0
var dodge_dir: Vector3 = Vector3.FORWARD
var _fsm_dodge_mid_ghost: bool = false
var stinger_timer: float = 0.0

var _t: float = 0.0
var _hitstop: float = 0.0
var _slowmo: float = 0.0
var _shake: float = 0.0
var _shake_dir: Vector2 = Vector2(1.0, 0.4)
var _fov_kick: float = 0.0
var _turn_lean: float = 0.0
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_ui_active: bool = false
var _lunge_target: DmcToiletEnemy3D = null
var _lunge_timer: float = 0.0
var _lunge_total: float = 0.0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _lunge_speed: float = 0.0
var _lunge_stop_dist: float = 1.55

func setup(mats: Dictionary) -> void:
	mats_ref = mats
	coil_mesh_ref = SculptedMeshes.get_glb_mesh("res://assets/models/poop_coil_hd.glb")
	add_to_group("player")
	position = Vector3(0, 0.0, 9.5)
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(46.0)
	floor_stop_on_slope = true

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.40; cap.height = 1.78
	cs.shape = cap; cs.position = Vector3(0, 0.89, 0)
	add_child(cs)

	rig = SculptedMeshes.create_hero_rig(mats)
	SculptedMeshes.set_hero_weapon(rig, PmcState.active_weapon)
	add_child(rig["root"])

	# AGENTS.md Dual Hitbox3D (Layer 4 PlayerHitbox -> Layer 6 EnemyHurtbox) on right & left dagger sockets
	weapon_hitbox = Hitbox3D.new()
	weapon_hitbox.name = "WeaponHitboxR"
	weapon_hitbox.owner_actor = self
	weapon_hitbox.configure_layers(8, 32)
	(rig["weapon_socket"] as Node3D).add_child(weapon_hitbox)
	weapon_hitbox_area = weapon_hitbox

	weapon_hitbox_shape = CollisionShape3D.new()
	weapon_hitbox_shape.name = "WeaponHitboxShapeR"
	var hb_cap := CapsuleShape3D.new()
	hb_cap.radius = 0.42
	hb_cap.height = 1.65
	weapon_hitbox_shape.shape = hb_cap
	weapon_hitbox_shape.position = Vector3(0.0, 0.85, 0.0)
	weapon_hitbox_shape.disabled = true
	weapon_hitbox.add_child(weapon_hitbox_shape)
	weapon_hitbox.collision_shape = weapon_hitbox_shape

	weapon_hitbox_l = Hitbox3D.new()
	weapon_hitbox_l.name = "WeaponHitboxL"
	weapon_hitbox_l.owner_actor = self
	weapon_hitbox_l.configure_layers(8, 32)
	(rig["weapon_socket_l"] as Node3D).add_child(weapon_hitbox_l)

	weapon_hitbox_shape_l = CollisionShape3D.new()
	weapon_hitbox_shape_l.name = "WeaponHitboxShapeL"
	var hb_cap_l := CapsuleShape3D.new()
	hb_cap_l.radius = 0.42
	hb_cap_l.height = 1.65
	weapon_hitbox_shape_l.shape = hb_cap_l
	weapon_hitbox_shape_l.position = Vector3(0.0, 0.85, 0.0)
	weapon_hitbox_shape_l.disabled = true
	weapon_hitbox_l.add_child(weapon_hitbox_shape_l)
	weapon_hitbox_l.collision_shape = weapon_hitbox_shape_l

	# Separate body Hurtbox3D (Layer 5 PlayerHurtbox -> Layer 7 EnemyHitbox)
	body_hurtbox = Hurtbox3D.new()
	body_hurtbox.name = "PlayerHurtbox"
	body_hurtbox.owner_actor = self
	body_hurtbox.configure_layers(16, 64)
	add_child(body_hurtbox)

	body_hurtbox_shape = CollisionShape3D.new()
	body_hurtbox_shape.name = "PlayerHurtboxShape"
	var hrb_cap := CapsuleShape3D.new()
	hrb_cap.radius = 0.42
	hrb_cap.height = 1.78
	body_hurtbox_shape.shape = hrb_cap
	body_hurtbox_shape.position = Vector3(0.0, 0.89, 0.0)
	body_hurtbox.add_child(body_hurtbox_shape)
	body_hurtbox.collision_shape = body_hurtbox_shape

	combat_fsm = CombatStateMachine.new()
	combat_fsm.name = "CombatStateMachine"
	combat_fsm.weapon_hitbox = weapon_hitbox
	combat_fsm.weapon_hitbox_l = weapon_hitbox_l
	combat_fsm.weapon_hitbox_shape = weapon_hitbox_shape
	body_hurtbox.combat_fsm = combat_fsm
	add_child(combat_fsm)

	starter_attacks.clear()
	for atk_path in [
		"res://resources/attacks/dagger_1.tres",
		"res://resources/attacks/dagger_2.tres",
		"res://resources/attacks/dagger_3.tres",
		"res://resources/attacks/dagger_4.tres",
		"res://resources/attacks/dagger_5.tres",
	]:
		if ResourceLoader.exists(atk_path):
			var res_atk := load(atk_path) as AttackData
			if res_atk != null:
				starter_attacks.append(res_atk)

	combat_fsm.combo_attacks = starter_attacks.duplicate()
	combat_fsm.combo_step_changed.connect(func(step_idx: int, _atk: AttackData): _last_dagger_step = step_idx + 1)
	combat_fsm.phase_changed.connect(_on_fsm_phase_changed)
	combat_fsm.dodge_started.connect(_on_fsm_dodge_started)
	weapon_hitbox.hit_landed.connect(_on_dagger_hit_landed)
	weapon_hitbox_l.hit_landed.connect(_on_dagger_hit_landed)
	anim_controller = CombatAnimationController.new()
	anim_controller.name = "CombatAnimationController"
	add_child(anim_controller)
	anim_controller.setup(self, combat_fsm, starter_attacks)

	camera_pivot = Node3D.new(); camera_pivot.top_level = true; camera_pivot.position = position + Vector3(0, 1.54, 0); add_child(camera_pivot)
	spring_arm = SpringArm3D.new(); spring_arm.spring_length = 5.0; spring_arm.margin = 0.35; spring_arm.collision_mask = 1
	camera_pivot.add_child(spring_arm)
	camera = Camera3D.new(); camera.current = true; camera.fov = PmcState.camera_fov
	spring_arm.add_child(camera)

	juice_controller = CombatJuiceController.new()
	juice_controller.name = "CombatJuiceController"
	add_child(juice_controller)
	juice_controller.setup(self, combat_fsm, anim_controller, camera, spring_arm, weapon_hitbox, weapon_hitbox_l)

	PmcState.dt_changed.connect(func(act: bool):
		SculptedMeshes.set_hero_devil_visuals(rig, mats_ref, act)
	)
	PmcState.weapon_changed.connect(_on_weapon_changed)
	PmcState.player_died.connect(_on_died)
	call_deferred("_attach_sword_trails")
	if not PmcState.is_smoke_mode() and not PmcState.is_capture_mode():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _attach_sword_trails() -> void:
	sword_trail = SwordTrail3D.new()
	add_child(sword_trail)
	sword_trail_l = SwordTrail3D.new()
	add_child(sword_trail_l)
	_sync_trail_markers()

func _sync_trail_markers() -> void:
	if sword_trail == null:
		return
	var wcfg: Dictionary = PmcData.WEAPONS["dual"]
	sword_trail.set_style_colors(wcfg["core"], wcfg["tail"])
	sword_trail.hilt_marker = rig["dual_r_hilt"]
	sword_trail.tip_marker = rig["dual_r_tip"]
	if sword_trail_l != null:
		sword_trail_l.set_style_colors(wcfg["core"], wcfg["tail"])
		sword_trail_l.hilt_marker = rig["blade_l_hilt"]
		sword_trail_l.tip_marker = rig["blade_l_tip"]

func _on_fsm_phase_changed(phase: CombatStateMachine.State, attack: AttackData) -> void:
	if phase == CombatStateMachine.State.WINDUP and attack != null:
		_trigger_attack_gap_close(8.2)
		return
	if phase != CombatStateMachine.State.ACTIVE or attack == null:
		return
	var step: int = maxi(1, _last_dagger_step)
	var devil_on: bool = PmcState.dt_active
	if devil_on:
		AudioManager.play_sfx("combo_5" if step >= 4 else "slash_heavy", 0.05)
	else:
		AudioManager.play_sfx("combo_%d" % clampi(step, 1, 5), 0.06)
	var parent3d := get_parent() as Node3D
	if parent3d != null:
		var tilt := Vector3(0.0, 0.0, 20.0 if step == 1 else (-22.0 if step == 2 else (36.0 if step == 3 else (8.0 if step == 4 else 88.0))))
		var arc_r: float = (2.6 + float(step) * 0.14) * (1.22 if devil_on else 1.0)
		var arc_deg: float = 310.0 if step == 4 else 165.0
		var rev: bool = (step % 2 == 1)
		var core_c := Color("#FFE474") if devil_on else Color("#F5A2BE")
		var tail_c := Color("#FF2A04") if devil_on else Color("#A8143A")
		SlashVfx3D.spawn_slash_arc(parent3d, global_position + Vector3(0.0, 1.15, 0.0), rotation.y, tilt, arc_r, arc_deg, rev, 0.22 if devil_on else 0.20, core_c, tail_c)
		if step == 3 or step == 5:
			SlashVfx3D.spawn_slash_arc(parent3d, global_position + Vector3(0.0, 1.15, 0.0), rotation.y, Vector3(0.0, 0.0, -tilt.z), arc_r, arc_deg, not rev, 0.24 if devil_on else 0.22, core_c, tail_c)
		if devil_on:
			SlashVfx3D.spawn_impact_light(parent3d, global_position + (-transform.basis.z * 1.4) + Vector3(0.0, 1.25, 0.0), Color("#FF5A14"), 3.2, 0.16)

func _on_dagger_hit_landed(target: Node3D, _hurtbox: Hurtbox3D, attack: AttackData, hit_pos: Vector3) -> void:
	if target == null or not is_instance_valid(target) or attack == null:
		return
	if target is DmcToiletEnemy3D:
		var en := target as DmcToiletEnemy3D
		if not en.is_alive():
			return
		var devil_on: bool = PmcState.dt_active
		var dmg_mult: float = PmcState.get_base_sword_dmg() / 28.0
		var final_dmg: float = attack.damage * dmg_mult
		var poise_dmg: float = (18.0 + attack.damage * 0.45) * (1.35 if devil_on else 1.0)
		var is_heavy: bool = (attack.damage >= 42.0)
		var push_dir: Vector3 = (en.global_position - global_position); push_dir.y = 0.0
		if push_dir.length_squared() < 0.0001: push_dir = -transform.basis.z
		en.take_hit(final_dmg, poise_dmg, push_dir.normalized(), 0.0, is_heavy or devil_on)
		if devil_on:
			AudioManager.play_sfx("hit_crit", 0.06)
			AudioManager.play_sfx("helm_breaker" if is_heavy else "hit_heavy", 0.07)
			SlashVfx3D.spawn_impact_light(get_parent() as Node3D, hit_pos, Color("#FF5A14"), 3.6, 0.18)
		else:
			AudioManager.play_sfx("hit_heavy" if is_heavy else "hit_light", 0.07)
		PmcState.register_hit(String(attack.animation_name), attack.name, 22.0 if is_heavy else 14.0, 10.0 if is_heavy else 6.0)

func _on_weapon_changed(wid: String) -> void:
	SculptedMeshes.set_hero_weapon(rig, wid)
	_sync_trail_markers()

func _on_died() -> void:
	_clear_combat_states()
	PmcState.recalc_stats(true)

func _clear_combat_states() -> void:
	if combat_fsm != null:
		combat_fsm.reset_to_idle()
	active_move = ""; _move_meta = {}; is_dodging = false; dodge_is_roll = false
	parry_timer = 0.0; parry_counter_timer = 0.0
	taunt_timer = 0.0; hurt_timer = 0.0; land_heavy_timer = 0.0; land_soft_timer = 0.0
	double_jump_timer = 0.0; enemy_step_timer = 0.0; air_trick_timer = 0.0
	dt_transform_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
	charging_heavy = false; charge_timer = 0.0; PmcState.charge_ratio = 0.0
	skill_anim_timer = 0.0; pending_skill_id = ""; stinger_timer = 0.0
	_riposte_cam_timer = 0.0
	_lunge_timer = 0.0; _lunge_target = null

func trigger_victory_flourish(_wave_num: int = 0) -> void:
	if active_move == "" and not is_dodging and hurt_timer <= 0.0 and parry_timer <= 0.0:
		victory_timer = 1.25
		_idle_hold_timer = 0.0

func trigger_dt_toggle() -> void:
	var was_dt: bool = PmcState.dt_active
	if PmcState.toggle_devil_trigger() and not was_dt:
		_clear_combat_states()
		dt_transform_timer = 0.52
		iframe_timer = maxf(iframe_timer, 0.55)
		_shake = maxf(_shake, 0.34); _shake_dir = Vector2(0.4, 1.0)
		_fov_kick = maxf(_fov_kick, 7.5)
		SlashVfx3D.spawn_dt_burst(get_parent() as Node3D, global_position + Vector3(0, 1.0, 0))
		HeroAnimator.apply_shockwave_impulse(rig, 34.0)

func _buffer(act: String) -> void:
	_buf_action = act
	_buf_timer = 0.25

func _consume_buffer() -> bool:
	if _buf_action == "" or _buf_timer <= 0.0:
		return false
	var act: String = _buf_action
	_buf_action = ""; _buf_timer = 0.0
	if act == "light": action_light_attack()
	elif act == "whirlwind": action_sword_whirlwind()
	elif act == "heavy": action_heavy_launcher()
	elif act == "dodge": action_trickster_dash(false)
	elif act == "roll": action_trickster_dash(true)
	elif act == "parry": action_royal_parry()
	elif act == "jump": action_jump()
	elif act.begins_with("skill:"): action_skill(act.substr(6))
	elif act.begins_with("switch:"): action_switch_weapon(act.substr(7))
	return true

func _move_progress() -> float:
	return 1.0 - clampf(move_timer / maxf(0.05, move_total_dur), 0.0, 1.0)

func _in_cancel_window(allow_early_parry: bool = false) -> bool:
	if active_move == "":
		return true
	var cancel_at: float = float(_move_meta.get("cancel_at", 0.58))
	if allow_early_parry:
		cancel_at = maxf(0.26, cancel_at - 0.16)
	return _move_progress() >= cancel_at

func _input(event: InputEvent) -> void:
	if ui_blocking:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		if locked_enemy != null and _lock_flick_cd <= 0.0 and absf(mm.relative.x) > 54.0:
			_lock_flick_cd = 0.28
			toggle_lock_on(true)
		else:
			cam_yaw -= mm.relative.x * 0.0040 * PmcState.mouse_sens
			cam_pitch = clampf(cam_pitch - mm.relative.y * 0.0034 * PmcState.mouse_sens, -1.05, 0.34)
		_last_manual_cam_t = _t
	elif event is InputEventMouseButton:
		if touch_ui_active:
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif is_on_floor() and active_move == "" and skill_anim_timer <= 0.0 and PmcState.guard_counter_window <= 0.0:
				action_fsm_combo_attack()
			else:
				action_light_attack()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			if PmcState.guard_counter_window > 0.0:
				action_guard_counter()
			elif not is_on_floor() and position.y > 0.55:
				action_heavy_launcher()
			else:
				action_skill("claw_waves")
		elif mb.pressed:
			if mb.button_index == MOUSE_BUTTON_MIDDLE:
				toggle_lock_on(false)
	elif event is InputEventKey:
		var ek := event as InputEventKey
		if ek.pressed and not ek.echo:
			match ek.keycode:
				KEY_SPACE: action_jump()
				KEY_SHIFT:
					if is_on_floor() and skill_anim_timer <= 0.0: action_fsm_dodge(false)
					else: action_trickster_dash(false)
				KEY_CTRL:
					if is_on_floor() and active_move == "" and skill_anim_timer <= 0.0: action_fsm_dodge(true)
					else: action_trickster_dash(true)
				KEY_G, KEY_ALT: action_royal_parry()
				KEY_Z: action_taunt()
				KEY_E:
					if PmcState.in_hub:
						var hi: Dictionary = get_hub_interactable()
						if not hi.is_empty():
							emit_signal("interact_hub_requested", String(hi["id"]))
					elif is_near_statue():
						emit_signal("open_divinity_requested")
					else:
						trigger_dt_toggle()
				KEY_Q: action_skill("phantom_stinger")
				KEY_R: action_skill("crimson_vortex")
				KEY_C: action_skill("dimension_rend")
				KEY_T: action_skill("abyss_rain")
				KEY_X: action_skill("apocalypse_judgment")
				KEY_F:
					var rip_f := get_riposte_target()
					if rip_f != null: action_critical_riposte(rip_f)
				KEY_V: trigger_dt_toggle()
				KEY_TAB: toggle_lock_on(true)

func is_near_statue() -> bool:
	for s in get_tree().get_nodes_in_group("divinity_statue"):
		if is_instance_valid(s) and (s as Node3D).global_position.distance_to(global_position) < 4.5:
			return true
	return false

func get_hub_interactable() -> Dictionary:
	if not PmcState.in_hub:
		return {}
	var best_id: String = ""
	var best_label: String = ""
	var best_d: float = 4.2
	for h in get_tree().get_nodes_in_group("hub_interactables"):
		if is_instance_valid(h) and h is Node3D:
			var d: float = (h as Node3D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best_id = String(h.get_meta("interact_id", ""))
				best_label = String(h.get_meta("interact_label", best_id))
	if best_id == "":
		return {}
	return {"id": best_id, "label": best_label}

func get_riposte_target() -> DmcToiletEnemy3D:
	var best: DmcToiletEnemy3D = null
	var best_d: float = 3.5
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is DmcToiletEnemy3D:
			var en := e as DmcToiletEnemy3D
			if en.is_alive() and en.is_poise_broken:
				var d: float = en.global_position.distance_to(global_position)
				if d < best_d:
					best_d = d; best = en
	return best

func cycle_weapon(_dir: int) -> void:
	pass

func action_switch_weapon(_wid: String) -> void:
	PmcState.switch_weapon("dual")

func _nearest_enemy(max_r: float = 6.0) -> DmcToiletEnemy3D:
	var best: DmcToiletEnemy3D = null
	var best_d: float = max_r
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
			var d: float = (e as Node3D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d; best = e as DmcToiletEnemy3D
	return best

func _best_directional_enemy(max_r: float = 6.8) -> DmcToiletEnemy3D:
	var inp: Vector2 = _move_vec()
	if inp.length_squared() < 0.04:
		return _nearest_enemy(max_r)
	var want_dir: Vector3 = (Basis(Vector3.UP, cam_yaw) * Vector3(inp.x, 0.0, inp.y)).normalized()
	var best: DmcToiletEnemy3D = null
	var best_score: float = -999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
			var diff: Vector3 = (e as Node3D).global_position - global_position
			diff.y = 0.0
			var d: float = diff.length()
			if d <= max_r:
				var align: float = want_dir.dot(diff.normalized()) if d > 0.1 else 1.0
				var score: float = align * 4.5 - d * 0.45
				if score > best_score:
					best_score = score; best = e as DmcToiletEnemy3D
	return best

func _has_live_boss() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is DmcToiletEnemy3D:
			var en := e as DmcToiletEnemy3D
			if en.is_boss and en.is_alive():
				return true
	return false

func _trigger_attack_gap_close(max_range: float = 8.2) -> void:
	var tgt: DmcToiletEnemy3D = null
	if locked_enemy != null and is_instance_valid(locked_enemy) and locked_enemy.is_alive():
		var ld_v := Vector3(locked_enemy.global_position.x - global_position.x, 0.0, locked_enemy.global_position.z - global_position.z)
		if ld_v.length() <= max_range + 2.0:
			tgt = locked_enemy
	if tgt == null:
		tgt = _best_directional_enemy(max_range)
	if tgt == null:
		_lunge_timer = 0.0
		_lunge_target = null
		return
	var te := Vector3(tgt.global_position.x - global_position.x, 0.0, tgt.global_position.z - global_position.z)
	var d: float = te.length()
	if d > 0.01:
		rotation.y = atan2(-te.x, -te.z)
	var stop_d: float = 0.85 + 0.55 * tgt.enemy_scale
	if d > stop_d + 0.12 and d <= max_range:
		var gap: float = minf(d - stop_d, 6.8)
		_lunge_target = tgt
		_lunge_dir = te / d
		_lunge_stop_dist = stop_d
		_lunge_total = clampf(0.085 + gap * 0.018, 0.09, 0.20)
		_lunge_timer = _lunge_total
		_lunge_speed = (gap / _lunge_total) * 1.48
		if gap >= 0.9:
			_fov_kick = maxf(_fov_kick, clampf(gap * 0.95, 2.4, 5.6))
			SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#FF5A14") if PmcState.dt_active else Color("#E83C6C"))
			_emit_ground_ripple(global_position)
			if gap >= 1.6:
				AudioManager.play_sfx("trickster_dash", 0.12)
	else:
		_lunge_timer = 0.0
		_lunge_target = null

func _auto_face_target() -> void:
	var tgt: DmcToiletEnemy3D = locked_enemy if (locked_enemy != null and is_instance_valid(locked_enemy)) else _best_directional_enemy(6.8)
	if tgt != null:
		var te: Vector3 = tgt.global_position - global_position
		te.y = 0.0
		if te.length_squared() > 0.01:
			rotation.y = atan2(-te.x, -te.z)

func _is_aerial_move(mid: String) -> bool:
	return mid in ["air_1", "air_2", "air_3", "air_4", "dual_air_1", "dual_air_2", "dual_air_3", "ham_air_1", "ham_air_2", "helm_breaker"]

func _is_grounded_attack() -> bool:
	return (active_move != "" and not _is_aerial_move(active_move)) or skill_anim_timer > 0.0 or stinger_timer > 0.0

func _push_out_enemies_xz() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is DmcToiletEnemy3D):
			continue
		var en := e as DmcToiletEnemy3D
		if not en.is_alive():
			continue
		var dvec := Vector3(position.x - en.global_position.x, 0.0, position.z - en.global_position.z)
		var d: float = dvec.length()
		var min_d: float = 0.34 + 0.45 * en.enemy_scale
		if d < min_d:
			var nrm: Vector3 = (dvec / d) if d > 0.001 else Vector3(0.0, 0.0, 1.0)
			position.x += nrm.x * (min_d - d) * 0.65
			position.z += nrm.z * (min_d - d) * 0.65

func action_fsm_combo_attack() -> bool:
	if combat_fsm == null:
		return false
	if combat_fsm.current_state == CombatStateMachine.State.IDLE:
		_auto_face_target()
	return combat_fsm.request_combo_attack()

func action_fsm_dodge(is_roll: bool = false) -> bool:
	if combat_fsm == null:
		return false
	if not PmcState.is_smoke_mode() and combat_fsm.current_state != CombatStateMachine.State.DODGE and PmcState.stamina < (18.0 if is_roll else 10.0):
		PmcState.push_callout("BRAK STAMINY!", Color("#E84A38"))
		return false
	var inp: Vector2 = _move_vec()
	var dir: Vector3 = (Basis(Vector3.UP, cam_yaw) * Vector3(inp.x, 0.0, inp.y)) if inp.length_squared() > 0.04 else (-transform.basis.z)
	dir.y = 0.0
	var started: bool = combat_fsm.request_dodge(dir, is_roll)
	if started:
		if not PmcState.is_smoke_mode():
			PmcState.consume_stamina(18.0 if is_roll else 10.0)
		active_move = ""; _move_meta = {}; queued_light = false
		charging_heavy = false; PmcState.charge_ratio = 0.0
		skill_anim_timer = 0.0
	return started

func _on_fsm_dodge_started(dir: Vector3, is_roll: bool) -> void:
	_fsm_dodge_mid_ghost = false
	_lunge_timer = 0.0
	_lunge_target = null
	_hitstop = 0.0
	if combat_fsm != null:
		combat_fsm.hitstop_timer = 0.0
	if camera != null:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	iframe_timer = maxf(iframe_timer, combat_fsm.dodge_iframe_duration if combat_fsm != null else 0.24)
	var fd := Vector3(dir.x, 0.0, dir.z)
	if fd.length_squared() > 0.001:
		rotation.y = atan2(-fd.x, -fd.z)
	AudioManager.play_sfx("trickster_dash", 0.08)
	SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#6CC6FF") if is_roll else (Color("#FF5A14") if PmcState.dt_active else Color("#E83C6C")))
	_emit_ground_ripple(global_position)
	if is_roll:
		SlashVfx3D.spawn_water_splash(get_parent() as Node3D, global_position, 14)
	_fov_kick = maxf(_fov_kick, 5.4)

func _physics_process(delta: float) -> void:
	_t += delta
	if _lock_flick_cd > 0.0: _lock_flick_cd -= delta
	if _ripple_cd > 0.0: _ripple_cd -= delta
	if _riposte_cam_timer > 0.0: _riposte_cam_timer -= delta
	if _slowmo > 0.0:
		_slowmo -= delta / maxf(Engine.time_scale, 0.1)
		if _slowmo <= 0.0: Engine.time_scale = 1.0
	var _in_dash_now: bool = is_dodging or (combat_fsm != null and combat_fsm.current_state == CombatStateMachine.State.DODGE)
	if _hitstop > 0.0 and not _in_dash_now:
		_hitstop -= delta
		if camera != null:
			var trem: float = clampf(_hitstop * 2.2, 0.04, 0.16)
			camera.h_offset = sin(_t * 190.0) * _shake_dir.x * trem
			camera.v_offset = cos(_t * 210.0) * _shake_dir.y * trem
		return
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.85)
	if _fov_kick > 0.0:
		_fov_kick = lerpf(_fov_kick, 0.0, 1.0 - exp(-14.0 * delta))

	if locked_enemy != null and (not is_instance_valid(locked_enemy) or not locked_enemy.is_alive() or locked_enemy.global_position.distance_to(global_position) > 32.0):
		locked_enemy = null
	if locked_enemy != null:
		var te: Vector3 = locked_enemy.global_position - global_position
		cam_yaw = lerp_angle(cam_yaw, atan2(-te.x, -te.z), 1.0 - exp(-6.0 * delta))
	elif PmcState.cam_auto_follow and (_t - _last_manual_cam_t) > 0.45:
		var inp_cam: Vector2 = _move_vec()
		if absf(inp_cam.x) > 0.15 and active_move == "" and not charging_heavy:
			cam_yaw -= inp_cam.x * 0.72 * delta

	_cam_yaw_smooth = lerp_angle(_cam_yaw_smooth, cam_yaw, 1.0 - exp(-18.0 * delta))
	_cam_pitch_smooth = lerpf(_cam_pitch_smooth, cam_pitch, 1.0 - exp(-18.0 * delta))

	# Cinematic Camera Distance, Riposte Framing & Directional Screen Shake
	var base_fov: float = PmcState.camera_fov
	var has_boss: bool = _has_live_boss()
	var target_len: float = 3.2 if _riposte_cam_timer > 0.0 else (4.4 if charging_heavy else (6.6 if has_boss else 5.0))
	spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, 1.0 - exp(-5.2 * delta))
	var sprinting: bool = (_run_hold_timer >= 0.90 and is_on_floor() and active_move == "")
	var target_fov: float = (base_fov + 8.5 if (stinger_timer > 0.0 or PmcState.dt_active) else (base_fov - 7.0 if _riposte_cam_timer > 0.0 else (base_fov - 5.0 if charging_heavy else (base_fov + 4.5 if sprinting else base_fov)))) + _fov_kick
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-8.0 * delta))
	if _shake > 0.005:
		var jx: float = sin(_t * 68.0) * _shake_dir.x + randf_range(-0.35, 0.35)
		var jy: float = sin(_t * 74.0) * _shake_dir.y + randf_range(-0.35, 0.35)
		camera.h_offset = jx * _shake; camera.v_offset = jy * _shake
	else:
		camera.h_offset = 0.0; camera.v_offset = 0.0
	if juice_controller != null and juice_controller.trauma > 0.001:
		camera.h_offset += juice_controller.last_shake_offset.x
		camera.v_offset += juice_controller.last_shake_offset.y

	if iframe_timer > 0.0: iframe_timer = maxf(0.0, iframe_timer - delta)
	if air_hang_timer > 0.0: air_hang_timer = maxf(0.0, air_hang_timer - delta)
	if perfect_parry_window > 0.0: perfect_parry_window = maxf(0.0, perfect_parry_window - delta)
	if _coyote_timer > 0.0: _coyote_timer = maxf(0.0, _coyote_timer - delta)
	if double_jump_timer > 0.0: double_jump_timer = maxf(0.0, double_jump_timer - delta)
	if enemy_step_timer > 0.0: enemy_step_timer = maxf(0.0, enemy_step_timer - delta)
	if air_trick_timer > 0.0: air_trick_timer = maxf(0.0, air_trick_timer - delta)
	if land_soft_timer > 0.0: land_soft_timer = maxf(0.0, land_soft_timer - delta)
	if _buf_timer > 0.0:
		_buf_timer = maxf(0.0, _buf_timer - delta)
		if _buf_timer <= 0.0: _buf_action = ""

	if ui_blocking:
		velocity = Vector3.ZERO; move_and_slide()
		camera_pivot.global_position = global_position + Vector3(0, 1.54, 0)
		camera_pivot.global_rotation = Vector3(_cam_pitch_smooth, _cam_yaw_smooth, 0.0)
		return

	if active_move == "" and pause_stage > 0:
		pause_elapsed += delta
		var glint_at: float = 0.20 if PmcState.active_weapon != "hammer" else 0.22
		if not _pause_glint_done and pause_elapsed >= glint_at:
			_pause_glint_done = true
			var glint_pos: Vector3 = global_position + Vector3(0, 1.28, 0) + (-transform.basis.z * 0.45)
			var wcfg: Dictionary = PmcData.WEAPONS[PmcState.active_weapon]
			SlashVfx3D.spawn_hilt_glint(get_parent() as Node3D, glint_pos, wcfg["core"])
		if pause_elapsed > 0.85:
			pause_stage = 0; combo_idx = 0; combo_c_step = 0; _pause_glint_done = false

	var anim_name: String = "idle_combat"
	var anim_prog: float = 0.0
	var trail_on: bool = false

	if charging_heavy and is_on_floor():
		_idle_hold_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
		charge_timer += delta
		PmcState.charge_ratio = clampf(charge_timer / 0.38, 0.0, 1.0)
		if charge_timer >= 0.35 and not charge_flash_done:
			charge_flash_done = true
			AudioManager.play_sfx("weapon_switch", 0.04)
			var wcfg: Dictionary = PmcData.WEAPONS[PmcState.active_weapon]
			SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 2.5, wcfg["core"])
		velocity.x = lerpf(velocity.x, 0.0, delta * 12.0); velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)
		anim_name = "charge_stance"; anim_prog = 0.5
	elif dt_transform_timer > 0.0:
		dt_transform_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 12.0); velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)
		anim_name = "dt_transform"; anim_prog = 1.0 - clampf(dt_transform_timer / 0.52, 0.0, 1.0)
		if dt_transform_timer <= 0.25 and _buf_action != "":
			dt_transform_timer = 0.0; _consume_buffer()
		elif dt_transform_timer <= 0.0:
			_consume_buffer()
	elif hurt_timer > 0.0:
		hurt_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 10.0); velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)
		anim_name = _hurt_anim; anim_prog = 1.0 - clampf(hurt_timer / maxf(0.05, _hurt_dur), 0.0, 1.0)
		if hurt_timer <= 0.0:
			_consume_buffer()
	elif parry_counter_timer > 0.0:
		parry_counter_timer -= delta
		velocity.x = 0.0; velocity.z = 0.0
		anim_name = "parry_counter"; anim_prog = 1.0 - clampf(parry_counter_timer / 0.28, 0.0, 1.0)
		trail_on = true
	elif parry_timer > 0.0:
		parry_timer -= delta
		velocity.x = 0.0; velocity.z = 0.0
		anim_name = "parry_guard"; anim_prog = 0.5
		_check_deflect_projectiles()
	elif taunt_timer > 0.0:
		taunt_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 10.0); velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)
		anim_name = _taunt_anim; anim_prog = 1.0 - clampf(taunt_timer / 0.85, 0.0, 1.0)
	elif stinger_timer > 0.0:
		stinger_timer -= delta
		var fwd: Vector3 = -transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
		velocity.x = fwd.x * 27.0; velocity.z = fwd.z * 27.0
		anim_name = "phantom_stinger"; anim_prog = 1.0 - clampf(stinger_timer / 0.30, 0.0, 1.0)
		trail_on = true
		_check_deflect_projectiles()
		if int(stinger_timer * 35.0) != int((stinger_timer + delta) * 35.0):
			SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#A82420"))
		if hits_remaining > 0 and stinger_timer <= 0.14:
			hits_remaining = 0
			var pdmg: float = PmcState.get_skill_dmg("phantom_stinger")
			AudioManager.play_sfx("slash_spin", 0.05)
			SlashVfx3D.spawn_tornado_vortex(get_parent() as Node3D, global_position, 5.2, 1.75)
			SlashVfx3D.spawn_impact_light(get_parent() as Node3D, global_position + Vector3(0, 1.5, 0), Color("#FF4628"), 4.8, 0.38)
			var hit_torn: bool = false
			for e_t in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e_t) and e_t.has_method("is_alive") and e_t.call("is_alive"):
					var ent := e_t as DmcToiletEnemy3D
					if ent.global_position.distance_to(global_position) <= 5.6:
						ent.take_hit(pdmg, 68.0, ent.global_position - global_position, 9.2, true)
						ent.suspend_in_air(9.2, 1.75)
						hit_torn = true
			if hit_torn:
				PmcState.register_hit("phantom_stinger", "Tornado Przebicia", 36.0, 14.0)
				PmcState.push_callout("TORNADO! WYSKOCZ I BIJ W POWIETRZU!", Color("#FF9E38"))
				_shake = maxf(_shake, 0.28); _fov_kick = maxf(_fov_kick, 5.8)
	elif skill_anim_timer > 0.0:
		skill_anim_timer -= delta
		anim_name = skill_anim_name
		anim_prog = 1.0 - clampf(skill_anim_timer / maxf(0.05, skill_anim_dur), 0.0, 1.0)
		velocity.x = lerpf(velocity.x, 0.0, delta * 12.0); velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)
		trail_on = (skill_anim_name != "poop_gun" and skill_anim_name != "crimson_vortex")
		if skill_anim_name == "crimson_vortex" and anim_prog < 0.68:
			_auto_face_target()
			_fov_kick = maxf(_fov_kick, -3.5 * anim_prog)
		if pending_skill_id != "":
			skill_release_timer -= delta
			if skill_release_timer <= 0.0:
				var sid: String = pending_skill_id
				pending_skill_id = ""
				_release_skill_effect(sid)
		if skill_anim_timer <= 0.0:
			SculptedMeshes.update_magic_bow_visual(rig, false, 0.0)
			_consume_buffer()
	elif is_dodging:
		dodge_timer -= delta
		var prog_d: float = 1.0 - clampf(dodge_timer / maxf(0.05, dodge_total_dur), 0.0, 1.0)
		var spd_d: float = lerpf(24.0, 8.2, pow(prog_d, 0.76)) if dodge_is_roll else lerpf(35.0, 10.5, pow(prog_d, 0.72))
		velocity.x = dodge_dir.x * spd_d; velocity.z = dodge_dir.z * spd_d
		anim_name = dodge_anim; anim_prog = prog_d
		if not _fsm_dodge_mid_ghost and prog_d >= 0.38:
			_fsm_dodge_mid_ghost = true
			SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#6CC6FF") if dodge_is_roll else (Color("#FF5A14") if PmcState.dt_active else Color("#FF1E38")))
		if dodge_is_roll:
			_break_nearby_destructibles(global_position, 1.6, dodge_dir)
		if dodge_timer <= 0.0:
			is_dodging = false; dodge_is_roll = false
			_emit_ground_ripple(global_position)
			_consume_buffer()
	elif helm_plunging:
		velocity.x = 0.0; velocity.z = 0.0; velocity.y = -27.5
		var plunge_mv_id: String = active_move if PmcData.MOVES.has(active_move) else "helm_breaker"
		anim_name = plunge_mv_id; anim_prog = 0.5
		trail_on = true
		if is_on_floor():
			helm_plunging = false; active_move = ""; _move_meta = {}; land_heavy_timer = 0.22
			var mv: Dictionary = PmcData.MOVES[plunge_mv_id]
			AudioManager.play_sfx(String(mv["sfx"]), 0.08)
			_shake = 0.40; _shake_dir = Vector2(0.2, 1.0); _fov_kick = 6.5; _hitstop = 0.095
			HeroAnimator.apply_shockwave_impulse(rig, 32.0)
			_emit_ground_ripple(global_position)
			var wcfg: Dictionary = PmcData.WEAPONS[PmcState.active_weapon]
			SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, float(mv["reach"]), wcfg["tail"])
			SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, global_position, float(mv["reach"]), wcfg["tail"])
			_break_nearby_destructibles(global_position, float(mv["reach"]), -transform.basis.z)
			_apply_area_hit(plunge_mv_id, String(mv["name"]), PmcState.get_base_sword_dmg() * float(mv["mult"]), float(mv["poise"]), float(mv["reach"]), 360.0, -10.0, float(mv["style"]), float(mv["dt"]), true, 0.095)
	elif active_move != "":
		move_timer -= delta
		var mv: Dictionary = PmcData.MOVES.get(active_move, {})
		anim_name = String(mv.get("anim", active_move))
		anim_prog = _move_progress()
		# Tight ribbon trail strictly during active swing & follow-through (no windup tangles!)
		trail_on = (anim_prog >= 0.12 and anim_prog <= 0.80)

		if _arc_pending:
			_arc_delay -= delta
			if _arc_delay <= 0.0:
				_arc_pending = false
				_spawn_move_slash_arc(_arc_move_id, false)

		# True Root Motion Curve: Anticipation (slow coil) -> Active (explosive lunge) -> Recovery (heavy brake)
		var lunge: float = float(mv.get("lunge", 3.0))
		var fwd: Vector3 = -transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
		if anim_prog < 0.24:
			velocity.x = fwd.x * lunge * 0.35; velocity.z = fwd.z * lunge * 0.35
		elif anim_prog <= 0.62:
			var burst: float = 1.65 - absf(anim_prog - 0.42) * 1.8
			velocity.x = fwd.x * lunge * burst; velocity.z = fwd.z * lunge * burst
		else:
			velocity.x = lerpf(velocity.x, 0.0, delta * 16.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 16.0)

		_check_deflect_projectiles()
		if hits_remaining > 0:
			next_hit_timer -= delta
			if next_hit_timer <= 0.0:
				hits_remaining -= 1
				var hit_m: String = active_move
				if hit_m in ["combo_7", "combo_8", "combo_10", "sword_whirlwind"] and hits_remaining == 0:
					_spawn_move_slash_arc(hit_m, true)
				if hit_m == "combo_9":
					SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position + (-transform.basis.z * 2.2), 3.6, Color("#F0C278"))
				next_hit_timer = 0.28 if hit_m == "critical_riposte" else (0.18 if hit_m == "combo_10" else (0.14 if hit_m in ["combo_7", "combo_8", "sword_whirlwind"] else 0.075))
				_execute_move_hit(hit_m, mv)

		# Early cancel dispatch if player buffered dodge/jump/parry and cancel window opened!
		if _buf_action != "" and _buf_action != "light" and _in_cancel_window(_buf_action == "parry"):
			active_move = ""; _move_meta = {}; hits_remaining = 0
			_consume_buffer()
		elif move_timer <= 0.0:
			var finished: String = active_move
			active_move = ""; _move_meta = {}
			if queued_light or _buf_action == "light":
				queued_light = false; _buf_action = ""; _buf_timer = 0.0
				action_light_attack()
			elif _buf_action != "":
				_consume_buffer()
			elif finished in ["high_time", "dual_rising_fang", "ham_golf_launch"] and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				velocity.y = 10.6; jumps_left = 1
	elif land_heavy_timer > 0.0:
		land_heavy_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 14.0); velocity.z = lerpf(velocity.z, 0.0, delta * 14.0)
		anim_name = "land_heavy"; anim_prog = 1.0 - clampf(land_heavy_timer / 0.22, 0.0, 1.0)
		if land_heavy_timer <= 0.0:
			_consume_buffer()
	elif weapon_switch_anim > 0.0:
		weapon_switch_anim -= delta
		anim_name = "weapon_switch"; anim_prog = 1.0 - clampf(weapon_switch_anim / 0.22, 0.0, 1.0)
	else:
		var inp: Vector2 = _move_vec()
		var cb := Basis(Vector3.UP, cam_yaw)
		var dir: Vector3 = cb * Vector3(inp.x, 0.0, inp.y); dir.y = 0.0
		var on_f: bool = is_on_floor()
		if dir.length_squared() > 0.01:
			_idle_hold_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
			if on_f:
				_run_hold_timer += delta
				if _ripple_cd <= 0.0:
					_ripple_cd = 0.26
					_emit_ground_ripple(global_position)
			else:
				_run_hold_timer = 0.0
			var turbo: float = 1.18 if _run_hold_timer >= 0.90 else 1.0
			var spd: float = move_speed * (1.25 if PmcState.dt_active else 1.0) * turbo
			var accel_a: float = 1.0 - exp(-15.0 * delta)
			dir = dir.normalized()
			velocity.x = lerpf(velocity.x, dir.x * spd, accel_a)
			velocity.z = lerpf(velocity.z, dir.z * spd, accel_a)
			var tgt_yaw: float = atan2(-dir.x, -dir.z)
			var ang_diff: float = wrapf(tgt_yaw - rotation.y, -PI, PI)
			_turn_lean = lerpf(_turn_lean, clampf(ang_diff * 2.2, -1.0, 1.0), 1.0 - exp(-12.0 * delta))
			rotation.y = lerp_angle(rotation.y, tgt_yaw, 1.0 - exp(-14.0 * delta))
			if not on_f:
				if enemy_step_timer > 0.0:
					anim_name = "enemy_step"; anim_prog = 1.0 - clampf(enemy_step_timer / 0.38, 0.0, 1.0)
				elif air_trick_timer > 0.0:
					anim_name = "air_trick"; anim_prog = 1.0 - clampf(air_trick_timer / 0.28, 0.0, 1.0)
				elif double_jump_timer > 0.0:
					anim_name = "double_jump"; anim_prog = 1.0 - clampf(double_jump_timer / 0.42, 0.0, 1.0)
				else:
					anim_name = "air_idle"
			else:
				anim_name = "sprint_fast" if _run_hold_timer >= 0.90 else "run"
		else:
			_run_hold_timer = 0.0
			_turn_lean = lerpf(_turn_lean, 0.0, 1.0 - exp(-10.0 * delta))
			var decel_a: float = 1.0 - exp(-14.0 * delta)
			velocity.x = lerpf(velocity.x, 0.0, decel_a)
			velocity.z = lerpf(velocity.z, 0.0, decel_a)
			if not on_f:
				if enemy_step_timer > 0.0:
					anim_name = "enemy_step"; anim_prog = 1.0 - clampf(enemy_step_timer / 0.38, 0.0, 1.0)
				elif air_trick_timer > 0.0:
					anim_name = "air_trick"; anim_prog = 1.0 - clampf(air_trick_timer / 0.28, 0.0, 1.0)
				elif double_jump_timer > 0.0:
					anim_name = "double_jump"; anim_prog = 1.0 - clampf(double_jump_timer / 0.42, 0.0, 1.0)
				else:
					anim_name = "air_idle"
			elif victory_timer > 0.0:
				victory_timer -= delta
				anim_name = "victory_flourish"; anim_prog = 1.0 - clampf(victory_timer / 1.25, 0.0, 1.0)
			elif land_soft_timer > 0.0:
				anim_name = "land_soft"; anim_prog = 1.0 - clampf(land_soft_timer / 0.16, 0.0, 1.0)
			elif idle_flourish_timer > 0.0:
				idle_flourish_timer -= delta
				anim_name = "idle_flourish"; anim_prog = 1.0 - clampf(idle_flourish_timer / 1.55, 0.0, 1.0)
			else:
				_idle_hold_timer += delta
				if _idle_hold_timer >= 4.2 and _nearest_enemy(18.0) == null:
					_idle_hold_timer = 0.0
					idle_flourish_timer = 1.55
				anim_name = "idle_combat"

	var fsm_trail_on: bool = false
	if combat_fsm != null:
		fsm_trail_on = (combat_fsm.current_state == CombatStateMachine.State.ACTIVE) or (combat_fsm.current_state == CombatStateMachine.State.RECOVERY and combat_fsm.get_state_progress() < 0.28)
	var emit_trail: bool = trail_on or fsm_trail_on
	if sword_trail != null: sword_trail.set_emitting(emit_trail, PmcState.dt_active)
	if sword_trail_l != null: sword_trail_l.set_emitting(emit_trail, PmcState.dt_active)

	var pre_vel_y: float = velocity.y
	if _is_grounded_attack() and not helm_plunging and position.y <= 0.60:
		air_hang_timer = 0.0
		velocity.y = minf(velocity.y, -8.0)
		_was_on_floor = true
		_coyote_timer = 0.14
		jumps_left = 2; air_combo_idx = 0; _air_lifts_used = 0
	elif is_on_floor():
		if not _was_on_floor and _prev_vel_y < -5.5 and land_heavy_timer <= 0.0:
			_emit_ground_ripple(global_position)
			if _prev_vel_y < -16.5:
				land_heavy_timer = 0.22
				HeroAnimator.apply_shockwave_impulse(rig, 22.0)
			else:
				land_soft_timer = 0.16
		_was_on_floor = true
		_coyote_timer = 0.14
		jumps_left = 2; air_combo_idx = 0; _air_lifts_used = 0
		if velocity.y <= 0.0: velocity.y = -0.35
	else:
		_was_on_floor = false
		_prev_vel_y = pre_vel_y
		if not helm_plunging:
			if air_hang_timer > 0.0:
				velocity.y = lerpf(velocity.y, -1.8, clampf(delta * 9.0, 0.0, 1.0))
			else:
				velocity.y -= 26.0 * delta

	if anim_controller != null and combat_fsm != null and combat_fsm.current_state != CombatStateMachine.State.IDLE:
		anim_controller.set_tree_active(true)
		anim_controller.sync_time_scale()
		if combat_fsm.current_state == CombatStateMachine.State.DODGE:
			var ddir: Vector3 = combat_fsm.dodge_direction
			ddir.y = 0.0
			if ddir.length_squared() > 0.001:
				ddir = ddir.normalized()
				rotation.y = atan2(-ddir.x, -ddir.z)
			var dp: float = clampf(combat_fsm.get_state_progress(), 0.0, 1.0)
			var dash_spd: float = lerpf(24.0, 8.2, pow(dp, 0.76)) if combat_fsm.dodge_is_roll else lerpf(35.0, 10.5, pow(dp, 0.72))
			velocity.x = ddir.x * dash_spd
			velocity.z = ddir.z * dash_spd
			if not _fsm_dodge_mid_ghost and dp >= 0.38:
				_fsm_dodge_mid_ghost = true
				SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#6CC6FF") if combat_fsm.dodge_is_roll else (Color("#FF5A14") if PmcState.dt_active else Color("#FF1E38")))
			if combat_fsm.dodge_is_roll:
				_break_nearby_destructibles(global_position, 1.6, ddir)
			anim_controller.consume_root_motion_velocity(global_transform.basis, delta)
		else:
			var rm_vel: Vector3 = anim_controller.consume_root_motion_velocity(global_transform.basis, delta)
			velocity.x = rm_vel.x
			velocity.z = rm_vel.z
		if _lunge_timer > 0.0 and combat_fsm.current_state in [CombatStateMachine.State.WINDUP, CombatStateMachine.State.ACTIVE]:
			var ldir: Vector3 = _lunge_dir
			var cur_d: float = 999.0
			if _lunge_target != null and is_instance_valid(_lunge_target) and _lunge_target.is_alive():
				var to_lt := Vector3(_lunge_target.global_position.x - global_position.x, 0.0, _lunge_target.global_position.z - global_position.z)
				cur_d = to_lt.length()
				if cur_d > 0.01:
					ldir = to_lt / cur_d
					rotation.y = atan2(-ldir.x, -ldir.z)
			if cur_d <= _lunge_stop_dist:
				_lunge_timer = 0.0
				_lunge_target = null
				velocity.x = 0.0
				velocity.z = 0.0
			else:
				var frac: float = clampf(_lunge_timer / maxf(0.01, _lunge_total), 0.0, 1.0)
				var spd: float = _lunge_speed * pow(frac, 0.60)
				spd = minf(spd, maxf(0.0, (cur_d - _lunge_stop_dist) / maxf(0.001, delta)))
				velocity.x = ldir.x * spd
				velocity.z = ldir.z * spd
				_lunge_timer = maxf(0.0, _lunge_timer - delta)
		if is_on_floor():
			velocity.y = minf(velocity.y, -8.0)
	elif _lunge_timer > 0.0 and active_move != "" and not _is_aerial_move(active_move):
		var ldir2: Vector3 = _lunge_dir
		var cur_d2: float = 999.0
		if _lunge_target != null and is_instance_valid(_lunge_target) and _lunge_target.is_alive():
			var to_lt2 := Vector3(_lunge_target.global_position.x - global_position.x, 0.0, _lunge_target.global_position.z - global_position.z)
			cur_d2 = to_lt2.length()
			if cur_d2 > 0.01:
				ldir2 = to_lt2 / cur_d2
				rotation.y = atan2(-ldir2.x, -ldir2.z)
		if cur_d2 <= _lunge_stop_dist:
			_lunge_timer = 0.0
			_lunge_target = null
		else:
			var frac2: float = clampf(_lunge_timer / maxf(0.01, _lunge_total), 0.0, 1.0)
			var spd2: float = _lunge_speed * pow(frac2, 0.60)
			spd2 = minf(spd2, maxf(0.0, (cur_d2 - _lunge_stop_dist) / maxf(0.001, delta)))
			velocity.x = ldir2.x * spd2
			velocity.z = ldir2.z * spd2
			_lunge_timer = maxf(0.0, _lunge_timer - delta)

	move_and_slide()
	if _is_grounded_attack() and not helm_plunging and position.y <= 0.65:
		position.y = 0.0
		velocity.y = 0.0
	_push_out_enemies_xz()
	var par_node := get_parent()
	if par_node != null and "map_bounds" in par_node:
		var mb: Rect2 = par_node.get("map_bounds")
		position.x = clampf(position.x, mb.position.x, mb.position.x + mb.size.x)
		position.z = clampf(position.z, mb.position.y, mb.position.y + mb.size.y)
	else:
		position.x = clampf(position.x, -26.0, 26.0)
		position.z = clampf(position.z, -25.5, 25.5)
	var cam_tgt: Vector3 = global_position + Vector3(0, 1.54, 0)
	if has_boss and locked_enemy != null and is_instance_valid(locked_enemy):
		cam_tgt = global_position.lerp(locked_enemy.global_position, 0.18) + Vector3(0, 1.75, 0)
	camera_pivot.global_position = camera_pivot.global_position.lerp(cam_tgt, 1.0 - exp(-16.0 * delta))
	camera_pivot.global_rotation = Vector3(_cam_pitch_smooth, _cam_yaw_smooth, 0.0)

	var ground_spd: float = Vector2(velocity.x, velocity.z).length()
	var spd_ratio: float = clampf(ground_spd / move_speed, 0.0, 1.4)
	var use_anim_tree: bool = false
	if anim_controller != null:
		var fsm_driving: bool = (combat_fsm != null and combat_fsm.current_state != CombatStateMachine.State.IDLE)
		var legacy_busy: bool = (active_move != "" or is_dodging or skill_anim_timer > 0.0 or charging_heavy or dt_transform_timer > 0.0 or hurt_timer > 0.0 or parry_timer > 0.0 or parry_counter_timer > 0.0 or taunt_timer > 0.0 or weapon_switch_anim > 0.0 or land_heavy_timer > 0.0 or land_soft_timer > 0.0 or double_jump_timer > 0.0 or enemy_step_timer > 0.0 or air_trick_timer > 0.0 or victory_timer > 0.0 or idle_flourish_timer > 0.0 or not is_on_floor())
		use_anim_tree = fsm_driving or not legacy_busy
		anim_controller.set_tree_active(use_anim_tree)
		if use_anim_tree:
			anim_controller.sync_time_scale()
			var local_fwd: Vector3 = -global_transform.basis.z
			var local_right: Vector3 = global_transform.basis.x
			var flat_vel := Vector3(velocity.x, 0.0, velocity.z) / maxf(0.1, move_speed)
			var local_mv := Vector2(flat_vel.dot(local_right), flat_vel.dot(local_fwd))
			anim_controller.update_locomotion(local_mv, ground_spd, move_speed, delta)
			anim_controller.update_body_lean(local_mv, _turn_lean, delta)
	if not use_anim_tree:
		HeroAnimator.apply_pose(rig, anim_name, anim_prog, _t, spd_ratio, delta, "dual", velocity.y, _turn_lean)

func _emit_ground_ripple(pos: Vector3) -> void:
	var p := get_parent()
	if p != null and p.has_method("register_ground_ripple"):
		p.call("register_ground_ripple", pos)

func _break_nearby_destructibles(pos: Vector3, rad: float, dir: Vector3) -> void:
	for d in get_tree().get_nodes_in_group("destructibles"):
		if is_instance_valid(d) and (d as Node3D).global_position.distance_to(pos) <= rad + 0.8:
			if d.has_method("shatter"):
				d.call("shatter", dir)

func _check_deflect_projectiles() -> void:
	for p in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(p) or bool(p.get("deflected")):
			continue
		if (p as Node3D).global_position.distance_to(global_position + Vector3(0, 1.2, 0)) <= 3.8:
			p.call("deflect", global_position + Vector3(0, 1.2, 0), -transform.basis.z, locked_enemy)
			AudioManager.play_sfx("deflect", 0.06)
			SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, (p as Node3D).global_position, Color("#86E8FF"), 20)
			PmcState.register_hit("deflect", "Odbicie Pocisku!", 30.0, 12.0)
			PmcState.push_callout("ODBICIE POCISKU!", Color("#6AE8FF"))
			_hitstop = 0.045; _shake = maxf(_shake, 0.16)

func _move_vec() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1.0
	v += touch_move_vec
	return v.normalized() if v.length() > 1.0 else v

func apply_touch_camera_drag(rel: Vector2) -> void:
	if ui_blocking:
		return
	cam_yaw -= rel.x * 0.0052 * PmcState.mouse_sens
	cam_pitch = clampf(cam_pitch - rel.y * 0.0042 * PmcState.mouse_sens, -1.05, 0.34)
	_last_manual_cam_t = _t

func action_touch_attack() -> void:
	if ui_blocking:
		return
	if is_on_floor() and active_move == "" and skill_anim_timer <= 0.0 and PmcState.guard_counter_window <= 0.0:
		action_fsm_combo_attack()
	else:
		action_light_attack()

func action_touch_claw() -> void:
	if ui_blocking:
		return
	if PmcState.guard_counter_window > 0.0:
		action_guard_counter()
	else:
		action_skill("claw_waves")

func action_touch_dodge() -> void:
	if ui_blocking:
		return
	if is_on_floor() and active_move == "" and skill_anim_timer <= 0.0:
		action_fsm_dodge(false)
	else:
		action_trickster_dash(false)

func action_touch_interact_or_dt() -> void:
	if ui_blocking:
		return
	if PmcState.in_hub:
		var hi: Dictionary = get_hub_interactable()
		if not hi.is_empty():
			emit_signal("interact_hub_requested", String(hi["id"]))
		return
	var rip := get_riposte_target()
	if rip != null:
		action_critical_riposte(rip)
	elif is_near_statue():
		emit_signal("open_divinity_requested")
	else:
		trigger_dt_toggle()

func action_jump() -> void:
	if hurt_timer > 0.0 or dt_transform_timer > 0.0 or (active_move != "" and not _in_cancel_window()):
		_buffer("jump")
		return
	charging_heavy = false; PmcState.charge_ratio = 0.0
	land_heavy_timer = 0.0; hurt_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
	if pending_skill_id != "":
		_release_skill_effect(pending_skill_id); pending_skill_id = ""
	skill_anim_timer = 0.0

	if not is_on_floor() and _coyote_timer <= 0.0:
		var step_en: DmcToiletEnemy3D = _nearest_enemy(3.4)
		if step_en != null:
			active_move = ""; _move_meta = {}; helm_plunging = false; parry_timer = 0.0
			jumps_left = 1; air_combo_idx = 0; velocity.y = 11.4
			enemy_step_timer = 0.38; _coyote_timer = 0.0
			AudioManager.play_sfx("trickster_dash", 0.04)
			SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 2.2, Color("#FFE070"))
			PmcState.register_hit("enemy_step", "Krok na Wrogu!", 18.0, 8.0)
			PmcState.push_callout("KROK NA WROGU!", Color("#FFE070"))
			return
	if jumps_left <= 0:
		return
	active_move = ""; _move_meta = {}; helm_plunging = false; parry_timer = 0.0; taunt_timer = 0.0
	var use_coyote: bool = (not is_on_floor() and _coyote_timer > 0.0 and jumps_left == 2)
	var is_air_hike: bool = (jumps_left == 1 and not is_on_floor() and not use_coyote)
	_coyote_timer = 0.0
	jumps_left -= 1; velocity.y = 10.8
	if is_air_hike:
		double_jump_timer = 0.42
		AudioManager.play_sfx("trickster_dash", 0.06)
		SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 1.9, Color("#FFAA3B"))

func action_air_trick() -> void:
	var tgt: DmcToiletEnemy3D = locked_enemy if (locked_enemy != null and is_instance_valid(locked_enemy)) else _nearest_enemy(16.0)
	if tgt == null:
		action_skill("phantom_stinger")
		return
	if not PmcState.is_skill_unlocked("phantom_stinger") or not PmcState.consume_skill_cd("phantom_stinger"):
		return
	_clear_combat_states(); helm_plunging = false
	SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#6CC6FF"))
	var dir_to: Vector3 = (tgt.global_position - global_position)
	dir_to.y = 0.0
	if dir_to.length_squared() > 0.01:
		dir_to = dir_to.normalized()
		rotation.y = atan2(-dir_to.x, -dir_to.z)
	global_position = tgt.global_position + (-dir_to * 1.9) + Vector3(0, maxf(0.4, tgt.position.y + 0.5), 0)
	air_hang_timer = 0.48
	air_trick_timer = 0.28
	velocity = Vector3.ZERO
	AudioManager.play_sfx("trickster_dash", 0.02)
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position + Vector3(0, 0.8, 0), 2.4, Color("#6CC6FF"))
	PmcState.register_hit("air_trick", "Powietrzny Skok!", 16.0, 6.0)

func action_taunt() -> void:
	if is_dodging or parry_timer > 0.0 or taunt_timer > 0.0:
		return
	active_move = ""; _move_meta = {}; queued_light = false; charging_heavy = false; victory_timer = 0.0; idle_flourish_timer = 0.0
	taunt_timer = 0.85
	var high_rank: bool = PmcState.style_rank >= 3
	_taunt_anim = "taunt_s_rank" if high_rank else "taunt"
	AudioManager.play_sfx("rank_s" if high_rank else "taunt", 0.05)
	if _nearest_enemy(15.0) != null:
		var pts: float = 45.0 if high_rank else 32.0
		var dt_g: float = 15.0 if high_rank else 12.0
		PmcState.register_hit("taunt", "Królewska Prowokacja!" if high_rank else "Prowokacja!", pts, dt_g)
		PmcState.push_callout("KRÓLEWSKA PROWOKACJA!" if high_rank else "PROWOKACJA!", Color("#FFE26A") if high_rank else Color("#FF9E38"))
		PmcState.emit_signal("toast_requested", "PROWOKACJA! (+%d Stylu, +%d%% Trigger!)" % [int(pts), int(dt_g)])

func action_trickster_dash(force_roll: bool = false) -> void:
	if is_dodging or (active_move != "" and not _in_cancel_window()):
		_buffer("roll" if force_roll else "dodge")
		return
	var do_roll: bool = force_roll
	var stam_cost: float = 18.0 if do_roll else 10.0
	if not PmcState.is_smoke_mode() and not PmcState.consume_stamina(stam_cost):
		PmcState.push_callout("BRAK STAMINY!", Color("#E84A38"))
		return

	active_move = ""; _move_meta = {}; queued_light = false; parry_timer = 0.0; taunt_timer = 0.0; land_heavy_timer = 0.0
	victory_timer = 0.0; idle_flourish_timer = 0.0
	charging_heavy = false; PmcState.charge_ratio = 0.0
	if pending_skill_id != "":
		_release_skill_effect(pending_skill_id); pending_skill_id = ""
	skill_anim_timer = 0.0

	is_dodging = true
	_fsm_dodge_mid_ghost = false
	_hitstop = 0.0
	if combat_fsm != null:
		combat_fsm.hitstop_timer = 0.0
	if camera != null:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	dodge_is_roll = do_roll
	dodge_total_dur = 0.40 if do_roll else 0.30
	dodge_timer = dodge_total_dur
	iframe_timer = 0.34 if do_roll else 0.24
	_fov_kick = maxf(_fov_kick, 5.4)
	var inp: Vector2 = _move_vec()
	if inp.length_squared() > 0.01:
		dodge_dir = (Basis(Vector3.UP, cam_yaw) * Vector3(inp.x, 0.0, inp.y)).normalized()
	else:
		dodge_dir = -transform.basis.z
	dodge_dir.y = 0.0; dodge_dir = dodge_dir.normalized()

	if do_roll:
		rotation.y = atan2(-dodge_dir.x, -dodge_dir.z)
		dodge_anim = "dodge_roll"
		_emit_ground_ripple(global_position)
		SlashVfx3D.spawn_water_splash(get_parent() as Node3D, global_position, 14)
	elif locked_enemy != null and is_instance_valid(locked_enemy):
		var te: Vector3 = locked_enemy.global_position - global_position
		te.y = 0.0
		if te.length_squared() > 0.01:
			rotation.y = atan2(-te.x, -te.z)
		var fwd_f: Vector3 = -transform.basis.z; fwd_f.y = 0.0; fwd_f = fwd_f.normalized()
		var right_f: Vector3 = transform.basis.x; right_f.y = 0.0; right_f = right_f.normalized()
		var dz: float = dodge_dir.dot(fwd_f)
		var dx: float = dodge_dir.dot(right_f)
		if absf(dx) > absf(dz) + 0.15:
			dodge_anim = "dodge_right" if dx > 0.0 else "dodge_left"
		elif dz < -0.25:
			dodge_anim = "dodge_back"
		else:
			dodge_anim = "dodge_fwd"
	else:
		rotation.y = atan2(-dodge_dir.x, -dodge_dir.z)
		dodge_anim = "dodge_fwd"

	AudioManager.play_sfx("trickster_dash", 0.08)
	SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#6CC6FF") if do_roll else Color("#FF6A1C"))

func action_royal_parry() -> void:
	if is_dodging or dt_transform_timer > 0.0 or (active_move != "" and not _in_cancel_window(true)):
		_buffer("parry")
		return
	if parry_timer > 0.0:
		return
	active_move = ""; _move_meta = {}; queued_light = false; taunt_timer = 0.0; charging_heavy = false; skill_anim_timer = 0.0
	victory_timer = 0.0; idle_flourish_timer = 0.0
	if PmcState.royal_charges >= PmcState.max_royal_charges:
		action_royal_release()
		return
	parry_timer = 0.34
	perfect_parry_window = 0.25
	_check_deflect_projectiles()

func action_guard_counter() -> void:
	PmcState.guard_counter_window = 0.0
	_clear_combat_states()
	iframe_timer = 0.36
	_start_move("guard_counter")
	AudioManager.play_sfx("parry", 0.04)
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position + Vector3(0, 0.9, 0), 4.6, Color("#FFE278"))
	SlashVfx3D.spawn_hilt_glint(get_parent() as Node3D, global_position + Vector3(0, 1.35, 0), Color("#FFE278"))
	PmcState.push_callout("KONTRA Z BLOKU!", Color("#FFE278"))
	PmcState.emit_signal("toast_requested", "KONTRA Z BLOKU! (+48 Stylu, Olbrzymie obrażenia postawy!)")

func action_critical_riposte(tgt: DmcToiletEnemy3D = null) -> void:
	var en: DmcToiletEnemy3D = tgt if tgt != null else get_riposte_target()
	if en == null or not is_instance_valid(en):
		return
	_clear_combat_states()
	locked_enemy = en
	var diff: Vector3 = en.global_position - global_position
	diff.y = 0.0
	var dir_to: Vector3 = diff.normalized() if diff.length_squared() > 0.01 else (-transform.basis.z)
	global_position = en.global_position - dir_to * (1.55 * en.enemy_scale)
	rotation.y = atan2(-dir_to.x, -dir_to.z)
	iframe_timer = 1.25
	_riposte_cam_timer = 1.05
	if en.has_method("lock_for_riposte"):
		en.call("lock_for_riposte", 1.15)
	_start_move("critical_riposte")
	_slowmo = 0.28; Engine.time_scale = 0.42
	AudioManager.play_sfx("poise_break", 0.03)
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, en.global_position, 5.2, Color("#FFE26A"))
	PmcState.push_callout("EGZEKUCJA KRYTYCZNA!", Color("#FFE26A"))
	PmcState.emit_signal("toast_requested", "EGZEKUCJA KRYTYCZNA! (+75 Stylu, +30% Trigger!)")

func action_royal_release() -> void:
	var charges: int = PmcState.consume_royal_charges()
	if charges <= 0:
		return
	_clear_combat_states()
	iframe_timer = 0.44
	_start_move("royal_release")
	_shake = 0.45; _shake_dir = Vector2(0.8, 0.8); _fov_kick = 8.0; _slowmo = 0.20; Engine.time_scale = 0.45
	HeroAnimator.apply_shockwave_impulse(rig, 38.0)
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 7.6, Color("#FFE278"))
	SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, global_position, 6.8, Color("#FFE278"))
	PmcState.push_callout("KRÓLEWSKIE UWOLNIENIE!", Color("#FFE278"))
	PmcState.emit_signal("toast_requested", "KRÓLEWSKIE UWOLNIENIE! (3/3 Ładunki!)")

func action_charged_heavy() -> void:
	if is_dodging:
		return
	pause_stage = 0; combo_idx = 0; combo_c_step = 0; _pause_glint_done = false
	var wid: String = PmcState.active_weapon
	var mid: String = "sword_overdrive" if wid == "sword" else ("dual_shadow_blitz" if wid == "dual" else "hammer_real_impact")
	_start_move(mid)
	_fov_kick = 7.0
	PmcState.push_callout("POTĘŻNY CIOS!", PmcData.WEAPONS[wid]["core"])
	if wid == "sword":
		var fwd: Vector3 = -transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
		for off in [-0.24, 0.0, 0.24]:
			var d: Vector3 = fwd.rotated(Vector3.UP, float(off))
			_spawn_drive_wave(global_position + Vector3(0, 1.1, 0) + d * 1.1, d, PmcState.get_base_sword_dmg() * 1.15)
	elif wid == "dual":
		SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#FF488E"))

func action_light_attack() -> void:
	if PmcState.in_hub:
		return
	if PmcState.guard_counter_window > 0.0 and active_move == "" and not is_dodging:
		action_guard_counter()
		return
	if is_dodging or skill_anim_timer > 0.0 or land_heavy_timer > 0.0 or hurt_timer > 0.0 or dt_transform_timer > 0.0:
		_buffer("light")
		return
	taunt_timer = 0.0; land_heavy_timer = 0.0; hurt_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
	if active_move != "":
		queued_light = true
		_buffer("light")
		return

	var wid: String = PmcState.active_weapon
	var truly_airborne: bool = (not is_on_floor() and position.y > 0.55 and _coyote_timer <= 0.0)
	if truly_airborne:
		if _air_lifts_used < 2:
			_air_lifts_used += 1
			air_hang_timer = 0.36
			velocity.y = maxf(velocity.y, 0.8)
		else:
			velocity.y = minf(velocity.y, 0.0)
		var air_tgt: DmcToiletEnemy3D = _nearest_enemy(6.5)
		if air_tgt != null and air_tgt.position.y > 0.45:
			var ad := Vector3(air_tgt.global_position.x - global_position.x, 0.0, air_tgt.global_position.z - global_position.z)
			if ad.length() > 1.2:
				rotation.y = atan2(-ad.x, -ad.z)
				global_position.x += ad.normalized().x * minf(1.2, ad.length() - 1.1)
				global_position.z += ad.normalized().z * minf(1.2, ad.length() - 1.1)
		if wid == "dual":
			var d_air: Array[String] = ["dual_air_1", "dual_air_2", "dual_air_3"]
			var m_id: String = d_air[air_combo_idx % d_air.size()]
			air_combo_idx += 1; _start_move(m_id); return
		elif wid == "hammer":
			var h_air: Array[String] = ["ham_air_1", "ham_air_2"]
			var m_id: String = h_air[air_combo_idx % h_air.size()]
			air_combo_idx += 1
			if m_id == "ham_air_2":
				active_move = m_id; _move_meta = PmcData.get_move_meta(m_id); helm_plunging = true; return
			_start_move(m_id); return
		else:
			var air_seq: Array[String] = ["air_1", "air_2", "air_3", "air_4"]
			var m_id: String = air_seq[air_combo_idx % air_seq.size()]
			air_combo_idx += 1; _start_move(m_id); return

	if wid == "dual":
		if pause_stage == 2 and pause_elapsed >= 0.18 and pause_elapsed <= 0.80:
			pause_stage = 0; _pause_glint_done = false; combo_idx = 0; _start_move("dual_flurry"); return
		var d_seq: Array[String] = ["dual_1", "dual_2", "dual_3", "dual_4", "dual_5"]
		var d_id: String = d_seq[combo_idx % d_seq.size()]
		combo_idx = (combo_idx + 1) % d_seq.size()
		pause_stage = 2 if d_id == "dual_2" else 0
		_pause_glint_done = false; pause_elapsed = 0.0
		_start_move(d_id)
		return

	if wid == "hammer":
		if pause_stage == 1 and pause_elapsed >= 0.20 and pause_elapsed <= 0.85:
			pause_stage = 0; _pause_glint_done = false; combo_idx = 0; _start_move("ham_quake"); return
		var h_seq: Array[String] = ["ham_1", "ham_2", "ham_3", "ham_4", "ham_5"]
		var h_id: String = h_seq[combo_idx % h_seq.size()]
		combo_idx = (combo_idx + 1) % h_seq.size()
		pause_stage = 1 if h_id == "ham_2" else 0
		_pause_glint_done = false; pause_elapsed = 0.0
		_start_move(h_id)
		return

	if locked_enemy != null and is_instance_valid(locked_enemy) and combo_idx == 0 and pause_stage == 0:
		var inp_b: Vector2 = _move_vec()
		if inp_b.length_squared() > 0.25:
			var move_world: Vector3 = (Basis(Vector3.UP, cam_yaw) * Vector3(inp_b.x, 0.0, inp_b.y)).normalized()
			var to_tgt: Vector3 = (locked_enemy.global_position - global_position); to_tgt.y = 0.0
			if to_tgt.length_squared() > 0.01 and move_world.dot(to_tgt.normalized()) < -0.55:
				_start_move("sword_back_slash")
				return

	if combo_c_step == 1:
		combo_c_step = 0; pause_stage = 0; _pause_glint_done = false; combo_idx = 0
		_start_move("crimson_breaker")
		return
	if pause_stage == 1 and pause_elapsed >= 0.20 and pause_elapsed <= 0.80:
		pause_stage = 0; _pause_glint_done = false; combo_c_step = 1; combo_idx = 0
		_start_move("cross_cleave")
		return
	if pause_stage == 2 and pause_elapsed >= 0.20 and pause_elapsed <= 0.80:
		pause_stage = 0; _pause_glint_done = false; combo_idx = 0
		_start_move("million_stab")
		return

	var ground_seq: Array[String] = ["combo_1", "combo_2", "combo_3", "combo_4", "combo_5", "combo_6", "combo_7", "combo_8", "combo_9", "combo_10"]
	var m_id: String = ground_seq[combo_idx % ground_seq.size()]
	combo_idx = (combo_idx + 1) % ground_seq.size()
	pause_stage = 1 if m_id == "combo_1" else (2 if m_id == "combo_2" else 0)
	_pause_glint_done = false; pause_elapsed = 0.0
	_start_move(m_id)

func action_sword_whirlwind() -> void:
	if PmcState.in_hub:
		return
	if PmcState.guard_counter_window > 0.0 and active_move == "" and not is_dodging:
		action_guard_counter()
		return
	if is_dodging or skill_anim_timer > 0.0 or hurt_timer > 0.0 or dt_transform_timer > 0.0 or (active_move != "" and not _in_cancel_window()):
		_buffer("whirlwind")
		return
	taunt_timer = 0.0; land_heavy_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
	pause_stage = 0; combo_idx = 0; combo_c_step = 0; _pause_glint_done = false
	queued_light = false; active_move = ""; _move_meta = {}; hits_remaining = 0
	_start_move("sword_whirlwind")
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 4.4, Color("#D86228"))

func action_heavy_launcher() -> void:
	if PmcState.guard_counter_window > 0.0 and not is_dodging:
		action_guard_counter()
		return
	if is_dodging or skill_anim_timer > 0.0 or hurt_timer > 0.0 or dt_transform_timer > 0.0:
		_buffer("heavy")
		return
	active_move = ""; _move_meta = {}; queued_light = false; hits_remaining = 0
	taunt_timer = 0.0; land_heavy_timer = 0.0; victory_timer = 0.0; idle_flourish_timer = 0.0
	if not is_on_floor():
		active_move = "ham_air_2" if PmcState.active_weapon == "hammer" else "helm_breaker"
		_move_meta = PmcData.get_move_meta(active_move)
		helm_plunging = true
		return
	pause_stage = 0; combo_idx = 0; combo_c_step = 0; _pause_glint_done = false
	var wid: String = PmcState.active_weapon
	var launch_id: String = "dual_rising_fang" if wid == "dual" else ("ham_golf_launch" if wid == "hammer" else "high_time")
	_start_move(launch_id)

func _start_move(move_id: String) -> void:
	var mv: Dictionary = PmcData.MOVES[move_id]
	_move_meta = PmcData.get_move_meta(move_id)
	var stam_cost: float = float(_move_meta.get("stam", 12.0)) * float(PmcData.WEAPONS[PmcState.active_weapon].get("stam_mult", 1.0))
	if stam_cost > 0.0 and not PmcState.is_smoke_mode():
		if not PmcState.consume_stamina(stam_cost):
			PmcState.push_callout("ZMĘCZENIE (BRAK STAMINY)!", Color("#E84A38"))
			return
	elif stam_cost > 0.0:
		PmcState.consume_stamina(stam_cost)

	active_move = move_id
	var spd_m: float = PmcState.get_attack_speed_mult()
	move_total_dur = float(mv["dur"]) / spd_m
	move_timer = move_total_dur
	hits_remaining = int(mv["hits"])
	next_hit_timer = float(mv["hit_at"]) / spd_m
	_auto_face_target()
	if not _is_aerial_move(move_id):
		_trigger_attack_gap_close(8.2)
	AudioManager.play_sfx(String(mv["sfx"]), 0.1)
	var tilt: Vector3 = mv["tilt"]
	var rad_t: float = deg_to_rad(tilt.z)
	_shake_dir = Vector2(cos(rad_t), sin(rad_t)).normalized()
	_arc_pending = true
	_arc_move_id = move_id
	_arc_delay = next_hit_timer * 0.50

func _spawn_move_slash_arc(move_id: String, use_second: bool = false) -> void:
	if not PmcData.MOVES.has(move_id):
		return
	var mv: Dictionary = PmcData.MOVES[move_id]
	var wcfg: Dictionary = PmcData.WEAPONS[PmcState.active_weapon]
	var tilt: Vector3 = mv.get("arc_2_tilt", mv["tilt"]) if use_second else mv["tilt"]
	var rev: bool = (not bool(mv.get("rev", false))) if use_second else bool(mv.get("rev", false))
	SlashVfx3D.spawn_slash_arc(
		get_parent() as Node3D, global_position + Vector3(0, 1.24, 0),
		rotation.y, tilt, float(mv["arc_r"]), float(mv["arc_deg"]),
		PmcState.dt_active, maxf(0.22, move_total_dur * 0.78),
		wcfg["core"], wcfg["tail"], rev
	)

func _execute_move_hit(move_id: String, mv: Dictionary) -> void:
	if move_id == "million_stab" or move_id == "dual_flurry": AudioManager.play_sfx("million_stab", 0.12)
	var wcfg: Dictionary = PmcData.WEAPONS[PmcState.active_weapon]
	var mult_w: float = 1.0 if move_id in ["royal_release", "guard_counter", "critical_riposte"] else float(wcfg["dmg_mult"])
	var dmg: float = PmcState.get_base_sword_dmg() * float(mv["mult"]) * mult_w
	var hs: float = float(_move_meta.get("hitstop", 0.056))
	_apply_area_hit(move_id, String(mv["name"]), dmg, float(mv["poise"]), float(mv["reach"]), float(mv["arc"]), float(mv["launch"]), float(mv["style"]), float(mv["dt"]), bool(mv.get("guard_break", false)), hs)
	_break_nearby_destructibles(global_position + (-transform.basis.z * 1.6), float(mv["reach"]) * 0.9, -transform.basis.z)
	if bool(mv.get("crater", false)) and is_on_floor():
		var impact_p: Vector3 = global_position + (-transform.basis.z * 1.4)
		SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, impact_p, float(mv["reach"]) * 0.85, wcfg["tail"])
		_emit_ground_ripple(impact_p)
		_fov_kick = maxf(_fov_kick, 5.5)
	if move_id == "million_stab" and hits_remaining == 0:
		_start_move("final_piercer")

func _apply_area_hit(move_id: String, disp: String, dmg: float, poise_d: float, reach: float, arc_deg: float, launch_y: float, style_pts: float, dt_g: float, guard_break: bool, hitstop_dur: float = 0.055) -> bool:
	var fwd: Vector3 = -transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	var hit_any: bool = false
	var any_poise_crit: bool = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
			var en := e as DmcToiletEnemy3D
			var diff: Vector3 = en.global_position - global_position
			var d: float = Vector2(diff.x, diff.z).length()
			if d <= reach + 0.72 * en.enemy_scale and absf(diff.y) < 4.2:
				var ang: float = rad_to_deg(fwd.angle_to(Vector3(diff.x, 0, diff.z).normalized())) if d > 0.1 else 0.0
				if ang <= arc_deg * 0.55 or arc_deg >= 200.0:
					if en.is_poise_broken: any_poise_crit = true
					en.take_hit(dmg, poise_d, diff, launch_y, guard_break)
					var sp_pos: Vector3 = en.global_position + Vector3(0, 1.25 * en.enemy_scale, 0) - diff.normalized() * 0.4
					SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, sp_pos, Color("#FFF0A6") if any_poise_crit else Color("#FFA840"), 14 if hitstop_dur >= 0.075 else 8)
					hit_any = true
	if hit_any:
		PmcState.in_combat_timer = 6.0
		PmcState.register_hit(move_id, disp, style_pts, dt_g)
		if AudioManager.has_method("play_impact_layered"):
			var tier: String = "heavy" if (hitstop_dur >= 0.085 or any_poise_crit) else "light"
			AudioManager.call("play_impact_layered", tier, any_poise_crit)
		_hitstop = maxf(_hitstop, hitstop_dur)
		_shake = maxf(_shake, 0.28 if hitstop_dur >= 0.09 else 0.13)
		if hitstop_dur >= 0.085:
			SlashVfx3D.spawn_impact_light(get_parent() as Node3D, global_position + (-transform.basis.z * 1.4) + Vector3(0, 1.2, 0), Color("#FFA840"), 3.6, 0.24)
	return hit_any

func action_skill(skill_id: String) -> void:
	if PmcState.in_hub:
		return
	if not PmcState.is_skill_unlocked(skill_id):
		AudioManager.play_sfx("ui_locked", 0.05)
		PmcState.emit_signal("toast_requested", "Skill ZABLOKOWANY — kup go u Mistrza Skilli w Sanktuarium!")
		return
	if is_dodging or hurt_timer > 0.0 or dt_transform_timer > 0.0 or (active_move != "" and not _in_cancel_window()):
		_buffer("skill:" + skill_id)
		return
	if combat_fsm != null and combat_fsm.current_state != CombatStateMachine.State.IDLE:
		if not combat_fsm.can_start_dodge():
			return
		combat_fsm.reset_to_idle()
	if not PmcState.consume_skill_cd(skill_id):
		return
	if pending_skill_id != "":
		_release_skill_effect(pending_skill_id)
		pending_skill_id = ""
	taunt_timer = 0.0; land_heavy_timer = 0.0; charging_heavy = false; PmcState.charge_ratio = 0.0
	victory_timer = 0.0; idle_flourish_timer = 0.0; active_move = ""; _move_meta = {}
	_auto_face_target()

	if skill_id == "phantom_stinger":
		stinger_timer = 0.30; hits_remaining = 1
		AudioManager.play_sfx("stinger", 0.05)
		SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y, Color("#A82420"))
		SlashVfx3D.spawn_slash_arc(get_parent() as Node3D, global_position + Vector3(0, 1.15, 0), rotation.y, Vector3(0, 0, 90), 4.0, 95.0, PmcState.dt_active, 0.30, Color("#FFE2A6"), Color("#A82018"))
		return

	var sk: Dictionary = PmcData.SKILLS[skill_id]
	skill_anim_name = skill_id
	skill_anim_dur = float(sk.get("anim_dur", 0.34))
	skill_anim_timer = skill_anim_dur
	pending_skill_id = skill_id
	skill_release_timer = float(sk.get("release_at", 0.12))

func _release_skill_effect(skill_id: String) -> void:
	var fwd: Vector3 = -transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	var dmg: float = PmcState.get_skill_dmg(skill_id)
	var parent3d: Node3D = get_parent() as Node3D

	match skill_id:
		"claw_waves":
			AudioManager.play_sfx("drive_wave", 0.05)
			SlashVfx3D.spawn_claw_wave_burst(parent3d, global_position + Vector3(0, 1.2, 0), rotation.y, PmcState.dt_active)
			# Point-blank claw cleave so close targets feel immediate impact!
			_apply_area_hit("claw_waves", "Pazury Otchłani", dmg * 0.52, 42.0, 4.4, 150.0, 0.0, 26.0, 10.0, true, 0.062)
			# 3 blazing AoE claw waves fanning forward, strictly aligned with the 3 claw arcs!
			var claw_defs := [[-0.26, -24.0, false], [0.0, 4.0, true], [0.26, 28.0, false]]
			for cd in claw_defs:
				var d: Vector3 = fwd.rotated(Vector3.UP, float(cd[0]))
				_spawn_drive_wave(global_position + Vector3(0, 1.15, 0) + d * 1.15, d, dmg * 0.85, float(cd[1]), bool(cd[2]))
			_shake = maxf(_shake, 0.22); _fov_kick = maxf(_fov_kick, 4.5)
		"crimson_vortex":
			AudioManager.play_sfx("drive_wave", 0.04)
			var bow_tgt: DmcToiletEnemy3D = locked_enemy if (locked_enemy != null and is_instance_valid(locked_enemy) and locked_enemy.is_alive()) else _best_directional_enemy(26.0)
			var origin_a: Vector3 = global_position + Vector3(0.0, 1.38, 0.0) + fwd * 1.1
			var aim_dir: Vector3 = fwd
			if bow_tgt != null:
				var aim_pt: Vector3 = bow_tgt.global_position + Vector3(0.0, maxf(0.65, bow_tgt.enemy_scale * 1.15), 0.0)
				var dvec_a: Vector3 = aim_pt - origin_a
				if dvec_a.length_squared() > 0.01:
					aim_dir = dvec_a.normalized()
					rotation.y = atan2(-aim_dir.x, -aim_dir.z)
			_spawn_magic_arrow(origin_a, aim_dir, dmg)
			SlashVfx3D.spawn_shockwave(parent3d, origin_a, 2.8, Color("#FFE082"))
			SlashVfx3D.spawn_hit_sparks(parent3d, origin_a, Color("#FF6A24"), 18)
			_shake = maxf(_shake, 0.30); _fov_kick = maxf(_fov_kick, 7.2)
		"dimension_rend":
			AudioManager.play_sfx("judgment_cut", 0.03)
			var tp: Vector3 = locked_enemy.global_position if (locked_enemy != null and is_instance_valid(locked_enemy)) else (global_position + fwd * 5.2)
			SlashVfx3D.spawn_judgment_cut(parent3d, tp + Vector3(0, 1.4, 0), 5.8)
			_shake = 0.34; _fov_kick = 7.0
			var hit_dr: bool = false
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
					var en := e as DmcToiletEnemy3D
					if en.global_position.distance_to(tp) <= 6.4:
						en.take_hit(dmg * 0.65, 76.0, en.global_position - tp, 4.6, true)
						hit_dr = true
			if hit_dr:
				PmcState.register_hit("dimension_rend", "Rozdarcie Wymiaru", 46.0, 18.0)
			get_tree().create_timer(0.24).timeout.connect(func():
				if not is_instance_valid(self) or not is_instance_valid(parent3d): return
				AudioManager.play_sfx("poise_break", 0.06)
				SlashVfx3D.spawn_shockwave(parent3d, tp, 6.8, Color("#7A58E8"))
				SlashVfx3D.spawn_impact_light(parent3d, tp + Vector3(0, 1.6, 0), Color("#8864F0"), 5.0, 0.34)
				for e2 in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(e2) and e2.has_method("is_alive") and e2.call("is_alive"):
						var en2 := e2 as DmcToiletEnemy3D
						if en2.global_position.distance_to(tp) <= 6.8:
							en2.take_hit(dmg * 0.50, 62.0, en2.global_position - tp, 5.2, true)
			)
		"abyss_rain":
			AudioManager.play_sfx("meteor", 0.04)
			var ctr: Vector3 = locked_enemy.global_position if (locked_enemy != null and is_instance_valid(locked_enemy)) else (global_position + fwd * 6.0)
			SlashVfx3D.spawn_shockwave(parent3d, ctr, 7.2, Color("#D84A18"))
			for i in range(8):
				var ang: float = (float(i) / 8.0) * TAU + randf_range(-0.2, 0.2)
				var rr: float = randf_range(0.6, 5.8) if i > 0 else 0.0
				var mn := Node3D.new()
				mn.position = ctr + Vector3(cos(ang) * rr, 11.5 + float(i) * 1.4, sin(ang) * rr)
				var mi := MeshInstance3D.new(); mi.mesh = coil_mesh_ref; mi.material_override = mats_ref["poop_blade"]; mi.scale = Vector3(2.4, 2.4, 2.4)
				mn.add_child(mi)
				mn.set_script(preload("res://scripts/game/MeteorShot.gd"))
				mn.set("dmg", dmg * 0.34)
				parent3d.add_child(mn)
			_shake = maxf(_shake, 0.32); _fov_kick = maxf(_fov_kick, 6.5)
		"apocalypse_judgment":
			AudioManager.play_sfx("phase_roar", 0.04)
			SlashVfx3D.spawn_shockwave(parent3d, global_position, 9.0, Color("#FFE082"))
			_fov_kick = 9.0; _shake = 0.42
			get_tree().create_timer(0.18).timeout.connect(func():
				if not is_instance_valid(self) or not is_instance_valid(parent3d): return
				AudioManager.play_sfx("judgment_cut", 0.04)
				SlashVfx3D.spawn_judgment_cut(parent3d, global_position + Vector3(0, 1.5, 0), 7.8)
				for e_mid in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(e_mid) and e_mid.has_method("is_alive") and e_mid.call("is_alive"):
						var enm := e_mid as DmcToiletEnemy3D
						if enm.global_position.distance_to(global_position) <= 9.5:
							enm.take_hit(dmg * 0.35, 80.0, enm.global_position - global_position, 3.8, true)
			)
			get_tree().create_timer(0.38).timeout.connect(func():
				if not is_instance_valid(self) or not is_instance_valid(parent3d): return
				AudioManager.play_sfx("royal_release", 0.04)
				SlashVfx3D.spawn_apocalypse_nova(parent3d, global_position)
				_hitstop = maxf(_hitstop, 0.115); _shake = 0.52; _fov_kick = 10.5
				var hit_ap: bool = false
				for e_fin in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(e_fin) and e_fin.has_method("is_alive") and e_fin.call("is_alive"):
						var enf := e_fin as DmcToiletEnemy3D
						if enf.global_position.distance_to(global_position) <= 11.5:
							enf.take_hit(dmg * 0.85, 165.0, enf.global_position - global_position, 7.0, true)
							hit_ap = true
				if hit_ap:
					PmcState.register_hit("apocalypse_judgment", "Apokalipsa Kupsztala!", 72.0, 28.0)
					PmcState.push_callout("APOKALIPSA KUPSZTALA!", Color("#FFE082"))
			)

func _spawn_drive_wave(pos: Vector3, dir: Vector3, dmg: float, tilt_z_deg: float = 12.0, rev: bool = false) -> void:
	var n := Node3D.new()
	n.position = pos
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	n.rotation.y = atan2(-flat.x, -flat.z)

	# Dual-layer crescent strictly aligned with the sword swing plane & travel vector!
	var arc := MeshInstance3D.new()
	arc.mesh = SculptedMeshes.create_slash_arc_mesh(2.6, 130.0, 0.85, 22, rev)
	arc.rotation_degrees = Vector3(0.0, 0.0, tilt_z_deg)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#C82C1C"); m.emission_enabled = true; m.emission = Color("#E84A1A"); m.emission_energy_multiplier = 3.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	arc.material_override = m
	n.add_child(arc)

	var arc_core := MeshInstance3D.new()
	arc_core.mesh = SculptedMeshes.create_slash_arc_mesh(2.64, 122.0, 0.32, 22, rev)
	arc_core.rotation_degrees = Vector3(0.0, 0.0, tilt_z_deg)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("#FFF0B8"); mc.emission_enabled = true; mc.emission = Color("#FFE288"); mc.emission_energy_multiplier = 4.6
	mc.cull_mode = BaseMaterial3D.CULL_DISABLED
	arc_core.material_override = mc
	n.add_child(arc_core)

	n.set_script(preload("res://scripts/game/PlayerWaveShot.gd"))
	n.set("vel", flat * 22.0); n.set("dmg", dmg); n.set("move_id", "claw_waves"); n.set("move_name", "Fala Pazurów")
	get_parent().add_child(n)

func _spawn_magic_arrow(pos: Vector3, dir: Vector3, dmg: float) -> void:
	var n := Node3D.new()
	n.name = "MagicBowArrow"
	n.position = pos
	var d_norm: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD

	var mat_shaft := StandardMaterial3D.new()
	mat_shaft.albedo_color = Color("#FFF4CC")
	mat_shaft.emission_enabled = true; mat_shaft.emission = Color("#FF5A18"); mat_shaft.emission_energy_multiplier = 5.2

	var mat_head := StandardMaterial3D.new()
	mat_head.albedo_color = Color("#FF1E38")
	mat_head.emission_enabled = true; mat_head.emission = Color("#FF3428"); mat_head.emission_energy_multiplier = 6.0

	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new(); sm.top_radius = 0.06; sm.bottom_radius = 0.06; sm.height = 2.6; sm.radial_segments = 12
	shaft.mesh = sm; shaft.material_override = mat_shaft
	shaft.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	n.add_child(shaft)

	var head_m := MeshInstance3D.new()
	var cone := CylinderMesh.new(); cone.top_radius = 0.01; cone.bottom_radius = 0.28; cone.height = 0.68; cone.radial_segments = 10
	head_m.mesh = cone; head_m.material_override = mat_head
	head_m.position = Vector3(0.0, 0.0, -1.42)
	head_m.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	n.add_child(head_m)

	var aura_ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.34; tm.outer_radius = 0.44; tm.rings = 20; tm.ring_segments = 6
	aura_ring.mesh = tm; aura_ring.material_override = mat_head
	aura_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	aura_ring.position = Vector3(0.0, 0.0, -0.5)
	n.add_child(aura_ring)

	var ol := OmniLight3D.new()
	ol.light_color = Color("#FF5A24"); ol.light_energy = 4.2; ol.omni_range = 8.0
	n.add_child(ol)

	n.set_script(preload("res://scripts/game/PlayerWaveShot.gd"))
	n.set("vel", d_norm * 34.0)
	n.set("dmg", dmg)
	n.set("aoe", 1.6)
	n.set("explosion_radius", 7.2)
	n.set("life", 2.0)
	n.set("move_id", "magic_arrow")
	n.set("move_name", "Łuk Otchłani")
	get_parent().add_child(n)
	n.look_at(pos + d_norm, Vector3.UP)

func _spawn_poop_bullet(pos: Vector3, vel: Vector3, dmg: float) -> void:
	var n := Node3D.new(); n.position = pos
	var mi := MeshInstance3D.new(); mi.mesh = coil_mesh_ref; mi.material_override = mats_ref["poop_blade"]; mi.scale = Vector3(1.1, 1.1, 1.1)
	n.add_child(mi)
	n.set_script(preload("res://scripts/game/PlayerWaveShot.gd"))
	n.set("vel", vel); n.set("dmg", dmg); n.set("aoe", 1.9); n.set("move_id", "poop_gun"); n.set("move_name", "Ostrzał Fekalny")
	get_parent().add_child(n)

func _spawn_round_trip(pos: Vector3, dir: Vector3, dmg: float) -> void:
	var n := Node3D.new(); n.position = pos
	var sw: Dictionary = SculptedMeshes.create_ornate_poop_sword(mats_ref)
	(sw["root"] as Node3D).rotation_degrees = Vector3(90, 0, 0)
	n.add_child(sw["root"])
	n.set_script(preload("res://scripts/game/RoundTripSword.gd"))
	n.set("vel", dir * 16.0); n.set("dmg", dmg)
	get_parent().add_child(n)

func try_hit_player(dmg: float, attacker: Node3D = null) -> void:
	PmcState.in_combat_timer = 6.0
	if parry_timer > 0.0:
		PmcState.guard_counter_window = 0.48
		if perfect_parry_window > 0.0:
			parry_timer = 0.0; perfect_parry_window = 0.0
			parry_counter_timer = 0.28
			PmcState.parry_count += 1
			PmcState.add_royal_charge(1)
			AudioManager.play_sfx("parry", 0.03)
			SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 4.4, Color("#FFE278"))
			SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position + Vector3(0, 1.2, 0), Color("#FFE278"), 26)
			PmcState.register_hit("royal_parry", "Królewskie Parowanie!", 45.0, 25.0)
			PmcState.push_callout("IDEALNE PAROWANIE! -> [LPM/PPM: KONTRA!]", Color("#FFE278"))
			_slowmo = 0.24; Engine.time_scale = 0.32; _fov_kick = -4.5
			if attacker != null and is_instance_valid(attacker) and attacker.has_method("take_hit"):
				var te: Vector3 = attacker.global_position - global_position
				te.y = 0.0
				if te.length_squared() > 0.01: rotation.y = atan2(-te.x, -te.z)
				attacker.call("take_hit", PmcState.get_base_sword_dmg() * 1.75, 100.0, te, 3.2, true)
			PmcState.emit_signal("toast_requested", "IDEALNE PAROWANIE! Kliknij LPM/PPM aby użyć Kontry z Bloku!")
			return
		else:
			PmcState.consume_stamina(14.0)
			AudioManager.play_sfx("parry", 0.1)
			SlashVfx3D.spawn_hilt_glint(get_parent() as Node3D, global_position + Vector3(0, 1.25, 0), Color("#FFE278"))
			PmcState.push_callout("ZABLOKOWANO! [LPM/PPM: KONTRA!]", Color("#FFD26A"))
			PmcState.take_damage(dmg * 0.18)
			return

	if iframe_timer > 0.0:
		iframe_timer = 0.0
		AudioManager.play_sfx("perfect_dodge", 0.04)
		PmcState.register_hit("perfect_dodge", "Idealny Unik!", 38.0, 16.0)
		PmcState.push_callout("IDEALNY UNIK!", Color("#6AE8FF"))
		_slowmo = 0.24; Engine.time_scale = 0.38
		PmcState.emit_signal("toast_requested", "IDEALNY UNIK! (+38 Stylu, +16% Trigger!)")
		return

	# Hyper-Armor Poise Check (Heavy hammer swings, Charged Heavies, Guard Counter, Riposte)
	var ha: float = float(_move_meta.get("hyper_armor", 1.0)) if active_move != "" else 1.0
	if PmcState.dt_active or (ha > 1.25 and PmcState.player_poise > 0.0):
		var broken_poise: bool = PmcState.damage_player_poise(dmg * (0.65 / maxf(1.0, ha)) * 1.5)
		if PmcState.dt_active or not broken_poise:
			_shake = 0.20
			SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position + Vector3(0, 1.1, 0), Color("#FFAE38"), 14)
			PmcState.push_callout("HYPER-ARMOR!", Color("#FFAE38"))
			PmcState.take_damage(dmg * 0.70)
			return

	_shake = 0.32; _shake_dir = Vector2(1.0, 0.2)
	_hurt_anim = "hurt_heavy"
	_hurt_dur = 0.36
	hurt_timer = _hurt_dur
	charging_heavy = false; PmcState.charge_ratio = 0.0
	var had_combo: bool = (combo_idx > 0 or active_move != "")
	combo_idx = 0; pause_stage = 0; combo_c_step = 0; queued_light = false; _pause_glint_done = false
	active_move = ""; _move_meta = {}; pending_skill_id = ""; skill_anim_timer = 0.0
	if had_combo:
		PmcState.push_callout("PRZERWANE COMBO!", Color("#E84232"))
	PmcState.take_damage(dmg)

func toggle_lock_on(cycle_if_locked: bool = false) -> void:
	if locked_enemy != null and is_instance_valid(locked_enemy):
		if not cycle_if_locked:
			locked_enemy = null
			return
		var alive: Array[DmcToiletEnemy3D] = []
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
				if (e as Node3D).global_position.distance_to(global_position) <= 30.0:
					alive.append(e as DmcToiletEnemy3D)
		if alive.size() <= 1:
			locked_enemy = null
			return
		alive.sort_custom(func(a: DmcToiletEnemy3D, b: DmcToiletEnemy3D) -> bool:
			return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position)
		)
		var idx: int = alive.find(locked_enemy)
		locked_enemy = alive[(idx + 1) % alive.size()]
		return
	locked_enemy = _nearest_enemy(30.0)

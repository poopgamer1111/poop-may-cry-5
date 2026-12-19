class_name DmcToiletEnemy3D
extends CharacterBody3D

signal damaged(en: DmcToiletEnemy3D, amount: float, pos: Vector3)
signal died(en: DmcToiletEnemy3D)
signal summon_minions_requested(pos: Vector3)

const BossHazardScript := preload("res://scripts/game/BossHazard.gd")

# Attack Token System: max 5 simultaneous attackers; non-token minions orbit & separate cleanly!
static var _attack_tokens: Array[DmcToiletEnemy3D] = []
const MAX_ACTIVE_ATTACKERS: int = 5

static func clear_all_tokens() -> void:
	_attack_tokens.clear()

static func _prune_tokens() -> void:
	for i in range(_attack_tokens.size() - 1, -1, -1):
		var en: DmcToiletEnemy3D = _attack_tokens[i]
		if en == null or not is_instance_valid(en) or not en.is_alive():
			_attack_tokens.remove_at(i)

static func active_token_count() -> int:
	_prune_tokens()
	return _attack_tokens.size()

func request_attack_token() -> bool:
	_prune_tokens()
	if self in _attack_tokens:
		return true
	if _attack_tokens.size() < MAX_ACTIVE_ATTACKERS:
		_attack_tokens.append(self)
		return true
	if is_boss:
		for i in range(_attack_tokens.size()):
			if not _attack_tokens[i].is_boss:
				_attack_tokens[i] = self
				return true
		_attack_tokens.append(self)
		return true
	return false

func release_attack_token() -> void:
	var idx: int = _attack_tokens.find(self)
	if idx >= 0:
		_attack_tokens.remove_at(idx)

var kind: String = "butcher"
var display_name: String = "Kibel Rzeźnik"
var is_boss: bool = false
var max_hp: float = 135.0
var hp: float = 135.0
var base_damage: float = 15.0
var max_poise: float = 34.0
var poise: float = 34.0
var move_speed: float = 4.8
var orbs_reward: int = 42
var enemy_scale: float = 1.04

var rig: Dictionary = {}
var body_hurtbox: Hurtbox3D = null
var _shader_meshes: Array[MeshInstance3D] = []
var telegraph_ring: MeshInstance3D
var telegraph_inner: MeshInstance3D
var stagger_halo: MeshInstance3D
var boss_fury_light: OmniLight3D
var mats_ref: Dictionary = {}
var coil_mesh_ref: Mesh

enum State { CHASE, STRAFE_CIRCLE, WINDUP, ATTACK, RECOVER, STAGGER, PHASE_ROAR, DYING, DEAD }
var ai_state: int = State.CHASE
var state_timer: float = 0.0
var state_total: float = 0.50
var windup_total: float = 0.55
var windup_radius: float = 3.0
var attack_kind: String = "punch"
var _is_delayed_windup: bool = false
var _telegraph_glint_done: bool = false
var hit_done: bool = false
var hit_stage2_done: bool = false
var atk_cd: float = 1.1
var boss_phase: int = 1
var phase_two: bool = false
var shield_broken: bool = false
var is_poise_broken: bool = false
var _riposte_locked: bool = false
var _t: float = 0.0
var local_hitstop_timer: float = 0.0
var _flash: float = 0.0
var _flinch_timer: float = 0.0
var _shield_recoil_timer: float = 0.0
var _flinch_dir: float = 0.0
var _special_cd: float = 3.5
var _charge_crater_cd: float = 0.0
var _strafe_dir: float = 1.0
var _stomp_ripple_cd: float = 0.0
var _dissolve_embers_done: bool = false
var air_suspend_timer: float = 0.0
var camp_id: int = 0
var is_aggroed: bool = true
var aggro_radius: float = 20.0
var home_pos: Vector3 = Vector3.ZERO
var nav_agent: NavigationAgent3D
var _nav_repath_t: float = 0.0

func setup(e_kind: String, spawn_p: Vector3, mats: Dictionary, wave_mult: float = 1.0) -> void:
	kind = e_kind
	position = spawn_p
	home_pos = spawn_p
	mats_ref = mats
	coil_mesh_ref = SculptedMeshes.get_glb_mesh("res://assets/models/poop_coil_hd.glb")
	_strafe_dir = 1.0 if randf() > 0.5 else -1.0

	var cfg: Dictionary = PmcData.ENEMIES[kind]
	display_name = String(cfg["name"])
	is_boss = bool(cfg.get("is_boss", false))
	max_hp = float(cfg["max_hp"]) * wave_mult
	hp = max_hp
	base_damage = float(cfg["damage"]) * (1.0 + (wave_mult - 1.0) * 0.30)
	max_poise = float(cfg["poise"])
	poise = max_poise
	move_speed = float(cfg["speed"])
	orbs_reward = randi_range(100, 120) if is_boss else randi_range(3, 5)
	enemy_scale = float(cfg["scale"])
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = maxf(0.32, 0.58 * enemy_scale); cap.height = maxf(1.10, 2.0 * enemy_scale)
	cs.shape = cap; cs.position = Vector3(0, cap.height * 0.5, 0)
	add_child(cs)

	nav_agent = NavigationAgent3D.new()
	nav_agent.name = "NavAgent"
	nav_agent.path_desired_distance = 1.25
	nav_agent.target_desired_distance = 1.6
	nav_agent.radius = maxf(0.34, 0.60 * enemy_scale)
	add_child(nav_agent)

	# Passive Hurtbox3D on Layer 6 (EnemyHurtbox) detecting Layer 4 (PlayerHitbox)
	body_hurtbox = Hurtbox3D.new()
	body_hurtbox.name = "EnemyHurtbox"
	body_hurtbox.owner_actor = self
	body_hurtbox.configure_layers(32, 8)
	add_child(body_hurtbox)

	var hrb_cs := CollisionShape3D.new()
	hrb_cs.name = "EnemyHurtboxShape"
	var hrb_cap := CapsuleShape3D.new()
	hrb_cap.radius = maxf(0.42, 0.68 * enemy_scale)
	hrb_cap.height = maxf(1.25, 2.1 * enemy_scale)
	hrb_cs.shape = hrb_cap
	hrb_cs.position = Vector3(0.0, hrb_cap.height * 0.5, 0.0)
	body_hurtbox.add_child(hrb_cs)
	body_hurtbox.collision_shape = hrb_cs

	rig = SculptedMeshes.create_demonic_toilet_rig(kind, mats)
	add_child(rig["root"])
	_collect_shader_meshes(rig["root"] as Node)

	telegraph_ring = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.90; tm.outer_radius = 1.0; tm.rings = 32; tm.ring_segments = 8
	telegraph_ring.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.95, 0.22, 0.14, 0.85)
	tmat.emission_enabled = true; tmat.emission = Color("#FF2A14"); tmat.emission_energy_multiplier = 2.6
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_ring.material_override = tmat
	telegraph_ring.position = Vector3(0, 0.08, 0)
	telegraph_ring.visible = false
	add_child(telegraph_ring)

	telegraph_inner = MeshInstance3D.new()
	var im := CylinderMesh.new(); im.top_radius = 1.0; im.bottom_radius = 1.0; im.height = 0.04; im.radial_segments = 28
	telegraph_inner.mesh = im
	var imat := StandardMaterial3D.new()
	imat.albedo_color = Color(1.0, 0.42, 0.12, 0.28)
	imat.emission_enabled = true; imat.emission = Color("#FF5A16"); imat.emission_energy_multiplier = 1.6
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_inner.material_override = imat
	telegraph_inner.position = Vector3(0, 0.06, 0)
	telegraph_inner.visible = false
	add_child(telegraph_inner)

	stagger_halo = MeshInstance3D.new()
	var hm := TorusMesh.new(); hm.inner_radius = 0.65; hm.outer_radius = 0.78; hm.rings = 24; hm.ring_segments = 6
	stagger_halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color("#FFE678"); hmat.emission_enabled = true; hmat.emission = Color("#FFD040"); hmat.emission_energy_multiplier = 3.2
	stagger_halo.material_override = hmat
	stagger_halo.position = Vector3(0, 2.35 * enemy_scale, 0)
	stagger_halo.visible = false
	add_child(stagger_halo)

	if is_boss:
		boss_fury_light = OmniLight3D.new()
		boss_fury_light.position = Vector3(0, 2.2 * enemy_scale, -0.4)
		boss_fury_light.light_color = Color("#FF4618")
		boss_fury_light.light_energy = 0.0
		boss_fury_light.omni_range = 10.0
		add_child(boss_fury_light)

func _collect_shader_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			_shader_meshes.append(mi)
	for c in n.get_children():
		_collect_shader_meshes(c)

func _set_shader_param(param: String, val: float) -> void:
	for mi in _shader_meshes:
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter(param, val)

func _exit_tree() -> void:
	release_attack_token()

func is_alive() -> bool:
	return ai_state != State.DEAD and ai_state != State.DYING

func apply_local_hitstop(duration: float) -> void:
	local_hitstop_timer = maxf(local_hitstop_timer, maxf(0.0, duration))

func apply_knockback(impulse: Vector3) -> void:
	var scale_mult: float = 0.35 if is_boss else 1.0
	velocity.x += impulse.x * scale_mult
	velocity.z += impulse.z * scale_mult

func _is_flier() -> bool:
	return kind == "fly_swarm" or kind == "boss_matriarch"

func lock_for_riposte(dur: float = 1.15) -> void:
	_riposte_locked = true
	is_poise_broken = true
	ai_state = State.STAGGER
	state_total = dur
	state_timer = dur
	telegraph_ring.visible = false; telegraph_inner.visible = false
	velocity.x = 0.0; velocity.z = 0.0

func _enter_phase_roar(col: Color, shock_r: float) -> void:
	ai_state = State.PHASE_ROAR
	state_total = 0.90
	state_timer = 0.90
	telegraph_ring.visible = false
	telegraph_inner.visible = false
	is_poise_broken = false
	stagger_halo.visible = false
	velocity.x = 0.0; velocity.z = 0.0
	_set_shader_param("phase_glow", 1.0 if boss_phase >= 3 else 0.55)
	var par := get_parent()
	if par != null and par.has_method("set_boss_phase_mood"):
		par.call("set_boss_phase_mood", boss_phase, kind)
	if par != null and par.has_method("register_ground_ripple"):
		par.call("register_ground_ripple", global_position)
	AudioManager.play_sfx("phase_roar", 0.03)
	SlashVfx3D.spawn_shockwave(par as Node3D, global_position, shock_r, col)
	SlashVfx3D.spawn_ground_crater(par as Node3D, global_position, shock_r * 0.85, col)
	SlashVfx3D.spawn_impact_light(par as Node3D, global_position + Vector3(0, 2.2, 0), col, 5.2, 0.75)

func _check_boss_phases() -> void:
	if not is_boss or ai_state == State.DEAD or ai_state == State.DYING:
		return
	var ratio: float = hp / maxf(1.0, max_hp)
	if kind == "boss_archtoilet":
		if boss_phase < 2 and ratio <= 0.65:
			boss_phase = 2; phase_two = true; move_speed *= 1.18
			_enter_phase_roar(Color("#FF741C"), 8.2)
			PmcState.push_callout("BOSS III: FAZA II!", Color("#FF741C"))
			PmcState.emit_signal("toast_requested", "%s — FAZA II: PRZEBUDZENIE TRONU!" % display_name)
		if boss_phase < 3 and ratio <= 0.30:
			boss_phase = 3; phase_two = true; move_speed *= 1.20
			if boss_fury_light != null: boss_fury_light.light_energy = 4.6
			_enter_phase_roar(Color("#FF2214"), 10.5)
			PmcState.push_callout("FAZA III: OSTATECZNA ZAGŁADA!", Color("#FF2A18"))
			PmcState.emit_signal("toast_requested", "%s — FAZA III: OSTATECZNA ZAGŁADA!" % display_name)
	elif boss_phase < 2 and ratio <= 0.50:
		boss_phase = 2; phase_two = true; move_speed *= 1.25
		if boss_fury_light != null: boss_fury_light.light_energy = 3.4
		_enter_phase_roar(Color("#FF441C"), 7.4)
		PmcState.push_callout("%s: FAZA II!" % display_name, Color("#FF5A1C"))
		PmcState.emit_signal("toast_requested", "%s WPADA W FAZĘ II!" % display_name)

func suspend_in_air(launch_vy: float, dur: float) -> void:
	if is_boss or not is_alive():
		return
	velocity.y = maxf(velocity.y, launch_vy)
	air_suspend_timer = maxf(air_suspend_timer, dur)
	ai_state = State.STAGGER
	telegraph_ring.visible = false
	telegraph_inner.visible = false
	release_attack_token()
	state_total = maxf(state_total, dur + 0.35)
	state_timer = maxf(state_timer, dur + 0.35)

func _separation_vec() -> Vector3:
	var sep := Vector3.ZERO
	var min_sep: float = maxf(1.25, 2.3 * enemy_scale)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e != self and e is DmcToiletEnemy3D:
			var other := e as DmcToiletEnemy3D
			if not other.is_alive(): continue
			var dvec: Vector3 = global_position - other.global_position
			dvec.y = 0.0
			var d: float = dvec.length()
			if d > 0.01 and d < min_sep:
				sep += dvec.normalized() * ((min_sep - d) / min_sep)
	return sep

func _physics_process(delta: float) -> void:
	if local_hitstop_timer > 0.0:
		local_hitstop_timer = maxf(0.0, local_hitstop_timer - delta)
		return
	_t += delta
	if ai_state == State.DEAD:
		return

	if ai_state == State.DYING:
		state_timer -= delta
		var dp: float = clampf(1.0 - (state_timer / maxf(0.05, state_total)), 0.0, 1.0)
		EnemyAnimator.apply_pose(rig, "death_collapse", clampf(dp * 2.1, 0.0, 1.0), _t, delta)
		if dp >= 0.34:
			var dis: float = clampf((dp - 0.34) / 0.66, 0.0, 1.0)
			_set_shader_param("dissolve_amount", dis)
			if not _dissolve_embers_done:
				_dissolve_embers_done = true
				SlashVfx3D.spawn_ash_dissolve(get_parent() as Node3D, global_position, enemy_scale, Color("#FF6A28") if is_boss else Color("#C86428"))
		if state_timer <= 0.0:
			ai_state = State.DEAD
			visible = false
			release_attack_token()
			emit_signal("died", self)
		return

	if _flash > 0.0:
		_flash -= delta
		_set_shader_param("hit_flash", clampf(_flash * 9.0, 0.0, 1.0))
		if _flash <= 0.0 and rig.has("body"):
			_set_shader_param("hit_flash", 0.0)
			(rig["body"] as Node3D).scale = Vector3(enemy_scale, enemy_scale, enemy_scale)

	if _flinch_timer > 0.0: _flinch_timer -= delta
	if _shield_recoil_timer > 0.0: _shield_recoil_timer -= delta
	if _stomp_ripple_cd > 0.0: _stomp_ripple_cd -= delta

	if stagger_halo.visible:
		stagger_halo.rotate_y(delta * 5.0)

	var pl: Node3D = _get_player()
	if pl == null:
		return
	var to_p: Vector3 = pl.global_position - global_position
	to_p.y = 0.0
	var dist: float = to_p.length()

	# Camp Aggro Check (DS3-style monster encampments!)
	if not is_aggroed:
		velocity.x = 0.0; velocity.z = 0.0
		_anim_idle(delta)
		var trigger_aggro: bool = (dist <= aggro_radius)
		var par_fog := get_parent()
		var fg_z: float = float(par_fog.get("fog_gate_z")) if (par_fog != null and "fog_gate_z" in par_fog) else -58.0
		if is_boss and pl.global_position.z <= fg_z:
			trigger_aggro = true
		if trigger_aggro:
			_aggro_camp()
		if position.y > 0.05:
			move_and_slide()
		return

	if atk_cd > 0.0: atk_cd -= delta
	if _special_cd > 0.0: _special_cd -= delta

	_check_boss_phases()
	if ai_state == State.PHASE_ROAR:
		state_timer -= delta
		var rp: float = clampf(1.0 - (state_timer / maxf(0.05, state_total)), 0.0, 1.0)
		EnemyAnimator.apply_pose(rig, "boss_phase_roar", rp, _t, delta)
		if state_timer <= 0.0:
			ai_state = State.CHASE
			atk_cd = 0.40
		return

	if _is_flier() and ai_state != State.STAGGER:
		var target_y: float = 1.6 if kind == "fly_swarm" else (4.2 if (ai_state == State.WINDUP and "dive" in attack_kind) else (0.4 if "dive" in attack_kind and ai_state == State.ATTACK else 1.35))
		position.y = lerpf(position.y, target_y + sin(_t * 2.8) * 0.25, delta * (6.5 if "dive" in attack_kind else 3.2))
		velocity.y = 0.0
	elif air_suspend_timer > 0.0 and not _is_flier():
		air_suspend_timer = maxf(0.0, air_suspend_timer - delta)
		if position.y >= 1.65 or velocity.y <= 0.6:
			var hover_y: float = 2.35 + sin(_t * 6.5) * 0.22
			velocity.y = (hover_y - position.y) * 5.0
		else:
			velocity.y -= 10.0 * delta
	else:
		if not is_on_floor():
			var g: float = 12.5 if ai_state == State.STAGGER else 22.0
			velocity.y -= g * delta
		elif velocity.y < 0.0:
			velocity.y = 0.0

	if not _is_flier() and not is_on_floor() and ai_state != State.STAGGER:
		ai_state = State.STAGGER
		state_total = maxf(state_total, 0.45)
		state_timer = maxf(state_timer, 0.45)

	match ai_state:
		State.CHASE, State.STRAFE_CIRCLE:
			_face(to_p, delta)
			if kind == "necromancer" and _special_cd <= 0.0:
				_special_cd = 6.0
				_necromancer_heal()

			if kind == "bomber" and dist <= 2.3:
				_bomber_detonate()
				return

			var want_r: float = maxf(1.8, 2.6 * enemy_scale)
			if kind in ["spitter", "necromancer", "fly_swarm", "mortar_cistern", "mirror_porcelain"]:
				want_r = 9.5
			elif kind == "frost_bidet":
				want_r = 7.2
			elif kind == "vortex_drain":
				want_r = 6.2
			elif kind == "whip_horror":
				want_r = 4.6
			elif kind == "golem":
				want_r = 3.6
			elif kind == "plunger_lancer":
				want_r = 5.4
			elif is_boss:
				want_r = 4.4

			var can_try_atk: bool = (atk_cd <= 0.0 and dist <= (18.0 if is_boss else (14.5 if want_r > 5.0 else 11.0)))
			if can_try_atk:
				if request_attack_token():
					ai_state = State.CHASE
					_pick_attack(dist, pl)
					move_and_slide()
					return
				else:
					ai_state = State.STRAFE_CIRCLE
			elif not is_boss and not (self in _attack_tokens) and dist < 8.5:
				ai_state = State.STRAFE_CIRCLE
			else:
				ai_state = State.CHASE

			var sep: Vector3 = _separation_vec() * 3.8
			if ai_state == State.STRAFE_CIRCLE:
				var rad_dir: Vector3 = to_p.normalized() if dist > 0.1 else Vector3.FORWARD
				var tan_dir: Vector3 = Vector3(-rad_dir.z, 0.0, rad_dir.x) * _strafe_dir
				var radial_pull: float = 0.0
				if dist < 5.2: radial_pull = -0.8
				elif dist > 7.8: radial_pull = 0.8
				var mv_v: Vector3 = (tan_dir * 0.85 + rad_dir * radial_pull).normalized() * (move_speed * 0.65) + sep
				velocity.x = mv_v.x; velocity.z = mv_v.z
				EnemyAnimator.apply_pose(rig, "strafe_circle", 0.0, _t, delta)
			elif dist > want_r:
				var d_dir: Vector3 = to_p.normalized()
				if not _is_flier() and nav_agent != null:
					var nav_map: RID = nav_agent.get_navigation_map()
					if nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(nav_map) > 0:
						_nav_repath_t -= delta
						if _nav_repath_t <= 0.0:
							_nav_repath_t = 0.18
							nav_agent.target_position = pl.global_position
						var next_pt: Vector3 = nav_agent.get_next_path_position()
						var to_next: Vector3 = next_pt - global_position
						to_next.y = 0.0
						if to_next.length_squared() > 0.04:
							d_dir = to_next.normalized()
				velocity.x = d_dir.x * move_speed + sep.x
				velocity.z = d_dir.z * move_speed + sep.z
				_anim_walk(delta)
				if is_boss and _stomp_ripple_cd <= 0.0:
					_stomp_ripple_cd = 0.45
					var par := get_parent()
					if par != null and par.has_method("register_ground_ripple"):
						par.call("register_ground_ripple", global_position)
			else:
				velocity.x = sep.x; velocity.z = sep.z
				_anim_idle(delta)

		State.WINDUP:
			state_timer -= delta
			var track_rate: float = 0.35 if _is_delayed_windup else (0.45 if is_boss else 0.55)
			_face(to_p, delta * track_rate)
			var wp: float = clampf(1.0 - (state_timer / maxf(0.05, windup_total)), 0.0, 1.0)
			var is_ranged_windup: bool = attack_kind in ["spit", "boulder", "matriarch_barrage", "arch_crown_barrage", "frost_fan", "mirror_volley", "mortar_lob", "matriarch_acid_pools", "arch_meteor_apocalypse", "arch_judgment_rings", "matriarch_swarm_call"]
			if wp >= 0.65 and not is_ranged_windup:
				var fwd_w: Vector3 = -global_transform.basis.z; fwd_w.y = 0.0
				var lunge_k: float = (wp - 0.65) / 0.35
				if fwd_w.length_squared() > 0.001:
					fwd_w = fwd_w.normalized()
					velocity.x = fwd_w.x * (move_speed * 0.85 * lunge_k)
					velocity.z = fwd_w.z * (move_speed * 0.85 * lunge_k)
			else:
				velocity.x = 0.0; velocity.z = 0.0
			if not _telegraph_glint_done and state_timer <= (0.30 if not is_boss else 0.22):
				_telegraph_glint_done = true
				var glint_col: Color = Color("#FF3424") if _is_delayed_windup else Color("#FFE26A")
				SlashVfx3D.spawn_hilt_glint(get_parent() as Node3D, global_position + Vector3(0, 1.9 * enemy_scale, 0), glint_col)
				if _is_delayed_windup:
					AudioManager.play_sfx("boss_telegraph", 0.04)
			_anim_windup(wp, delta)
			if telegraph_inner.visible:
				var r_now: float = windup_radius * clampf(wp, 0.05, 1.0)
				telegraph_inner.scale = Vector3(r_now, 1.0, r_now)
			if state_timer <= 0.0:
				ai_state = State.ATTACK
				hit_done = false
				hit_stage2_done = false
				_charge_crater_cd = 0.0
				state_total = _attack_duration()
				state_timer = state_total
		State.ATTACK:
			state_timer -= delta
			_run_attack(to_p, dist, delta)
			if state_timer <= 0.0:
				telegraph_ring.visible = false
				telegraph_inner.visible = false
				release_attack_token()
				if rig.has("body"): (rig["body"] as Node3D).rotation_degrees = Vector3.ZERO
				ai_state = State.RECOVER
				state_total = 0.30 if boss_phase >= 3 else (0.38 if phase_two else 0.54)
				state_timer = state_total
				atk_cd = 0.65 if boss_phase >= 3 else (0.82 if phase_two else 1.15)
		State.RECOVER:
			velocity.x = 0.0; velocity.z = 0.0
			state_timer -= delta
			_anim_idle(delta)
			if state_timer <= 0.0:
				ai_state = State.CHASE
		State.STAGGER:
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
			state_timer -= delta
			var st_p: float = clampf(1.0 - (state_timer / maxf(0.05, state_total)), 0.0, 1.0)
			if _riposte_locked:
				EnemyAnimator.apply_pose(rig, "riposte_victim", st_p, _t, delta)
			elif not is_on_floor() and not _is_flier():
				EnemyAnimator.apply_pose(rig, "air_juggle_spin", st_p, _t, delta)
			elif is_poise_broken:
				EnemyAnimator.apply_pose(rig, "poise_broken_kneel", st_p, _t, delta)
			else:
				EnemyAnimator.apply_pose(rig, "hit_flinch", st_p, _t, delta, _flinch_dir)
			if state_timer <= 0.0 and (is_on_floor() or _is_flier()):
				if rig.has("body"): (rig["body"] as Node3D).rotation_degrees = Vector3.ZERO
				_riposte_locked = false
				poise = max_poise
				is_poise_broken = false
				stagger_halo.visible = false
				shield_broken = false
				release_attack_token()
				ai_state = State.CHASE

	move_and_slide()
	var par_b := get_parent()
	if par_b != null and "map_bounds" in par_b:
		var mb: Rect2 = par_b.get("map_bounds")
		position.x = clampf(position.x, mb.position.x + 0.5, mb.position.x + mb.size.x - 0.5)
		position.z = clampf(position.z, mb.position.y + 0.5, mb.position.y + mb.size.y - 0.5)

func _attack_duration() -> float:
	match attack_kind:
		"punch_combo": return 0.50
		"warden_combo", "arch_double_slam": return 0.58
		"warden_whirlwind": return 0.72
		"charge", "warden_charge", "arch_royal_charge": return 0.48
		"matriarch_dive", "matriarch_delayed_dive": return 0.46
		"arch_annihilation_wave": return 0.65
		"warden_delayed_cleave", "arch_delayed_execution": return 0.42
		"assassin_cross", "shield_bash": return 0.36
		"lance_dash": return 0.44
		"berserk_spin": return 0.78
		"vortex_pull": return 0.62
		"frost_fan", "mirror_volley", "mortar_lob": return 0.36
		_: return 0.30

func _pick_attack(dist: float, pl: Node3D = null) -> void:
	var r: float = randf()
	var pl_far_or_evading: bool = (dist > 9.0) or (pl != null and (bool(pl.get("is_dodging")) or bool(pl.get("charging_heavy"))))
	match kind:
		"spitter", "fly_swarm", "necromancer":
			attack_kind = "punch" if dist < 2.8 else "spit"
			_windup(0.48, 2.5, false)
		"assassin":
			if dist > 4.0 and _special_cd <= 0.0:
				_special_cd = 4.5
				if pl != null:
					SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y)
					global_position = pl.global_position - (-pl.global_transform.basis.z) * 2.4
			attack_kind = "assassin_cross" if r < 0.7 else "punch"
			_windup(0.38, 2.6, false)
		"shieldbearer":
			attack_kind = "shield_bash" if r < 0.68 else "punch"
			_windup(0.56, 3.2, false)
		"whip_horror":
			attack_kind = "whip_sweep"
			_windup(0.64, 5.2, false)
		"golem":
			attack_kind = "boulder" if dist > 5.5 else "slam"
			_windup(0.75, 4.4, attack_kind == "slam")
		"frost_bidet":
			attack_kind = "frost_fan" if dist > 3.2 else "slam"
			_windup(0.56, 4.4, false)
		"plunger_lancer":
			attack_kind = "lance_dash" if dist > 3.0 else "punch"
			_windup(0.52, 4.2, true)
		"mortar_cistern":
			attack_kind = "mortar_lob"
			_windup(0.68, 4.2, false)
		"berserker_flush":
			attack_kind = "berserk_spin" if r < 0.68 else "punch_combo"
			_windup(0.46, 3.8, false)
		"vortex_drain":
			attack_kind = "vortex_pull" if dist > 2.4 else "slam"
			_windup(0.62, 7.2, false)
		"mirror_porcelain":
			if _special_cd <= 0.0 and pl != null:
				_special_cd = 3.8
				var side_v: Vector3 = (pl.global_transform.basis.x * (-1.0 if randf() < 0.5 else 1.0)) * 4.5
				SlashVfx3D.spawn_ghost_afterimage(get_parent() as Node3D, global_position, rotation.y)
				global_position = Vector3(clampf(pl.global_position.x + side_v.x, -17.0, 17.0), 0.0, clampf(pl.global_position.z + side_v.z, -17.0, 17.0))
			attack_kind = "mirror_volley"
			_windup(0.46, 3.2, false)
		"boss_warden":
			if pl_far_or_evading and r < 0.65:
				attack_kind = "warden_charge"
				_windup(0.64, 3.8, false)
			elif dist < 3.6 and r < 0.55:
				attack_kind = "warden_whirlwind" if phase_two else "slam"
				_windup(0.76, 6.2, false)
			elif r < 0.55:
				attack_kind = "warden_delayed_cleave"
				_windup(1.12, 5.8, true)
			elif r < 0.78:
				attack_kind = "warden_quake_line"
				_windup(0.78, 4.8, false)
			else:
				attack_kind = "warden_combo"
				_windup(0.70, 5.8, false)
		"boss_matriarch":
			if phase_two and _special_cd <= 0.0:
				_special_cd = 10.5
				attack_kind = "matriarch_swarm_call"
				_windup(0.72, 5.8, false)
			elif pl_far_or_evading and r < 0.60:
				attack_kind = "matriarch_barrage"
				_windup(0.60, 3.5, false)
			elif dist < 3.8 or r < 0.45:
				attack_kind = "matriarch_delayed_dive"
				_windup(1.08, 6.0, true)
			else:
				attack_kind = "matriarch_acid_pools"
				_windup(0.64, 4.0, false)
		"boss_archtoilet":
			if boss_phase >= 3 and dist < 4.5 and r < 0.48:
				attack_kind = "arch_annihilation_wave"
				_windup(0.92, 9.0, true)
			elif pl_far_or_evading and r < 0.62:
				attack_kind = "arch_royal_charge" if randf() < 0.55 else "arch_crown_barrage"
				_windup(0.74, 4.4, false)
			elif boss_phase >= 2 and r < 0.56:
				attack_kind = "arch_meteor_apocalypse" if randf() < 0.5 else "arch_judgment_rings"
				_windup(0.78, 5.5, false)
			elif r < 0.78:
				attack_kind = "arch_delayed_execution"
				_windup(1.22, 6.6, true)
			else:
				attack_kind = "arch_double_slam"
				_windup(0.80, 6.4, false)
		_:
			if kind == "titan" and dist > 4.8 and r < 0.45:
				attack_kind = "charge"
				_windup(0.68, 3.2, false)
			elif (kind == "butcher" or kind == "titan") and r < 0.42:
				attack_kind = "punch_combo"
				_windup(0.54, 3.2 * enemy_scale, false)
			else:
				attack_kind = "punch" if r < 0.65 else "slam"
				_windup(0.56 if attack_kind == "punch" else 0.76, 3.4 * enemy_scale, attack_kind == "slam")

func _aggro_camp() -> void:
	is_aggroed = true
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is DmcToiletEnemy3D:
			var other := e as DmcToiletEnemy3D
			if other.camp_id == camp_id and camp_id > 0:
				other.is_aggroed = true

func _windup(dur: float, ring_r: float, is_delayed: bool = false) -> void:
	ai_state = State.WINDUP
	_telegraph_glint_done = false
	var speed_mult: float = 0.80 if boss_phase >= 3 else (0.88 if phase_two else 1.0)
	if is_boss:
		_is_delayed_windup = is_delayed
		windup_total = dur * speed_mult
		var hide_ring_b: bool = attack_kind in ["spit", "boulder", "matriarch_barrage", "arch_crown_barrage", "frost_fan", "mirror_volley", "mortar_lob"]
		telegraph_ring.visible = not hide_ring_b
		telegraph_inner.visible = not hide_ring_b
	else:
		# Regular mobs ALWAYS use a readable 1.0s heavy melee swing — NO floor AoE circles!
		_is_delayed_windup = true
		windup_total = maxf(dur, 1.00)
		telegraph_ring.visible = false
		telegraph_inner.visible = false
	state_total = windup_total
	state_timer = windup_total
	windup_radius = ring_r
	telegraph_ring.scale = Vector3(ring_r, 0.16, ring_r)
	telegraph_inner.scale = Vector3(0.2, 1.0, 0.2)

func _run_attack(_to_p: Vector3, dist: float, delta: float) -> void:
	var fwd: Vector3 = -global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	var pl: Node3D = _get_player()
	var pl_pos: Vector3 = pl.global_position if pl != null else (global_position + fwd * 6.0)
	var arena_parent: Node3D = get_parent() as Node3D
	var ap: float = clampf(1.0 - (state_timer / maxf(0.05, state_total)), 0.0, 1.0)

	if attack_kind == "charge" or attack_kind == "warden_charge" or attack_kind == "arch_royal_charge" or attack_kind == "lance_dash":
		var spd: float = 21.0 if attack_kind == "lance_dash" else (17.0 if attack_kind == "arch_royal_charge" else 15.0)
		velocity.x = fwd.x * spd; velocity.z = fwd.z * spd
		EnemyAnimator.apply_pose(rig, "atk_lance_dash" if attack_kind == "lance_dash" else "windup_charge", ap if attack_kind == "lance_dash" else 1.0, _t, delta)
		_charge_crater_cd -= delta
		if attack_kind == "arch_royal_charge" and _charge_crater_cd <= 0.0:
			_charge_crater_cd = 0.16
			SlashVfx3D.spawn_ground_crater(arena_parent, global_position, 2.8, Color("#FF4618"))
		if not hit_done and dist <= 2.6 * enemy_scale:
			hit_done = true
			AudioManager.play_sfx("toilet_attack", 0.06)
			_damage_player(base_damage * (1.30 if attack_kind == "lance_dash" else 1.25))
		return

	if attack_kind == "berserk_spin":
		rotation.y += delta * 18.0
		velocity.x = fwd.x * 7.5; velocity.z = fwd.z * 7.5
		EnemyAnimator.apply_pose(rig, "atk_warden_whirlwind", ap, _t, delta)
		if not hit_done and ap >= 0.22:
			hit_done = true
			AudioManager.play_sfx("toilet_attack", 0.06)
			SlashVfx3D.spawn_slash_arc(arena_parent, global_position + Vector3(0, 1.1, 0), rotation.y, Vector3(0, 0, 10), 3.6, 300.0, true, 0.24)
			if dist <= 3.8: _damage_player(base_damage * 0.85)
		elif not hit_stage2_done and ap >= 0.62:
			hit_stage2_done = true
			AudioManager.play_sfx("slash_spin", 0.05)
			SlashVfx3D.spawn_shockwave(arena_parent, global_position, 4.0, Color("#FF4218"))
			if dist <= 4.0: _damage_player(base_damage * 0.95)
		return

	if attack_kind == "vortex_pull":
		EnemyAnimator.apply_pose(rig, "atk_vortex_pull", ap, _t, delta)
		if pl != null and ap < 0.68 and dist <= 9.5 and dist > 1.8:
			var pull_d: Vector3 = (global_position - pl.global_position); pull_d.y = 0.0
			pl.global_position += pull_d.normalized() * delta * 6.8
		if not hit_done and ap >= 0.72:
			hit_done = true
			AudioManager.play_sfx("slash_heavy", 0.06)
			SlashVfx3D.spawn_shockwave(arena_parent, global_position, 4.8, Color("#9842FF"))
			if dist <= 4.8: _damage_player(base_damage * 1.15)
		return

	if attack_kind == "warden_whirlwind":
		rotation.y += delta * 15.0
		EnemyAnimator.apply_pose(rig, "atk_warden_whirlwind", ap, _t, delta)
		if not hit_done and state_timer <= 0.50:
			hit_done = true
			AudioManager.play_sfx("slash_spin", 0.04)
			SlashVfx3D.spawn_slash_arc(arena_parent, global_position + Vector3(0, 1.4, 0), rotation.y, Vector3(0, 0, 8), 6.2, 340.0, true, 0.36)
			if dist <= 6.2: _damage_player(base_damage * 1.15)
		elif not hit_stage2_done and state_timer <= 0.22:
			hit_stage2_done = true
			AudioManager.play_sfx("slash_spin", 0.06)
			SlashVfx3D.spawn_shockwave(arena_parent, global_position, 6.5, Color("#FF6A14"))
			if dist <= 6.4: _damage_player(base_damage * 1.20)
		return

	if attack_kind == "punch_combo":
		if ap < 0.5:
			EnemyAnimator.apply_pose(rig, "atk_punch_l", ap * 2.0, _t, delta)
		else:
			EnemyAnimator.apply_pose(rig, "atk_punch_r", (ap - 0.5) * 2.0, _t, delta)
		if not hit_done and ap >= 0.18:
			hit_done = true
			AudioManager.play_sfx("slash_light_1", 0.08)
			if dist <= 2.9 * enemy_scale: _damage_player(base_damage * 0.78)
		elif not hit_stage2_done and ap >= 0.65:
			hit_stage2_done = true
			AudioManager.play_sfx("slash_light_2", 0.08)
			if dist <= 3.1 * enemy_scale: _damage_player(base_damage * 0.92)
		return

	if attack_kind == "warden_combo" or attack_kind == "arch_double_slam":
		if attack_kind == "warden_combo":
			if ap < 0.5: EnemyAnimator.apply_pose(rig, "atk_warden_sweep", ap * 2.0, _t, delta)
			else: EnemyAnimator.apply_pose(rig, "atk_warden_chop", (ap - 0.5) * 2.0, _t, delta)
		else:
			if ap < 0.5: EnemyAnimator.apply_pose(rig, "atk_arch_slam_l", ap * 2.0, _t, delta)
			else: EnemyAnimator.apply_pose(rig, "atk_arch_slam_r", (ap - 0.5) * 2.0, _t, delta)
		if not hit_done:
			hit_done = true
			if attack_kind == "warden_combo":
				AudioManager.play_sfx("slash_spin", 0.06)
				SlashVfx3D.spawn_slash_arc(arena_parent, global_position + Vector3(0, 1.4, 0), rotation.y, Vector3(0, 0, 12), 5.8, 200.0, false, 0.28)
			else:
				AudioManager.play_sfx("slash_heavy", 0.08)
				SlashVfx3D.spawn_shockwave(arena_parent, global_position + fwd * 2.2, 5.2, Color("#FF5A16"))
				SlashVfx3D.spawn_ground_crater(arena_parent, global_position + fwd * 2.2, 4.6, Color("#FF5A16"))
			if dist <= 5.8: _damage_player(base_damage * 1.10)
		elif not hit_stage2_done and state_timer <= 0.26:
			hit_stage2_done = true
			AudioManager.play_sfx("helm_breaker", 0.05)
			SlashVfx3D.spawn_shockwave(arena_parent, global_position + fwd * 2.0, 6.4, Color("#FF3B18"))
			SlashVfx3D.spawn_ground_crater(arena_parent, global_position + fwd * 2.0, 5.6, Color("#FF3B18"))
			if dist <= 6.4: _damage_player(base_damage * 1.35)
		return

	if attack_kind == "arch_annihilation_wave":
		EnemyAnimator.apply_pose(rig, "atk_warden_quake", ap, _t, delta)
		if not hit_done:
			hit_done = true
			_fire_giant_ring_wave(arena_parent, pl, 12.5, Color("#FF2A14"))
		elif not hit_stage2_done and state_timer <= 0.30:
			hit_stage2_done = true
			_fire_giant_ring_wave(arena_parent, pl, 14.0, Color("#FF9C2E"))
		return

	var anim_name: String = "atk_punch_r"
	match attack_kind:
		"shield_bash": anim_name = "atk_shield_bash"
		"assassin_cross": anim_name = "atk_assassin_cross"
		"whip_sweep": anim_name = "atk_whip_lash"
		"slam", "boss_nova", "arch_delayed_execution": anim_name = "atk_slam"
		"warden_delayed_cleave": anim_name = "atk_warden_chop"
		"warden_quake_line": anim_name = "atk_warden_quake"
		"matriarch_dive", "matriarch_delayed_dive": anim_name = "atk_matriarch_dive"
		"matriarch_swarm_call", "arch_judgment_rings", "arch_meteor_apocalypse": anim_name = "atk_arch_summon"
		"frost_fan": anim_name = "atk_frost_fan"
		"mirror_volley": anim_name = "atk_mirror_volley"
		"mortar_lob", "spit", "boulder", "matriarch_barrage", "arch_crown_barrage", "matriarch_acid_pools": anim_name = "atk_spit"
	EnemyAnimator.apply_pose(rig, anim_name, ap, _t, delta)

	if not hit_done:
		hit_done = true
		match attack_kind:
			"punch":
				AudioManager.play_sfx("toilet_attack", 0.10)
				if dist <= maxf(2.4, 2.8 * enemy_scale): _damage_player(base_damage)
			"frost_fan":
				AudioManager.play_sfx("judgment_cut", 0.08)
				SlashVfx3D.spawn_shockwave(arena_parent, global_position, 4.4, Color("#62DCFF"))
				for off in [-0.42, -0.21, 0.0, 0.21, 0.42]:
					var df: Vector3 = fwd.rotated(Vector3.UP, float(off))
					_spawn_enemy_proj(global_position + Vector3(0, 1.4, 0) + df * 0.8, df * 13.5, base_damage * 0.78)
			"mirror_volley":
				AudioManager.play_sfx("stink_revolver", 0.08)
				for off in [-0.26, 0.0, 0.26]:
					var dm: Vector3 = fwd.rotated(Vector3.UP, float(off))
					_spawn_enemy_proj(global_position + Vector3(0, 1.5, 0) + dm * 0.8, dm * 17.5, base_damage * 0.85)
			"mortar_lob":
				AudioManager.play_sfx("poop_gun", 0.06)
				# Telegraphed heavy boulder volley (NO annoying floor AoE spam on regular mobs!)
				for off in [-0.20, 0.0, 0.20]:
					var db: Vector3 = fwd.rotated(Vector3.UP, float(off))
					_spawn_enemy_proj(global_position + Vector3(0, 1.85, 0) + db * 0.9, db * 14.5, base_damage * 0.95)
			"shield_bash":
				velocity.x = fwd.x * 7.5; velocity.z = fwd.z * 7.5
				AudioManager.play_sfx("slash_heavy", 0.08)
				SlashVfx3D.spawn_shockwave(arena_parent, global_position + fwd * 1.4, 3.0, Color("#FFE26A"))
				if dist <= 3.2: _damage_player(base_damage * 1.15)
			"assassin_cross":
				AudioManager.play_sfx("slash_light_2", 0.04)
				SlashVfx3D.spawn_slash_arc(arena_parent, global_position + Vector3(0, 1.2, 0), rotation.y, Vector3(0, 0, 38), 3.0, 170.0, true, 0.22)
				SlashVfx3D.spawn_slash_arc(arena_parent, global_position + Vector3(0, 1.2, 0), rotation.y, Vector3(0, 0, -38), 3.0, 170.0, true, 0.22)
				if dist <= 3.1: _damage_player(base_damage * 1.22)
			"whip_sweep":
				var wr: float = 5.8 if is_boss else 5.2
				AudioManager.play_sfx("slash_spin", 0.06)
				SlashVfx3D.spawn_slash_arc(arena_parent, global_position + Vector3(0, 1.3, 0), rotation.y, Vector3(0, 0, 8), wr, 220.0, false, 0.28)
				if dist <= wr: _damage_player(base_damage * 1.20)
			"slam", "boss_nova", "warden_delayed_cleave", "arch_delayed_execution":
				var is_del: bool = ("delayed" in attack_kind)
				var rad: float = 6.6 if is_del else (6.5 if is_boss else (4.4 if kind == "golem" or kind == "titan" else 3.4))
				AudioManager.play_sfx("helm_breaker" if is_del else "slash_heavy", 0.08)
				var imp_p: Vector3 = global_position + (fwd * 1.8 if is_del else Vector3.ZERO)
				SlashVfx3D.spawn_shockwave(arena_parent, imp_p, rad, Color("#FF3B18") if is_del else Color("#E83B1C"))
				SlashVfx3D.spawn_ground_crater(arena_parent, imp_p, rad * 0.9, Color("#FF3B18") if is_del else Color("#E83B1C"))
				SlashVfx3D.spawn_impact_light(arena_parent, imp_p + Vector3(0, 1.5, 0), Color("#FF4618"), 4.2, 0.32)
				if dist <= rad + 0.6: _damage_player(base_damage * (1.50 if is_del else 1.35))
			"warden_quake_line":
				AudioManager.play_sfx("helm_breaker", 0.04)
				SlashVfx3D.spawn_ground_crater(arena_parent, global_position, 4.2, Color("#FF5A16"))
				for i in range(4):
					var p_haz: Vector3 = global_position + fwd * (3.6 + float(i) * 3.2)
					_spawn_hazard("geyser", p_haz, 2.5, 0.55 + float(i) * 0.22, base_damage * 1.15)
			"matriarch_acid_pools":
				AudioManager.play_sfx("poop_gun", 0.06)
				for ang in [0.0, 2.1, 4.2]:
					var p_ac: Vector3 = pl_pos + Vector3(cos(ang) * 2.8, 0.0, sin(ang) * 2.8)
					_spawn_hazard("acid_pool", p_ac, 2.8, 0.85, base_damage * 0.95)
			"matriarch_dive", "matriarch_delayed_dive":
				AudioManager.play_sfx("helm_breaker", 0.05)
				SlashVfx3D.spawn_shockwave(arena_parent, Vector3(global_position.x, 0.1, global_position.z), 6.2, Color("#6CE632"))
				SlashVfx3D.spawn_ground_crater(arena_parent, global_position, 5.2, Color("#6CE632"))
				if dist <= 6.0: _damage_player(base_damage * (1.48 if "delayed" in attack_kind else 1.35))
			"matriarch_swarm_call":
				AudioManager.play_sfx("phase_roar", 0.04)
				emit_signal("summon_minions_requested", global_position)
				SlashVfx3D.spawn_shockwave(arena_parent, global_position, 6.0, Color("#6CE632"))
				if dist <= 5.8: _damage_player(base_damage * 0.90)
			"arch_judgment_rings":
				AudioManager.play_sfx("judgment_cut", 0.04)
				for i in range(3):
					var offset := Vector3(randf_range(-3.2, 3.2), 0.0, randf_range(-3.2, 3.2)) if i > 0 else Vector3.ZERO
					_spawn_hazard("rift_eruption", pl_pos + offset, 3.2, 0.85 + float(i) * 0.20, base_damage * 1.25)
			"arch_meteor_apocalypse":
				AudioManager.play_sfx("meteor", 0.05)
				for i in range(5):
					var mpos: Vector3 = pl_pos + Vector3(randf_range(-5.5, 5.5), 0.0, randf_range(-5.5, 5.5))
					_spawn_hazard("boss_meteor", mpos, 3.0, 0.85 + float(i) * 0.18, base_damage * 1.30)
			"spit", "boulder", "matriarch_barrage", "arch_crown_barrage":
				AudioManager.play_sfx("poop_gun", 0.08)
				var offsets: Array = [-0.36, -0.18, 0.0, 0.18, 0.36] if ("barrage" in attack_kind) else ([-0.24, 0.0, 0.24] if (kind == "spitter" or is_boss) else [0.0])
				for off in offsets:
					var d: Vector3 = fwd.rotated(Vector3.UP, float(off))
					_spawn_enemy_proj(global_position + Vector3(0, 1.5, 0) + d * 0.8, d * (15.5 if is_boss else 14.0), base_damage * 0.85)

func _fire_giant_ring_wave(arena_parent: Node3D, pl: Node3D, rad: float, col: Color) -> void:
	AudioManager.play_sfx("royal_release", 0.06)
	SlashVfx3D.spawn_shockwave(arena_parent, global_position, rad, col)
	SlashVfx3D.spawn_ground_crater(arena_parent, global_position, rad * 0.65, col)
	if pl != null:
		var d_xz: float = Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z).length()
		if d_xz <= rad and pl.global_position.y < 1.85:
			_damage_player(base_damage * 1.40)

func _spawn_hazard(h_type: String, pos: Vector3, rad: float, dly: float, dmg: float) -> void:
	if get_parent() == null:
		return
	var hz := BossHazardScript.new()
	hz.setup(h_type, pos, rad, dly, dmg, self)
	get_parent().add_child(hz)

func _necromancer_heal() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e != self and e.has_method("is_alive") and e.call("is_alive"):
			var en := e as DmcToiletEnemy3D
			if en.global_position.distance_to(global_position) <= 12.0 and en.hp < en.max_hp:
				en.hp = minf(en.max_hp, en.hp + 28.0)
				SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, en.global_position + Vector3(0, 1.4, 0), Color("#78D946"), 10)

func _bomber_detonate() -> void:
	ai_state = State.DEAD
	telegraph_ring.visible = false; telegraph_inner.visible = false
	visible = false
	release_attack_token()
	AudioManager.play_sfx("meteor", 0.08)
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 4.8, Color("#78D946"))
	SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, global_position, 4.4, Color("#78D946"))
	var pl: Node3D = _get_player()
	if pl != null and pl.global_position.distance_to(global_position) <= 4.6:
		_damage_player(base_damage)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e != self and e.has_method("is_alive") and e.call("is_alive"):
			if (e as Node3D).global_position.distance_to(global_position) <= 5.0:
				(e as DmcToiletEnemy3D).take_hit(55.0, 40.0, (e as Node3D).global_position - global_position, 5.0, true)
	CoinPickup3D.spawn_burst(get_parent() as Node3D, global_position, orbs_reward, orbs_reward, false)
	emit_signal("died", self)

func _spawn_enemy_proj(pos: Vector3, vel: Vector3, dmg: float) -> void:
	var n := Node3D.new(); n.position = pos
	var mi := MeshInstance3D.new(); mi.mesh = coil_mesh_ref; mi.material_override = mats_ref["demon_eye"]; mi.scale = Vector3(1.15, 1.15, 1.15)
	n.add_child(mi)
	n.set_script(preload("res://scripts/game/SimpleEnemyShot.gd"))
	n.set("vel", vel); n.set("dmg", dmg); n.set("owner_enemy", self)
	get_parent().add_child(n)

func _damage_player(dmg: float) -> void:
	var pl: Node3D = _get_player()
	if pl != null and pl.has_method("try_hit_player"):
		pl.call("try_hit_player", dmg, self)

func take_hit(dmg: float, poise_dmg: float, knock_dir: Vector3, launch_y: float = 0.0, guard_break: bool = false) -> void:
	if ai_state == State.DEAD or ai_state == State.DYING or ai_state == State.PHASE_ROAR:
		return

	if kind == "shieldbearer" and not shield_broken and ai_state != State.STAGGER:
		var fwd: Vector3 = -global_transform.basis.z; fwd.y = 0.0
		var hit_from_front: bool = knock_dir.dot(fwd) < 0.25
		if hit_from_front and not guard_break:
			_shield_recoil_timer = 0.28
			AudioManager.play_sfx("parry", 0.12)
			SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position + Vector3(0, 1.3, 0) + fwd * 0.8, Color("#FFE484"), 14)
			emit_signal("damaged", self, dmg * 0.2, global_position + Vector3(0, 2.2, 0))
			hp = maxf(1.0, hp - dmg * 0.2)
			return
		elif guard_break:
			shield_broken = true
			AudioManager.play_sfx("parry", 0.04)
			poise = 0.0
			PmcState.push_callout("PRZEŁAMANO TARCZĘ!", Color("#FFE484"))
			PmcState.emit_signal("toast_requested", "PRZEŁAMANO TARCZĘ KIBLA!")

	var final_dmg: float = dmg * (1.50 if is_poise_broken else 1.0)
	if not is_aggroed:
		_aggro_camp()
	hp = maxf(0.0, hp - final_dmg)
	poise = maxf(0.0, poise - poise_dmg)
	_check_boss_phases()
	_flash = 0.12
	_set_shader_param("hit_flash", 1.0)
	if rig.has("body"):
		(rig["body"] as Node3D).scale = Vector3(enemy_scale * 1.12, enemy_scale * 0.88, enemy_scale * 1.12)

	# Hit-Stun Lock: any enemy you actively beat CANNOT attack you back!
	if not is_boss and hp > 0.0:
		telegraph_ring.visible = false
		telegraph_inner.visible = false
		release_attack_token()
		if ai_state != State.PHASE_ROAR:
			ai_state = State.STAGGER
			state_total = maxf(state_total if is_poise_broken else 0.72, 0.72)
			state_timer = maxf(state_timer if is_poise_broken else 0.72, 0.72)

	var side_r: Vector3 = global_transform.basis.x
	_flinch_dir = signf(knock_dir.dot(side_r)) if knock_dir.length_squared() > 0.001 else 0.0
	_flinch_timer = 0.22

	AudioManager.play_sfx("hit_heavy", 0.1)
	SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position + Vector3(0, 1.2 * enemy_scale, 0), Color("#FFE26A") if is_poise_broken else Color("#FF9D3B"), 16)
	emit_signal("damaged", self, final_dmg, global_position + Vector3(0, 2.0 * enemy_scale, 0))

	# No horizontal knockback — enemies stay right in front of the player's blades!
	velocity.x = 0.0
	velocity.z = 0.0

	if launch_y > 0.5 and not is_boss:
		velocity.y = launch_y; ai_state = State.STAGGER
		telegraph_ring.visible = false; telegraph_inner.visible = false
		release_attack_token()
		state_total = maxf(0.82, air_suspend_timer + 0.35)
		state_timer = maxf(0.82, air_suspend_timer + 0.35)
	elif launch_y < -2.0 and not is_on_floor():
		air_suspend_timer = 0.0
		velocity.y = launch_y
	elif not is_boss and position.y > 0.45 and not _is_flier():
		# Juggling mid-air targets refreshes hang-time so aerial combos keep them floating!
		air_suspend_timer = maxf(air_suspend_timer, 0.55)
		velocity.y = maxf(velocity.y, 1.8)

	if hp <= 0.0:
		if kind == "bomber":
			_bomber_detonate()
			return
		ai_state = State.DYING
		state_total = 0.92
		state_timer = 0.92
		_dissolve_embers_done = false
		telegraph_ring.visible = false; telegraph_inner.visible = false; stagger_halo.visible = false
		_set_shader_param("hit_flash", 0.0)
		release_attack_token()
		SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 4.4 * enemy_scale, Color("#FF8E2B"))
		if is_boss:
			SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, global_position, 7.5, Color("#FF5A16"))
		PmcState.kills_total += 1
		if is_boss and not (kind in PmcState.bosses_defeated):
			PmcState.bosses_defeated.append(kind)
		CoinPickup3D.spawn_burst(get_parent() as Node3D, global_position, orbs_reward, 20 if is_boss else orbs_reward, is_boss)
		return

	if poise <= 0.0 and not is_poise_broken and ai_state != State.PHASE_ROAR:
		is_poise_broken = true
		stagger_halo.visible = true
		ai_state = State.STAGGER
		telegraph_ring.visible = false; telegraph_inner.visible = false
		release_attack_token()
		AudioManager.play_sfx("poise_break", 0.05)
		SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 3.8 * enemy_scale, Color("#FFE26A"))
		if is_boss:
			PmcState.push_callout("PRZEŁAMANIE POSTAWY! (1.5x DMG / [F]: EGZEKUCJA!)", Color("#FFE26A"))
		state_total = 2.4 if is_boss else 1.45
		state_timer = state_total

func _get_player() -> Node3D:
	var arr: Array = get_tree().get_nodes_in_group("player")
	return arr[0] as Node3D if arr.size() > 0 else null

func _face(to_p: Vector3, delta: float) -> void:
	if to_p.length_squared() < 0.001: return
	rotation.y = lerp_angle(rotation.y, atan2(-to_p.x, -to_p.z), clampf(delta * 8.0, 0.0, 1.0))

func _anim_walk(delta: float) -> void:
	if _shield_recoil_timer > 0.0:
		EnemyAnimator.apply_pose(rig, "shield_recoil", 1.0 - (_shield_recoil_timer / 0.28), _t, delta)
		return
	if _flinch_timer > 0.0:
		EnemyAnimator.apply_pose(rig, "hit_flinch", 1.0 - (_flinch_timer / 0.22), _t, delta, _flinch_dir)
		return
	var anim_name := "walk_heavy"
	match kind:
		"assassin": anim_name = "walk_agile"
		"shieldbearer": anim_name = "walk_shield"
		"bomber": anim_name = "walk_frantic"
		"fly_swarm", "boss_matriarch": anim_name = "hover_fly"
	EnemyAnimator.apply_pose(rig, anim_name, 0.0, _t, delta)

func _anim_idle(delta: float) -> void:
	if _shield_recoil_timer > 0.0:
		EnemyAnimator.apply_pose(rig, "shield_recoil", 1.0 - (_shield_recoil_timer / 0.28), _t, delta)
		return
	if _flinch_timer > 0.0:
		EnemyAnimator.apply_pose(rig, "hit_flinch", 1.0 - (_flinch_timer / 0.22), _t, delta, _flinch_dir)
		return
	var anim_name := "idle_boss" if is_boss else ("hover_fly" if _is_flier() else "idle_normal")
	EnemyAnimator.apply_pose(rig, anim_name, 0.0, _t, delta)

func _anim_windup(wp: float, delta: float) -> void:
	var anim_name := "swing_heavy_1s"
	if not is_boss:
		if attack_kind in ["spit", "boulder", "frost_fan", "mirror_volley", "mortar_lob"]:
			anim_name = "windup_summon"
		elif attack_kind in ["slam", "boss_nova"]:
			anim_name = "swing_slam_1s"
		elif attack_kind in ["whip_sweep", "assassin_cross", "berserk_spin", "vortex_pull"]:
			anim_name = "swing_sweep_1s"
		elif attack_kind in ["lance_dash", "shield_bash", "charge"]:
			anim_name = "swing_thrust_1s"
		else:
			anim_name = "swing_heavy_1s"
	elif _is_delayed_windup:
		anim_name = "windup_delayed_heavy"
	elif attack_kind in ["charge", "warden_charge", "arch_royal_charge", "matriarch_dive"]:
		anim_name = "windup_charge"
	elif attack_kind in ["warden_combo", "whip_sweep", "warden_whirlwind", "assassin_cross"]:
		anim_name = "windup_sweep"
	elif attack_kind in ["arch_meteor_apocalypse", "arch_judgment_rings", "matriarch_swarm_call", "spit", "boulder", "matriarch_barrage", "arch_crown_barrage", "matriarch_acid_pools"]:
		anim_name = "windup_summon"
	elif attack_kind in ["slam", "boss_nova", "arch_double_slam", "warden_quake_line", "arch_annihilation_wave"]:
		anim_name = "windup_slam"
	EnemyAnimator.apply_pose(rig, anim_name, wp, _t, delta)

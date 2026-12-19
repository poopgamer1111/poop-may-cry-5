class_name CombatJuiceController
extends Node

## Game Feel ("Juice") layer wired to Hitbox3D.hit_landed (AGENTS.md §2):
## - Localized hitstop (45ms light / 80ms heavy) via parameters/TimeScale/scale on attacker & victim
## - Directional trauma-based camera shake on Camera3D / SpringArm3D
## - Brief hit-flash material (shader_parameter hit_flash/flash_amount or material_override restore)
## - One-shot GPUParticles3D impact sparks at hit point
## - Light directional horizontal knockback

signal juice_applied(target: Node3D, attack: AttackData, hitstop_sec: float, trauma: float)

@export_range(0.02, 0.15, 0.005) var light_hitstop_sec: float = 0.042
@export_range(0.04, 0.20, 0.005) var heavy_hitstop_sec: float = 0.064
@export_range(0.03, 0.25, 0.005) var hit_flash_duration: float = 0.09
@export_range(0.5, 6.0, 0.1) var trauma_decay_rate: float = 2.6
@export_range(0.05, 1.0, 0.02) var max_shake_offset: float = 0.30
@export_range(0.0, 2.0, 0.05) var knockback_scale: float = 0.0
@export_range(0.0, 3.0, 0.05) var devil_knockback_mult: float = 0.0

var attacker_root: Node3D = null
var attacker_fsm: CombatStateMachine = null
var attacker_anim: CombatAnimationController = null
var camera_ref: Camera3D = null
var spring_arm_ref: SpringArm3D = null

var trauma: float = 0.0
var shake_direction: Vector2 = Vector2(1.0, 0.35)
var last_shake_offset: Vector2 = Vector2.ZERO
var last_sparks_node: GPUParticles3D = null
var last_blood_node: GPUParticles3D = null
var last_devil_fire_node: GPUParticles3D = null

var _time: float = 0.0
var _victim_hitstops: Array[Dictionary] = []
var _flash_entries: Array[Dictionary] = []
var _spark_entries: Array[Dictionary] = []
var _flash_mat: StandardMaterial3D = null
var _devil_flash_mat: StandardMaterial3D = null

func setup(actor: Node3D, fsm: CombatStateMachine, anim_ctrl: CombatAnimationController, cam: Camera3D, arm: SpringArm3D, hitbox: Hitbox3D, hitbox_l: Hitbox3D = null) -> void:
	attacker_root = actor
	attacker_fsm = fsm
	attacker_anim = anim_ctrl
	camera_ref = cam
	spring_arm_ref = arm

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color("#FFF4D6")
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color("#FFE2A0")
	_flash_mat.emission_energy_multiplier = 2.4

	_devil_flash_mat = StandardMaterial3D.new()
	_devil_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_devil_flash_mat.albedo_color = Color("#FF7818")
	_devil_flash_mat.emission_enabled = true
	_devil_flash_mat.emission = Color("#FF3C04")
	_devil_flash_mat.emission_energy_multiplier = 3.2

	if hitbox != null and not hitbox.hit_landed.is_connected(_on_hit_landed):
		hitbox.hit_landed.connect(_on_hit_landed)
	if hitbox_l != null and not hitbox_l.hit_landed.is_connected(_on_hit_landed):
		hitbox_l.hit_landed.connect(_on_hit_landed)

func _physics_process(delta: float) -> void:
	step(delta)

func _on_hit_landed(target: Node3D, _hurtbox: Hurtbox3D, attack: AttackData, hit_position: Vector3) -> void:
	apply_hit_juice(target, attack, hit_position)

func apply_hit_juice(target: Node3D, attack: AttackData, hit_position: Vector3) -> void:
	if target == null or not is_instance_valid(target) or attack == null:
		return

	var devil_on: bool = PmcState.dt_active
	var is_heavy: bool = (attack.damage >= 42.0 or attack.hitstop_duration >= 0.058)
	var hs_dur: float = clampf(attack.hitstop_duration, 0.040, 0.065) if attack.hitstop_duration > 0.0 else (heavy_hitstop_sec if is_heavy else light_hitstop_sec)

	# 1. Localized hitstop on ATTACKER (parameters/TimeScale/scale = 0.0, NEVER Engine.time_scale)
	if attacker_fsm != null and is_instance_valid(attacker_fsm):
		attacker_fsm.trigger_hitstop(hs_dur, attack.shake_trauma * (1.30 if devil_on else 1.0))
	if attacker_anim != null and is_instance_valid(attacker_anim):
		attacker_anim.sync_time_scale()

	# 2. Localized hitstop on VICTIM (AnimationTree TimeScale + optional procedural hook)
	_apply_victim_hitstop(target, hs_dur)

	# 3. Directional hit vector & trauma-based camera shake
	var hit_dir: Vector3 = _compute_hit_direction(target)
	var proj_dir: Vector2 = _project_dir_to_camera(hit_dir)
	add_trauma(attack.shake_trauma * (1.30 if devil_on else 1.0), proj_dir)

	# 4. Brief hit-flash on struck model (fiery molten ignition during Devil Form!)
	trigger_hit_flash(target, 0.14 if devil_on else hit_flash_duration, devil_on)

	# 5. GPUParticles3D sparks + crimson blood splatter (+ fiery burst in Devil Form!)
	var fx_parent: Node3D = _resolve_fx_parent(target)
	last_sparks_node = spawn_hit_sparks(fx_parent, hit_position, hit_dir, is_heavy or devil_on)
	last_blood_node = spawn_blood_burst(fx_parent, hit_position, hit_dir, is_heavy)
	if devil_on:
		last_devil_fire_node = spawn_devil_fire_burst(fx_parent, hit_position, hit_dir, is_heavy)

	# 6. Horizontal knockback disabled so enemies stay in melee range for sticky combos
	var kb_mult: float = knockback_scale * (devil_knockback_mult if devil_on else 1.0)
	var kb_vec: Vector3 = hit_dir * (attack.knockback_force * kb_mult)
	kb_vec.y = 0.0
	if kb_vec.length_squared() > 0.0001:
		if target.has_method("apply_knockback"):
			target.call("apply_knockback", kb_vec)
		elif target is CharacterBody3D:
			var cb := target as CharacterBody3D
			cb.velocity.x += kb_vec.x
			cb.velocity.z += kb_vec.z

	juice_applied.emit(target, attack, hs_dur, attack.shake_trauma)

func add_trauma(amount: float, dir_2d: Vector2) -> void:
	trauma = clampf(trauma + maxf(0.0, amount), 0.0, 1.0)
	if dir_2d.length_squared() > 0.0001:
		shake_direction = dir_2d.normalized()

func trigger_hit_flash(target: Node3D, duration: float, fiery: bool = false) -> void:
	if target == null or not is_instance_valid(target):
		return
	var use_mat: Material = _devil_flash_mat if (fiery and _devil_flash_mat != null) else _flash_mat
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(target, meshes)
	for mi in meshes:
		var existing_idx: int = _find_flash_entry(mi)
		if existing_idx >= 0:
			var rec: Dictionary = _flash_entries[existing_idx]
			rec["timer"] = maxf(float(rec["timer"]), duration)
			rec["duration"] = maxf(float(rec["duration"]), duration)
			if bool(rec["is_shader"]):
				mi.set_instance_shader_parameter("hit_flash", 1.0)
				if bool(rec["has_flash_amount"]):
					mi.set_instance_shader_parameter("flash_amount", 1.0)
			else:
				mi.material_override = use_mat
			continue

		if mi.material_override is ShaderMaterial:
			var smat := mi.material_override as ShaderMaterial
			var has_fa: bool = false
			if smat.shader != null:
				has_fa = smat.shader.code.contains("flash_amount")
			mi.set_instance_shader_parameter("hit_flash", 1.0)
			if has_fa:
				mi.set_instance_shader_parameter("flash_amount", 1.0)
			_flash_entries.append({
				"mesh": mi,
				"is_shader": true,
				"has_flash_amount": has_fa,
				"orig_mat": null,
				"timer": duration,
				"duration": duration,
				"value": 1.0,
			})
		else:
			var orig_mat: Material = mi.material_override
			mi.material_override = use_mat
			_flash_entries.append({
				"mesh": mi,
				"is_shader": false,
				"has_flash_amount": false,
				"orig_mat": orig_mat,
				"timer": duration,
				"duration": duration,
				"value": 1.0,
			})

func spawn_hit_sparks(parent_node: Node3D, hit_pos: Vector3, hit_dir: Vector3, is_heavy: bool) -> GPUParticles3D:
	if parent_node == null or not is_instance_valid(parent_node):
		return null
	var gp := GPUParticles3D.new()
	gp.name = "HitSparks"
	gp.one_shot = true
	gp.explosiveness = 0.96
	gp.amount = 28 if is_heavy else 16
	gp.lifetime = 0.34 if is_heavy else 0.24
	gp.position = parent_node.to_local(hit_pos) if parent_node.is_inside_tree() else hit_pos

	var pm := ParticleProcessMaterial.new()
	var dir_n: Vector3 = hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	pm.direction = Vector3(dir_n.x, 0.45, dir_n.z).normalized()
	pm.spread = 38.0
	pm.initial_velocity_min = 4.5
	pm.initial_velocity_max = 10.5 if is_heavy else 7.2
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.scale_min = 0.7
	pm.scale_max = 1.45 if is_heavy else 1.1
	gp.process_material = pm

	var bm := BoxMesh.new()
	bm.size = Vector3(0.055, 0.055, 0.24 if is_heavy else 0.16)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#FFE69A") if is_heavy else Color("#FFD06A")
	bm.material = sm
	gp.draw_pass_1 = bm

	parent_node.add_child(gp)
	gp.emitting = true
	_spark_entries.append({"node": gp, "timer": gp.lifetime + 0.18})
	return gp

func spawn_blood_burst(parent_node: Node3D, hit_pos: Vector3, hit_dir: Vector3, is_heavy: bool) -> GPUParticles3D:
	if parent_node == null or not is_instance_valid(parent_node):
		return null
	var gp := GPUParticles3D.new()
	gp.name = "HitBlood"
	gp.one_shot = true
	gp.explosiveness = 0.92
	gp.amount = 24 if is_heavy else 14
	gp.lifetime = 0.42 if is_heavy else 0.34
	gp.position = parent_node.to_local(hit_pos) if parent_node.is_inside_tree() else hit_pos

	var pm := ParticleProcessMaterial.new()
	var dir_n: Vector3 = hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	pm.direction = Vector3(dir_n.x, 0.38, dir_n.z).normalized()
	pm.spread = 46.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 8.4 if is_heavy else 5.8
	pm.gravity = Vector3(0.0, -16.0, 0.0)
	pm.scale_min = 0.75
	pm.scale_max = 1.6 if is_heavy else 1.15
	gp.process_material = pm

	var smesh := SphereMesh.new()
	smesh.radius = 0.055 if is_heavy else 0.042
	smesh.height = 0.11 if is_heavy else 0.084
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#9A0C1A")
	bmat.emission_enabled = true
	bmat.emission = Color("#5C0610")
	bmat.emission_energy_multiplier = 0.85
	bmat.roughness = 0.28
	smesh.material = bmat
	gp.draw_pass_1 = smesh

	parent_node.add_child(gp)
	gp.emitting = true
	_spark_entries.append({"node": gp, "timer": gp.lifetime + 0.20})
	return gp

func spawn_devil_fire_burst(parent_node: Node3D, hit_pos: Vector3, hit_dir: Vector3, is_heavy: bool) -> GPUParticles3D:
	if parent_node == null or not is_instance_valid(parent_node):
		return null
	var gp := GPUParticles3D.new()
	gp.name = "HitDevilFire"
	gp.one_shot = true
	gp.explosiveness = 0.85
	gp.amount = 34 if is_heavy else 22
	gp.lifetime = 0.48
	gp.position = parent_node.to_local(hit_pos) if parent_node.is_inside_tree() else hit_pos

	var pm := ParticleProcessMaterial.new()
	var dir_n: Vector3 = hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	pm.direction = Vector3(dir_n.x * 0.7, 0.85, dir_n.z * 0.7).normalized()
	pm.spread = 52.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 7.8 if is_heavy else 5.8
	pm.gravity = Vector3(0.0, 5.5, 0.0)
	pm.scale_min = 0.8
	pm.scale_max = 1.75 if is_heavy else 1.35
	gp.process_material = pm

	var smesh := SphereMesh.new()
	smesh.radius = 0.08 if is_heavy else 0.06
	smesh.height = 0.16 if is_heavy else 0.12
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color("#FF8A18")
	fmat.emission_enabled = true
	fmat.emission = Color("#FF4608")
	fmat.emission_energy_multiplier = 3.2
	smesh.material = fmat
	gp.draw_pass_1 = smesh

	parent_node.add_child(gp)
	gp.emitting = true
	_spark_entries.append({"node": gp, "timer": gp.lifetime + 0.22})
	return gp

func step(delta: float) -> void:
	var dt: float = maxf(0.0, delta)
	_time += dt

	# 1. Restore victim AnimationTree TimeScale when local hitstop ends
	for i in range(_victim_hitstops.size() - 1, -1, -1):
		var rec: Dictionary = _victim_hitstops[i]
		var raw_tree: Variant = rec.get("tree")
		var t_left: float = float(rec["timer"]) - dt
		if raw_tree == null or not is_instance_valid(raw_tree):
			_victim_hitstops.remove_at(i)
		elif t_left <= 0.0:
			(raw_tree as AnimationTree).set(&"parameters/TimeScale/scale", 1.0)
			_victim_hitstops.remove_at(i)
		else:
			rec["timer"] = t_left

	# 2. Decay shader hit-flash & restore original material_override
	var decay_alpha: float = 1.0 - exp(-18.0 * dt)
	for i in range(_flash_entries.size() - 1, -1, -1):
		var frec: Dictionary = _flash_entries[i]
		var raw_mi: Variant = frec.get("mesh")
		if raw_mi == null or not is_instance_valid(raw_mi):
			_flash_entries.remove_at(i)
			continue
		var mi := raw_mi as MeshInstance3D
		var ft: float = float(frec["timer"]) - dt
		frec["timer"] = ft
		if bool(frec["is_shader"]):
			var nv: float = lerpf(float(frec["value"]), 0.0, decay_alpha)
			frec["value"] = nv
			var out_v: float = 0.0 if ft <= 0.0 else nv
			mi.set_instance_shader_parameter("hit_flash", out_v)
			if bool(frec["has_flash_amount"]):
				mi.set_instance_shader_parameter("flash_amount", out_v)
			if ft <= 0.0:
				_flash_entries.remove_at(i)
		else:
			if ft <= 0.0:
				mi.material_override = frec.get("orig_mat") as Material
				_flash_entries.remove_at(i)

	# 3. Clean up expired one-shot GPUParticles3D sparks
	for i in range(_spark_entries.size() - 1, -1, -1):
		var srec: Dictionary = _spark_entries[i]
		var raw_gp: Variant = srec.get("node")
		var st: float = float(srec["timer"]) - dt
		if raw_gp == null or not is_instance_valid(raw_gp):
			_spark_entries.remove_at(i)
		elif st <= 0.0:
			(raw_gp as GPUParticles3D).queue_free()
			_spark_entries.remove_at(i)
		else:
			srec["timer"] = st

	# 4. Directional trauma-based camera shake
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - trauma_decay_rate * dt)
	if trauma > 0.001:
		var mag: float = trauma * trauma * max_shake_offset
		var ox: float = (shake_direction.x * 0.7 + sin(_time * 82.0) * 0.45) * mag
		var oy: float = (shake_direction.y * 0.7 + cos(_time * 94.0) * 0.45) * mag
		last_shake_offset = Vector2(ox, oy)
		if camera_ref != null and is_instance_valid(camera_ref):
			camera_ref.h_offset = ox
			camera_ref.v_offset = oy
	else:
		last_shake_offset = Vector2.ZERO

func _apply_victim_hitstop(target: Node3D, hs_dur: float) -> void:
	var v_tree: AnimationTree = _find_victim_anim_tree(target)
	if v_tree != null:
		v_tree.set(&"parameters/TimeScale/scale", 0.0)
		var updated: bool = false
		for rec in _victim_hitstops:
			if rec.get("tree") == v_tree:
				rec["timer"] = maxf(float(rec["timer"]), hs_dur)
				updated = true
				break
		if not updated:
			_victim_hitstops.append({"tree": v_tree, "timer": hs_dur})
	if target.has_method("apply_local_hitstop"):
		target.call("apply_local_hitstop", hs_dur)

func _find_victim_anim_tree(target: Node3D) -> AnimationTree:
	var ac: Variant = target.get("anim_controller")
	if ac != null and is_instance_valid(ac):
		var at: Variant = ac.get("anim_tree")
		if at is AnimationTree:
			return at as AnimationTree
	for c in target.get_children():
		if c is AnimationTree:
			return c as AnimationTree
	return null

func _compute_hit_direction(target: Node3D) -> Vector3:
	if attacker_root != null and is_instance_valid(attacker_root):
		var d: Vector3 = target.global_position - attacker_root.global_position
		d.y = 0.0
		if d.length_squared() > 0.0001:
			return d.normalized()
		var fwd: Vector3 = -attacker_root.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.0001:
			return fwd.normalized()
	return Vector3.FORWARD

func _project_dir_to_camera(hit_dir: Vector3) -> Vector2:
	if camera_ref == null or not is_instance_valid(camera_ref):
		return Vector2(1.0, 0.35)
	var cb: Basis = camera_ref.global_transform.basis
	var p := Vector2(hit_dir.dot(cb.x), -0.35 + hit_dir.dot(cb.y))
	if p.length_squared() < 0.0001:
		return Vector2(1.0, 0.35)
	return p.normalized()

func _resolve_fx_parent(target: Node3D) -> Node3D:
	if attacker_root != null and is_instance_valid(attacker_root) and attacker_root.get_parent() is Node3D:
		return attacker_root.get_parent() as Node3D
	if target.get_parent() is Node3D:
		return target.get_parent() as Node3D
	return target

func _collect_meshes(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n as MeshInstance3D)
	for c in n.get_children():
		_collect_meshes(c, out)

func _find_flash_entry(mi: MeshInstance3D) -> int:
	for i in range(_flash_entries.size()):
		if _flash_entries[i].get("mesh") == mi:
			return i
	return -1

class_name SlashVfx3D
extends RefCounted

static var _slash_shader: Shader = preload("res://assets/shaders/slash_arc.gdshader")
static var _jc_shader: Shader = preload("res://assets/shaders/judgment_cut.gdshader")
static var _crack_shader: Shader = preload("res://assets/shaders/ground_crack.gdshader")
static var _wave_shader: Shader = preload("res://assets/shaders/shockwave_ring.gdshader")

static func spawn_slash_arc(parent: Node3D, origin: Vector3, yaw_rad: float, tilt_deg: Vector3, radius: float, arc_deg: float, is_dt: bool, dur: float = 0.24, core_col: Color = Color("#FFF0A6"), edge_col: Color = Color("#E86016"), reverse_dir: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var holder := Node3D.new()
	holder.position = origin
	holder.rotation = Vector3(0.0, yaw_rad, 0.0)
	parent.add_child(holder)

	# Outer luminous sweep crescent
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.create_slash_arc_mesh(radius, arc_deg, 1.08, 32, reverse_dir)
	mi.rotation_degrees = tilt_deg
	var sm := ShaderMaterial.new()
	sm.shader = _slash_shader
	sm.set_shader_parameter("core_color", Color("#FFC46B") if is_dt else core_col)
	sm.set_shader_parameter("edge_color", Color("#D41A12") if is_dt else edge_col)
	sm.set_shader_parameter("emission_strength", 4.4 if is_dt else 3.4)
	sm.set_shader_parameter("progress", 0.0)
	mi.material_override = sm
	holder.add_child(mi)

	# Inner razor-white core crescent (layered DMC5 sharpness!)
	var mi_core := MeshInstance3D.new()
	mi_core.mesh = SculptedMeshes.create_slash_arc_mesh(radius * 1.03, arc_deg * 0.96, 0.42, 32, reverse_dir)
	mi_core.rotation_degrees = tilt_deg
	var sm_core := ShaderMaterial.new()
	sm_core.shader = _slash_shader
	sm_core.set_shader_parameter("core_color", Color("#FFFFFF"))
	sm_core.set_shader_parameter("edge_color", Color("#FFE8A6") if not is_dt else Color("#FF8852"))
	sm_core.set_shader_parameter("emission_strength", 4.8)
	sm_core.set_shader_parameter("progress", 0.0)
	mi_core.material_override = sm_core
	holder.add_child(mi_core)

	var fl := OmniLight3D.new()
	fl.light_color = Color("#FF3B1A") if is_dt else edge_col
	fl.light_energy = 2.6
	fl.omni_range = 6.5
	fl.position = Vector3(0, 0.3, -1.1)
	holder.add_child(fl)

	var tw: Tween = parent.create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(sm): sm.set_shader_parameter("progress", v)
		if is_instance_valid(sm_core): sm_core.set_shader_parameter("progress", clampf(v * 1.06, 0.0, 1.0))
		if is_instance_valid(fl): fl.light_energy = 2.6 * (1.0 - v)
	, 0.0, 1.0, dur)
	tw.tween_callback(func():
		if is_instance_valid(holder): holder.queue_free()
	)

static func spawn_hit_sparks(parent: Node3D, pos: Vector3, col: Color, count: int = 18) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if DisplayServer.get_name() == "headless":
		return
	var gp := GPUParticles3D.new()
	gp.position = pos
	gp.one_shot = true
	gp.explosiveness = 0.96
	gp.amount = count
	gp.lifetime = 0.42
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 88.0
	pm.initial_velocity_min = 4.5
	pm.initial_velocity_max = 11.5
	pm.gravity = Vector3(0, -15.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	gp.process_material = pm

	var sm := BoxMesh.new(); sm.size = Vector3(0.032, 0.14, 0.032)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 4.4
	sm.material = mat
	gp.draw_pass_1 = sm
	parent.add_child(gp)
	gp.emitting = true

	var t: SceneTreeTimer = parent.get_tree().create_timer(0.7)
	t.timeout.connect(func():
		if is_instance_valid(gp): gp.queue_free()
	)

static func spawn_ground_crater(parent: Node3D, pos: Vector3, radius: float = 4.5, col: Color = Color("#FF741C")) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = qm
	mi.position = Vector3(pos.x, 0.035, pos.z)
	mi.rotation_degrees = Vector3(-90, randf_range(0.0, 360.0), 0)
	var sm := ShaderMaterial.new()
	sm.shader = _crack_shader
	sm.set_shader_parameter("crack_color", col)
	sm.set_shader_parameter("progress", 0.0)
	mi.material_override = sm
	parent.add_child(mi)

	var tw: Tween = parent.create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(sm): sm.set_shader_parameter("progress", v)
	, 0.0, 1.0, 3.8)
	tw.tween_callback(func():
		if is_instance_valid(mi): mi.queue_free()
	)

static func spawn_shockwave(parent: Node3D, pos: Vector3, max_r: float, col: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var ring := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(max_r * 2.2, max_r * 2.2)
	ring.mesh = qm
	var sm := ShaderMaterial.new()
	sm.shader = _wave_shader
	sm.set_shader_parameter("wave_color", col)
	sm.set_shader_parameter("progress", 0.02)
	ring.material_override = sm
	ring.position = Vector3(pos.x, maxf(0.08, pos.y + 0.06), pos.z)
	ring.rotation_degrees = Vector3(-90, randf_range(0.0, 360.0), 0)
	parent.add_child(ring)

	var tw: Tween = parent.create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(sm): sm.set_shader_parameter("progress", v)
	, 0.02, 1.0, 0.42)
	tw.tween_callback(func():
		if is_instance_valid(ring): ring.queue_free()
	)

static func spawn_hilt_glint(parent: Node3D, pos: Vector3, col: Color = Color("#FFE680")) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var glint := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.48
	glint.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 4.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glint.material_override = mat
	glint.position = pos
	parent.add_child(glint)
	var tw: Tween = parent.create_tween()
	tw.tween_property(glint, "scale", Vector3(2.2, 0.25, 2.2), 0.16)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.16)
	tw.tween_callback(func():
		if is_instance_valid(glint): glint.queue_free()
	)

static func spawn_dt_burst(parent: Node3D, pos: Vector3) -> void:
	spawn_shockwave(parent, pos, 6.2, Color("#FF4414"))
	spawn_ground_crater(parent, pos, 5.2, Color("#FF3410"))
	spawn_hit_sparks(parent, pos + Vector3(0, 1.0, 0), Color("#FF7A28"), 28)

static func spawn_water_splash(parent: Node3D, pos: Vector3, count: int = 14) -> void:
	spawn_hit_sparks(parent, pos + Vector3(0, 0.14, 0), Color("#94C8F2"), count)

static func spawn_ash_dissolve(parent: Node3D, pos: Vector3, scale_v: float = 1.0, col: Color = Color("#FF6A28")) -> void:
	if parent == null or not is_instance_valid(parent) or DisplayServer.get_name() == "headless":
		return
	var gp := GPUParticles3D.new()
	gp.position = pos + Vector3(0, 0.9 * scale_v, 0)
	gp.one_shot = true; gp.explosiveness = 0.35
	gp.amount = int(round(26.0 * clampf(scale_v, 0.8, 2.5))); gp.lifetime = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.55 * scale_v, 0.85 * scale_v, 0.55 * scale_v)
	pm.direction = Vector3(0, 1, 0); pm.spread = 32.0
	pm.initial_velocity_min = 1.6; pm.initial_velocity_max = 4.2
	pm.gravity = Vector3(0, 1.2, 0)
	gp.process_material = pm
	var sm := SphereMesh.new(); sm.radius = 0.038 * clampf(scale_v, 0.8, 1.6); sm.height = 0.075
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col; mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 3.2
	sm.material = mat; gp.draw_pass_1 = sm
	parent.add_child(gp); gp.emitting = true
	parent.get_tree().create_timer(1.25).timeout.connect(func():
		if is_instance_valid(gp): gp.queue_free()
	)

static func spawn_impact_light(parent: Node3D, pos: Vector3, col: Color = Color("#FFA840"), energy: float = 3.6, dur: float = 0.24) -> void:
	if parent == null or not is_instance_valid(parent) or DisplayServer.get_name() == "headless":
		return
	var ol := OmniLight3D.new()
	ol.position = pos; ol.light_color = col; ol.light_energy = energy; ol.omni_range = 7.5
	parent.add_child(ol)
	var tw: Tween = parent.create_tween()
	tw.tween_property(ol, "light_energy", 0.0, dur)
	tw.tween_callback(func():
		if is_instance_valid(ol): ol.queue_free()
	)

static func spawn_judgment_cut(parent: Node3D, center_pos: Vector3, radius: float = 4.8) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root := Node3D.new()
	root.position = center_pos
	parent.add_child(root)

	var sph := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = radius; sm.height = radius * 2.0; sm.radial_segments = 28; sm.rings = 18
	sph.mesh = sm
	var sh := ShaderMaterial.new()
	sh.shader = _jc_shader
	sh.set_shader_parameter("slash_color", Color("#7AC8FF"))
	sh.set_shader_parameter("rift_color", Color("#1F0E4A"))
	sh.set_shader_parameter("life_ratio", 0.05)
	sph.material_override = sh
	root.add_child(sph)

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var slash_mat := StandardMaterial3D.new()
	slash_mat.albedo_color = Color("#D6F2FF")
	slash_mat.emission_enabled = true; slash_mat.emission = Color("#5CB8FF"); slash_mat.emission_energy_multiplier = 4.8
	slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for _i in range(20):
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 2.05, 0.022, 0.022)
		var mi := MeshInstance3D.new()
		mi.mesh = bm; mi.material_override = slash_mat
		mi.position = Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(-1.1, 1.5), rng.randf_range(-1.4, 1.4))
		mi.rotation_degrees = Vector3(rng.randf_range(-78, 78), rng.randf_range(0, 180), rng.randf_range(-78, 78))
		root.add_child(mi)

	var ol := OmniLight3D.new()
	ol.light_color = Color("#70B8FF"); ol.light_energy = 4.5; ol.omni_range = 10.5
	root.add_child(ol)

	var tw: Tween = parent.create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(sh): sh.set_shader_parameter("life_ratio", v)
		if is_instance_valid(ol): ol.light_energy = 4.5 * sin(v * PI)
	, 0.0, 1.0, 0.62)
	tw.tween_callback(func():
		if is_instance_valid(root): root.queue_free()
	)

static func spawn_ghost_afterimage(parent: Node3D, pos: Vector3, yaw: float, col: Color = Color("#FF6A1C")) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var ghost := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = 0.30; cm.height = 1.65
	ghost.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	mat.emission_enabled = true; mat.emission = col; mat.emission_energy_multiplier = 2.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.material_override = mat
	ghost.position = pos + Vector3(0, 0.85, 0)
	ghost.rotation.y = yaw
	parent.add_child(ghost)

	var tw: Tween = parent.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.tween_callback(func():
		if is_instance_valid(ghost): ghost.queue_free()
	)

static func spawn_claw_wave_burst(parent: Node3D, origin: Vector3, yaw_rad: float, is_dt: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var core_c := Color("#FFE69A") if not is_dt else Color("#FFD088")
	var edge_c := Color("#C22618") if not is_dt else Color("#8E1010")
	# 3 parallel stacked beast/sword claw arcs slashing forward!
	var configs := [
		[Vector3(0, 0.30, 0), Vector3(0, 0, -18), 3.6, false],
		[Vector3(0, 0.00, 0), Vector3(0, 0, 4), 4.0, true],
		[Vector3(0, -0.26, 0), Vector3(0, 0, 22), 3.5, false],
	]
	for cfg in configs:
		spawn_slash_arc(parent, origin + (cfg[0] as Vector3), yaw_rad, cfg[1] as Vector3, float(cfg[2]), 132.0, is_dt, 0.32, core_c, edge_c, bool(cfg[3]))
	spawn_hit_sparks(parent, origin + Vector3(0, 0.1, -1.2), Color("#FF7430"), 22)
	spawn_impact_light(parent, origin + Vector3(0, 0.4, -1.5), Color("#C8341C"), 3.8, 0.28)

static func spawn_apocalypse_nova(parent: Node3D, origin: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root := Node3D.new()
	root.position = origin
	parent.add_child(root)

	# Towering dark-crimson & antique-gold energy pillar
	var pil := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.4; cm.bottom_radius = 1.6; cm.height = 16.0; cm.radial_segments = 24
	pil.mesh = cm
	pil.position = Vector3(0, 8.0, 0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.88, 0.22, 0.12, 0.72)
	pmat.emission_enabled = true; pmat.emission = Color("#FF6A24"); pmat.emission_energy_multiplier = 4.2
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pil.material_override = pmat
	root.add_child(pil)

	var core := MeshInstance3D.new()
	var c2 := CylinderMesh.new()
	c2.top_radius = 0.9; c2.bottom_radius = 0.7; c2.height = 16.5; c2.radial_segments = 18
	core.mesh = c2
	core.position = Vector3(0, 8.2, 0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.92, 0.65, 0.92)
	cmat.emission_enabled = true; cmat.emission = Color("#FFE296"); cmat.emission_energy_multiplier = 5.2
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core.material_override = cmat
	root.add_child(core)

	var ol := OmniLight3D.new()
	ol.position = Vector3(0, 3.0, 0); ol.light_color = Color("#FF7424"); ol.light_energy = 7.5; ol.omni_range = 18.0
	root.add_child(ol)

	spawn_shockwave(parent, origin, 12.2, Color("#FF4A1C"))
	spawn_shockwave(parent, origin + Vector3(0, 0.6, 0), 8.6, Color("#FFE082"))
	spawn_ground_crater(parent, origin, 10.5, Color("#E03418"))
	spawn_slash_arc(parent, origin + Vector3(0, 1.8, 0), 0.0, Vector3(0, 0, 32), 6.2, 340.0, true, 0.44)
	spawn_slash_arc(parent, origin + Vector3(0, 1.8, 0), 1.0, Vector3(0, 0, -32), 6.2, 340.0, false, 0.44, Color("#FFE89E"), Color("#B82018"))
	spawn_slash_arc(parent, origin + Vector3(0, 1.4, 0), 2.1, Vector3(0, 0, 0), 7.0, 355.0, true, 0.48)
	spawn_hit_sparks(parent, origin + Vector3(0, 1.2, 0), Color("#FFD274"), 40)

	var tw: Tween = parent.create_tween()
	tw.tween_property(pil, "scale", Vector3(2.1, 1.0, 2.1), 0.46)
	tw.parallel().tween_property(core, "scale", Vector3(0.05, 1.0, 0.05), 0.46)
	tw.parallel().tween_property(pmat, "albedo_color:a", 0.0, 0.46)
	tw.parallel().tween_property(cmat, "albedo_color:a", 0.0, 0.46)
	tw.parallel().tween_property(ol, "light_energy", 0.0, 0.52)
	tw.tween_callback(func():
		if is_instance_valid(root): root.queue_free()
	)

static func spawn_tornado_vortex(parent: Node3D, pos: Vector3, radius: float = 5.2, duration: float = 1.75) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.z)
	parent.add_child(root)

	var ring_mats: Array[StandardMaterial3D] = []
	var ring_nodes: Array[Node3D] = []
	var ring_count: int = 7
	for i in range(ring_count):
		var frac: float = float(i) / float(ring_count - 1)
		var r_now: float = lerpf(radius * 0.22, radius * 0.68, frac)
		var tm := TorusMesh.new()
		tm.inner_radius = maxf(0.18, r_now - 0.16)
		tm.outer_radius = r_now + 0.16
		tm.rings = 26
		tm.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		var col := Color("#FF3428").lerp(Color("#FFD278"), frac * 0.45)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(col.r, col.g, col.b, 0.50 - frac * 0.14)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 3.2
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		mi.position = Vector3(0.0, 0.35 + frac * 4.4, 0.0)
		mi.rotation_degrees = Vector3(sin(float(i) * 1.4) * 12.0, float(i) * 52.0, cos(float(i) * 1.2) * 12.0)
		root.add_child(mi)
		ring_mats.append(mat)
		ring_nodes.append(mi)

	# Translucent inner wind funnel cone
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.58
	cm.bottom_radius = radius * 0.16
	cm.height = 4.6
	cm.radial_segments = 24
	cm.cap_top = false
	cm.cap_bottom = false
	cone.mesh = cm
	cone.position = Vector3(0.0, 2.5, 0.0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.95, 0.24, 0.18, 0.14)
	cmat.emission_enabled = true
	cmat.emission = Color("#FF4628")
	cmat.emission_energy_multiplier = 2.4
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material_override = cmat
	root.add_child(cone)

	var ol := OmniLight3D.new()
	ol.position = Vector3(0.0, 2.4, 0.0)
	ol.light_color = Color("#FF4628")
	ol.light_energy = 4.2
	ol.omni_range = radius * 2.2
	root.add_child(ol)

	spawn_shockwave(parent, root.position, radius, Color("#FF4628"))
	spawn_hit_sparks(parent, root.position + Vector3(0.0, 1.4, 0.0), Color("#FFA848"), 28)

	var tw: Tween = parent.create_tween()
	tw.tween_method(func(v: float):
		if not is_instance_valid(root): return
		root.rotation.y = v * TAU * 4.5
		var fade: float = clampf((1.0 - v) * 3.2, 0.0, 1.0)
		var sc_xz: float = lerpf(0.75, 1.18, sin(v * PI))
		root.scale = Vector3(sc_xz, 1.0, sc_xz)
		cmat.albedo_color.a = 0.14 * fade
		ol.light_energy = 4.2 * fade
		for j in range(ring_mats.size()):
			var base_a: float = 0.50 - (float(j) / float(ring_mats.size() - 1)) * 0.14
			ring_mats[j].albedo_color.a = base_a * fade
			ring_nodes[j].position.y += 0.012
	, 0.0, 1.0, duration)
	tw.tween_callback(func():
		if is_instance_valid(root): root.queue_free()
	)

static func spawn_magic_arrow_explosion(parent: Node3D, pos: Vector3, radius: float = 7.2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var sph := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 24; sm.rings = 16
	sph.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.82, 0.45, 0.78)
	smat.emission_enabled = true; smat.emission = Color("#FF6A18"); smat.emission_energy_multiplier = 4.4
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sph.material_override = smat
	root.add_child(sph)

	var outer := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 1.2; om.height = 2.4; om.radial_segments = 24; om.rings = 16
	outer.mesh = om
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(0.95, 0.14, 0.24, 0.36)
	omat.emission_enabled = true; omat.emission = Color("#FF1E38"); omat.emission_energy_multiplier = 3.4
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer.material_override = omat
	root.add_child(outer)

	var ol := OmniLight3D.new()
	ol.light_color = Color("#FF6824"); ol.light_energy = 7.0; ol.omni_range = radius * 2.5
	root.add_child(ol)

	var ground_p := Vector3(pos.x, 0.0, pos.z)
	spawn_shockwave(parent, ground_p, radius, Color("#FF2A24"))
	spawn_shockwave(parent, ground_p + Vector3(0.0, 0.45, 0.0), radius * 0.72, Color("#FFE082"))
	spawn_ground_crater(parent, ground_p, radius * 0.85, Color("#E03418"))
	spawn_hit_sparks(parent, pos, Color("#FFE082"), 36)

	var tw: Tween = parent.create_tween()
	tw.tween_property(sph, "scale", Vector3(radius * 0.62, radius * 0.62, radius * 0.62), 0.34).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(outer, "scale", Vector3(radius * 0.92, radius * 0.92, radius * 0.92), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(smat, "albedo_color:a", 0.0, 0.38)
	tw.parallel().tween_property(omat, "albedo_color:a", 0.0, 0.44)
	tw.parallel().tween_property(ol, "light_energy", 0.0, 0.46)
	tw.tween_callback(func():
		if is_instance_valid(root): root.queue_free()
	)

class_name GothicArenaBuilder
extends Node3D

var mats: Dictionary = {}
var braziers: Array[OmniLight3D] = []
var statue_pos := Vector3(0.0, 0.0, 18.5)
var world_env_node: WorldEnvironment
var sky_mat: ShaderMaterial
var low_mist_mat: ShaderMaterial
var lightning_light: DirectionalLight3D
var _lightning_cd: float = 9.0
var _lightning_flash: float = 0.0
var _t: float = 0.0
var _ripples: Array[Vector4] = [Vector4(0,0,0,-1), Vector4(0,0,0,-1), Vector4(0,0,0,-1), Vector4(0,0,0,-1)]
var _ripple_next: int = 0
var _inner_brazier_count: int = 0

func build_arena() -> void:
	mats = SculptedMeshes.create_material_library()
	_setup_cinematic_forward_plus_env()
	_build_courtyard()
	_build_cathedral_architecture()
	_build_divinity_statue()
	_build_weather_and_mist()

func _setup_cinematic_forward_plus_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://assets/shaders/sky_cathedral.gdshader")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 40
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.011
	env.volumetric_fog_albedo = Color("#1B1720")
	we.environment = env
	world_env_node = we
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
	moon.light_color = Color("#B4C2D8")
	moon.light_energy = 1.18
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.shadow_blur = 1.5
	add_child(moon)

	lightning_light = DirectionalLight3D.new()
	lightning_light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	lightning_light.light_color = Color("#C2D8FF")
	lightning_light.light_energy = 0.0
	add_child(lightning_light)

	var rp := ReflectionProbe.new()
	rp.position = Vector3(0, 8.0, 0)
	rp.size = Vector3(66.0, 28.0, 66.0)
	rp.intensity = 1.18
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)

func _build_courtyard() -> void:
	var sb := StaticBody3D.new(); add_child(sb)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(62.0, 1.0, 62.0)
	cs.shape = bs; cs.position = Vector3(0, -0.5, 0); sb.add_child(cs)

	var floor_mi := MeshInstance3D.new(); var fm := BoxMesh.new(); fm.size = Vector3(62.0, 0.2, 62.0)
	floor_mi.mesh = fm; floor_mi.material_override = mats["wet_cobble"]; floor_mi.position = Vector3(0, -0.1, 0)
	sb.add_child(floor_mi)

	var med := MeshInstance3D.new(); var mq := QuadMesh.new(); mq.size = Vector2(15.2, 15.2)
	med.mesh = mq; med.material_override = mats["cathedral_mosaic"]
	med.position = Vector3(0, 0.022, -2.0); med.rotation_degrees = Vector3(-90, 0, 0)
	add_child(med)

	var rim := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 7.05; tm.outer_radius = 7.45; tm.rings = 48; tm.ring_segments = 10
	rim.mesh = tm; rim.material_override = mats["bronze_ornate"]
	rim.position = Vector3(0, 0.03, -2.0); rim.scale = Vector3(1.0, 0.25, 1.0)
	add_child(rim)

	_static_box(Vector3(24.0, 0.45, 9.0), Vector3(0, 0.22, -21.5), mats["gothic_stone"])
	_static_box(Vector3(12.0, 0.22, 1.5), Vector3(0, 0.11, -16.4), mats["gothic_stone"])

	var altar_l := OmniLight3D.new(); altar_l.position = Vector3(0, 5.8, -12.0)
	altar_l.light_color = Color("#EEA658"); altar_l.light_energy = 3.2; altar_l.omni_range = 19.0
	add_child(altar_l)

	var god_spot := SpotLight3D.new()
	god_spot.position = Vector3(0, 12.2, -25.2)
	god_spot.rotation_degrees = Vector3(-34.0, 0.0, 0.0)
	god_spot.light_color = Color("#FFD28A")
	god_spot.light_energy = 6.2
	god_spot.spot_range = 34.0
	god_spot.spot_angle = 30.0
	god_spot.light_volumetric_fog_energy = 2.6
	add_child(god_spot)

	var god_ray_mat := ShaderMaterial.new()
	god_ray_mat.shader = load("res://assets/shaders/god_ray.gdshader")
	for gx in [-1.6, 1.6]:
		var gr := MeshInstance3D.new()
		var gc := CylinderMesh.new()
		gc.top_radius = 1.6; gc.bottom_radius = 5.4; gc.height = 17.5; gc.radial_segments = 16; gc.rings = 1; gc.cap_top = false; gc.cap_bottom = false
		gr.mesh = gc; gr.material_override = god_ray_mat
		gr.position = Vector3(gx, 6.2, -16.8)
		gr.rotation_degrees = Vector3(48.0, gx * 4.0, 0.0)
		add_child(gr)

	# Tiled Ornate Gothic Stone Balustrade & Wrought-Iron Railing Walls on all 4 sides!
	var seg_mesh: Mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_wall_segment.glb")
	for x in [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0]:
		for z_pos in [-27.5, 27.5]:
			_place_wall_seg(seg_mesh, Vector3(x, 0, z_pos), 0.0)
	for z in [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0]:
		for x_pos in [-27.5, 27.5]:
			_place_wall_seg(seg_mesh, Vector3(x_pos, 0, z), 90.0)

func _place_wall_seg(seg_mesh: Mesh, pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new(); sb.position = pos; sb.rotation_degrees = Vector3(0, rot_y, 0); add_child(sb)
	var mi := MeshInstance3D.new(); mi.mesh = seg_mesh; mi.material_override = mats["gothic_stone"]; sb.add_child(mi)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(8.0, 3.2, 1.4)
	cs.shape = bs; cs.position = Vector3(0, 1.6, 0); sb.add_child(cs)

func _build_cathedral_architecture() -> void:
	# Monumental Gothic Cathedral North Facade + Unobstructed Blazing Stained-Glass Rose Window!
	var fac := MeshInstance3D.new()
	fac.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_facade.glb")
	fac.material_override = mats["gothic_stone"]
	fac.position = Vector3(0, 0, -27.6)
	add_child(fac)

	var rose := MeshInstance3D.new()
	var rq := QuadMesh.new(); rq.size = Vector2(7.6, 7.6)
	rose.mesh = rq; rose.material_override = mats["stained_glass"]
	rose.position = Vector3(0, 11.8, -26.80)
	add_child(rose)

	var col_pts: Array[Vector3] = [
		Vector3(-17, 0, -17), Vector3(17, 0, -17),
		Vector3(-20, 0, -2), Vector3(20, 0, -2),
		Vector3(-17, 0, 14), Vector3(17, 0, 14),
		Vector3(-9, 0, -23), Vector3(9, 0, -23),
	]
	for p in col_pts:
		_place_column_and_brazier(p)

	# Flanking Gothic Arches framing the Rose Window cleanly without blocking its view!
	for ax in [-10.2, 10.2]:
		_place_arch(Vector3(ax, 0, -25.4), 0.0)
	_place_arch(Vector3(-25.5, 0, -6.0), 90.0)
	_place_arch(Vector3(-25.5, 0, 6.0), 90.0)
	_place_arch(Vector3(25.5, 0, -6.0), 90.0)
	_place_arch(Vector3(25.5, 0, 6.0), 90.0)

	var banner_spots: Array[Array] = [
		[Vector3(-10.5, 11.5, -26.0), 0.0],
		[Vector3(10.5, 11.5, -26.0), 0.0],
		[Vector3(-24.8, 9.2, -6.0), 90.0],
		[Vector3(-24.8, 9.2, 6.0), 90.0],
		[Vector3(24.8, 9.2, -6.0), -90.0],
		[Vector3(24.8, 9.2, 6.0), -90.0],
	]
	for bs in banner_spots:
		var ban := MeshInstance3D.new()
		ban.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/cathedral_banner.glb")
		ban.material_override = mats["banner_cloth"]
		ban.position = bs[0]; ban.rotation_degrees = Vector3(0, float(bs[1]), 0)
		add_child(ban)

	# Weather-worn Stone Rubble clusters in outer courtyard corners for gothic storytelling
	for rp in [Vector3(-21.5, 0, -14.5), Vector3(21.5, 0, -14.5), Vector3(-22.0, 0, 12.5), Vector3(22.0, 0, 12.5)]:
		var rub := MeshInstance3D.new()
		rub.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/stone_rubble.glb")
		rub.material_override = mats["gothic_stone"]
		rub.position = rp; rub.rotation_degrees = Vector3(0, rp.x * 4.5, 0); rub.scale = Vector3(1.4, 1.4, 1.4)
		add_child(rub)

	# 12 Destructible Gothic Stone Urns scattered cleanly along pillars & ruins
	var urn_spots: Array[Vector3] = [
		Vector3(-13.8, 0, -14.0), Vector3(13.8, 0, -14.0),
		Vector3(-16.2, 0, -4.0), Vector3(16.2, 0, -4.0),
		Vector3(-16.0, 0, 5.0), Vector3(16.0, 0, 5.0),
		Vector3(-13.2, 0, 12.0), Vector3(13.2, 0, 12.0),
		Vector3(-8.5, 0, -19.2), Vector3(8.5, 0, -19.2),
		Vector3(-7.0, 0, 15.8), Vector3(7.0, 0, 15.8),
	]
	for upos in urn_spots:
		var urn := DestructibleProp3D.new()
		urn.setup(upos, mats["gothic_stone"], randf_range(0.92, 1.18))
		add_child(urn)

	# 4 Ornate Standing Wrought-Iron Candelabras flanking Altar & Statue!
	for cp in [Vector3(-7.6, 0.45, -18.0), Vector3(7.6, 0.45, -18.0), Vector3(-4.2, 0.0, 17.5), Vector3(4.2, 0.0, 17.5)]:
		_place_candelabra(cp)

	for sp in [Vector3(-22, 0, -44), Vector3(22, 0, -44), Vector3(-38, 0, -24), Vector3(38, 0, -24)]:
		var spire := MeshInstance3D.new()
		spire.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_pillar.glb")
		spire.material_override = mats["gothic_stone"]
		spire.position = sp; spire.scale = Vector3(2.4, 2.8, 2.4)
		add_child(spire)

	for sx in [-6.8, 6.8]:
		var rel := MeshInstance3D.new()
		rel.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/poop_coil_hd.glb")
		rel.material_override = mats["poop_blade"]
		rel.position = Vector3(sx, 0.45, -21.5); rel.scale = Vector3(5.2, 5.8, 5.2)
		add_child(rel)

func _place_candelabra(pos: Vector3) -> void:
	var n := Node3D.new(); n.position = pos; add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/iron_candelabra.glb")
	mi.material_override = mats["wrought_iron"]
	n.add_child(mi)
	var fq := QuadMesh.new(); fq.size = Vector2(0.26, 0.42)
	for cx in [-0.36, 0.0, 0.36]:
		var cy: float = 2.48 if cx == 0.0 else 2.28
		var fl := MeshInstance3D.new(); fl.mesh = fq
		fl.material_override = mats["fire_brazier"]
		fl.position = Vector3(cx, cy + 0.20, 0.0)
		n.add_child(fl)
	var cl := OmniLight3D.new(); cl.position = Vector3(0, 2.5, 0)
	cl.light_color = Color("#FFAE42"); cl.light_energy = 1.65; cl.omni_range = 7.5
	n.add_child(cl)

func _place_arch(pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new(); sb.position = pos; sb.rotation_degrees = Vector3(0, rot_y, 0); add_child(sb)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_arch.glb")
	mi.material_override = mats["gothic_stone"]
	sb.add_child(mi)
	for side in [-2.8, 2.8]:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.2, 6.2, 1.3)
		cs.shape = bs; cs.position = Vector3(side, 3.1, 0); sb.add_child(cs)

func _place_column_and_brazier(pos: Vector3) -> void:
	var sb := StaticBody3D.new(); sb.position = pos; add_child(sb)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_pillar.glb")
	mi.material_override = mats["gothic_stone"]
	sb.add_child(mi)
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 1.05; cy.height = 12.0
	cs.shape = cy; cs.position = Vector3(0, 6.0, 0); sb.add_child(cs)

	var br_pos: Vector3 = pos + (-pos.normalized() * 2.15)
	var br := Node3D.new(); br.position = br_pos; add_child(br)
	var b_mi := MeshInstance3D.new()
	b_mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_brazier.glb")
	b_mi.material_override = mats["bronze_ornate"]
	br.add_child(b_mi)

	var fq_mesh := QuadMesh.new(); fq_mesh.size = Vector2(0.95, 1.45)
	for ang_y in [0.0, 60.0, 120.0]:
		var fmi := MeshInstance3D.new()
		fmi.mesh = fq_mesh
		var fm: ShaderMaterial = (mats["fire_brazier"] as ShaderMaterial).duplicate()
		fm.set_shader_parameter("time_offset", ang_y * 0.1 + pos.x * 0.3)
		fmi.material_override = fm
		fmi.position = Vector3(0, 1.98, 0); fmi.rotation_degrees = Vector3(0, ang_y, 0)
		br.add_child(fmi)

	if DisplayServer.get_name() != "headless":
		var spk := GPUParticles3D.new()
		spk.position = Vector3(0, 1.68, 0); spk.amount = 14; spk.lifetime = 1.35
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.25
		pm.direction = Vector3(0, 1, 0); pm.spread = 20.0; pm.initial_velocity_min = 1.4; pm.initial_velocity_max = 2.6; pm.gravity = Vector3(0, 0.5, 0)
		spk.process_material = pm
		var sm := SphereMesh.new(); sm.radius = 0.024; sm.height = 0.05; sm.material = mats["amber_glow"]
		spk.draw_pass_1 = sm; br.add_child(spk)

	var ol := OmniLight3D.new()
	ol.position = Vector3(0, 2.25, 0); ol.light_color = Color("#FF8F34"); ol.light_energy = 4.2; ol.omni_range = 15.5
	if _inner_brazier_count < 4:
		ol.shadow_enabled = true
		_inner_brazier_count += 1
	br.add_child(ol); braziers.append(ol)

func _build_divinity_statue() -> void:
	var st := StaticBody3D.new(); st.position = statue_pos; st.add_to_group("divinity_statue"); add_child(st)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/divinity_statue.glb")
	mi.material_override = mats["bronze_ornate"]
	st.add_child(mi)
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 1.85; cy.height = 4.2
	cs.shape = cy; cs.position = Vector3(0, 2.1, 0); st.add_child(cs)

	var dl := OmniLight3D.new()
	dl.position = Vector3(0, 3.6, 0); dl.light_color = Color("#6CB6FF"); dl.light_energy = 3.4; dl.omni_range = 12.0
	st.add_child(dl)

func _build_weather_and_mist() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var gp := GPUParticles3D.new()
	gp.position = Vector3(0, 15.0, 0); gp.amount = 750; gp.lifetime = 1.1
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(26.0, 1.0, 26.0)
	pm.direction = Vector3(-0.08, -1.0, 0.05); pm.spread = 3.0; pm.initial_velocity_min = 20.0; pm.initial_velocity_max = 24.0
	gp.process_material = pm
	var bm := BoxMesh.new(); bm.size = Vector3(0.015, 0.72, 0.015)
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.74, 0.84, 0.98, 0.25)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = rm; gp.draw_pass_1 = bm; add_child(gp)

	var mist := GPUParticles3D.new()
	mist.position = Vector3(0, 0.55, 0); mist.amount = 42; mist.lifetime = 4.8
	var mm := ParticleProcessMaterial.new()
	mm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; mm.emission_box_extents = Vector3(22.0, 0.35, 22.0)
	mm.direction = Vector3(1.0, 0.04, 0.3); mm.spread = 25.0; mm.initial_velocity_min = 0.4; mm.initial_velocity_max = 1.0; mm.gravity = Vector3.ZERO
	mist.process_material = mm
	var sm := SphereMesh.new(); sm.radius = 1.7; sm.height = 0.9
	var mmat := StandardMaterial3D.new(); mmat.albedo_color = Color(0.42, 0.48, 0.64, 0.05)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mmat; mist.draw_pass_1 = sm; add_child(mist)

	var fv := FogVolume.new()
	fv.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fv.size = Vector3(56.0, 2.8, 56.0)
	fv.position = Vector3(0, 1.25, 0)
	low_mist_mat = ShaderMaterial.new()
	low_mist_mat.shader = load("res://assets/shaders/fog_low_mist.gdshader")
	fv.material = low_mist_mat
	add_child(fv)

func _static_box(sz: Vector3, pos: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new(); sb.position = pos; add_child(sb)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.material_override = mat; sb.add_child(mi)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = sz
	cs.shape = bs; sb.add_child(cs)

func register_ground_ripple(pos: Vector3) -> void:
	_ripples[_ripple_next] = Vector4(pos.x, 0.0, pos.z, 0.01)
	_ripple_next = (_ripple_next + 1) % 4

func set_boss_phase_mood(phase: int, _boss_kind: String) -> void:
	if world_env_node != null and world_env_node.environment != null:
		var env := world_env_node.environment
		if phase >= 3:
			env.volumetric_fog_albedo = Color("#481612")
			env.volumetric_fog_density = 0.0135
		elif phase == 2:
			env.volumetric_fog_albedo = Color("#341B24")
			env.volumetric_fog_density = 0.0115
	if low_mist_mat != null:
		low_mist_mat.set_shader_parameter("fog_color", Color(0.32, 0.12, 0.10, 1.0) if phase >= 3 else Color(0.24, 0.15, 0.18, 1.0))

func _process(delta: float) -> void:
	_t += delta
	for i in range(4):
		var r: Vector4 = _ripples[i]
		if r.w >= 0.0:
			r.w += delta * 1.45
			if r.w > 1.0: r.w = -1.0
			_ripples[i] = r
		if mats.has("wet_cobble"):
			(mats["wet_cobble"] as ShaderMaterial).set_shader_parameter("ripple_%d" % i, _ripples[i])

	for i in range(braziers.size()):
		braziers[i].light_energy = 4.0 + sin(_t * 8.4 + float(i) * 1.9) * 0.65 + sin(_t * 17.0 + float(i)) * 0.25

	_lightning_cd -= delta
	if _lightning_cd <= 0.0:
		_lightning_cd = randf_range(9.0, 15.0)
		_lightning_flash = 1.0
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 2.6)
		var pulse: float = _lightning_flash * (0.4 + 0.6 * absf(sin(_t * 34.0)))
		if sky_mat != null: sky_mat.set_shader_parameter("lightning_flash", pulse)
		if lightning_light != null: lightning_light.light_energy = pulse * 1.85
	else:
		if sky_mat != null: sky_mat.set_shader_parameter("lightning_flash", 0.0)
		if lightning_light != null: lightning_light.light_energy = 0.0

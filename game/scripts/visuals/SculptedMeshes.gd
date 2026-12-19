class_name SculptedMeshes
extends RefCounted

static var _mesh_cache: Dictionary = {}
static var _wet_shader: Shader = preload("res://assets/shaders/wet_character.gdshader")

static func get_glb_mesh(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path] as Mesh
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path)
		if scene != null:
			var inst: Node = scene.instantiate()
			var found: Mesh = _find_mesh_recursive(inst)
			inst.queue_free()
			if found != null:
				_mesh_cache[path] = found
				return found
	return BoxMesh.new()

static func _find_mesh_recursive(n: Node) -> Mesh:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return (n as MeshInstance3D).mesh
	for c in n.get_children():
		var m: Mesh = _find_mesh_recursive(c)
		if m != null:
			return m
	return null

static func _wet_pbr(tint: Color, alb: String, nrm: String, rgh: String, rough_m: float, metal: float, rim_col: Color = Color(0.55, 0.72, 1.0), rim_str: float = 0.32, cc: float = 0.45) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _wet_shader
	if alb != "" and ResourceLoader.exists(alb): sm.set_shader_parameter("albedo_tex", load(alb))
	if nrm != "" and ResourceLoader.exists(nrm): sm.set_shader_parameter("normal_tex", load(nrm))
	if rgh != "" and ResourceLoader.exists(rgh): sm.set_shader_parameter("rough_tex", load(rgh))
	sm.set_shader_parameter("albedo_tint", tint)
	sm.set_shader_parameter("rough_mult", rough_m)
	sm.set_shader_parameter("metallic_val", metal)
	sm.set_shader_parameter("clearcoat_val", cc)
	sm.set_shader_parameter("rim_color", rim_col)
	sm.set_shader_parameter("rim_strength", rim_str)
	sm.set_shader_parameter("hit_flash", 0.0)
	return sm

static func create_material_library() -> Dictionary:
	var m: Dictionary = {}

	var wc_mat := ShaderMaterial.new()
	wc_mat.shader = load("res://assets/shaders/wet_cobble.gdshader")
	wc_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/wet_cobble_albedo.png"))
	wc_mat.set_shader_parameter("normal_tex", load("res://assets/textures/wet_cobble_normal.png"))
	wc_mat.set_shader_parameter("rough_tex", load("res://assets/textures/wet_cobble_rough.png"))
	wc_mat.set_shader_parameter("uv_scale", Vector2(18.0, 18.0))
	m["wet_cobble"] = wc_mat

	var mos_mat := _pbr(Color("#E6DFD2"), "res://assets/textures/cathedral_mosaic_albedo.png", "res://assets/textures/cathedral_mosaic_normal.png", "res://assets/textures/cathedral_mosaic_rough.png", 0.34, 0.42)
	mos_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mos_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m["cathedral_mosaic"] = mos_mat

	m["gothic_stone"] = _pbr(Color("#767B84"), "res://assets/textures/gothic_stone_albedo.png", "res://assets/textures/gothic_stone_normal.png", "res://assets/textures/gothic_stone_rough.png", 0.84, 0.06, Vector2(2.0, 2.0))

	# Realistic weathered dark-fantasy PBR materials for characters & monsters!
	m["coat_leather"] = _wet_pbr(Color("#9E2A28"), "res://assets/textures/coat_leather_albedo.png", "res://assets/textures/coat_leather_normal.png", "res://assets/textures/coat_leather_rough.png", 0.72, 0.10, Color("#889EC4"), 0.42, 0.36)
	m["dark_armor"] = _wet_pbr(Color("#464A56"), "res://assets/textures/obsidian_gold_albedo.png", "res://assets/textures/obsidian_gold_normal.png", "res://assets/textures/obsidian_gold_rough.png", 0.46, 0.84, Color("#98AECE"), 0.44, 0.55)
	m["obsidian_gold"] = _pbr(Color("#B8A078"), "res://assets/textures/obsidian_gold_albedo.png", "res://assets/textures/obsidian_gold_normal.png", "res://assets/textures/obsidian_gold_rough.png", 0.30, 0.86)
	m["bronze_ornate"] = _pbr(Color("#B0843E"), "res://assets/textures/bronze_ornate_albedo.png", "res://assets/textures/bronze_ornate_normal.png", "", 0.34, 0.82)

	m["porcelain_demon"] = _wet_pbr(Color("#D8CFC0"), "res://assets/textures/porcelain_demon_albedo.png", "res://assets/textures/porcelain_demon_normal.png", "res://assets/textures/porcelain_demon_rough.png", 0.42, 0.10, Color("#98ACC8"), 0.36, 0.68)
	m["porcelain_dark"] = _wet_pbr(Color("#545864"), "res://assets/textures/porcelain_demon_albedo.png", "res://assets/textures/porcelain_demon_normal.png", "res://assets/textures/porcelain_demon_rough.png", 0.44, 0.28, Color("#A4B2C8"), 0.46, 0.65)
	m["frost_porcelain"] = _wet_pbr(Color("#6E90A8"), "res://assets/textures/porcelain_demon_albedo.png", "res://assets/textures/porcelain_demon_normal.png", "res://assets/textures/porcelain_demon_rough.png", 0.30, 0.24, Color("#7EA8C0"), 0.52, 0.78)
	m["mirror_chrome"] = _wet_pbr(Color("#9EA6B4"), "res://assets/textures/obsidian_gold_albedo.png", "res://assets/textures/obsidian_gold_normal.png", "res://assets/textures/obsidian_gold_rough.png", 0.18, 0.94, Color("#C4D2E4"), 0.62, 0.90)
	m["crimson_rage"] = _wet_pbr(Color("#7E1E1E"), "res://assets/textures/porcelain_demon_albedo.png", "res://assets/textures/porcelain_demon_normal.png", "res://assets/textures/porcelain_demon_rough.png", 0.42, 0.22, Color("#C44A28"), 0.52, 0.62)
	m["muscle_flesh"] = _wet_pbr(Color("#B6665C"), "res://assets/textures/muscle_flesh_albedo.png", "res://assets/textures/muscle_flesh_normal.png", "res://assets/textures/muscle_flesh_rough.png", 0.62, 0.05, Color("#C88A78"), 0.28, 0.42)

	var blade_mat := _pbr(Color("#9A6B3C"), "res://assets/textures/poop_blade_albedo.png", "res://assets/textures/poop_blade_normal.png", "res://assets/textures/poop_blade_rough.png", 0.26, 0.58)
	blade_mat.emission_enabled = true; blade_mat.emission_texture = load("res://assets/textures/poop_blade_emit.png")
	blade_mat.emission = Color(0.0, 0.0, 0.0); blade_mat.emission_energy_multiplier = 1.65
	m["poop_blade"] = blade_mat

	var dual_mat := _pbr(Color("#A82C4C"), "res://assets/textures/obsidian_gold_albedo.png", "res://assets/textures/obsidian_gold_normal.png", "res://assets/textures/obsidian_gold_rough.png", 0.20, 0.86)
	dual_mat.emission_enabled = true; dual_mat.emission = Color("#D92458"); dual_mat.emission_energy_multiplier = 0.55
	m["dual_blade"] = dual_mat

	var ham_mat := _pbr(Color("#A86632"), "res://assets/textures/bronze_ornate_albedo.png", "res://assets/textures/bronze_ornate_normal.png", "", 0.28, 0.78)
	ham_mat.emission_enabled = true; ham_mat.emission_texture = load("res://assets/textures/poop_blade_emit.png")
	ham_mat.emission = Color(0.0, 0.0, 0.0); ham_mat.emission_energy_multiplier = 1.35
	m["hammer_blade"] = ham_mat

	var toxic_mat := _pbr(Color("#87A354"), "res://assets/textures/toxic_blight_albedo.png", "", "", 0.28, 0.16)
	toxic_mat.emission_enabled = true; toxic_mat.emission_texture = load("res://assets/textures/toxic_blight_emit.png")
	toxic_mat.emission = Color(0.0, 0.0, 0.0); toxic_mat.emission_energy_multiplier = 1.95
	m["toxic_blight"] = toxic_mat

	var sg_mat := StandardMaterial3D.new()
	sg_mat.albedo_texture = load("res://assets/textures/stained_glass_albedo.png")
	sg_mat.emission_enabled = true; sg_mat.emission = Color(0.0, 0.0, 0.0)
	sg_mat.emission_texture = load("res://assets/textures/stained_glass_emit.png")
	sg_mat.emission_energy_multiplier = 2.5; sg_mat.roughness = 0.20; sg_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m["stained_glass"] = sg_mat

	var ban_mat := ShaderMaterial.new(); ban_mat.shader = load("res://assets/shaders/banner_wind.gdshader")
	ban_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/banner_albedo.png"))
	ban_mat.set_shader_parameter("wind_strength", 0.16)
	m["banner_cloth"] = ban_mat

	var wing_mat := ShaderMaterial.new(); wing_mat.shader = load("res://assets/shaders/demon_wing.gdshader")
	m["demon_wing"] = wing_mat

	var fire_mat := ShaderMaterial.new(); fire_mat.shader = load("res://assets/shaders/fire_brazier.gdshader")
	m["fire_brazier"] = fire_mat

	# Realistic Hero Hair & Face PBR materials!
	var hair := _pbr(Color("#E6ECF6"), "res://assets/textures/hero_hair_albedo.png", "res://assets/textures/hero_hair_normal.png", "", 0.34, 0.18)
	hair.rim_enabled = true; hair.rim = 0.38; hair.rim_tint = 0.45
	m["silver_hair"] = hair

	var skin := _pbr(Color("#F0DCD0"), "res://assets/textures/hero_face_albedo.png", "res://assets/textures/hero_face_normal.png", "", 0.56, 0.02)
	skin.rim_enabled = true; skin.rim = 0.22; skin.rim_tint = 0.50
	m["hero_skin"] = skin

	var iron := StandardMaterial3D.new(); iron.albedo_color = Color("#2C3038"); iron.metallic = 0.88; iron.roughness = 0.38
	m["wrought_iron"] = iron

	var amber := StandardMaterial3D.new(); amber.albedo_color = Color("#FFCA68"); amber.emission_enabled = true; amber.emission = Color("#FF8F24"); amber.emission_energy_multiplier = 2.6
	m["amber_glow"] = amber
	var red_eye := StandardMaterial3D.new(); red_eye.albedo_color = Color("#FF4628"); red_eye.emission_enabled = true; red_eye.emission = Color("#FF220E"); red_eye.emission_energy_multiplier = 3.2
	m["demon_eye"] = red_eye
	var devil_blade := StandardMaterial3D.new()
	devil_blade.albedo_color = Color("#FF7A18")
	devil_blade.metallic = 0.65
	devil_blade.roughness = 0.22
	devil_blade.emission_enabled = true
	devil_blade.emission = Color("#FF4608")
	devil_blade.emission_energy_multiplier = 3.4
	m["devil_blade"] = devil_blade

	# Camp & Expanded Gothic World materials
	var weathered_wood := StandardMaterial3D.new()
	weathered_wood.albedo_color = Color("#4A3525")
	weathered_wood.roughness = 0.86
	weathered_wood.metallic = 0.04
	if ResourceLoader.exists("res://assets/textures/gothic_stone_normal.png"):
		weathered_wood.normal_enabled = true
		weathered_wood.normal_texture = load("res://assets/textures/gothic_stone_normal.png")
		weathered_wood.normal_scale = 0.65
	weathered_wood.uv1_scale = Vector3(2.0, 2.0, 1.0)
	m["weathered_wood"] = weathered_wood

	var camp_cloth := StandardMaterial3D.new()
	camp_cloth.albedo_color = Color("#6A221E")
	camp_cloth.roughness = 0.90
	camp_cloth.metallic = 0.02
	camp_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	m["camp_cloth"] = camp_cloth

	var camp_cloth_alt := StandardMaterial3D.new()
	camp_cloth_alt.albedo_color = Color("#3E4640")
	camp_cloth_alt.roughness = 0.92
	camp_cloth_alt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m["camp_cloth_alt"] = camp_cloth_alt

	m["road_flagstone"] = _pbr(Color("#8A909C"), "res://assets/textures/gothic_stone_albedo.png", "res://assets/textures/gothic_stone_normal.png", "res://assets/textures/gothic_stone_rough.png", 0.66, 0.08, Vector2(2.0, 28.0))
	m["crypt_stone"] = _pbr(Color("#5C686E"), "res://assets/textures/gothic_stone_albedo.png", "res://assets/textures/gothic_stone_normal.png", "res://assets/textures/gothic_stone_rough.png", 0.80, 0.08, Vector2(1.5, 1.5))

	var ember_bed := StandardMaterial3D.new()
	ember_bed.albedo_color = Color("#3B180C")
	ember_bed.roughness = 0.90
	ember_bed.emission_enabled = true
	ember_bed.emission = Color("#FF5A14")
	ember_bed.emission_energy_multiplier = 2.8
	m["ember_bed"] = ember_bed

	var soul_fire := ShaderMaterial.new()
	soul_fire.shader = load("res://assets/shaders/fire_brazier.gdshader")
	soul_fire.set_shader_parameter("core_color", Color(0.84, 0.96, 1.0, 1.0))
	soul_fire.set_shader_parameter("mid_color", Color(0.24, 0.68, 1.0, 1.0))
	soul_fire.set_shader_parameter("tip_color", Color(0.10, 0.24, 0.85, 1.0))
	soul_fire.set_shader_parameter("time_offset", 2.3)
	m["soul_fire"] = soul_fire

	var soul_ember_bed := StandardMaterial3D.new()
	soul_ember_bed.albedo_color = Color("#0F243B")
	soul_ember_bed.roughness = 0.88
	soul_ember_bed.emission_enabled = true
	soul_ember_bed.emission = Color("#3A96FF")
	soul_ember_bed.emission_energy_multiplier = 2.6
	m["soul_ember_bed"] = soul_ember_bed

	return m

static func _pbr(col: Color, alb: String, nrm: String, rgh: String, r_val: float, m_val: float, uv: Vector2 = Vector2.ONE) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = col; s.roughness = r_val; s.metallic = m_val; s.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	if alb != "" and ResourceLoader.exists(alb): s.albedo_texture = load(alb)
	if nrm != "" and ResourceLoader.exists(nrm): s.normal_enabled = true; s.normal_texture = load(nrm); s.normal_scale = 1.25
	if rgh != "" and ResourceLoader.exists(rgh): s.roughness_texture = load(rgh)
	return s

static func _add_glb(parent: Node3D, glb_path: String, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = get_glb_mesh(glb_path)
	mi.material_override = mat
	mi.position = pos; mi.rotation_degrees = rot; mi.scale = sc
	parent.add_child(mi)
	return mi

static func create_slash_arc_mesh(radius: float = 2.6, arc_deg: float = 150.0, width: float = 0.90, segs: int = 32, reverse_dir: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_rad: float = deg_to_rad(arc_deg * 0.5)
	var a_start: float = half_rad if reverse_dir else -half_rad
	var a_end: float = -half_rad if reverse_dir else half_rad
	var r_in: float = maxf(0.35, radius - width)
	var r_out: float = radius
	for i in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = lerpf(a_start, a_end, t0)
		var a1: float = lerpf(a_start, a_end, t1)
		var p_in0 := Vector3(sin(a0) * r_in, 0.0, -cos(a0) * r_in)
		var p_out0 := Vector3(sin(a0) * r_out, 0.0, -cos(a0) * r_out)
		var p_in1 := Vector3(sin(a1) * r_in, 0.0, -cos(a1) * r_in)
		var p_out1 := Vector3(sin(a1) * r_out, 0.0, -cos(a1) * r_out)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p_in0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p_out0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p_out1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p_in0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p_out1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p_in1)
	st.generate_normals()
	return st.commit()

static func create_ornate_poop_sword(mats: Dictionary) -> Dictionary:
	var root := Node3D.new()
	_add_glb(root, "res://assets/models/poop_sword_ornate.glb", mats["poop_blade"])
	var hilt_m := Marker3D.new(); hilt_m.position = Vector3(0, 0.28, 0); root.add_child(hilt_m)
	var tip_m := Marker3D.new(); tip_m.position = Vector3(0, 1.84, 0); root.add_child(tip_m)
	var bl := OmniLight3D.new()
	bl.position = Vector3(0, 1.05, 0.10); bl.light_color = Color("#FF8828"); bl.light_energy = 0.85; bl.omni_range = 3.2
	root.add_child(bl)
	return {"root": root, "hilt": hilt_m, "tip": tip_m, "light": bl}

static func create_hero_rig(mats: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "HeroRig"

	var root_motion := Node3D.new()
	root_motion.name = "RootMotion"
	root.add_child(root_motion)

	var pelvis := Node3D.new(); pelvis.name = "Pelvis"; pelvis.position = Vector3(0, 0.94, 0); root.add_child(pelvis)
	var spine := Node3D.new(); spine.name = "Spine"; spine.position = Vector3(0, 0.10, 0); pelvis.add_child(spine)
	var chest := Node3D.new(); chest.name = "Chest"; chest.position = Vector3(0, 0.16, 0); spine.add_child(chest)
	var neck := Node3D.new(); neck.name = "Neck"; neck.position = Vector3(0, 0.34, 0); chest.add_child(neck)
	var head := Node3D.new(); head.name = "Head"; head.position = Vector3(0, 0.04, 0); neck.add_child(head)

	_add_glb(chest, "res://assets/models/hero_torso_armor.glb", mats["coat_leather"])
	_add_glb(head, "res://assets/models/hero_head_face.glb", mats["hero_skin"])
	_add_glb(head, "res://assets/models/hero_hair_locks.glb", mats["silver_hair"])
	for ex in [-0.036, 0.036]:
		var em := MeshInstance3D.new(); var es := SphereMesh.new(); es.radius = 0.010; es.height = 0.020
		em.mesh = es; em.material_override = mats["amber_glow"]
		em.position = Vector3(ex, 0.148, -0.107)
		em.scale = Vector3(1.25, 0.68, 0.50)
		head.add_child(em)

	var waist_mi := MeshInstance3D.new()
	var waist_cyl := CylinderMesh.new(); waist_cyl.top_radius = 0.165; waist_cyl.bottom_radius = 0.175; waist_cyl.height = 0.22; waist_cyl.radial_segments = 18
	waist_mi.mesh = waist_cyl; waist_mi.material_override = mats["dark_armor"]; waist_mi.position = Vector3(0, 0.06, 0)
	pelvis.add_child(waist_mi)

	var coat_back := Node3D.new(); coat_back.position = Vector3(0, 0.06, 0.12); pelvis.add_child(coat_back)
	_add_glb(coat_back, "res://assets/models/hero_coat_back.glb", mats["coat_leather"])
	var coat_l := Node3D.new(); coat_l.position = Vector3(-0.175, 0.06, 0.0); pelvis.add_child(coat_l)
	_add_glb(coat_l, "res://assets/models/hero_coat_side.glb", mats["coat_leather"], Vector3.ZERO, Vector3(0, 180, 0))
	var coat_r := Node3D.new(); coat_r.position = Vector3(0.175, 0.06, 0.0); pelvis.add_child(coat_r)
	_add_glb(coat_r, "res://assets/models/hero_coat_side.glb", mats["coat_leather"])

	var shoulder_l := Node3D.new(); shoulder_l.name = "ShoulderL"; shoulder_l.position = Vector3(-0.255, 0.24, 0); chest.add_child(shoulder_l)
	_add_glb(shoulder_l, "res://assets/models/hero_pauldron.glb", mats["bronze_ornate"], Vector3.ZERO, Vector3(0, 0, 16))
	_add_glb(shoulder_l, "res://assets/models/hero_limb.glb", mats["coat_leather"])
	var elbow_l := Node3D.new(); elbow_l.name = "ElbowL"; elbow_l.position = Vector3(0, -0.30, 0); shoulder_l.add_child(elbow_l)
	_add_glb(elbow_l, "res://assets/models/hero_forearm.glb", mats["dark_armor"])
	var wrist_l := Node3D.new(); wrist_l.name = "WristL"; wrist_l.position = Vector3(0, -0.29, 0); elbow_l.add_child(wrist_l)

	var weapon_socket_l := Node3D.new()
	weapon_socket_l.name = "WeaponSocketL"
	weapon_socket_l.position = Vector3(0, -0.02, -0.015)
	weapon_socket_l.rotation_degrees = Vector3(-90, 0, 0)
	wrist_l.add_child(weapon_socket_l)
	var dual_l := Node3D.new(); dual_l.visible = true; weapon_socket_l.add_child(dual_l)
	_add_glb(dual_l, "res://assets/models/dual_cleavers.glb", mats["dual_blade"])
	var blade_l_hilt := Marker3D.new(); blade_l_hilt.position = Vector3(0, 0.18, 0); dual_l.add_child(blade_l_hilt)
	var blade_l_tip := Marker3D.new(); blade_l_tip.position = Vector3(0, 1.15, 0); dual_l.add_child(blade_l_tip)

	var magic_bow: Dictionary = create_magic_bow_prop(mats)
	(magic_bow["root"] as Node3D).position = Vector3(0.0, -0.02, -0.06)
	(magic_bow["root"] as Node3D).rotation_degrees = Vector3(0.0, 0.0, 0.0)
	wrist_l.add_child(magic_bow["root"])

	var shoulder_r := Node3D.new(); shoulder_r.name = "ShoulderR"; shoulder_r.position = Vector3(0.255, 0.24, 0); chest.add_child(shoulder_r)
	_add_glb(shoulder_r, "res://assets/models/hero_pauldron.glb", mats["bronze_ornate"], Vector3.ZERO, Vector3(0, 0, -16))
	_add_glb(shoulder_r, "res://assets/models/hero_limb.glb", mats["coat_leather"])
	var elbow_r := Node3D.new(); elbow_r.name = "ElbowR"; elbow_r.position = Vector3(0, -0.30, 0); shoulder_r.add_child(elbow_r)
	_add_glb(elbow_r, "res://assets/models/hero_forearm.glb", mats["dark_armor"])
	var wrist_r := Node3D.new(); wrist_r.name = "WristR"; wrist_r.position = Vector3(0, -0.29, 0); elbow_r.add_child(wrist_r)

	var weapon_socket := Node3D.new()
	weapon_socket.name = "WeaponSocket"
	weapon_socket.position = Vector3(0, -0.02, -0.015)
	weapon_socket.rotation_degrees = Vector3(-90, 0, 0)
	wrist_r.add_child(weapon_socket)

	var dual_r := Node3D.new(); dual_r.visible = true; weapon_socket.add_child(dual_r)
	_add_glb(dual_r, "res://assets/models/dual_cleavers.glb", mats["dual_blade"])
	var dual_r_hilt := Marker3D.new(); dual_r_hilt.position = Vector3(0, 0.18, 0); dual_r.add_child(dual_r_hilt)
	var dual_r_tip := Marker3D.new(); dual_r_tip.position = Vector3(0, 1.15, 0); dual_r.add_child(dual_r_tip)
	var blade_light := OmniLight3D.new()
	blade_light.position = Vector3(0, 0.65, 0.08)
	blade_light.light_color = Color("#FF2C6E")
	blade_light.light_energy = 0.90
	blade_light.omni_range = 3.2
	dual_r.add_child(blade_light)

	var hip_l := Node3D.new(); hip_l.name = "HipL"; hip_l.position = Vector3(-0.115, -0.02, 0); pelvis.add_child(hip_l)
	_add_glb(hip_l, "res://assets/models/hero_thigh.glb", mats["dark_armor"])
	var knee_l := Node3D.new(); knee_l.name = "KneeL"; knee_l.position = Vector3(0, -0.44, 0); hip_l.add_child(knee_l)
	_add_glb(knee_l, "res://assets/models/hero_boot.glb", mats["dark_armor"])

	var hip_r := Node3D.new(); hip_r.name = "HipR"; hip_r.position = Vector3(0.115, -0.02, 0); pelvis.add_child(hip_r)
	_add_glb(hip_r, "res://assets/models/hero_thigh.glb", mats["dark_armor"])
	var knee_r := Node3D.new(); knee_r.name = "KneeR"; knee_r.position = Vector3(0, -0.44, 0); hip_r.add_child(knee_r)
	_add_glb(knee_r, "res://assets/models/hero_boot.glb", mats["dark_armor"])

	var dt_aura := Node3D.new(); dt_aura.visible = false; chest.add_child(dt_aura)
	var wing_l := Node3D.new(); wing_l.position = Vector3(-0.22, 0.28, 0.18); wing_l.rotation_degrees = Vector3(10, 34, -14); wing_l.scale = Vector3(0.76, 0.76, 0.76); dt_aura.add_child(wing_l)
	_add_glb(wing_l, "res://assets/models/demon_wing_l.glb", mats["demon_wing"])
	var wing_r := Node3D.new(); wing_r.position = Vector3(0.22, 0.28, 0.18); wing_r.rotation_degrees = Vector3(10, -34, 14); wing_r.scale = Vector3(0.76, 0.76, 0.76); dt_aura.add_child(wing_r)
	_add_glb(wing_r, "res://assets/models/demon_wing_r.glb", mats["demon_wing"])

	var dt_l := OmniLight3D.new(); dt_l.light_color = Color("#FF6A14"); dt_l.light_energy = 3.0; dt_l.omni_range = 6.2
	dt_aura.add_child(dt_l)

	if DisplayServer.get_name() != "headless":
		var embers := GPUParticles3D.new()
		embers.position = Vector3(0, -0.2, 0.15)
		embers.amount = 36; embers.lifetime = 1.05
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(0.55, 0.65, 0.40)
		pm.direction = Vector3(0, 1, 0); pm.spread = 22.0; pm.initial_velocity_min = 1.4; pm.initial_velocity_max = 3.2; pm.gravity = Vector3(0, 0.8, 0)
		embers.process_material = pm
		var sm := SphereMesh.new(); sm.radius = 0.025; sm.height = 0.05; sm.material = mats["amber_glow"]
		embers.draw_pass_1 = sm; dt_aura.add_child(embers)

	return {
		"root": root, "root_motion": root_motion, "pelvis": pelvis, "spine": spine, "chest": chest, "neck": neck, "head": head,
		"coat_back": coat_back, "coat_l": coat_l, "coat_r": coat_r,
		"shoulder_l": shoulder_l, "elbow_l": elbow_l, "wrist_l": wrist_l,
		"shoulder_r": shoulder_r, "elbow_r": elbow_r, "wrist_r": wrist_r,
		"hip_l": hip_l, "knee_l": knee_l, "hip_r": hip_r, "knee_r": knee_r,
		"weapon_socket": weapon_socket, "weapon_socket_l": weapon_socket_l,
		"dual_r": dual_r, "dual_l": dual_l,
		"blade_hilt": dual_r_hilt, "blade_tip": dual_r_tip, "blade_light": blade_light,
		"dual_r_hilt": dual_r_hilt, "dual_r_tip": dual_r_tip,
		"blade_l_hilt": blade_l_hilt, "blade_l_tip": blade_l_tip,
		"magic_bow": magic_bow,
		"dt_aura": dt_aura, "wing_l": wing_l, "wing_r": wing_r,
	}

static func create_magic_bow_prop(mats: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "MagicBowProp"
	root.visible = false

	var mat_limb := StandardMaterial3D.new()
	mat_limb.albedo_color = Color("#FF2442")
	mat_limb.emission_enabled = true
	mat_limb.emission = Color("#FF2442")
	mat_limb.emission_energy_multiplier = 3.2
	mat_limb.metallic = 0.65
	mat_limb.roughness = 0.22

	var mat_gold := mats.get("bronze_ornate") as Material
	if mat_gold == null:
		mat_gold = mat_limb

	var mat_str := StandardMaterial3D.new()
	mat_str.albedo_color = Color("#FFE8A6")
	mat_str.emission_enabled = true
	mat_str.emission = Color("#FFD468")
	mat_str.emission_energy_multiplier = 4.6

	var mat_arrow := StandardMaterial3D.new()
	mat_arrow.albedo_color = Color("#FFF4CC")
	mat_arrow.emission_enabled = true
	mat_arrow.emission = Color("#FF4A18")
	mat_arrow.emission_energy_multiplier = 5.0

	# Crystal riser grip
	var riser := MeshInstance3D.new()
	var rm := BoxMesh.new(); rm.size = Vector3(0.06, 0.28, 0.08)
	riser.mesh = rm; riser.material_override = mat_gold
	root.add_child(riser)

	# Upper and lower glowing arcane limbs curving back (+Z)
	for s in [-1.0, 1.0]:
		var limb1 := MeshInstance3D.new()
		var cm1 := CylinderMesh.new(); cm1.top_radius = 0.028; cm1.bottom_radius = 0.042; cm1.height = 0.56; cm1.radial_segments = 10
		limb1.mesh = cm1; limb1.material_override = mat_limb
		limb1.position = Vector3(0.0, s * 0.36, 0.09)
		limb1.rotation_degrees = Vector3(s * -24.0, 0.0, 0.0)
		root.add_child(limb1)

		var limb2 := MeshInstance3D.new()
		var cm2 := CylinderMesh.new(); cm2.top_radius = 0.014; cm2.bottom_radius = 0.028; cm2.height = 0.44; cm2.radial_segments = 10
		limb2.mesh = cm2; limb2.material_override = mat_gold
		limb2.position = Vector3(0.0, s * 0.72, 0.26)
		limb2.rotation_degrees = Vector3(s * -42.0, 0.0, 0.0)
		root.add_child(limb2)

	# Two-part luminous bowstring (pivots toward the drawn arrow nock!)
	var string_top := MeshInstance3D.new()
	var st_m := CylinderMesh.new(); st_m.top_radius = 0.009; st_m.bottom_radius = 0.009; st_m.height = 0.88
	string_top.mesh = st_m; string_top.material_override = mat_str
	string_top.position = Vector3(0.0, 0.44, 0.42)
	root.add_child(string_top)

	var string_bot := MeshInstance3D.new()
	var sb_m := CylinderMesh.new(); sb_m.top_radius = 0.009; sb_m.bottom_radius = 0.009; sb_m.height = 0.88
	string_bot.mesh = sb_m; string_bot.material_override = mat_str
	string_bot.position = Vector3(0.0, -0.44, 0.42)
	root.add_child(string_bot)

	# Oversized glowing arcane arrow (points forward along -Z)
	var arrow_node := Node3D.new()
	arrow_node.position = Vector3(0.0, 0.0, -0.10)
	root.add_child(arrow_node)

	var shaft := MeshInstance3D.new()
	var sh_m := CylinderMesh.new(); sh_m.top_radius = 0.022; sh_m.bottom_radius = 0.022; sh_m.height = 1.48; sh_m.radial_segments = 10
	shaft.mesh = sh_m; shaft.material_override = mat_arrow
	shaft.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arrow_node.add_child(shaft)

	var head_m := MeshInstance3D.new()
	var cone := CylinderMesh.new(); cone.top_radius = 0.004; cone.bottom_radius = 0.11; cone.height = 0.34; cone.radial_segments = 8
	head_m.mesh = cone; head_m.material_override = mat_str
	head_m.position = Vector3(0.0, 0.0, -0.82)
	head_m.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	arrow_node.add_child(head_m)

	var bow_light := OmniLight3D.new()
	bow_light.position = Vector3(0.0, 0.0, -0.35)
	bow_light.light_color = Color("#FF4628")
	bow_light.light_energy = 0.0
	bow_light.omni_range = 6.0
	root.add_child(bow_light)

	return {"root": root, "string_top": string_top, "string_bot": string_bot, "arrow": arrow_node, "light": bow_light}

static func update_magic_bow_visual(rig: Dictionary, active: bool, prog: float) -> void:
	if not rig.has("magic_bow"):
		return
	var mb: Dictionary = rig["magic_bow"]
	var root := mb.get("root") as Node3D
	if root == null:
		return
	if not active:
		root.visible = false
		if rig.has("dual_l"): (rig["dual_l"] as Node3D).visible = true
		if rig.has("dual_r"): (rig["dual_r"] as Node3D).visible = true
		return
	root.visible = true
	if rig.has("dual_l"): (rig["dual_l"] as Node3D).visible = false
	if rig.has("dual_r"): (rig["dual_r"] as Node3D).visible = false
	var p: float = clampf(prog, 0.0, 1.0)
	var sc: float = 1.35
	if p < 0.18:
		sc = lerpf(0.10, 1.40, 1.0 - pow(1.0 - p / 0.18, 3.0))
	elif p > 0.84:
		sc = lerpf(1.35, 0.08, (p - 0.84) / 0.16)
	root.scale = Vector3(sc, sc, sc)

	var draw_amt: float = 0.0
	if p >= 0.16 and p < 0.68:
		var u: float = (p - 0.16) / 0.52
		draw_amt = 1.0 - pow(1.0 - u, 2.2)
	elif p >= 0.68:
		draw_amt = maxf(0.0, 1.0 - (p - 0.68) * 10.0)

	var nock_z: float = 0.42 + draw_amt * 0.56
	var st_top := mb.get("string_top") as MeshInstance3D
	var st_bot := mb.get("string_bot") as MeshInstance3D
	var str_tilt: float = atan2(draw_amt * 0.56, 0.88)
	if st_top != null:
		st_top.position.z = lerpf(0.42, (0.42 + nock_z) * 0.5, 1.0)
		st_top.rotation = Vector3(-str_tilt, 0.0, 0.0)
	if st_bot != null:
		st_bot.position.z = lerpf(0.42, (0.42 + nock_z) * 0.5, 1.0)
		st_bot.rotation = Vector3(str_tilt, 0.0, 0.0)

	var arr := mb.get("arrow") as Node3D
	if arr != null:
		arr.visible = (p < 0.69)
		arr.position.z = -0.10 + draw_amt * 0.58
		var a_sc: float = 0.85 + draw_amt * 0.35
		arr.scale = Vector3(a_sc, a_sc, a_sc)

	var bl := mb.get("light") as OmniLight3D
	if bl != null:
		bl.light_energy = (1.6 + draw_amt * 3.8) if p < 0.72 else lerpf(3.0, 0.0, (p - 0.72) / 0.28)

static func set_hero_weapon(rig: Dictionary, _wid: String) -> void:
	if rig.has("dual_r"): (rig["dual_r"] as Node3D).visible = true
	if rig.has("dual_l"): (rig["dual_l"] as Node3D).visible = true
	if rig.has("blade_light"):
		(rig["blade_light"] as OmniLight3D).light_color = Color("#FF2C6E")

static func set_hero_devil_visuals(rig: Dictionary, mats: Dictionary, active: bool) -> void:
	if rig.has("dt_aura"):
		(rig["dt_aura"] as Node3D).visible = active
	var tgt_mat: Material = mats.get("devil_blade" if active else "dual_blade") as Material
	if tgt_mat != null:
		for key in ["dual_r", "dual_l"]:
			if rig.has(key):
				_apply_mat_recursive(rig[key] as Node, tgt_mat)
	if rig.has("blade_light"):
		var bl := rig["blade_light"] as OmniLight3D
		bl.light_color = Color("#FF5A10") if active else Color("#FF2C6E")
		bl.light_energy = 2.6 if active else 0.90
		bl.omni_range = 5.2 if active else 3.2

static func _apply_mat_recursive(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
	for c in n.get_children():
		_apply_mat_recursive(c, mat)

static func create_demonic_toilet_rig(kind: String, mats: Dictionary) -> Dictionary:
	var root := Node3D.new()
	var sc: float = float(PmcData.ENEMIES[kind]["scale"])
	var body := Node3D.new()
	root.add_child(body)

	var mat_porc: Material = mats["porcelain_dark"] if (kind == "assassin" or kind == "boss_archtoilet" or kind == "vortex_drain") else (mats["frost_porcelain"] if kind == "frost_bidet" else (mats["mirror_chrome"] if kind == "mirror_porcelain" else (mats["crimson_rage"] if kind == "berserker_flush" else mats["porcelain_demon"])))
	var mat_musc: Material = mats["poop_blade"] if kind == "golem" else (mats["obsidian_gold"] if (kind == "boss_archtoilet" or kind == "mortar_cistern") else (mats["frost_porcelain"] if kind == "frost_bidet" else mats["muscle_flesh"]))
	var mat_trim: Material = mats["obsidian_gold"] if kind == "boss_archtoilet" else mats["bronze_ornate"]
	var mat_eye: Material = mats["toxic_blight"] if (kind == "bomber" or kind == "necromancer" or kind == "boss_matriarch") else mats["demon_eye"]

	var l_leg := Node3D.new(); l_leg.position = Vector3(-0.34, 0.80, 0); body.add_child(l_leg)
	_add_glb(l_leg, "res://assets/models/muscle_leg_sculpted.glb", mat_musc)
	var r_leg := Node3D.new(); r_leg.position = Vector3(0.34, 0.80, 0); body.add_child(r_leg)
	_add_glb(r_leg, "res://assets/models/muscle_leg_sculpted.glb", mat_musc)

	var lid := Node3D.new(); lid.position = Vector3(0, 1.58, 0.16); lid.rotation_degrees = Vector3(54, 0, 0); body.add_child(lid)

	if kind == "golem":
		_add_glb(body, "res://assets/models/golem_torso.glb", mats["poop_blade"])
		_add_glb(body, "res://assets/models/poop_coil_hd.glb", mats["poop_blade"], Vector3(0, 2.15, 0), Vector3.ZERO, Vector3(2.8, 2.4, 2.8))
	else:
		_add_glb(body, "res://assets/models/toilet_bowl_sculpted.glb", mat_porc)
		_add_glb(body, "res://assets/models/toilet_cistern_sculpted.glb", mat_porc)
		var lm := MeshInstance3D.new(); var lcyl := CylinderMesh.new(); lcyl.top_radius = 0.54; lcyl.bottom_radius = 0.54; lcyl.height = 0.08
		lm.mesh = lcyl; lm.material_override = mat_porc; lm.position = Vector3(0, 0.0, -0.34)
		lid.add_child(lm)

	for ex in [-0.18, 0.18]:
		var em := MeshInstance3D.new(); var es := SphereMesh.new(); es.radius = 0.082; es.height = 0.16
		em.mesh = es; em.material_override = mat_eye
		em.position = Vector3(ex, 1.72, -0.38 if kind == "golem" else -0.44)
		em.scale = Vector3(1.25, 0.85, 0.70)
		body.add_child(em)

	var l_arm := Node3D.new(); l_arm.position = Vector3(-0.70, 1.54, 0); body.add_child(l_arm)
	_add_glb(l_arm, "res://assets/models/muscle_arm_sculpted.glb", mat_musc)
	var r_arm := Node3D.new(); r_arm.position = Vector3(0.70, 1.54, 0); body.add_child(r_arm)
	_add_glb(r_arm, "res://assets/models/muscle_arm_sculpted.glb", mat_musc)

	var wings: Array[Node3D] = []

	match kind:
		"assassin":
			for arm in [l_arm, r_arm]:
				_add_glb(arm, "res://assets/models/dual_cleavers.glb", mats["dual_blade"], Vector3(0, -0.96, -0.22), Vector3(-92, 0, 0), Vector3(0.72, 0.72, 0.72))
		"shieldbearer":
			_add_glb(l_arm, "res://assets/models/cistern_shield.glb", mat_trim, Vector3(-0.20, -0.58, -0.38), Vector3(0, -16, 0))
			_add_glb(body, "res://assets/models/hero_pauldron.glb", mat_trim, Vector3(0, 2.44, 0.34), Vector3.ZERO, Vector3(1.8, 1.4, 1.8))
		"bomber":
			var tank := MeshInstance3D.new(); var ts := SphereMesh.new(); ts.radius = 0.56; ts.height = 1.12
			tank.mesh = ts; tank.material_override = mats["toxic_blight"]; tank.position = Vector3(0, 1.88, 0.52)
			body.add_child(tank)
		"fly_swarm":
			var wl := Node3D.new(); wl.position = Vector3(-0.32, 1.78, 0.38); body.add_child(wl)
			_add_glb(wl, "res://assets/models/demon_wing_l.glb", mats["demon_wing"], Vector3.ZERO, Vector3.ZERO, Vector3(0.78, 0.78, 0.78))
			wings.append(wl)
			var wr := Node3D.new(); wr.position = Vector3(0.32, 1.78, 0.38); body.add_child(wr)
			_add_glb(wr, "res://assets/models/demon_wing_r.glb", mats["demon_wing"], Vector3.ZERO, Vector3.ZERO, Vector3(0.78, 0.78, 0.78))
			wings.append(wr)
		"whip_horror":
			for arm in [l_arm, r_arm]:
				var whip := MeshInstance3D.new(); var wm := CylinderMesh.new(); wm.top_radius = 0.04; wm.bottom_radius = 0.07; wm.height = 2.6
				whip.mesh = wm; whip.material_override = mat_trim; whip.position = Vector3(0, -1.75, -0.68); whip.rotation_degrees = Vector3(-55, 0, 0)
				arm.add_child(whip)
		"necromancer":
			_add_glb(body, "res://assets/models/hero_coat_back.glb", mats["dark_armor"], Vector3(0, 1.65, 0.48), Vector3.ZERO, Vector3(1.5, 1.4, 1.5))
			_add_glb(r_arm, "res://assets/models/poop_coil_hd.glb", mats["toxic_blight"], Vector3(0, -1.02, -0.26), Vector3.ZERO, Vector3(1.4, 1.4, 1.4))
		"titan":
			_add_glb(l_arm, "res://assets/models/hero_pauldron.glb", mat_trim, Vector3(-0.08, 0.10, 0), Vector3.ZERO, Vector3(2.2, 2.0, 2.2))
			_add_glb(r_arm, "res://assets/models/hero_pauldron.glb", mat_trim, Vector3(0.08, 0.10, 0), Vector3.ZERO, Vector3(2.2, 2.0, 2.2))
		"boss_warden":
			_add_glb(l_arm, "res://assets/models/hero_pauldron.glb", mat_trim, Vector3(-0.08, 0.12, 0), Vector3.ZERO, Vector3(2.4, 2.2, 2.4))
			_add_glb(r_arm, "res://assets/models/hero_pauldron.glb", mat_trim, Vector3(0.08, 0.12, 0), Vector3.ZERO, Vector3(2.4, 2.2, 2.4))
			_add_glb(r_arm, "res://assets/models/halberd_plunger.glb", mat_trim, Vector3(0, -0.95, -0.25), Vector3(-86, 0, 0), Vector3(0.78, 0.78, 0.78))
		"boss_matriarch":
			_add_glb(body, "res://assets/models/boss_crown.glb", mats["toxic_blight"], Vector3(0, 2.44, 0.25), Vector3.ZERO, Vector3(0.95, 0.95, 0.95))
			for wy in [1.92, 1.45]:
				var wl := Node3D.new(); wl.position = Vector3(-0.34, wy, 0.44); body.add_child(wl)
				_add_glb(wl, "res://assets/models/demon_wing_l.glb", mats["demon_wing"], Vector3.ZERO, Vector3(0, 0, -10.0), Vector3(0.95, 0.95, 0.95))
				wings.append(wl)
				var wr := Node3D.new(); wr.position = Vector3(0.34, wy, 0.44); body.add_child(wr)
				_add_glb(wr, "res://assets/models/demon_wing_r.glb", mats["demon_wing"], Vector3.ZERO, Vector3(0, 0, 10.0), Vector3(0.95, 0.95, 0.95))
				wings.append(wr)
		"boss_archtoilet":
			_add_glb(l_arm, "res://assets/models/hero_pauldron.glb", mats["bronze_ornate"], Vector3(-0.08, 0.14, 0), Vector3.ZERO, Vector3(2.6, 2.4, 2.6))
			_add_glb(r_arm, "res://assets/models/hero_pauldron.glb", mats["bronze_ornate"], Vector3(0.08, 0.14, 0), Vector3.ZERO, Vector3(2.6, 2.4, 2.6))
			_add_glb(body, "res://assets/models/boss_crown.glb", mat_trim, Vector3(0, 2.44, 0.30), Vector3.ZERO, Vector3(1.18, 1.18, 1.18))
			_add_glb(body, "res://assets/models/poop_coil_hd.glb", mats["poop_blade"], Vector3(0, 2.58, 0.34), Vector3.ZERO, Vector3(1.9, 1.9, 1.9))
		"frost_bidet":
			var ice_mat := StandardMaterial3D.new()
			ice_mat.albedo_color = Color("#4A8BA8"); ice_mat.emission_enabled = true; ice_mat.emission = Color("#2C6E8A"); ice_mat.emission_energy_multiplier = 1.4
			for sx in [-0.28, 0.0, 0.28]:
				var sp := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.22, 0.56 if sx == 0.0 else 0.38, 0.22)
				sp.mesh = pm; sp.material_override = ice_mat; sp.position = Vector3(sx, 2.42, 0.24)
				body.add_child(sp)
			var noz := MeshInstance3D.new(); var nc := CylinderMesh.new(); nc.top_radius = 0.08; nc.bottom_radius = 0.14; nc.height = 0.55
			noz.mesh = nc; noz.material_override = ice_mat; noz.position = Vector3(0, 1.38, -0.62); noz.rotation_degrees = Vector3(72, 0, 0)
			body.add_child(noz)
		"plunger_lancer":
			_add_glb(body, "res://assets/models/hero_pauldron.glb", mats["bronze_ornate"], Vector3(0, 2.38, 0.14), Vector3(0, 90, 0), Vector3(1.4, 1.8, 1.2))
			_add_glb(r_arm, "res://assets/models/halberd_plunger.glb", mats["bronze_ornate"], Vector3(0, -0.82, -0.45), Vector3(-92, 0, 0), Vector3(0.72, 0.72, 0.72))
		"mortar_cistern":
			var barrel := MeshInstance3D.new(); var bc := CylinderMesh.new(); bc.top_radius = 0.34; bc.bottom_radius = 0.42; bc.height = 1.15
			barrel.mesh = bc; barrel.material_override = mats["obsidian_gold"]; barrel.position = Vector3(0, 2.55, 0.34); barrel.rotation_degrees = Vector3(-18, 0, 0)
			body.add_child(barrel)
			_add_glb(l_arm, "res://assets/models/hero_pauldron.glb", mats["obsidian_gold"], Vector3(-0.08, 0.10, 0), Vector3.ZERO, Vector3(1.8, 1.6, 1.8))
			_add_glb(r_arm, "res://assets/models/hero_pauldron.glb", mats["obsidian_gold"], Vector3(0.08, 0.10, 0), Vector3.ZERO, Vector3(1.8, 1.6, 1.8))
		"berserker_flush":
			for arm in [l_arm, r_arm]:
				_add_glb(arm, "res://assets/models/dual_cleavers.glb", mats["dual_blade"], Vector3(0, -0.92, -0.22), Vector3(-88, 0, 0), Vector3(0.95, 0.95, 0.95))
			_add_glb(body, "res://assets/models/boss_crown.glb", mats["crimson_rage"], Vector3(0, 2.38, 0.22), Vector3.ZERO, Vector3(0.72, 0.72, 0.72))
		"vortex_drain":
			var vmat := StandardMaterial3D.new()
			vmat.albedo_color = Color("#6A32B8"); vmat.emission_enabled = true; vmat.emission = Color("#542496"); vmat.emission_energy_multiplier = 1.7
			var vr := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.92; tm.outer_radius = 1.06
			vr.mesh = tm; vr.material_override = vmat; vr.position = Vector3(0, 1.45, 0); vr.rotation_degrees = Vector3(18, 0, 14)
			body.add_child(vr)
		"mirror_porcelain":
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color("#7A8CA0"); cmat.metallic = 0.92; cmat.roughness = 0.18
			cmat.emission_enabled = true; cmat.emission = Color("#627C98"); cmat.emission_energy_multiplier = 1.1
			for mx in [-0.72, 0.72]:
				var sh := MeshInstance3D.new(); var sm := PrismMesh.new(); sm.size = Vector3(0.32, 0.85, 0.14)
				sh.mesh = sm; sh.material_override = cmat; sh.position = Vector3(mx, 2.15, 0.28); sh.rotation_degrees = Vector3(0, 0, -mx * 24.0)
				body.add_child(sh)

	body.scale = Vector3(sc, sc, sc)
	return {"root": root, "body": body, "lid": lid, "l_arm": l_arm, "r_arm": r_arm, "l_leg": l_leg, "r_leg": r_leg, "wings": wings}

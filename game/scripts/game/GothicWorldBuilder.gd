class_name GothicWorldBuilder
extends Node3D

# Expanded Dark Souls 3-style Gothic Fantasy Expedition Map: "Droga Popielnej Katedry"
# Length: ~290m (Z = +106 down to Z = -180, width up to 64m)
# Zones:
#   0. Brama Wyjścia / Bezpieczna Wnęka (Z = +106..+86, width 40m)
#   1. Obozowisko I — Posterunek Zwiadowców (Z = +86..+56, width 48m)
#   2. Obozowisko II — Ruiny Strażnicy (Z = +56..+22, width 56m)
#   3. Obozowisko III — Blokada Mostu Popiołów (Z = +22..-8, width 21m)
#   4. Obozowisko IV — Cmentarzysko Kultu (Z = -8..-48, width 64m)
#   5. Obozowisko V — Garnizon Maszyn (Z = -48..-88, width 60m)
#   6. Obozowisko VI — Bastion Przedtronowy (Z = -88..-128, width 52m)
#   7. Mglista Brama Bossa (Z = -128)
#   8. Katedra Zagłady — Arena Bossa (Z = -128..-180, width 64m)

const PLAYER_SPAWN_POS := Vector3(0.0, 0.0, 98.0)

var mats: Dictionary = {}
var map_bounds: Rect2 = Rect2(-32.5, -178.5, 65.0, 283.0)
var fog_gate_z: float = -128.0
var boss_spawn_pos: Vector3 = Vector3(0.0, 0.0, -162.0)
var camp_defs: Array[Dictionary] = []
var nav_region: NavigationRegion3D
var fog_gate_node: Node3D
var fog_gate_open: bool = false
var world_env_node: WorldEnvironment
var sky_mat: ShaderMaterial
var lightning_light: DirectionalLight3D

var _nav_baked: bool = false
var _braziers: Array[OmniLight3D] = []
var _brazier_base_energy: Array[float] = []
var _ripples: Array[Vector4] = [Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1)]
var _ripple_next: int = 0
var _t: float = 0.0
var _boss_mood_col := Color("#1B1720")

func build_arena() -> void:
	build_world()

func build_world() -> void:
	name = "GothicWorldMap"
	mats = SculptedMeshes.create_material_library()
	camp_defs.clear()
	_braziers.clear()
	_brazier_base_energy.clear()
	_nav_baked = false

	nav_region = NavigationRegion3D.new()
	nav_region.name = "WorldNavRegion"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.agent_radius = 0.75
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 0.25
	nav_mesh.agent_max_slope = 35.0
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.region_min_size = 4.0
	nav_region.navigation_mesh = nav_mesh
	add_child(nav_region)

	_setup_env()
	_build_terrain_and_walls()
	_build_skyline_spires()
	_build_camp_1_outpost()
	_build_camp_2_ruins()
	_build_camp_3_bridge()
	_build_camp_4_graveyard()
	_build_camp_5_garrison()
	_build_camp_6_bastion()
	_build_boss_fog_gate()
	_build_boss_cathedral()
	_build_mist_planes()

func _ready() -> void:
	bake_world_navigation()

func bake_world_navigation() -> void:
	if _nav_baked or nav_region == null:
		return
	_nav_baked = true
	nav_region.bake_navigation_mesh(false)

func get_safe_nav_point(desired: Vector3) -> Vector3:
	var clamped := Vector3(
		clampf(desired.x, map_bounds.position.x + 1.0, map_bounds.position.x + map_bounds.size.x - 1.0),
		0.0,
		clampf(desired.z, map_bounds.position.y + 1.0, map_bounds.position.y + map_bounds.size.y - 1.0)
	)
	if nav_region != null:
		var map_rid: RID = nav_region.get_navigation_map()
		if map_rid.is_valid() and NavigationServer3D.map_get_iteration_id(map_rid) > 0:
			var sn: Vector3 = NavigationServer3D.map_get_closest_point(map_rid, clamped)
			if sn.is_finite():
				return Vector3(sn.x, 0.0, sn.z)
	return clamped

func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://assets/shaders/sky_cathedral.gdshader")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.64
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.10
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 0.94
	env.glow_enabled = true
	env.glow_intensity = 0.50
	env.glow_bloom = 0.11
	env.glow_hdr_threshold = 1.18
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 40
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0072
	env.volumetric_fog_albedo = _boss_mood_col
	we.environment = env
	world_env_node = we
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
	moon.light_color = Color("#C2D2EC")
	moon.light_energy = 1.38
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_max_distance = 165.0
	moon.shadow_blur = 1.5
	add_child(moon)

	var rim_fill := DirectionalLight3D.new()
	rim_fill.rotation_degrees = Vector3(-28.0, -148.0, 0.0)
	rim_fill.light_color = Color("#5E78A8")
	rim_fill.light_energy = 0.44
	rim_fill.shadow_enabled = false
	add_child(rim_fill)

	lightning_light = DirectionalLight3D.new()
	lightning_light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	lightning_light.light_color = Color("#B8C8DE")
	lightning_light.light_energy = 0.0
	add_child(lightning_light)

	var rp_south := ReflectionProbe.new()
	rp_south.position = Vector3(0.0, 10.0, 30.0)
	rp_south.size = Vector3(76.0, 32.0, 165.0)
	rp_south.intensity = 1.12
	rp_south.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp_south)

	var rp_north := ReflectionProbe.new()
	rp_north.position = Vector3(0.0, 10.0, -105.0)
	rp_north.size = Vector3(76.0, 34.0, 165.0)
	rp_north.intensity = 1.12
	rp_north.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp_north)

func _register_brazier(ol: OmniLight3D, base_energy: float) -> void:
	_braziers.append(ol)
	_brazier_base_energy.append(base_energy)

func _add_wall_box(pos: Vector3, sz: Vector3, mat: Material, add_buttresses: bool = false) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)
	nav_region.add_child(sb)

	if add_buttresses:
		var is_ns: bool = sz.z > sz.x
		var span: float = sz.z if is_ns else sz.x
		var step: float = 10.0
		var count: int = maxi(1, int(floor(span / step)))
		var inner_sign: float = (1.0 if pos.x < 0.0 else -1.0) if is_ns else (1.0 if pos.z < 0.0 else -1.0)
		for i in range(count + 1):
			var off: float = -span * 0.44 + (span * 0.88) * (float(i) / float(maxi(1, count)))
			var pil := MeshInstance3D.new()
			var pbm := BoxMesh.new()
			pbm.size = Vector3(1.15, sz.y + 0.8, 1.35) if is_ns else Vector3(1.35, sz.y + 0.8, 1.15)
			pil.mesh = pbm
			pil.material_override = mat
			if is_ns:
				pil.position = pos + Vector3(inner_sign * (sz.x * 0.48), 0.35, off)
			else:
				pil.position = pos + Vector3(off, 0.35, inner_sign * (sz.z * 0.48))
			add_child(pil)

			# Crenellation cap stone
			if i % 2 == 0:
				var merlon := MeshInstance3D.new()
				var mbm := BoxMesh.new()
				mbm.size = Vector3(sz.x + 0.25, 0.9, 2.2) if is_ns else Vector3(2.2, 0.9, sz.z + 0.25)
				merlon.mesh = mbm
				merlon.material_override = mat
				if is_ns:
					merlon.position = pos + Vector3(0.0, sz.y * 0.5 + 0.45, off)
				else:
					merlon.position = pos + Vector3(off, sz.y * 0.5 + 0.45, 0.0)
				add_child(merlon)

func _build_terrain_and_walls() -> void:
	# Continuous wet cobblestone expedition floor (Z = +114 to -186)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	nav_region.add_child(sb)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(72.0, 1.0, 300.0)
	cs.shape = bs
	cs.position = Vector3(0.0, -0.5, -36.0)
	sb.add_child(cs)

	var fmi := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(72.0, 0.2, 300.0)
	fmi.mesh = fm
	fmi.position = Vector3(0.0, -0.1, -36.0)
	if mats.has("wet_cobble"):
		var wc_dup: ShaderMaterial = (mats["wet_cobble"] as ShaderMaterial).duplicate()
		wc_dup.set_shader_parameter("uv_scale", Vector2(24.0, 96.0))
		fmi.material_override = wc_dup
	sb.add_child(fmi)

	# Visual-only guiding pilgrimage road flagstone strip leading player straight north to the Cathedral
	var road := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(6.2, 0.03, 232.0)
	road.mesh = rbm
	road.position = Vector3(0.0, 0.015, -12.0)
	road.material_override = mats["road_flagstone"]
	add_child(road)

	# Subtle curb stones framing the guiding road through transitions and bridge
	for z_pair in [[96.0, 14.0], [56.0, 8.0], [7.0, 26.0], [-48.0, 8.0], [-88.0, 8.0]]:
		var zc: float = float(z_pair[0])
		var zlen: float = float(z_pair[1])
		for sx in [-3.3, 3.3]:
			var curb := MeshInstance3D.new()
			var cbm := BoxMesh.new()
			cbm.size = Vector3(0.45, 0.08, zlen)
			curb.mesh = cbm
			curb.position = Vector3(sx, 0.04, zc)
			curb.material_override = mats["crypt_stone"]
			add_child(curb)

	# Airtight Fortified Perimeter Walls + Shoulder Walls sealing every width change
	var wall_m: Material = mats["gothic_stone"]
	_add_wall_box(Vector3(0.0, 3.5, 106.5), Vector3(44.0, 7.0, 2.2), wall_m, true) # South sealed wall

	# Start Alcove (Z = +106..+86, half-w 20m)
	_add_wall_box(Vector3(-21.0, 2.7, 96.0), Vector3(2.2, 5.4, 22.0), wall_m, true)
	_add_wall_box(Vector3(21.0, 2.7, 96.0), Vector3(2.2, 5.4, 22.0), wall_m, true)
	# Shoulder Start -> Camp 1
	_add_wall_box(Vector3(-23.0, 2.7, 86.0), Vector3(6.0, 5.4, 2.2), wall_m)
	_add_wall_box(Vector3(23.0, 2.7, 86.0), Vector3(6.0, 5.4, 2.2), wall_m)

	# Camp 1 Outpost (Z = +86..+56, half-w 24m)
	_add_wall_box(Vector3(-25.0, 2.7, 71.0), Vector3(2.2, 5.4, 32.0), wall_m, true)
	_add_wall_box(Vector3(25.0, 2.7, 71.0), Vector3(2.2, 5.4, 32.0), wall_m, true)
	# Shoulder Camp 1 -> Camp 2
	_add_wall_box(Vector3(-27.0, 2.8, 56.0), Vector3(6.0, 5.6, 2.2), wall_m)
	_add_wall_box(Vector3(27.0, 2.8, 56.0), Vector3(6.0, 5.6, 2.2), wall_m)

	# Camp 2 Ruins (Z = +56..+22, half-w 28m)
	_add_wall_box(Vector3(-29.0, 2.8, 39.0), Vector3(2.2, 5.6, 36.0), wall_m, true)
	_add_wall_box(Vector3(29.0, 2.8, 39.0), Vector3(2.2, 5.6, 36.0), wall_m, true)
	# Shoulder Camp 2 -> Bridge (seals ±29 to ±10.5)
	_add_wall_box(Vector3(-20.0, 2.6, 22.0), Vector3(19.0, 5.2, 2.2), wall_m, true)
	_add_wall_box(Vector3(20.0, 2.6, 22.0), Vector3(19.0, 5.2, 2.2), wall_m, true)

	# Camp 3 Ash Bridge (Z = +22..-8, half-w 10.5m, low castellated parapets)
	_add_wall_box(Vector3(-11.4, 1.3, 7.0), Vector3(1.8, 2.6, 32.0), wall_m, true)
	_add_wall_box(Vector3(11.4, 1.3, 7.0), Vector3(1.8, 2.6, 32.0), wall_m, true)
	# Shoulder Bridge -> Camp 4 (seals ±10.5 out to ±33)
	_add_wall_box(Vector3(-22.0, 2.8, -8.0), Vector3(23.0, 5.6, 2.2), wall_m, true)
	_add_wall_box(Vector3(22.0, 2.8, -8.0), Vector3(23.0, 5.6, 2.2), wall_m, true)

	# Camp 4 Graveyard (Z = -8..-48, half-w 32m)
	_add_wall_box(Vector3(-33.0, 3.0, -28.0), Vector3(2.2, 6.0, 42.0), wall_m, true)
	_add_wall_box(Vector3(33.0, 3.0, -28.0), Vector3(2.2, 6.0, 42.0), wall_m, true)
	# Shoulder Camp 4 -> Camp 5
	_add_wall_box(Vector3(-32.0, 3.0, -48.0), Vector3(4.0, 6.0, 2.2), wall_m)
	_add_wall_box(Vector3(32.0, 3.0, -48.0), Vector3(4.0, 6.0, 2.2), wall_m)

	# Camp 5 Garrison (Z = -48..-88, half-w 30m)
	_add_wall_box(Vector3(-31.0, 3.1, -68.0), Vector3(2.2, 6.2, 42.0), wall_m, true)
	_add_wall_box(Vector3(31.0, 3.1, -68.0), Vector3(2.2, 6.2, 42.0), wall_m, true)
	# Shoulder Camp 5 -> Camp 6
	_add_wall_box(Vector3(-29.0, 3.2, -88.0), Vector3(6.0, 6.4, 2.2), wall_m)
	_add_wall_box(Vector3(29.0, 3.2, -88.0), Vector3(6.0, 6.4, 2.2), wall_m)

	# Camp 6 Bastion (Z = -88..-128, half-w 26m)
	_add_wall_box(Vector3(-27.0, 3.3, -108.0), Vector3(2.2, 6.6, 42.0), wall_m, true)
	_add_wall_box(Vector3(27.0, 3.3, -108.0), Vector3(2.2, 6.6, 42.0), wall_m, true)

	# Boss Fog Gate House Wall at Z = -128 (leaves X = -3.5..+3.5 open for Archway)
	_add_wall_box(Vector3(-18.25, 3.8, -128.0), Vector3(29.5, 7.6, 2.4), wall_m, true)
	_add_wall_box(Vector3(18.25, 3.8, -128.0), Vector3(29.5, 7.6, 2.4), wall_m, true)

	# Boss Cathedral (Z = -128..-180, half-w 32m)
	_add_wall_box(Vector3(-33.0, 4.2, -154.0), Vector3(2.4, 8.4, 54.0), wall_m, true)
	_add_wall_box(Vector3(33.0, 4.2, -154.0), Vector3(2.4, 8.4, 54.0), wall_m, true)
	_add_wall_box(Vector3(0.0, 7.0, -180.5), Vector3(68.0, 14.0, 2.4), wall_m) # North sealed wall behind facade

	# Start Zone (Z = +106..+86)
	for z_l in [101.0, 88.0]:
		for sx in [-6.0, 6.0]:
			_place_candelabra(Vector3(sx, 0.0, z_l))
	_place_arch(Vector3(0.0, 0.0, 92.0), 0.0)
	_place_banner(Vector3(-12.0, 5.2, 104.8), 0.0)
	_place_banner(Vector3(12.0, 5.2, 104.8), 0.0)
	_place_wayfinder_lantern(Vector3(-4.5, 0.0, 84.5))
	_place_wayfinder_lantern(Vector3(4.5, 0.0, 84.5))

	# Divinity Statue resting in safe lit west alcove
	var st := StaticBody3D.new()
	st.position = Vector3(-11.5, 0.0, 96.0)
	st.collision_layer = 1
	st.add_to_group("divinity_statue")
	var scs := CollisionShape3D.new()
	var sbx := BoxShape3D.new()
	sbx.size = Vector3(2.2, 3.2, 2.2)
	scs.shape = sbx
	scs.position = Vector3(0.0, 1.6, 0.0)
	st.add_child(scs)
	var smi := MeshInstance3D.new()
	smi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/divinity_statue.glb")
	smi.material_override = mats["bronze_ornate"]
	st.add_child(smi)
	nav_region.add_child(st)
	var st_light := OmniLight3D.new()
	st_light.position = Vector3(-11.5, 3.8, 94.6)
	st_light.light_color = Color("#FFD684")
	st_light.light_energy = 2.6
	st_light.omni_range = 10.5
	add_child(st_light)

	_place_label(Vector3(0.0, 5.2, 91.2), "DROGA POPIELNEJ KATEDRY", Color("#E4CA92"))

func _build_skyline_spires() -> void:
	# Distant visual-only gothic spires & ruined keeps outside perimeter walls for dark-fantasy depth
	var spire_specs: Array = [
		[Vector3(-48.0, 0.0, 70.0), 10.0, 28.0],
		[Vector3(50.0, 0.0, 68.0), 11.5, 32.0],
		[Vector3(-56.0, 0.0, 10.0), 12.0, 36.0],
		[Vector3(54.0, 0.0, 12.0), 11.0, 30.0],
		[Vector3(-52.0, 0.0, -25.0), 13.0, 40.0],
		[Vector3(56.0, 0.0, -28.0), 12.0, 34.0],
		[Vector3(-49.0, 0.0, -75.0), 11.0, 38.0],
		[Vector3(51.0, 0.0, -72.0), 13.5, 42.0],
		[Vector3(-46.0, 0.0, -135.0), 12.0, 44.0],
		[Vector3(46.0, 0.0, -135.0), 12.0, 44.0],
		[Vector3(-44.0, 0.0, -172.0), 14.0, 46.0],
		[Vector3(44.0, 0.0, -172.0), 14.0, 46.0],
	]
	for spec in spire_specs:
		var base_pos: Vector3 = spec[0]
		var w: float = float(spec[1])
		var h: float = float(spec[2])
		var tower := Node3D.new()
		tower.position = base_pos
		add_child(tower)

		var body := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(w, h, w)
		body.mesh = bbm
		body.position = Vector3(0.0, h * 0.5 - 4.0, 0.0)
		body.material_override = mats["crypt_stone"]
		tower.add_child(body)

		var roof := MeshInstance3D.new()
		var rcm := CylinderMesh.new()
		rcm.top_radius = 0.25
		rcm.bottom_radius = w * 0.72
		rcm.height = h * 0.36
		rcm.radial_segments = 4
		roof.mesh = rcm
		roof.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		roof.position = Vector3(0.0, h - 4.0 + h * 0.18, 0.0)
		roof.material_override = mats["gothic_stone"]
		tower.add_child(roof)

		# Faint glowing lancet window facing inward
		var win := MeshInstance3D.new()
		var wqm := QuadMesh.new()
		wqm.size = Vector2(1.4, 4.6)
		win.mesh = wqm
		win.material_override = mats["amber_glow"]
		var in_dir: float = 1.0 if base_pos.x < 0.0 else -1.0
		win.position = Vector3(in_dir * (w * 0.5 + 0.06), h * 0.62 - 4.0, 0.0)
		win.rotation_degrees = Vector3(0.0, 90.0 if in_dir > 0.0 else -90.0, 0.0)
		tower.add_child(win)

func _build_camp_1_outpost() -> void:
	# Obozowisko I — Posterunek Zwiadowców (Z = +86..+56, center (0,0,70))
	camp_defs.append({"id": 1, "name": "Posterunek Zwiadowców", "center": Vector3(0.0, 0.0, 70.0), "half_extents": Vector2(24.0, 15.0)})
	_place_campfire_rich(Vector3(0.0, 0.0, 70.0), false)
	for pp in [Vector3(-16.0, 0.0, 80.0), Vector3(16.0, 0.0, 80.0), Vector3(-16.0, 0.0, 62.0), Vector3(16.0, 0.0, 62.0)]:
		_place_column_and_brazier(pp)
	_place_camp_tent(Vector3(-18.0, 0.0, 72.0), 75.0, false)
	_place_camp_tent(Vector3(18.0, 0.0, 72.0), -75.0, false)
	_place_barricade(Vector3(-8.5, 0.0, 74.0), 18.0, 4.0)
	_place_barricade(Vector3(8.5, 0.0, 74.0), -18.0, 4.0)
	_place_crate_cluster(Vector3(-14.0, 0.0, 66.0), 16.0)
	_place_crate_cluster(Vector3(14.0, 0.0, 66.0), -22.0)
	_place_rubble(Vector3(-19.0, 0.0, 60.0), 1.45)
	_place_rubble(Vector3(19.0, 0.0, 60.0), 1.45)
	for upos in [Vector3(-7.5, 0.0, 64.0), Vector3(7.5, 0.0, 64.0), Vector3(-11.0, 0.0, 78.0), Vector3(11.0, 0.0, 78.0)]:
		_place_urn(upos)
	_place_label(Vector3(0.0, 5.4, 82.0), "OBOZOWISKO I — POSTERUNEK ZWIADOWCÓW", Color("#DFC082"))

func _build_camp_2_ruins() -> void:
	# Obozowisko II — Ruiny Strażnicy (Z = +56..+22, center (0,0,39))
	camp_defs.append({"id": 2, "name": "Ruiny Strażnicy", "center": Vector3(0.0, 0.0, 39.0), "half_extents": Vector2(28.0, 17.0)})
	_place_arch(Vector3(0.0, 0.0, 56.0), 0.0)
	_place_wayfinder_lantern(Vector3(-4.6, 0.0, 54.0))
	_place_wayfinder_lantern(Vector3(4.6, 0.0, 54.0))
	_place_campfire_rich(Vector3(0.0, 0.0, 39.0), false)
	_place_stone_low_wall(Vector3(-11.0, 0.0, 44.0), 15.0, 5.5)
	_place_stone_low_wall(Vector3(11.0, 0.0, 34.0), -15.0, 5.5)
	for pp in [Vector3(-19.0, 0.0, 48.0), Vector3(19.0, 0.0, 48.0), Vector3(-19.0, 0.0, 30.0), Vector3(19.0, 0.0, 30.0)]:
		_place_column_and_brazier(pp)
	_place_camp_tent(Vector3(-22.0, 0.0, 39.0), 90.0, true)
	_place_camp_tent(Vector3(22.0, 0.0, 39.0), -90.0, true)
	_place_crate_cluster(Vector3(-14.0, 0.0, 27.0), 28.0)
	_place_crate_cluster(Vector3(14.0, 0.0, 49.0), -18.0)
	for rp in [Vector3(-23.0, 0.0, 26.0), Vector3(23.0, 0.0, 26.0), Vector3(-23.0, 0.0, 51.0), Vector3(23.0, 0.0, 51.0)]:
		_place_rubble(rp, 1.55)
	for upos in [Vector3(-8.5, 0.0, 49.0), Vector3(8.5, 0.0, 49.0), Vector3(-8.5, 0.0, 29.0), Vector3(8.5, 0.0, 29.0)]:
		_place_urn(upos)
	_place_label(Vector3(0.0, 5.6, 52.0), "OBOZOWISKO II — RUINY STRAŻNICY", Color("#D8B87C"))

func _build_camp_3_bridge() -> void:
	# Obozowisko III — Blokada Mostu Popiołów (Z = +22..-8, center (0,0,7))
	camp_defs.append({"id": 3, "name": "Blokada Mostu Popiołów", "center": Vector3(0.0, 0.0, 7.0), "half_extents": Vector2(10.5, 15.0)})
	_place_arch(Vector3(0.0, 0.0, 21.0), 0.0)
	_place_arch(Vector3(0.0, 0.0, -7.0), 0.0)
	for bz in [15.0, 7.0, -1.0]:
		for sx in [-8.6, 8.6]:
			_place_column_and_brazier(Vector3(sx, 0.0, bz))
	_place_barricade(Vector3(-4.6, 0.0, 8.5), 12.0, 3.6)
	_place_barricade(Vector3(4.6, 0.0, 4.5), -12.0, 3.6)
	for cp in [Vector3(-6.6, 0.0, 11.0), Vector3(6.6, 0.0, 11.0), Vector3(-6.6, 0.0, 2.0), Vector3(6.6, 0.0, 2.0)]:
		_place_candelabra(cp)
	for upos in [Vector3(-6.8, 0.0, 17.0), Vector3(6.8, 0.0, 17.0), Vector3(-6.8, 0.0, -3.0), Vector3(6.8, 0.0, -3.0)]:
		_place_urn(upos)
	_place_label(Vector3(0.0, 5.8, 19.0), "OBOZOWISKO III — BLOKADA MOSTU POPIOŁÓW", Color("#B8C8DC"))

func _build_camp_4_graveyard() -> void:
	# Obozowisko IV — Cmentarzysko Kultu (Z = -8..-48, center (0,0,-28))
	camp_defs.append({"id": 4, "name": "Cmentarzysko Kultu", "center": Vector3(0.0, 0.0, -28.0), "half_extents": Vector2(32.0, 20.0)})
	var mos := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(16.0, 16.0)
	mos.mesh = mq
	mos.material_override = mats["cathedral_mosaic"]
	mos.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mos.position = Vector3(0.0, 0.02, -28.0)
	add_child(mos)

	_place_campfire_rich(Vector3(-11.0, 0.0, -28.0), true)
	_place_campfire_rich(Vector3(11.0, 0.0, -28.0), true)
	for sp in [Vector3(-19.0, 0.0, -18.0), Vector3(19.0, 0.0, -18.0), Vector3(-19.0, 0.0, -38.0), Vector3(19.0, 0.0, -38.0)]:
		_place_sarcophagus(sp, 0.0)
	for op in [Vector3(-12.0, 0.0, -16.0), Vector3(12.0, 0.0, -16.0), Vector3(-12.0, 0.0, -40.0), Vector3(12.0, 0.0, -40.0)]:
		_place_tomb_obelisk(op)
	for pp in [Vector3(-24.0, 0.0, -14.0), Vector3(24.0, 0.0, -14.0), Vector3(-24.0, 0.0, -42.0), Vector3(24.0, 0.0, -42.0)]:
		_place_column_and_brazier(pp)
	_place_stone_low_wall(Vector3(-6.0, 0.0, -20.0), 25.0, 4.0)
	_place_stone_low_wall(Vector3(6.0, 0.0, -36.0), 25.0, 4.0)
	for bz in [-22.0, -34.0]:
		for sx in [-30.5, 30.5]:
			_place_banner(Vector3(sx, 8.8, bz), 90.0 if sx < 0.0 else -90.0)
	for upos in [Vector3(-16.0, 0.0, -28.0), Vector3(16.0, 0.0, -28.0), Vector3(-9.0, 0.0, -44.0), Vector3(9.0, 0.0, -44.0)]:
		_place_urn(upos)
	_place_label(Vector3(0.0, 5.8, -11.5), "OBOZOWISKO IV — CMENTARZYSKO KULTU", Color("#8AC8FF"))

func _build_camp_5_garrison() -> void:
	# Obozowisko V — Garnizon Maszyn (Z = -48..-88, center (0,0,-68))
	camp_defs.append({"id": 5, "name": "Garnizon Maszyn", "center": Vector3(0.0, 0.0, -68.0), "half_extents": Vector2(30.0, 20.0)})
	_place_arch(Vector3(0.0, 0.0, -48.0), 0.0)
	_place_wayfinder_lantern(Vector3(-4.8, 0.0, -50.0))
	_place_wayfinder_lantern(Vector3(4.8, 0.0, -50.0))
	_place_campfire_rich(Vector3(-9.0, 0.0, -68.0), false)
	_place_campfire_rich(Vector3(9.0, 0.0, -68.0), false)
	_place_stone_low_wall(Vector3(-13.0, 0.0, -60.0), 0.0, 5.8)
	_place_stone_low_wall(Vector3(13.0, 0.0, -76.0), 0.0, 5.8)
	_place_camp_tent(Vector3(-23.0, 0.0, -68.0), 90.0, false)
	_place_camp_tent(Vector3(23.0, 0.0, -68.0), -90.0, false)
	_place_barricade(Vector3(0.0, 0.0, -55.0), 0.0, 4.2)
	_place_barricade(Vector3(-8.0, 0.0, -79.0), -15.0, 4.0)
	_place_barricade(Vector3(8.0, 0.0, -79.0), 15.0, 4.0)
	for cp in [Vector3(-18.0, 0.0, -56.0), Vector3(18.0, 0.0, -56.0), Vector3(-18.0, 0.0, -80.0), Vector3(18.0, 0.0, -80.0)]:
		_place_crate_cluster(cp, randf_range(-25.0, 25.0))
	_place_weapon_rack(Vector3(-22.0, 0.0, -58.0), 90.0)
	_place_weapon_rack(Vector3(22.0, 0.0, -78.0), -90.0)
	for pp in [Vector3(-21.0, 0.0, -52.0), Vector3(21.0, 0.0, -52.0), Vector3(-21.0, 0.0, -84.0), Vector3(21.0, 0.0, -84.0)]:
		_place_column_and_brazier(pp)
	for upos in [Vector3(-11.0, 0.0, -53.0), Vector3(11.0, 0.0, -53.0), Vector3(-11.0, 0.0, -83.0), Vector3(11.0, 0.0, -83.0)]:
		_place_urn(upos)
	_place_label(Vector3(0.0, 5.8, -51.5), "OBOZOWISKO V — GARNIZON MASZYN", Color("#E4A86A"))

func _build_camp_6_bastion() -> void:
	# Obozowisko VI — Bastion Przedtronowy (Z = -88..-128, center (0,0,-108))
	camp_defs.append({"id": 6, "name": "Bastion Przedtronowy", "center": Vector3(0.0, 0.0, -108.0), "half_extents": Vector2(26.0, 20.0)})
	_place_arch(Vector3(0.0, 0.0, -88.0), 0.0)
	_place_wayfinder_lantern(Vector3(-4.8, 0.0, -90.5))
	_place_wayfinder_lantern(Vector3(4.8, 0.0, -90.5))
	for cz in [-96.0, -108.0, -120.0]:
		for sx in [-15.0, 15.0]:
			_place_column_and_brazier(Vector3(sx, 0.0, cz))
			_place_banner(Vector3(sx * 0.94, 8.8, cz), 90.0 if sx < 0.0 else -90.0)
	_place_campfire_rich(Vector3(0.0, 0.0, -108.0), false)
	_place_barricade(Vector3(-8.5, 0.0, -100.0), 22.0, 4.0)
	_place_barricade(Vector3(8.5, 0.0, -100.0), -22.0, 4.0)
	_place_barricade(Vector3(-8.5, 0.0, -116.0), -22.0, 4.0)
	_place_barricade(Vector3(8.5, 0.0, -116.0), 22.0, 4.0)
	for cp in [Vector3(-19.0, 0.0, -102.0), Vector3(19.0, 0.0, -102.0), Vector3(-19.0, 0.0, -114.0), Vector3(19.0, 0.0, -114.0)]:
		_place_crate_cluster(cp, 14.0 if cp.x < 0.0 else -14.0)
	for rp in [Vector3(-21.0, 0.0, -94.0), Vector3(21.0, 0.0, -94.0), Vector3(-21.0, 0.0, -122.0), Vector3(21.0, 0.0, -122.0)]:
		_place_rubble(rp, 1.65)
	for upos in [Vector3(-11.0, 0.0, -94.0), Vector3(11.0, 0.0, -94.0), Vector3(-11.0, 0.0, -122.0), Vector3(11.0, 0.0, -122.0)]:
		_place_urn(upos)
	_place_label(Vector3(0.0, 6.0, -92.0), "OBOZOWISKO VI — BASTION PRZEDTRONOWY", Color("#E4886A"))

func _build_boss_fog_gate() -> void:
	# Dark Souls 3 Shimmering Fog Gate at Z = -128 separating Camps from Boss Cathedral
	fog_gate_node = Node3D.new()
	fog_gate_node.position = Vector3(0.0, 0.0, fog_gate_z)
	_place_arch(Vector3(0.0, 0.0, fog_gate_z), 0.0)

	var fog_q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(5.2, 5.8)
	fog_q.mesh = qm
	fog_q.position = Vector3(0.0, 2.9, 0.0)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.68, 0.74, 0.84, 0.44)
	fm.emission_enabled = true
	fm.emission = Color("#889EC4")
	fm.emission_energy_multiplier = 1.35
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fog_q.material_override = fm
	fog_gate_node.add_child(fog_q)
	_place_label(Vector3(0.0, 6.6, fog_gate_z + 0.8), "MGLISTA BRAMA BOSSA", Color("#C8D6EE"))
	add_child(fog_gate_node)

	# Glowing runic threshold strip across the Fog Gate doorway
	var thresh := MeshInstance3D.new()
	var tqm := BoxMesh.new()
	tqm.size = Vector3(6.4, 0.04, 1.2)
	thresh.mesh = tqm
	thresh.position = Vector3(0.0, 0.025, fog_gate_z)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("#8CA6CC")
	tm.emission_enabled = true
	tm.emission = Color("#E8B464")
	tm.emission_energy_multiplier = 1.4
	thresh.material_override = tm
	add_child(thresh)

func set_fog_gate_open(open: bool) -> void:
	fog_gate_open = open
	if fog_gate_node != null:
		fog_gate_node.visible = not open

func _build_boss_cathedral() -> void:
	# Monumental Boss Arena Cathedral (Z = -128..-180, center -154)
	var cz: float = -154.0
	var fac := MeshInstance3D.new()
	fac.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_facade.glb")
	fac.material_override = mats["gothic_stone"]
	fac.position = Vector3(0.0, 0.0, -178.5)
	add_child(fac)

	var rose := MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(9.2, 9.2)
	rose.mesh = rq
	rose.material_override = mats["stained_glass"]
	rose.position = Vector3(0.0, 12.2, -177.5)
	add_child(rose)

	# Dramatic Rose Window God-Ray SpotLight3D shining down toward the Boss Arena
	var god_ray := SpotLight3D.new()
	god_ray.position = Vector3(0.0, 12.2, -176.2)
	god_ray.rotation_degrees = Vector3(-26.8, 180.0, 0.0)
	god_ray.light_color = Color("#F09A6E")
	god_ray.light_energy = 12.0
	god_ray.spot_range = 42.0
	god_ray.spot_angle = 36.0
	god_ray.light_volumetric_fog_energy = 3.8
	god_ray.shadow_enabled = true
	add_child(god_ray)

	var mos := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(22.0, 22.0)
	mos.mesh = mq
	mos.material_override = mats["cathedral_mosaic"]
	mos.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mos.position = Vector3(0.0, 0.02, cz)
	add_child(mos)

	for pp in [Vector3(-22.0, 0.0, -140.0), Vector3(22.0, 0.0, -140.0), Vector3(-22.0, 0.0, -156.0), Vector3(22.0, 0.0, -156.0), Vector3(-22.0, 0.0, -170.0), Vector3(22.0, 0.0, -170.0)]:
		_place_column_and_brazier(pp)
	for cp in [Vector3(-13.0, 0.0, -142.0), Vector3(13.0, 0.0, -142.0), Vector3(-13.0, 0.0, -166.0), Vector3(13.0, 0.0, -166.0)]:
		_place_candelabra(cp)
	for upos in [Vector3(-18.0, 0.0, -148.0), Vector3(18.0, 0.0, -148.0), Vector3(-18.0, 0.0, -162.0), Vector3(18.0, 0.0, -162.0)]:
		_place_urn(upos)

func _build_mist_planes() -> void:
	var mist_mat := ShaderMaterial.new()
	mist_mat.shader = load("res://assets/shaders/fog_low_mist.gdshader")
	mist_mat.set_shader_parameter("fog_color", Color(0.18, 0.22, 0.34, 1.0))
	mist_mat.set_shader_parameter("density_scale", 0.072)
	var specs: Array = [
		[92.0, 48.0], [68.0, 52.0], [38.0, 58.0], [7.0, 48.0],
		[-28.0, 66.0], [-68.0, 62.0], [-108.0, 54.0], [-154.0, 66.0],
	]
	for sp in specs:
		var fv := FogVolume.new()
		fv.size = Vector3(float(sp[1]), 2.8, 34.0)
		fv.position = Vector3(0.0, 1.3, float(sp[0]))
		fv.material = mist_mat
		add_child(fv)

func _place_campfire_rich(pos: Vector3, is_soul_fire: bool = false) -> void:
	var cf := StaticBody3D.new()
	cf.position = pos
	cf.collision_layer = 1
	nav_region.add_child(cf)

	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.2
	cy.height = 0.45
	cs.shape = cy
	cs.position = Vector3(0.0, 0.225, 0.0)
	cf.add_child(cs)

	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.15
	cm.bottom_radius = 1.4
	cm.height = 0.30
	cm.radial_segments = 12
	base.mesh = cm
	base.position = Vector3(0.0, 0.15, 0.0)
	base.material_override = mats["crypt_stone"] if is_soul_fire else mats["gothic_stone"]
	cf.add_child(base)

	var bed := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.85
	bm.bottom_radius = 0.92
	bm.height = 0.16
	bed.mesh = bm
	bed.position = Vector3(0.0, 0.28, 0.0)
	bed.material_override = mats["soul_ember_bed"] if is_soul_fire else mats["ember_bed"]
	cf.add_child(bed)

	# Crossed charred timber logs
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.10
	log_mesh.bottom_radius = 0.12
	log_mesh.height = 1.55
	for ry in [20.0, 80.0, 140.0]:
		var lg := MeshInstance3D.new()
		lg.mesh = log_mesh
		lg.material_override = mats["weathered_wood"]
		lg.position = Vector3(0.0, 0.42, 0.0)
		lg.rotation_degrees = Vector3(68.0, ry, 0.0)
		cf.add_child(lg)

	# 3 intersecting flame quads
	var fq := QuadMesh.new()
	fq.size = Vector2(1.25, 1.75)
	var fl_mat: Material = mats["soul_fire"] if is_soul_fire else mats["fire_brazier"]
	for ry in [0.0, 60.0, 120.0]:
		var fl := MeshInstance3D.new()
		fl.mesh = fq
		fl.material_override = fl_mat
		fl.position = Vector3(0.0, 1.05, 0.0)
		fl.rotation_degrees = Vector3(0.0, ry, 0.0)
		cf.add_child(fl)

	var ol := OmniLight3D.new()
	ol.position = pos + Vector3(0.0, 2.0, 0.0)
	ol.light_color = Color("#58B4FF") if is_soul_fire else Color("#FF8A2C")
	ol.light_energy = 4.4
	ol.omni_range = 17.5
	add_child(ol)
	_register_brazier(ol, 4.4)

	if DisplayServer.get_name() != "headless":
		var gp := GPUParticles3D.new()
		gp.position = pos + Vector3(0.0, 0.85, 0.0)
		gp.amount = 14
		gp.lifetime = 1.4
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 24.0
		pm.initial_velocity_min = 0.9
		pm.initial_velocity_max = 2.0
		pm.gravity = Vector3(0.0, 0.45, 0.0)
		pm.scale_min = 0.05
		pm.scale_max = 0.11
		pm.color = Color("#7EC8FF") if is_soul_fire else Color("#FFAA38")
		gp.process_material = pm
		var sm := BoxMesh.new()
		sm.size = Vector3(0.08, 0.08, 0.08)
		var em_mat := StandardMaterial3D.new()
		em_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em_mat.albedo_color = Color("#9AD8FF") if is_soul_fire else Color("#FFC658")
		sm.material = em_mat
		gp.draw_pass_1 = sm
		add_child(gp)

func _place_barricade(pos: Vector3, rot_y: float, width: float = 4.0) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(width, 1.5, 0.9)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.75, 0.0)
	sb.add_child(cs)

	# Horizontal timber planks
	for py in [0.35, 0.78, 1.20]:
		var plank := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(width, 0.28, 0.24)
		plank.mesh = pm
		plank.position = Vector3(0.0, py, 0.0)
		plank.material_override = mats["weathered_wood"]
		sb.add_child(plank)

	# Vertical iron binding straps
	for sx in [-width * 0.34, 0.0, width * 0.34]:
		var strap := MeshInstance3D.new()
		var stm := BoxMesh.new()
		stm.size = Vector3(0.14, 1.48, 0.32)
		strap.mesh = stm
		strap.position = Vector3(sx, 0.74, 0.0)
		strap.material_override = mats["wrought_iron"]
		sb.add_child(strap)

	# 4 angled sharpened stakes facing south (+Z)
	var stake_mesh := CylinderMesh.new()
	stake_mesh.top_radius = 0.02
	stake_mesh.bottom_radius = 0.09
	stake_mesh.height = 1.65
	for i in range(4):
		var sx: float = -width * 0.38 + (width * 0.76) * (float(i) / 3.0)
		var st := MeshInstance3D.new()
		st.mesh = stake_mesh
		st.position = Vector3(sx, 0.72, 0.34)
		st.rotation_degrees = Vector3(36.0, 0.0, 0.0)
		st.material_override = mats["weathered_wood"]
		sb.add_child(st)

func _place_camp_tent(pos: Vector3, rot_y: float, alt_cloth: bool = false) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(3.6, 2.6, 4.2)
	cs.shape = bx
	cs.position = Vector3(0.0, 1.3, 0.0)
	sb.add_child(cs)

	var cloth_mat: Material = mats["camp_cloth_alt"] if alt_cloth else mats["camp_cloth"]
	var post_m := CylinderMesh.new()
	post_m.top_radius = 0.09
	post_m.bottom_radius = 0.11
	post_m.height = 2.6
	for px in [-1.65, 1.65]:
		for pz in [-1.95, 1.95]:
			var p := MeshInstance3D.new()
			p.mesh = post_m
			p.position = Vector3(px, 1.3, pz)
			p.material_override = mats["weathered_wood"]
			sb.add_child(p)

	var ridge := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.18, 0.18, 4.4)
	ridge.mesh = rm
	ridge.position = Vector3(0.0, 3.35, 0.0)
	ridge.material_override = mats["weathered_wood"]
	sb.add_child(ridge)

	# Pitched A-frame canvas panels
	for side in [-1.0, 1.0]:
		var roof := MeshInstance3D.new()
		var rqm := BoxMesh.new()
		rqm.size = Vector3(2.55, 0.09, 4.5)
		roof.mesh = rqm
		roof.position = Vector3(side * 1.05, 2.72, 0.0)
		roof.rotation_degrees = Vector3(0.0, 0.0, -side * 34.0)
		roof.material_override = cloth_mat
		sb.add_child(roof)

	# Interior supply crates
	for cr_pos in [Vector3(-0.7, 0.42, -0.8), Vector3(0.65, 0.36, -0.5)]:
		var cr := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.85, 0.85, 0.85)
		cr.mesh = cm
		cr.position = cr_pos
		cr.material_override = mats["weathered_wood"]
		sb.add_child(cr)

func _place_crate_cluster(pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.2, 1.4, 2.0)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.7, 0.0)
	sb.add_child(cs)

	var c1 := MeshInstance3D.new()
	var b1 := BoxMesh.new(); b1.size = Vector3(0.95, 0.9, 0.95)
	c1.mesh = b1; c1.position = Vector3(-0.45, 0.45, -0.35); c1.material_override = mats["weathered_wood"]
	sb.add_child(c1)

	var c2 := MeshInstance3D.new()
	var b2 := BoxMesh.new(); b2.size = Vector3(0.8, 0.75, 0.8)
	c2.mesh = b2; c2.position = Vector3(0.48, 0.375, -0.2); c2.rotation_degrees = Vector3(0.0, 18.0, 0.0); c2.material_override = mats["weathered_wood"]
	sb.add_child(c2)

	var c3 := MeshInstance3D.new()
	var b3 := BoxMesh.new(); b3.size = Vector3(0.68, 0.62, 0.68)
	c3.mesh = b3; c3.position = Vector3(-0.40, 1.21, -0.30); c3.rotation_degrees = Vector3(0.0, -24.0, 0.0); c3.material_override = mats["weathered_wood"]
	sb.add_child(c3)

	var barrel := MeshInstance3D.new()
	var brm := CylinderMesh.new(); brm.top_radius = 0.34; brm.bottom_radius = 0.36; brm.height = 0.92; brm.radial_segments = 10
	barrel.mesh = brm; barrel.position = Vector3(0.32, 0.46, 0.56); barrel.material_override = mats["weathered_wood"]
	sb.add_child(barrel)

	var hoop := MeshInstance3D.new()
	var hm := CylinderMesh.new(); hm.top_radius = 0.36; hm.bottom_radius = 0.36; hm.height = 0.08; hm.radial_segments = 10
	hoop.mesh = hm; hoop.position = Vector3(0.32, 0.72, 0.56); hoop.material_override = mats["wrought_iron"]
	sb.add_child(hoop)

func _place_stone_low_wall(pos: Vector3, rot_y: float, length: float = 5.0) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(length, 1.5, 1.0)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.75, 0.0)
	sb.add_child(cs)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length, 1.25, 0.95)
	body.mesh = bm
	body.position = Vector3(0.0, 0.625, 0.0)
	body.material_override = mats["gothic_stone"]
	sb.add_child(body)

	# Stepped broken top merlons
	for i in range(3):
		var m := MeshInstance3D.new()
		var mb := BoxMesh.new()
		var mh: float = 0.48 if i == 1 else 0.32
		mb.size = Vector3(length * 0.24, mh, 1.02)
		m.mesh = mb
		m.position = Vector3((float(i) - 1.0) * (length * 0.32), 1.25 + mh * 0.5, 0.0)
		m.material_override = mats["crypt_stone"]
		sb.add_child(m)

func _place_sarcophagus(pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.8, 1.35, 3.4)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.675, 0.0)
	sb.add_child(cs)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.7, 0.95, 3.25)
	base.mesh = bm; base.position = Vector3(0.0, 0.475, 0.0); base.material_override = mats["crypt_stone"]
	sb.add_child(base)

	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new(); lm.size = Vector3(1.85, 0.32, 3.45)
	lid.mesh = lm; lid.position = Vector3(0.0, 1.10, 0.0); lid.material_override = mats["gothic_stone"]
	sb.add_child(lid)

	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new(); tm.size = Vector3(0.26, 0.14, 2.7)
	trim.mesh = tm; trim.position = Vector3(0.0, 1.32, 0.0); trim.material_override = mats["bronze_ornate"]
	sb.add_child(trim)

func _place_tomb_obelisk(pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.3, 4.2, 1.3)
	cs.shape = bx
	cs.position = Vector3(0.0, 2.1, 0.0)
	sb.add_child(cs)

	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(1.35, 0.65, 1.35)
	plinth.mesh = pm; plinth.position = Vector3(0.0, 0.325, 0.0); plinth.material_override = mats["crypt_stone"]
	sb.add_child(plinth)

	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new(); sm.top_radius = 0.28; sm.bottom_radius = 0.52; sm.height = 3.0; sm.radial_segments = 4
	shaft.mesh = sm; shaft.position = Vector3(0.0, 2.15, 0.0); shaft.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	shaft.material_override = mats["crypt_stone"]
	sb.add_child(shaft)

	var finial := MeshInstance3D.new()
	var fm := SphereMesh.new(); fm.radius = 0.22; fm.height = 0.44
	finial.mesh = fm; finial.position = Vector3(0.0, 3.85, 0.0); finial.material_override = mats["bronze_ornate"]
	sb.add_child(finial)

func _place_weapon_rack(pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)

	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.6, 1.8, 0.9)
	cs.shape = bx
	cs.position = Vector3(0.0, 0.9, 0.0)
	sb.add_child(cs)

	for sx in [-1.1, 1.1]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new(); lm.size = Vector3(0.16, 1.65, 0.16)
		leg.mesh = lm; leg.position = Vector3(sx, 0.825, 0.0); leg.material_override = mats["weathered_wood"]
		sb.add_child(leg)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(2.45, 0.14, 0.16)
	bar.mesh = bm; bar.position = Vector3(0.0, 1.15, 0.0); bar.material_override = mats["weathered_wood"]
	sb.add_child(bar)

	var spear_m := CylinderMesh.new(); spear_m.top_radius = 0.025; spear_m.bottom_radius = 0.03; spear_m.height = 2.0
	for sx in [-0.72, -0.24, 0.24, 0.72]:
		var sp := MeshInstance3D.new()
		sp.mesh = spear_m; sp.position = Vector3(sx, 1.0, 0.14); sp.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
		sp.material_override = mats["wrought_iron"]
		sb.add_child(sp)

func _place_wayfinder_lantern(pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)

	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.07; pm.bottom_radius = 0.11; pm.height = 3.6; pm.radial_segments = 8
	post.mesh = pm; post.position = Vector3(0.0, 1.8, 0.0); post.material_override = mats["wrought_iron"]
	n.add_child(post)

	var box := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.38, 0.50, 0.38)
	box.mesh = bm; box.position = Vector3(0.0, 3.65, 0.0); box.material_override = mats["amber_glow"]
	n.add_child(box)

	var ol := OmniLight3D.new()
	ol.position = Vector3(0.0, 3.65, 0.0)
	ol.light_color = Color("#FFBA56")
	ol.light_energy = 1.9
	ol.omni_range = 9.0
	n.add_child(ol)

func _place_column_and_brazier(pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.collision_layer = 1
	nav_region.add_child(sb)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_pillar.glb")
	mi.material_override = mats["gothic_stone"]
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.85
	cy.height = 8.0
	cs.shape = cy
	cs.position = Vector3(0.0, 4.0, 0.0)
	sb.add_child(cs)
	var fq := QuadMesh.new()
	fq.size = Vector2(0.75, 1.15)
	for ry in [0.0, 60.0]:
		var fl := MeshInstance3D.new()
		fl.mesh = fq
		fl.material_override = mats["fire_brazier"]
		fl.position = Vector3(0.0, 3.25, 1.05)
		fl.rotation_degrees = Vector3(0.0, ry, 0.0)
		sb.add_child(fl)
	var bl := OmniLight3D.new()
	bl.position = pos + Vector3(0.0, 3.6, 1.2)
	bl.light_color = Color("#F08832")
	bl.light_energy = 2.6
	bl.omni_range = 13.0
	add_child(bl)
	_register_brazier(bl, 2.6)

func _place_arch(pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	sb.collision_layer = 1
	nav_region.add_child(sb)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_arch.glb")
	mi.material_override = mats["gothic_stone"]
	sb.add_child(mi)
	for side in [-2.9, 2.9]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.1, 6.2, 1.2)
		cs.shape = bx
		cs.position = Vector3(side, 3.1, 0.0)
		sb.add_child(cs)

func _place_candelabra(pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/iron_candelabra.glb")
	mi.material_override = mats["wrought_iron"]
	n.add_child(mi)
	var fq := QuadMesh.new()
	fq.size = Vector2(0.26, 0.42)
	for cx in [-0.36, 0.0, 0.36]:
		var cy: float = 2.48 if cx == 0.0 else 2.28
		var fl := MeshInstance3D.new()
		fl.mesh = fq
		fl.material_override = mats["fire_brazier"]
		fl.position = Vector3(cx, cy + 0.20, 0.0)
		n.add_child(fl)
	var cl := OmniLight3D.new()
	cl.position = Vector3(0.0, 2.5, 0.0)
	cl.light_color = Color("#FFAA42")
	cl.light_energy = 1.6
	cl.omni_range = 8.0
	n.add_child(cl)

func _place_banner(pos: Vector3, rot_y: float) -> void:
	var ban := MeshInstance3D.new()
	ban.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/cathedral_banner.glb")
	ban.material_override = mats["banner_cloth"]
	ban.position = pos
	ban.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	add_child(ban)

func _place_rubble(pos: Vector3, sc: float) -> void:
	var rub := MeshInstance3D.new()
	rub.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/stone_rubble.glb")
	rub.material_override = mats["gothic_stone"]
	rub.position = pos
	rub.scale = Vector3(sc, sc, sc)
	add_child(rub)

func _place_urn(pos: Vector3) -> void:
	var urn := DestructibleProp3D.new()
	urn.setup(pos, mats["gothic_stone"], randf_range(0.95, 1.22))
	add_child(urn)

func _place_label(pos: Vector3, txt: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = txt
	l.position = pos
	l.font_size = 44
	l.modulate = col
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)

func register_ground_ripple(pos: Vector3) -> void:
	_ripples[_ripple_next] = Vector4(pos.x, pos.z, _t, 1.0)
	_ripple_next = (_ripple_next + 1) % _ripples.size()

func set_boss_phase_mood(phase: int, _kind: String = "") -> void:
	if world_env_node == null or world_env_node.environment == null:
		return
	var col := Color("#1B1720") if phase <= 1 else (Color("#2E1818") if phase == 2 else Color("#401014"))
	world_env_node.environment.volumetric_fog_albedo = col

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for i in range(_braziers.size()):
		var bl: OmniLight3D = _braziers[i]
		if is_instance_valid(bl):
			var base_e: float = _brazier_base_energy[i] if i < _brazier_base_energy.size() else 2.8
			bl.light_energy = base_e + sin(_t * 6.5 + float(i) * 1.9) * (base_e * 0.14) + cos(_t * 11.2 + float(i)) * (base_e * 0.07)

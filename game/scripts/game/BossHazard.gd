class_name BossHazard
extends Node3D

var hazard_type: String = "geyser" # "geyser" | "acid_pool" | "rift_eruption" | "boss_meteor"
var radius: float = 2.6
var delay: float = 0.90
var dmg: float = 26.0
var linger_dur: float = 0.0
var owner_boss: Node3D = null

var _outer_ring: MeshInstance3D
var _fill_disc: MeshInstance3D
var _meteor_mesh: MeshInstance3D
var _elapsed: float = 0.0
var _detonated: bool = false
var _linger_elapsed: float = 0.0
var _acid_tick: float = 0.0

func setup(h_type: String, pos: Vector3, rad: float, dly: float, damage: float, owner_n: Node3D = null) -> void:
	hazard_type = h_type
	position = Vector3(pos.x, 0.05, pos.z)
	radius = rad
	delay = maxf(0.25, dly)
	dmg = damage
	owner_boss = owner_n
	linger_dur = 2.8 if hazard_type == "acid_pool" else 0.0

	var col: Color = Color("#FF5A16")
	if hazard_type == "acid_pool": col = Color("#6CE632")
	elif hazard_type == "rift_eruption": col = Color("#74C0FF")
	elif hazard_type == "boss_meteor": col = Color("#FF2A14")

	_outer_ring = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.90; tm.outer_radius = 1.0; tm.rings = 28; tm.ring_segments = 8
	_outer_ring.mesh = tm; _outer_ring.scale = Vector3(radius, 0.16, radius)
	var omat := StandardMaterial3D.new()
	omat.albedo_color = col; omat.emission_enabled = true; omat.emission = col; omat.emission_energy_multiplier = 2.8
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_outer_ring.material_override = omat
	add_child(_outer_ring)

	_fill_disc = MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 1.0; cm.bottom_radius = 1.0; cm.height = 0.04; cm.radial_segments = 24
	_fill_disc.mesh = cm; _fill_disc.scale = Vector3(0.2, 1.0, 0.2)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(col.r, col.g, col.b, 0.34)
	fmat.emission_enabled = true; fmat.emission = col; fmat.emission_energy_multiplier = 1.8
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fill_disc.material_override = fmat
	add_child(_fill_disc)

	if hazard_type == "boss_meteor":
		_meteor_mesh = MeshInstance3D.new()
		_meteor_mesh.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/poop_coil_hd.glb")
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color("#FF5218"); mmat.emission_enabled = true; mmat.emission = Color("#FF340E"); mmat.emission_energy_multiplier = 2.8
		_meteor_mesh.material_override = mmat
		_meteor_mesh.position = Vector3(0, 15.0, 0)
		_meteor_mesh.scale = Vector3(3.2, 3.2, 3.2)
		add_child(_meteor_mesh)

func _process(delta: float) -> void:
	if not _detonated:
		_elapsed += delta
		var u: float = clampf(_elapsed / delay, 0.05, 1.0)
		_fill_disc.scale = Vector3(radius * u, 1.0, radius * u)
		if _meteor_mesh != null:
			_meteor_mesh.position.y = lerpf(15.0, 0.3, u * u)
			_meteor_mesh.rotate_y(delta * 10.0)
		if _elapsed >= delay:
			_detonate()
	else:
		_linger_elapsed += delta
		_acid_tick -= delta
		if _acid_tick <= 0.0:
			_acid_tick = 0.55
			_damage_if_inside(dmg * 0.38)
		if _linger_elapsed >= linger_dur:
			queue_free()

func _detonate() -> void:
	_detonated = true
	if _meteor_mesh != null:
		_meteor_mesh.visible = false
	var col: Color = Color("#FF6A14")
	var sfx: String = "helm_breaker"
	if hazard_type == "acid_pool":
		col = Color("#6CE632"); sfx = "poop_gun"
	elif hazard_type == "rift_eruption":
		col = Color("#6CBFFF"); sfx = "judgment_cut"
	elif hazard_type == "boss_meteor":
		col = Color("#FF3812"); sfx = "meteor"

	AudioManager.play_sfx(sfx, 0.08)
	SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, radius * 1.15, col)
	SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, global_position, radius * 1.05, col)
	SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position + Vector3(0, 0.4, 0), col, 20)
	_damage_if_inside(dmg)

	if linger_dur <= 0.0:
		queue_free()
	else:
		_outer_ring.visible = false
		_fill_disc.scale = Vector3(radius, 1.0, radius)

func _damage_if_inside(amount: float) -> void:
	for pl in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(pl):
			var p_n := pl as Node3D
			var d_xz: float = Vector2(p_n.global_position.x - global_position.x, p_n.global_position.z - global_position.z).length()
			if d_xz <= radius and p_n.global_position.y < 2.2:
				if pl.has_method("try_hit_player"):
					pl.call("try_hit_player", amount, owner_boss)

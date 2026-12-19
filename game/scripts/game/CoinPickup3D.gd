class_name CoinPickup3D
extends Node3D

var coin_value: int = 8
var vel: Vector3 = Vector3.ZERO
var collected: bool = false
var _age: float = 0.0
var _magnet: bool = false
var _mesh: MeshInstance3D

static func spawn_burst(parent: Node3D, origin: Vector3, total_coins: int, num_pieces: int, is_boss: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var per_coin: int = maxi(1, int(floor(float(total_coins) / float(maxi(1, num_pieces)))))
	var rem: int = maxi(0, total_coins - per_coin * num_pieces)
	for i in range(num_pieces):
		var c := CoinPickup3D.new()
		c.setup(origin + Vector3(0, 1.0 if is_boss else 0.7, 0), per_coin + (rem if i == 0 else 0), is_boss)
		parent.add_child(c)
	AudioManager.play_sfx("coin_drop", 0.10, 0.85 if is_boss else 0.55)

func setup(spawn_p: Vector3, val: int, is_big: bool = false) -> void:
	position = spawn_p
	coin_value = maxi(1, val)
	add_to_group("coins")

	var ang: float = randf() * TAU
	var spd: float = randf_range(2.6, 6.2 if is_big else 4.6)
	vel = Vector3(cos(ang) * spd, randf_range(4.8, 8.8 if is_big else 6.8), sin(ang) * spd)

	_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var r: float = 0.28 if is_big else 0.19
	cyl.top_radius = r; cyl.bottom_radius = r; cyl.height = 0.07; cyl.radial_segments = 14
	_mesh.mesh = cyl
	_mesh.rotation_degrees = Vector3(90, 0, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#FFE052")
	mat.metallic = 0.92; mat.roughness = 0.18
	mat.emission_enabled = true; mat.emission = Color("#FFB828"); mat.emission_energy_multiplier = 2.2
	_mesh.material_override = mat
	add_child(_mesh)

func force_collect() -> void:
	if collected: return
	collected = true
	PmcState.add_coins(coin_value)
	var par := get_parent() as Node3D
	if par != null:
		SlashVfx3D.spawn_hit_sparks(par, global_position, Color("#FFE26A"), 5)
	queue_free()

func _process(delta: float) -> void:
	if collected: return
	_age += delta
	if _mesh != null:
		_mesh.rotate_y(delta * 5.8)

	var pls: Array = get_tree().get_nodes_in_group("player")
	var pl: Node3D = pls[0] as Node3D if pls.size() > 0 else null
	if pl != null and _age > 0.28:
		var tgt: Vector3 = pl.global_position + Vector3(0, 1.0, 0)
		var d: float = global_position.distance_to(tgt)
		if d <= 7.2 or _age > 6.5:
			_magnet = true
		if _magnet:
			var dir: Vector3 = (tgt - global_position).normalized()
			position += dir * clampf(14.0 + _age * 4.0, 14.0, 28.0) * delta
			if d <= 1.15:
				force_collect()
			return

	vel.y -= 18.0 * delta
	position += vel * delta
	if position.y < 0.26:
		position.y = 0.26
		if absf(vel.y) > 1.2:
			vel.y = -vel.y * 0.42
			vel.x *= 0.65; vel.z *= 0.65
		else:
			vel = Vector3.ZERO

extends Node3D

var vel := Vector3.ZERO
var dmg: float = 14.0
var life: float = 3.2
var owner_enemy: Node3D = null
var deflected: bool = false

func _ready() -> void:
	add_to_group("enemy_projectiles")

func deflect(from_pos: Vector3, fallback_dir: Vector3, target_hint: Node3D = null) -> void:
	if deflected:
		return
	deflected = true
	life = 2.6
	dmg *= 2.4

	var tgt: Node3D = owner_enemy if (owner_enemy != null and is_instance_valid(owner_enemy) and owner_enemy.has_method("is_alive") and owner_enemy.call("is_alive")) else target_hint
	var dir: Vector3 = fallback_dir
	if tgt != null and is_instance_valid(tgt):
		dir = ((tgt.global_position + Vector3(0, 1.4, 0)) - global_position)
	elif (from_pos - global_position).length_squared() > 0.01:
		dir = -vel
	dir = dir.normalized()
	vel = dir * 32.0

	for c in get_children():
		if c is MeshInstance3D:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("#86E8FF")
			m.emission_enabled = true; m.emission = Color("#FFE26A"); m.emission_energy_multiplier = 4.5
			(c as MeshInstance3D).material_override = m
			(c as MeshInstance3D).scale *= 1.35

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	position += vel * delta
	rotate_object_local(Vector3.FORWARD, delta * (22.0 if deflected else 10.0))

	if deflected:
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
				var en := e as DmcToiletEnemy3D
				if en.global_position.distance_to(Vector3(global_position.x, en.global_position.y, global_position.z)) <= 1.8 * en.enemy_scale:
					en.take_hit(dmg, 98.0, vel, 4.5, true)
					SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 3.2, Color("#6AE8FF"))
					SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position, Color("#FFE26A"), 20)
					queue_free()
					return
		return

	for pl in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(pl) and (pl as Node3D).global_position.distance_to(global_position - Vector3(0, 1.0, 0)) < 1.15:
			if pl.has_method("try_hit_player"):
				pl.call("try_hit_player", dmg, owner_enemy)
			SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 1.6, Color("#E8341C"))
			queue_free()
			return

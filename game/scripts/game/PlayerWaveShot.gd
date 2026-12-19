extends Node3D

var vel := Vector3.ZERO
var dmg: float = 25.0
var aoe: float = 2.7
var move_id: String = "claw_waves"
var move_name: String = "Fala Pazurów"
var life: float = 2.2
var _hit_enemies: Array = []

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	position += vel * delta
	if move_id == "poop_gun":
		rotate_object_local(Vector3.FORWARD, delta * 12.0)

	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
			if move_id != "poop_gun" and e in _hit_enemies:
				continue
			var d: float = (e as Node3D).global_position.distance_to(Vector3(global_position.x, 0.0, global_position.z))
			if d <= aoe:
				(e as DmcToiletEnemy3D).take_hit(dmg, 30.0 if move_id != "poop_gun" else 14.0, vel, 2.4 if move_id != "poop_gun" else 0.5, move_id != "poop_gun")
				PmcState.register_hit(move_id, move_name, 16.0, 5.0)
				SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position, Color("#FF9E34"), 12)
				if move_id == "poop_gun":
					queue_free()
					return
				_hit_enemies.append(e)

extends Node3D

var vel := Vector3(0, -25.0, 0)
var dmg: float = 28.0
var _done: bool = false

func _process(delta: float) -> void:
	if _done:
		return
	position += vel * delta
	rotate_y(delta * 8.0)
	if position.y <= 0.2:
		_done = true
		position.y = 0.2
		AudioManager.play_sfx("meteor", 0.1)
		SlashVfx3D.spawn_shockwave(get_parent() as Node3D, global_position, 4.0, Color("#FF7A1C"))
		SlashVfx3D.spawn_ground_crater(get_parent() as Node3D, global_position, 3.6, Color("#FF6A14"))
		SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position + Vector3(0, 0.3, 0), Color("#FF9E34"), 18)
		var hit_any: bool = false
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
				var en := e as DmcToiletEnemy3D
				if en.global_position.distance_to(global_position) <= 4.2:
					en.take_hit(dmg, 40.0, en.global_position - global_position, 4.8, true)
					hit_any = true
		if hit_any:
			PmcState.register_hit("meteor_rain", "Deszcz Kupsztali", 20.0, 7.0)
		queue_free()

extends Node3D

var vel := Vector3.ZERO
var dmg: float = 16.0
var life: float = 2.2
var locked_pos := Vector3.ZERO
var hovering: bool = false
var tick_timer: float = 0.0

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	rotate_y(delta * 20.0)

	if not hovering:
		position += vel * delta
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
				if (e as Node3D).global_position.distance_to(Vector3(global_position.x, 0, global_position.z)) <= 2.4:
					hovering = true
					break
		if life <= 1.75:
			hovering = true
	else:
		tick_timer -= delta
		if tick_timer <= 0.0:
			tick_timer = 0.24
			var hit_any: bool = false
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
					if (e as Node3D).global_position.distance_to(Vector3(global_position.x, 0, global_position.z)) <= 3.4:
						(e as DmcToiletEnemy3D).take_hit(dmg, 10.0, global_position - (e as Node3D).global_position, 1.5)
						hit_any = true
			if hit_any:
				PmcState.register_hit("round_trip", "Bumerang z Kupy", 14.0, 4.0)
				SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position, Color("#FFAC38"), 10)

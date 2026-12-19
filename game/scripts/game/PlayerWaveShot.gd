extends Node3D

var vel := Vector3.ZERO
var dmg: float = 25.0
var aoe: float = 2.7
var explosion_radius: float = 7.2
var exploded: bool = false
var move_id: String = "claw_waves"
var move_name: String = "Fala Pazurów"
var life: float = 2.2
var _hit_enemies: Array = []
var _trail_t: float = 0.0

func _process(delta: float) -> void:
	life -= delta
	if move_id == "magic_arrow":
		position += vel * delta
		if vel.length_squared() > 0.01:
			var d_norm: Vector3 = vel.normalized()
			look_at(global_position + d_norm, Vector3.UP)
		_trail_t += delta
		if _trail_t >= 0.05:
			_trail_t = 0.0
			SlashVfx3D.spawn_hit_sparks(get_parent() as Node3D, global_position, Color("#FF7A28"), 6)
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
				var en := e as DmcToiletEnemy3D
				var hit_pt: Vector3 = en.global_position + Vector3(0.0, maxf(0.6, en.enemy_scale * 1.1), 0.0)
				if global_position.distance_to(hit_pt) <= aoe + 0.65:
					_detonate_magic_arrow()
					return
		if life <= 0.0 or global_position.y <= 0.20:
			_detonate_magic_arrow()
		return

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

func _detonate_magic_arrow() -> void:
	if exploded:
		return
	exploded = true
	var parent3d := get_parent() as Node3D
	AudioManager.play_sfx("meteor", 0.04)
	AudioManager.play_sfx("royal_release", 0.06)
	SlashVfx3D.spawn_magic_arrow_explosion(parent3d, global_position, explosion_radius)
	var hit_any: bool = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("is_alive") and e.call("is_alive"):
			var en := e as DmcToiletEnemy3D
			var d_en: float = en.global_position.distance_to(Vector3(global_position.x, en.global_position.y, global_position.z))
			if d_en <= explosion_radius:
				en.take_hit(dmg, 95.0, en.global_position - global_position, 4.2, true)
				hit_any = true
	if hit_any:
		PmcState.register_hit("crimson_vortex", "Łuk Otchłani", 42.0, 16.0)
		PmcState.push_callout("EKSPLOZJA ŁUKU OTCHŁANI!", Color("#FF9E38"))
	queue_free()

class_name DestructibleProp3D
extends StaticBody3D

var prop_mat: Material
var broken: bool = false
var prop_scale: float = 1.0

func setup(pos: Vector3, mat: Material, scl: float = 1.0) -> void:
	position = pos
	prop_mat = mat
	prop_scale = scl
	add_to_group("destructibles")

	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new(); cy.radius = 0.55 * scl; cy.height = 1.25 * scl
	cs.shape = cy; cs.position = Vector3(0, 0.62 * scl, 0)
	add_child(cs)

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.38 * scl; cm.bottom_radius = 0.48 * scl; cm.height = 1.05 * scl; cm.radial_segments = 12
	mi.mesh = cm; mi.material_override = mat
	mi.position = Vector3(0, 0.52 * scl, 0)
	add_child(mi)

	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.46 * scl; rm.bottom_radius = 0.42 * scl; rm.height = 0.22 * scl; rm.radial_segments = 12
	rim.mesh = rm; rim.material_override = mat
	rim.position = Vector3(0, 1.02 * scl, 0)
	add_child(rim)

func shatter(impulse_dir: Vector3 = Vector3.FORWARD) -> void:
	if broken:
		return
	broken = true
	AudioManager.play_sfx("hit_heavy", 0.12)
	var parent3d := get_parent() as Node3D
	SlashVfx3D.spawn_hit_sparks(parent3d, global_position + Vector3(0, 0.6 * prop_scale, 0), Color("#A89E8E"), 14)

	if parent3d != null and DisplayServer.get_name() != "headless":
		var idir: Vector3 = impulse_dir.normalized() if impulse_dir.length_squared() > 0.01 else Vector3.FORWARD
		for i in range(6):
			var shard := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.24, 0.18, 0.22) * prop_scale
			shard.mesh = bm; shard.material_override = prop_mat
			shard.position = global_position + Vector3(randf_range(-0.25, 0.25), 0.3 + float(i) * 0.1, randf_range(-0.25, 0.25))
			shard.rotation_degrees = Vector3(randf_range(0, 180), randf_range(0, 180), randf_range(0, 180))
			parent3d.add_child(shard)
			var vel_end := shard.position + idir * randf_range(1.4, 3.2) + Vector3(randf_range(-1.4, 1.4), -shard.position.y + 0.08, randf_range(-1.4, 1.4))
			var tw: Tween = parent3d.create_tween()
			tw.tween_property(shard, "position", vel_end, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(shard, "rotation_degrees", shard.rotation_degrees + Vector3(260, 180, 220), 0.55)
			tw.parallel().tween_property(shard, "scale", Vector3(0.05, 0.05, 0.05), 0.55)
			tw.tween_callback(func():
				if is_instance_valid(shard): shard.queue_free()
			)
	queue_free()

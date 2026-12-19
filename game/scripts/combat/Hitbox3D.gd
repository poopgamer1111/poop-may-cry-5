class_name Hitbox3D
extends Area3D

## Dedicated weapon hitbox Area3D attached to a BoneAttachment3D or weapon pivot (AGENTS.md §2).
## Toggles CollisionShape3D.disabled strictly via set_deferred() and prevents multi-hit per swing.

signal hit_landed(target: Node3D, hurtbox: Hurtbox3D, attack: AttackData, hit_position: Vector3)

@export var owner_actor: Node3D = null
@export var collision_shape: CollisionShape3D = null

var current_attack: AttackData = null
var hit_targets: Array[Node] = []
var _shared_targets_ref: Array[Node] = []
var _use_shared_targets: bool = false
var _is_active: bool = false

func _ready() -> void:
	if collision_shape != null and is_instance_valid(collision_shape):
		collision_shape.set_deferred("disabled", true)
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)

func configure_layers(layer_mask: int, target_hurtbox_mask: int) -> void:
	collision_layer = layer_mask
	collision_mask = target_hurtbox_mask
	monitoring = true
	monitorable = false

func set_shared_hit_targets(shared_arr: Array[Node]) -> void:
	_shared_targets_ref = shared_arr
	_use_shared_targets = true

func clear_shared_hit_targets() -> void:
	_use_shared_targets = false
	_shared_targets_ref = []

func activate(attack: AttackData) -> void:
	hit_targets.clear()
	current_attack = attack
	_is_active = true
	if collision_shape != null and is_instance_valid(collision_shape):
		collision_shape.set_deferred("disabled", false)
		call_deferred("_check_initial_overlaps")

func _check_initial_overlaps() -> void:
	if not _is_active or not is_inside_tree():
		return
	for area in get_overlapping_areas():
		if area is Hurtbox3D:
			process_overlap(area as Hurtbox3D)

func deactivate() -> void:
	_is_active = false
	if collision_shape != null and is_instance_valid(collision_shape):
		collision_shape.set_deferred("disabled", true)

func is_active() -> bool:
	return _is_active

func _on_area_entered(area: Area3D) -> void:
	if area is Hurtbox3D:
		process_overlap(area as Hurtbox3D)

func process_overlap(hurtbox: Hurtbox3D) -> bool:
	if not _is_active or current_attack == null or hurtbox == null:
		return false
	var target: Node3D = hurtbox.get_owner_node()
	if target == null:
		return false
	var attacker: Node3D = owner_actor if (owner_actor != null and is_instance_valid(owner_actor)) else (get_parent() as Node3D)
	if target == attacker:
		return false
	if target in hit_targets:
		return false
	if _use_shared_targets and (target in _shared_targets_ref):
		return false

	var origin: Vector3 = attacker.global_position if attacker != null else global_position
	var delta_vec: Vector3 = target.global_position - origin
	delta_vec.y = 0.0
	var hit_dir: Vector3 = delta_vec.normalized() if delta_vec.length_squared() > 0.0001 else Vector3.FORWARD

	var accepted: bool = hurtbox.receive_hit(current_attack, attacker, hit_dir)
	if not accepted:
		return false

	hit_targets.append(target)
	if _use_shared_targets and not (target in _shared_targets_ref):
		_shared_targets_ref.append(target)
	hit_landed.emit(target, hurtbox, current_attack, hurtbox.global_position)
	return true

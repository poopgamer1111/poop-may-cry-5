class_name Hurtbox3D
extends Area3D

## Dedicated body hurtbox Area3D placed on its own 3D physics layer (AGENTS.md §2).
## Respects invulnerability flags and CombatStateMachine dodge i-frames.

signal hurt(attack: AttackData, attacker: Node3D, hit_direction: Vector3)

@export var owner_actor: Node3D = null
@export var collision_shape: CollisionShape3D = null
@export var combat_fsm: CombatStateMachine = null
@export var invulnerable: bool = false

func get_owner_node() -> Node3D:
	if owner_actor != null and is_instance_valid(owner_actor):
		return owner_actor
	return get_parent() as Node3D

func is_invulnerable() -> bool:
	if invulnerable:
		return true
	if combat_fsm != null and is_instance_valid(combat_fsm) and combat_fsm.is_invulnerable():
		return true
	return false

func receive_hit(attack: AttackData, attacker: Node3D, hit_direction: Vector3) -> bool:
	if attack == null or is_invulnerable():
		return false
	hurt.emit(attack, attacker, hit_direction)
	return true

func configure_layers(layer_mask: int, detect_mask: int) -> void:
	collision_layer = layer_mask
	collision_mask = detect_mask
	monitoring = false
	monitorable = true

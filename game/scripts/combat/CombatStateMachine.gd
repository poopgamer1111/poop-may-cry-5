class_name CombatStateMachine
extends Node

## Signal-driven 3-phase combat state machine with 120 ms input buffering
## and deferred Area3D weapon hitbox gating (AGENTS.md §1–§3).

enum State {
	IDLE,
	WINDUP,
	ACTIVE,
	RECOVERY,
	DODGE,
	HITSTUN,
}

const ACTION_NONE: StringName = &""
const ACTION_ATTACK: StringName = &"attack"
const ACTION_DODGE: StringName = &"dodge"

signal state_changed(old_state: State, new_state: State)
signal phase_changed(phase: State, attack: AttackData)
signal attack_started(attack: AttackData)
signal attack_finished(attack: AttackData)
signal hitbox_state_changed(enabled: bool, attack: AttackData)
signal dodge_started(direction: Vector3, is_roll: bool)
signal dodge_finished()
signal hitstun_started(duration: float)
signal hitstun_finished()
signal hitstop_triggered(duration: float, shake_trauma: float)
signal buffered_action_consumed(action: StringName)
signal combo_step_changed(step_index: int, attack: AttackData)

@export_range(0.05, 0.30, 0.01) var input_buffer_window: float = 0.12
@export_range(0.10, 1.0, 0.01) var dodge_duration: float = 0.30
@export_range(0.05, 0.80, 0.01) var dodge_iframe_duration: float = 0.24
@export var combo_attacks: Array[AttackData] = []
@export_range(0.20, 2.0, 0.05) var combo_reset_window: float = 0.65
@export var weapon_hitbox: Hitbox3D = null
@export var weapon_hitbox_l: Hitbox3D = null
@export var weapon_hitbox_shape: CollisionShape3D = null

var current_state: State = State.IDLE
var current_attack: AttackData = null
var combo_step: int = 0
var _combo_idle_timer: float = 0.0
var _swing_hit_targets: Array[Node] = []
var state_time: float = 0.0
var state_duration: float = 0.0
var hitstop_timer: float = 0.0
var dodge_direction: Vector3 = Vector3.FORWARD
var dodge_is_roll: bool = false

var _hitbox_active: bool = false
var _buffered_action: StringName = ACTION_NONE
var _buffered_timer: float = 0.0
var _buffered_attack: AttackData = null
var _buffered_dodge_dir: Vector3 = Vector3.FORWARD
var _buffered_dodge_roll: bool = false

func _ready() -> void:
	_set_hitbox_enabled(false)

func _physics_process(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	var dt: float = maxf(0.0, delta)
	if dt <= 0.0:
		return

	# Tick input buffer even during hitstop so presses right on impact feel snappy.
	if _buffered_timer > 0.0:
		_buffered_timer = maxf(0.0, _buffered_timer - dt)
		if _buffered_timer <= 0.0:
			clear_buffer()

	# Localized hitstop: never modifies global Engine.time_scale.
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - dt)
		return

	if current_state == State.IDLE:
		if combo_step > 0:
			_combo_idle_timer += dt
			if _combo_idle_timer >= combo_reset_window:
				combo_step = 0
				_combo_idle_timer = 0.0
		_try_consume_buffer()
		return

	state_time += dt

	match current_state:
		State.WINDUP:
			if state_time >= state_duration:
				_enter_active_phase()
		State.ACTIVE:
			if state_time >= state_duration:
				_enter_recovery_phase()
		State.RECOVERY:
			var progress: float = get_state_progress()
			if _buffered_action == ACTION_DODGE and _buffered_timer > 0.0 and current_attack != null and progress >= current_attack.dodge_cancel_ratio:
				_consume_buffered_dodge()
				return
			if _buffered_action == ACTION_ATTACK and _buffered_timer > 0.0 and current_attack != null and progress >= current_attack.combo_cancel_ratio:
				_consume_buffered_attack()
				return
			if state_time >= state_duration:
				var finished_atk: AttackData = current_attack
				current_attack = null
				_transition_to(State.IDLE, 0.0)
				attack_finished.emit(finished_atk)
				_try_consume_buffer()
		State.DODGE:
			if state_time >= state_duration:
				_transition_to(State.IDLE, 0.0)
				dodge_finished.emit()
				_try_consume_buffer()
		State.HITSTUN:
			if state_time >= state_duration:
				_transition_to(State.IDLE, 0.0)
				hitstun_finished.emit()
				_try_consume_buffer()

func request_combo_attack() -> bool:
	if combo_attacks.is_empty():
		return false
	var target_idx: int = clampi(combo_step, 0, combo_attacks.size() - 1)
	return request_attack(combo_attacks[target_idx])

func get_combo_step() -> int:
	return combo_step

func request_attack(attack: AttackData) -> bool:
	if attack == null:
		return false
	if can_start_attack():
		_start_attack(attack)
		return true
	_buffered_action = ACTION_ATTACK
	_buffered_timer = input_buffer_window
	_buffered_attack = attack
	return false

func request_dodge(direction: Vector3, is_roll: bool = false) -> bool:
	var norm_dir: Vector3 = _normalize_flat_dir(direction)
	if can_start_dodge():
		_start_dodge(norm_dir, is_roll)
		return true
	_buffered_action = ACTION_DODGE
	_buffered_timer = input_buffer_window
	_buffered_dodge_dir = norm_dir
	_buffered_dodge_roll = is_roll
	return false

func apply_hitstun(duration: float) -> bool:
	if is_invulnerable():
		return false
	var stun_dur: float = maxf(0.05, duration)
	if _hitbox_active or current_state == State.ACTIVE:
		_set_hitbox_enabled(false)
	current_attack = null
	combo_step = 0
	_combo_idle_timer = 0.0
	_transition_to(State.HITSTUN, stun_dur)
	hitstun_started.emit(stun_dur)
	return true

func trigger_hitstop(duration: float, shake_trauma: float = 0.0) -> void:
	var hs: float = maxf(0.0, duration)
	hitstop_timer = maxf(hitstop_timer, hs)
	hitstop_triggered.emit(hs, clampf(shake_trauma, 0.0, 1.0))

func can_start_attack() -> bool:
	if current_state == State.IDLE:
		return true
	if current_state == State.RECOVERY and current_attack != null:
		return get_state_progress() >= current_attack.combo_cancel_ratio
	return false

func can_start_dodge() -> bool:
	if current_state == State.IDLE:
		return true
	if current_state == State.RECOVERY and current_attack != null:
		return get_state_progress() >= current_attack.dodge_cancel_ratio
	return false

func is_invulnerable() -> bool:
	return current_state == State.DODGE and state_time < dodge_iframe_duration

func is_hitbox_active() -> bool:
	return _hitbox_active

func get_state_progress() -> float:
	if state_duration <= 0.0:
		return 0.0
	return clampf(state_time / maxf(0.001, state_duration), 0.0, 1.0)

func has_buffered_input() -> bool:
	return _buffered_action != ACTION_NONE and _buffered_timer > 0.0

func get_buffered_action() -> StringName:
	return _buffered_action if has_buffered_input() else ACTION_NONE

func clear_buffer() -> void:
	_buffered_action = ACTION_NONE
	_buffered_timer = 0.0
	_buffered_attack = null
	_buffered_dodge_dir = Vector3.FORWARD
	_buffered_dodge_roll = false

func reset_to_idle() -> void:
	_swing_hit_targets.clear()
	_set_hitbox_enabled(false)
	clear_buffer()
	hitstop_timer = 0.0
	current_attack = null
	combo_step = 0
	_combo_idle_timer = 0.0
	dodge_is_roll = false
	_transition_to(State.IDLE, 0.0)

func _start_attack(attack: AttackData) -> void:
	_set_hitbox_enabled(false)
	_combo_idle_timer = 0.0
	current_attack = attack
	var idx: int = combo_attacks.find(attack)
	if idx >= 0:
		combo_step_changed.emit(idx, attack)
		combo_step = (idx + 1) % combo_attacks.size()
	var w_dur: float = maxf(0.01, attack.windup_time)
	_transition_to(State.WINDUP, w_dur)
	attack_started.emit(attack)
	phase_changed.emit(State.WINDUP, attack)

func _enter_active_phase() -> void:
	var a_dur: float = maxf(0.01, current_attack.active_time) if current_attack != null else 0.08
	_transition_to(State.ACTIVE, a_dur)
	_set_hitbox_enabled(true)
	phase_changed.emit(State.ACTIVE, current_attack)

func _enter_recovery_phase() -> void:
	_set_hitbox_enabled(false)
	var r_dur: float = maxf(0.01, current_attack.recovery_time) if current_attack != null else 0.12
	_transition_to(State.RECOVERY, r_dur)
	phase_changed.emit(State.RECOVERY, current_attack)

func _start_dodge(direction: Vector3, is_roll: bool) -> void:
	_set_hitbox_enabled(false)
	current_attack = null
	combo_step = 0
	_combo_idle_timer = 0.0
	dodge_direction = direction
	dodge_is_roll = is_roll
	_transition_to(State.DODGE, maxf(0.10, dodge_duration))
	dodge_started.emit(dodge_direction, dodge_is_roll)

func _try_consume_buffer() -> bool:
	if not has_buffered_input():
		return false
	if _buffered_action == ACTION_DODGE and can_start_dodge():
		_consume_buffered_dodge()
		return true
	if _buffered_action == ACTION_ATTACK and can_start_attack():
		_consume_buffered_attack()
		return true
	return false

func _consume_buffered_attack() -> void:
	var atk: AttackData = _buffered_attack
	clear_buffer()
	if atk != null:
		buffered_action_consumed.emit(ACTION_ATTACK)
		_start_attack(atk)

func _consume_buffered_dodge() -> void:
	var dir: Vector3 = _buffered_dodge_dir
	var roll: bool = _buffered_dodge_roll
	clear_buffer()
	buffered_action_consumed.emit(ACTION_DODGE)
	_start_dodge(dir, roll)

func _set_hitbox_enabled(enabled: bool) -> void:
	var changed: bool = (_hitbox_active != enabled)
	_hitbox_active = enabled
	if enabled:
		_swing_hit_targets.clear()
	if weapon_hitbox != null and is_instance_valid(weapon_hitbox):
		if enabled:
			weapon_hitbox.set_shared_hit_targets(_swing_hit_targets)
			weapon_hitbox.activate(current_attack)
		else:
			weapon_hitbox.deactivate()
	elif weapon_hitbox_shape != null and is_instance_valid(weapon_hitbox_shape):
		weapon_hitbox_shape.set_deferred("disabled", not enabled)
	if weapon_hitbox_l != null and is_instance_valid(weapon_hitbox_l):
		if enabled:
			weapon_hitbox_l.set_shared_hit_targets(_swing_hit_targets)
			weapon_hitbox_l.activate(current_attack)
		else:
			weapon_hitbox_l.deactivate()
	if changed:
		hitbox_state_changed.emit(enabled, current_attack)

func _transition_to(new_state: State, duration: float) -> void:
	var old_state: State = current_state
	current_state = new_state
	state_time = 0.0
	state_duration = duration
	if old_state != new_state:
		state_changed.emit(old_state, new_state)

func _normalize_flat_dir(dir: Vector3) -> Vector3:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return Vector3.FORWARD
	return flat.normalized()

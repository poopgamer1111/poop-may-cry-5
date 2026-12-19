class_name AttackData
extends Resource

## Data-driven 3-phase melee/ranged attack definition compliant with AGENTS.md.

@export var name: String = ""
@export_range(0.0, 1000.0, 1.0) var damage: float = 25.0
@export_range(0.01, 2.0, 0.01) var windup_time: float = 0.14
@export_range(0.01, 2.0, 0.01) var active_time: float = 0.12
@export_range(0.01, 2.0, 0.01) var recovery_time: float = 0.20
@export_range(0.0, 0.25, 0.005) var hitstop_duration: float = 0.06
@export_range(0.0, 40.0, 0.5) var knockback_force: float = 6.0
@export_range(0.0, 1.0, 0.02) var shake_trauma: float = 0.25
@export var animation_name: StringName = &""

@export_group("Cancel Windows")
@export_range(0.0, 1.0, 0.05) var combo_cancel_ratio: float = 0.35
@export_range(0.0, 1.0, 0.05) var dodge_cancel_ratio: float = 0.45

func get_total_duration() -> float:
	return windup_time + active_time + recovery_time

static func from_pmc_move(move_id: String, base_dmg: float = 28.0) -> AttackData:
	var data := AttackData.new()
	if not PmcData.MOVES.has(move_id):
		data.name = move_id
		data.damage = base_dmg
		data.animation_name = StringName(move_id)
		return data

	var mv: Dictionary = PmcData.MOVES[move_id]
	var meta: Dictionary = PmcData.get_move_meta(move_id)
	var total_dur: float = maxf(0.18, float(mv.get("dur", 0.40)))
	var hit_at: float = clampf(float(mv.get("hit_at", total_dur * 0.38)), 0.05, total_dur * 0.70)
	var active_d: float = clampf(total_dur * 0.24, 0.08, 0.18)
	var rec_d: float = maxf(0.08, total_dur - hit_at - active_d)

	data.name = String(mv.get("name", move_id))
	data.damage = base_dmg * float(mv.get("mult", 1.0))
	data.windup_time = hit_at
	data.active_time = active_d
	data.recovery_time = rec_d
	data.hitstop_duration = float(meta.get("hitstop", 0.06))
	data.knockback_force = maxf(0.0, float(mv.get("lunge", 6.0)))
	data.shake_trauma = clampf(data.hitstop_duration * 4.5, 0.12, 0.85)
	data.animation_name = StringName(String(mv.get("anim", move_id)))
	data.combo_cancel_ratio = 0.35
	data.dodge_cancel_ratio = clampf(float(meta.get("cancel_at", 0.50)), 0.35, 0.85)
	return data

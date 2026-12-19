class_name CombatAnimationController
extends Node

## Integrates CombatStateMachine with Godot 4 AnimationTree for Dual Daggers:
## - AnimationNodeBlendTree -> StateMachine -> TimeScale -> output
## - Locomotion sub-BlendTree: synchronized 8-point BlendSpace2D -> LocoScale (anti-foot-slide)
## - Smooth xfade_time transitions across Locomotion, Attack1..5, Dodge, and Hitstun
## - Fast, fluid, meaty 5-hit dual-dagger poses (ease-in Windup, snappy ease-out Active, ease-in-out Recovery)
## - Clean Root Motion track on HeroRig/RootMotion (y strictly 0.0 to prevent levitation)
## - Procedural torso pitch/bank lean on HeroRig using frame-rate independent exponential smoothing
##
## Exact Godot Anatomical Sign Convention (-Z = FWD, +X = RIGHT, +Y = UP):
##   shoulder.x > 0 -> arm FORWARD/UP | shoulder.z > 0 -> R arm OUT (+X) | left < 0 -> L arm OUT (-X)
##   elbow.x > 0    -> flex forearm FORWARD
##   hip.x > 0      -> thigh FORWARD  | knee.x < 0 -> shin BACKWARD
##   spine.x < 0    -> torso lean FORWARD (-Z) | spine.y > 0 -> twist LEFT, < 0 -> twist RIGHT

const ROOT_MOTION_PATH: String = "HeroRig/RootMotion"
const PELVIS_PATH: String = "HeroRig/Pelvis"
const SPINE_PATH: String = "HeroRig/Pelvis/Spine"
const CHEST_PATH: String = "HeroRig/Pelvis/Spine/Chest"
const SHOULDER_R_PATH: String = "HeroRig/Pelvis/Spine/Chest/ShoulderR"
const ELBOW_R_PATH: String = "HeroRig/Pelvis/Spine/Chest/ShoulderR/ElbowR"
const SHOULDER_L_PATH: String = "HeroRig/Pelvis/Spine/Chest/ShoulderL"
const ELBOW_L_PATH: String = "HeroRig/Pelvis/Spine/Chest/ShoulderL/ElbowL"
const HIP_L_PATH: String = "HeroRig/Pelvis/HipL"
const KNEE_L_PATH: String = "HeroRig/Pelvis/HipL/KneeL"
const HIP_R_PATH: String = "HeroRig/Pelvis/HipR"
const KNEE_R_PATH: String = "HeroRig/Pelvis/HipR/KneeR"

const GAIT_LEN: float = 0.56

var anim_player: AnimationPlayer = null
var anim_tree: AnimationTree = null
var state_machine_node: AnimationNodeStateMachine = null
var loco_blend_space: AnimationNodeBlendSpace2D = null
var playback: AnimationNodeStateMachinePlayback = null
var combat_fsm: CombatStateMachine = null
var hero_rig_node: Node3D = null

var _loco_blend_smooth: Vector2 = Vector2.ZERO
var _loco_scale_smooth: float = 1.0
var _lean_pitch_smooth: float = 0.0
var _lean_roll_smooth: float = 0.0
var _attack_state_map: Dictionary = {}

func setup(actor_root: Node3D, fsm: CombatStateMachine, combo_list: Array[AttackData]) -> void:
	combat_fsm = fsm
	hero_rig_node = actor_root.get_node_or_null("HeroRig") as Node3D
	_attack_state_map.clear()

	anim_player = AnimationPlayer.new()
	anim_player.name = "CombatAnimationPlayer"
	actor_root.add_child(anim_player)
	anim_player.root_node = NodePath("..")

	var lib := AnimationLibrary.new()
	lib.add_animation(&"loco_idle", _build_loco_idle())
	lib.add_animation(&"loco_walk_fwd", _build_loco_walk())
	lib.add_animation(&"loco_run_fwd", _build_loco_run(1.0, 0.0))
	lib.add_animation(&"loco_run_back", _build_loco_run(-1.0, 0.0))
	lib.add_animation(&"loco_strafe_l", _build_loco_strafe(-1.0))
	lib.add_animation(&"loco_strafe_r", _build_loco_strafe(1.0))
	lib.add_animation(&"loco_run_fwd_l", _build_loco_run(1.0, -10.0))
	lib.add_animation(&"loco_run_fwd_r", _build_loco_run(1.0, 10.0))

	var attack_nodes: Array[Dictionary] = []
	for i in range(combo_list.size()):
		var atk: AttackData = combo_list[i]
		if atk == null:
			continue
		var clip_name: StringName = atk.animation_name if atk.animation_name != &"" else StringName("dagger_%d" % (i + 1))
		var state_name: StringName = StringName("Attack%d" % (i + 1))
		lib.add_animation(clip_name, _build_dagger_attack_anim(atk, i))
		_attack_state_map[clip_name] = state_name
		attack_nodes.append({"state": state_name, "clip": clip_name})

	lib.add_animation(&"combat_dodge", _build_dodge_anim(fsm.dodge_duration))
	lib.add_animation(&"combat_hitstun", _build_hitstun_anim(0.28))

	anim_player.add_animation_library(&"", lib)

	# Build AnimationTree: StateMachine -> TimeScale -> output
	anim_tree = AnimationTree.new()
	anim_tree.name = "CombatAnimationTree"
	actor_root.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	anim_tree.root_motion_track = NodePath(ROOT_MOTION_PATH)

	var blend_tree := AnimationNodeBlendTree.new()
	state_machine_node = AnimationNodeStateMachine.new()

	# 1. Locomotion sub-BlendTree: synchronized 8-point BlendSpace2D -> LocoScale (prevents foot sliding!)
	var loco_bt := AnimationNodeBlendTree.new()
	loco_blend_space = AnimationNodeBlendSpace2D.new()
	loco_blend_space.blend_mode = AnimationNodeBlendSpace2D.BLEND_MODE_INTERPOLATED
	loco_blend_space.sync = true
	loco_blend_space.min_space = Vector2(-1.1, -1.1)
	loco_blend_space.max_space = Vector2(1.1, 1.1)
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_idle"), Vector2(0.0, 0.0))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_walk_fwd"), Vector2(0.0, 0.45))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_run_fwd"), Vector2(0.0, 1.0))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_run_back"), Vector2(0.0, -0.80))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_strafe_l"), Vector2(-0.85, 0.0))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_strafe_r"), Vector2(0.85, 0.0))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_run_fwd_l"), Vector2(-0.70, 0.70))
	loco_blend_space.add_blend_point(_make_anim_node(&"loco_run_fwd_r"), Vector2(0.70, 0.70))
	loco_bt.add_node(&"BlendSpace", loco_blend_space, Vector2(-240, 0))
	var loco_scale := AnimationNodeTimeScale.new()
	loco_bt.add_node(&"LocoScale", loco_scale, Vector2(60, 0))
	loco_bt.connect_node(&"LocoScale", 0, &"BlendSpace")
	loco_bt.connect_node(&"output", 0, &"LocoScale")
	state_machine_node.add_node(&"Locomotion", loco_bt, Vector2(0, 0))

	# 2. 5-hit dual-dagger attack states
	for i in range(attack_nodes.size()):
		var entry: Dictionary = attack_nodes[i]
		state_machine_node.add_node(entry["state"] as StringName, _make_anim_node(entry["clip"] as StringName), Vector2(240 + i * 175, -120))

	# 3. Dodge & Hitstun states
	state_machine_node.add_node(&"Dodge", _make_anim_node(&"combat_dodge"), Vector2(260, 140))
	state_machine_node.add_node(&"Hitstun", _make_anim_node(&"combat_hitstun"), Vector2(520, 140))

	# Smooth xfade_time transitions
	_add_xfade(state_machine_node, &"Start", &"Locomotion", 0.0, AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO)
	for i in range(attack_nodes.size()):
		var st_name: StringName = attack_nodes[i]["state"] as StringName
		_add_xfade(state_machine_node, &"Locomotion", st_name, 0.06)
		_add_xfade(state_machine_node, st_name, &"Locomotion", 0.14)
		_add_xfade(state_machine_node, st_name, &"Dodge", 0.05)
		_add_xfade(state_machine_node, &"Dodge", st_name, 0.06)
		_add_xfade(state_machine_node, st_name, &"Hitstun", 0.05)
		if i + 1 < attack_nodes.size():
			_add_xfade(state_machine_node, st_name, attack_nodes[i + 1]["state"] as StringName, 0.07)
	if attack_nodes.size() >= 2:
		var last_st: StringName = attack_nodes[attack_nodes.size() - 1]["state"] as StringName
		var first_st: StringName = attack_nodes[0]["state"] as StringName
		_add_xfade(state_machine_node, last_st, first_st, 0.07)

	_add_xfade(state_machine_node, &"Locomotion", &"Dodge", 0.05)
	_add_xfade(state_machine_node, &"Dodge", &"Locomotion", 0.12)
	_add_xfade(state_machine_node, &"Locomotion", &"Hitstun", 0.05)
	_add_xfade(state_machine_node, &"Dodge", &"Hitstun", 0.05)
	_add_xfade(state_machine_node, &"Hitstun", &"Dodge", 0.05)
	_add_xfade(state_machine_node, &"Hitstun", &"Locomotion", 0.12)

	blend_tree.add_node(&"StateMachine", state_machine_node, Vector2(-240, 0))
	var ts_node := AnimationNodeTimeScale.new()
	blend_tree.add_node(&"TimeScale", ts_node, Vector2(60, 0))
	blend_tree.connect_node(&"TimeScale", 0, &"StateMachine")
	blend_tree.connect_node(&"output", 0, &"TimeScale")

	anim_tree.tree_root = blend_tree
	anim_tree.active = true
	anim_tree.set(&"parameters/TimeScale/scale", 1.0)
	anim_tree.set(&"parameters/StateMachine/Locomotion/LocoScale/scale", 1.0)
	playback = anim_tree.get(&"parameters/StateMachine/playback") as AnimationNodeStateMachinePlayback

	_connect_fsm_signals()

func _connect_fsm_signals() -> void:
	if combat_fsm == null:
		return
	if not combat_fsm.attack_started.is_connected(_on_attack_started):
		combat_fsm.attack_started.connect(_on_attack_started)
	if not combat_fsm.dodge_started.is_connected(_on_dodge_started):
		combat_fsm.dodge_started.connect(_on_dodge_started)
	if not combat_fsm.hitstun_started.is_connected(_on_hitstun_started):
		combat_fsm.hitstun_started.connect(_on_hitstun_started)
	if not combat_fsm.state_changed.is_connected(_on_state_changed):
		combat_fsm.state_changed.connect(_on_state_changed)
	if not combat_fsm.hitstop_triggered.is_connected(_on_hitstop_triggered):
		combat_fsm.hitstop_triggered.connect(_on_hitstop_triggered)

func _on_attack_started(attack: AttackData) -> void:
	if playback == null or attack == null:
		return
	var st_name: StringName = _attack_state_map.get(attack.animation_name, &"Attack1") as StringName
	playback.travel(st_name)

func _on_dodge_started(_dir: Vector3, _is_roll: bool) -> void:
	if playback != null:
		playback.travel(&"Dodge")

func _on_hitstun_started(_dur: float) -> void:
	if playback != null:
		playback.travel(&"Hitstun")

func _on_state_changed(_old_state: CombatStateMachine.State, new_state: CombatStateMachine.State) -> void:
	if new_state == CombatStateMachine.State.IDLE and playback != null:
		playback.travel(&"Locomotion")

func _on_hitstop_triggered(_dur: float, _trauma: float) -> void:
	if anim_tree != null:
		anim_tree.set(&"parameters/TimeScale/scale", 0.0)

func sync_time_scale() -> void:
	if anim_tree == null or combat_fsm == null:
		return
	var target_scale: float = 0.0 if combat_fsm.hitstop_timer > 0.0 else 1.0
	anim_tree.set(&"parameters/TimeScale/scale", target_scale)

func update_locomotion(local_move: Vector2, ground_speed: float, move_speed_ref: float, delta: float) -> void:
	if anim_tree == null:
		return
	var dt: float = maxf(0.0, delta)
	var blend_alpha: float = 1.0 - exp(-12.0 * dt)
	_loco_blend_smooth = _loco_blend_smooth.lerp(local_move.limit_length(1.0), blend_alpha)
	anim_tree.set(&"parameters/StateMachine/Locomotion/BlendSpace/blend_position", _loco_blend_smooth)

	var spd_norm: float = ground_speed / maxf(0.1, move_speed_ref)
	var target_scale: float = clampf(spd_norm * 1.15, 0.62, 1.42) if spd_norm > 0.06 else 1.0
	var scale_alpha: float = 1.0 - exp(-10.0 * dt)
	_loco_scale_smooth = lerpf(_loco_scale_smooth, target_scale, scale_alpha)
	anim_tree.set(&"parameters/StateMachine/Locomotion/LocoScale/scale", _loco_scale_smooth)

func update_body_lean(local_move: Vector2, turn_rate: float, delta: float) -> void:
	if hero_rig_node == null or not is_instance_valid(hero_rig_node):
		return
	var is_idle_loco: bool = (combat_fsm == null or combat_fsm.current_state == CombatStateMachine.State.IDLE)
	# spine.x < 0 pitches forward (-Z)
	var target_pitch_deg: float = clampf(-local_move.y * 8.0, -4.5, 4.5) if is_idle_loco else 0.0
	var target_roll_deg: float = clampf(-local_move.x * 8.0 + turn_rate * 7.0, -10.0, 10.0) if is_idle_loco else 0.0
	var alpha: float = 1.0 - exp(-10.0 * maxf(0.0, delta))
	_lean_pitch_smooth = lerpf(_lean_pitch_smooth, target_pitch_deg, alpha)
	_lean_roll_smooth = lerpf(_lean_roll_smooth, target_roll_deg, alpha)
	hero_rig_node.rotation.x = deg_to_rad(_lean_pitch_smooth)
	hero_rig_node.rotation.z = deg_to_rad(_lean_roll_smooth)

func consume_root_motion_velocity(actor_basis: Basis, delta: float) -> Vector3:
	if anim_tree == null or not anim_tree.active:
		return Vector3.ZERO
	var rm_local: Vector3 = anim_tree.get_root_motion_position()
	var rm_world: Vector3 = actor_basis * rm_local
	rm_world.y = 0.0
	return rm_world / maxf(delta, 0.0001)

func set_tree_active(enabled: bool) -> void:
	if anim_tree != null and anim_tree.active != enabled:
		anim_tree.active = enabled

func get_current_node() -> StringName:
	if playback == null:
		return &""
	return playback.get_current_node()

func _make_anim_node(clip_name: StringName) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = clip_name
	return n

func _add_xfade(sm: AnimationNodeStateMachine, from_node: StringName, to_node: StringName, xfade: float, adv_mode: int = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED) -> void:
	var tr := AnimationNodeStateMachineTransition.new()
	tr.xfade_time = xfade
	tr.advance_mode = adv_mode
	sm.add_transition(from_node, to_node, tr)

func _add_rot_track(anim: Animation, path: String, times: Array[float], degs: Array[Vector3], trans: Array[float]) -> void:
	var tr: int = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(tr, NodePath(path))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	for i in range(times.size()):
		var q: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(degs[i].x), deg_to_rad(degs[i].y), deg_to_rad(degs[i].z)))
		anim.rotation_track_insert_key(tr, times[i], q)
		anim.track_set_key_transition(tr, i, trans[i])

func _add_pos_track(anim: Animation, path: String, times: Array[float], pts: Array[Vector3], trans: Array[float]) -> void:
	var tr: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tr, NodePath(path))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	for i in range(times.size()):
		anim.position_track_insert_key(tr, times[i], pts[i])
		anim.track_set_key_transition(tr, i, trans[i])

func _build_loco_idle() -> Animation:
	# Alert dual-dagger assassin ready stance: blades held OUT & FORWARD, shoulders relaxed wide!
	var a := Animation.new()
	a.length = 1.2
	a.loop_mode = Animation.LOOP_LINEAR
	var ts: Array[float] = [0.0, 0.6, 1.2]
	var trs: Array[float] = [-2.0, -2.0, -2.0]
	_add_pos_track(a, PELVIS_PATH, ts, [Vector3(0, 0.89, 0), Vector3(0, 0.87, 0), Vector3(0, 0.89, 0)], trs)
	_add_pos_track(a, ROOT_MOTION_PATH, [0.0, 1.2], [Vector3.ZERO, Vector3.ZERO], [-1.0, -1.0])
	_add_rot_track(a, SPINE_PATH, ts, [Vector3(-8, -10, 0), Vector3(-11, -7, 0), Vector3(-8, -10, 0)], trs)
	_add_rot_track(a, CHEST_PATH, ts, [Vector3(-4, -6, 0), Vector3(-6, -4, 0), Vector3(-4, -6, 0)], trs)
	_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(28, -10, 26), Vector3(24, -14, 28)], trs)
	_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(58, 0, 0), Vector3(52, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(32, 10, -24), Vector3(28, 14, -26)], trs)
	_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(54, 0, 0), Vector3(60, 0, 0), Vector3(54, 0, 0)], trs)
	_add_rot_track(a, HIP_L_PATH, ts, [Vector3(14, 6, -6), Vector3(17, 6, -6), Vector3(14, 6, -6)], trs)
	_add_rot_track(a, KNEE_L_PATH, ts, [Vector3(-20, 0, 0), Vector3(-24, 0, 0), Vector3(-20, 0, 0)], trs)
	_add_rot_track(a, HIP_R_PATH, ts, [Vector3(-12, -6, 6), Vector3(-15, -6, 6), Vector3(-12, -6, 6)], trs)
	_add_rot_track(a, KNEE_R_PATH, ts, [Vector3(-18, 0, 0), Vector3(-22, 0, 0), Vector3(-18, 0, 0)], trs)
	return a

func _build_loco_walk() -> Animation:
	var a := Animation.new()
	a.length = GAIT_LEN
	a.loop_mode = Animation.LOOP_LINEAR
	var h: float = GAIT_LEN * 0.5
	var ts: Array[float] = [0.0, h, GAIT_LEN]
	var trs: Array[float] = [-2.0, -2.0, -2.0]
	_add_pos_track(a, PELVIS_PATH, [0.0, h * 0.5, h, h * 1.5, GAIT_LEN], [Vector3(0, 0.88, 0), Vector3(0, 0.905, 0), Vector3(0, 0.88, 0), Vector3(0, 0.905, 0), Vector3(0, 0.88, 0)], [-2.0, -2.0, -2.0, -2.0, -2.0])
	_add_pos_track(a, ROOT_MOTION_PATH, [0.0, GAIT_LEN], [Vector3.ZERO, Vector3.ZERO], [-1.0, -1.0])
	_add_rot_track(a, SPINE_PATH, ts, [Vector3(-10, -5, 0), Vector3(-10, 5, 0), Vector3(-10, -5, 0)], trs)
	_add_rot_track(a, CHEST_PATH, ts, [Vector3(-5, -4, 0), Vector3(-5, 4, 0), Vector3(-5, -4, 0)], trs)
	_add_rot_track(a, HIP_L_PATH, ts, [Vector3(24, 0, -4), Vector3(-18, 0, -4), Vector3(24, 0, -4)], trs)
	_add_rot_track(a, KNEE_L_PATH, ts, [Vector3(-16, 0, 0), Vector3(-32, 0, 0), Vector3(-16, 0, 0)], trs)
	_add_rot_track(a, HIP_R_PATH, ts, [Vector3(-18, 0, 4), Vector3(24, 0, 4), Vector3(-18, 0, 4)], trs)
	_add_rot_track(a, KNEE_R_PATH, ts, [Vector3(-32, 0, 0), Vector3(-16, 0, 0), Vector3(-32, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(14, 12, -24), Vector3(34, 12, -24), Vector3(14, 12, -24)], trs)
	_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(46, 0, 0), Vector3(54, 0, 0), Vector3(46, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(34, -12, 24), Vector3(14, -12, 24), Vector3(34, -12, 24)], trs)
	_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(54, 0, 0), Vector3(46, 0, 0), Vector3(54, 0, 0)], trs)
	return a

func _build_loco_run(dir_sign: float, bank_deg: float) -> Animation:
	var a := Animation.new()
	a.length = GAIT_LEN
	a.loop_mode = Animation.LOOP_LINEAR
	var h: float = GAIT_LEN * 0.5
	var ts: Array[float] = [0.0, h, GAIT_LEN]
	var trs: Array[float] = [-2.0, -2.0, -2.0]
	var lean: float = -18.0 if dir_sign > 0.0 else 6.0
	_add_pos_track(a, PELVIS_PATH, [0.0, h * 0.5, h, h * 1.5, GAIT_LEN], [Vector3(0, 0.85, 0), Vector3(0, 0.90, 0), Vector3(0, 0.85, 0), Vector3(0, 0.90, 0), Vector3(0, 0.85, 0)], [-2.0, -2.0, -2.0, -2.0, -2.0])
	_add_pos_track(a, ROOT_MOTION_PATH, [0.0, GAIT_LEN], [Vector3.ZERO, Vector3.ZERO], [-1.0, -1.0])
	_add_rot_track(a, SPINE_PATH, ts, [Vector3(lean, -10 * dir_sign, -bank_deg), Vector3(lean, 10 * dir_sign, -bank_deg), Vector3(lean, -10 * dir_sign, -bank_deg)], trs)
	_add_rot_track(a, CHEST_PATH, ts, [Vector3(lean * 0.45, -7 * dir_sign, -bank_deg * 0.4), Vector3(lean * 0.45, 7 * dir_sign, -bank_deg * 0.4), Vector3(lean * 0.45, -7 * dir_sign, -bank_deg * 0.4)], trs)
	_add_rot_track(a, HIP_L_PATH, ts, [Vector3(44 * dir_sign, 0, -4), Vector3(-34 * dir_sign, 0, -4), Vector3(44 * dir_sign, 0, -4)], trs)
	_add_rot_track(a, KNEE_L_PATH, ts, [Vector3(-22, 0, 0), Vector3(-56, 0, 0), Vector3(-22, 0, 0)], trs)
	_add_rot_track(a, HIP_R_PATH, ts, [Vector3(-34 * dir_sign, 0, 4), Vector3(44 * dir_sign, 0, 4), Vector3(-34 * dir_sign, 0, 4)], trs)
	_add_rot_track(a, KNEE_R_PATH, ts, [Vector3(-56, 0, 0), Vector3(-22, 0, 0), Vector3(-56, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(-18 * dir_sign, 10, -28), Vector3(40 * dir_sign, 10, -26), Vector3(-18 * dir_sign, 10, -28)], trs)
	_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(48, 0, 0), Vector3(64, 0, 0), Vector3(48, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(40 * dir_sign, -10, 26), Vector3(-18 * dir_sign, -10, 28), Vector3(40 * dir_sign, -10, 26)], trs)
	_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(64, 0, 0), Vector3(48, 0, 0), Vector3(64, 0, 0)], trs)
	return a

func _build_loco_strafe(side_sign: float) -> Animation:
	var a := Animation.new()
	a.length = GAIT_LEN
	a.loop_mode = Animation.LOOP_LINEAR
	var h: float = GAIT_LEN * 0.5
	var ts: Array[float] = [0.0, h, GAIT_LEN]
	var trs: Array[float] = [-2.0, -2.0, -2.0]
	_add_pos_track(a, PELVIS_PATH, ts, [Vector3(0, 0.85, 0), Vector3(0, 0.895, 0), Vector3(0, 0.85, 0)], trs)
	_add_pos_track(a, ROOT_MOTION_PATH, [0.0, GAIT_LEN], [Vector3.ZERO, Vector3.ZERO], [-1.0, -1.0])
	_add_rot_track(a, SPINE_PATH, ts, [Vector3(-10, 0, -12 * side_sign), Vector3(-10, 0, -8 * side_sign), Vector3(-10, 0, -12 * side_sign)], trs)
	_add_rot_track(a, HIP_L_PATH, ts, [Vector3(16, 0, -22 * side_sign), Vector3(8, 0, 6 * side_sign), Vector3(16, 0, -22 * side_sign)], trs)
	_add_rot_track(a, KNEE_L_PATH, ts, [Vector3(-24, 0, 0), Vector3(-14, 0, 0), Vector3(-24, 0, 0)], trs)
	_add_rot_track(a, HIP_R_PATH, ts, [Vector3(8, 0, 6 * side_sign), Vector3(16, 0, -22 * side_sign), Vector3(8, 0, 6 * side_sign)], trs)
	_add_rot_track(a, KNEE_R_PATH, ts, [Vector3(-14, 0, 0), Vector3(-24, 0, 0), Vector3(-14, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(28, -10, 26), Vector3(24, -14, 28)], trs)
	_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(58, 0, 0), Vector3(52, 0, 0)], trs)
	_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 10, -26), Vector3(24, 14, -28), Vector3(28, 10, -26)], trs)
	_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(58, 0, 0), Vector3(52, 0, 0), Vector3(58, 0, 0)], trs)
	return a

func _build_dagger_attack_anim(atk: AttackData, combo_idx: int) -> Animation:
	var w: float = maxf(0.05, atk.windup_time)
	var act: float = maxf(0.05, atk.active_time)
	var rec: float = maxf(0.08, atk.recovery_time)
	var total: float = w + act + rec

	var a := Animation.new()
	a.length = total
	a.loop_mode = Animation.LOOP_NONE

	# Fast assassin curves (AGENTS.md §1):
	# - key 0->1 (Windup): 2.0 (tight coil anticipation)
	# - key 1->2 (Active): 0.22 (razor-fast ease-out slash!)
	# - key 2->3->4 (Recovery): -2.0 / -1.8 (smooth ease-in-out overshoot & settle)
	var ts: Array[float] = [0.0, w, w + act, w + act + rec * 0.35, total]
	var trs: Array[float] = [2.0, 0.22, -2.0, -1.8, -2.0]

	var rm_table: Array[float] = [-0.55, -0.65, -0.85, -0.95, -1.35]
	var rm_dist: float = rm_table[mini(combo_idx, rm_table.size() - 1)]
	_add_pos_track(a, ROOT_MOTION_PATH, ts, [
		Vector3.ZERO,
		Vector3(0.0, 0.0, 0.06),
		Vector3(0.0, 0.0, rm_dist),
		Vector3(0.0, 0.0, rm_dist * 1.06),
		Vector3(0.0, 0.0, rm_dist * 1.06),
	], trs)

	var pelv_low: float = 0.78 if combo_idx == 3 else 0.80
	_add_pos_track(a, PELVIS_PATH, ts, [
		Vector3(0, 0.89, 0),
		Vector3(0, 0.83, 0),
		Vector3(0, pelv_low, 0),
		Vector3(0, 0.85, 0),
		Vector3(0, 0.89, 0),
	], trs)

	match combo_idx % 5:
		0:
			# Dagger 1: Right inward horizontal whip (R->L)
			_add_rot_track(a, SPINE_PATH, ts, [Vector3(-8, -10, 0), Vector3(-10, -44, 4), Vector3(-18, 48, -6), Vector3(-14, 54, -4), Vector3(-8, -10, 0)], trs)
			_add_rot_track(a, CHEST_PATH, ts, [Vector3(-4, -6, 0), Vector3(-6, -32, 2), Vector3(-12, 34, -4), Vector3(-8, 40, -2), Vector3(-4, -6, 0)], trs)
			_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(84, -74, 48), Vector3(68, 76, 30), Vector3(58, 82, 26), Vector3(24, -14, 28)], trs)
			_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(44, 0, 0), Vector3(12, 0, 0), Vector3(18, 0, 0), Vector3(52, 0, 0)], trs)
			_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(36, 26, -24), Vector3(-24, -18, -26), Vector3(-18, -14, -24), Vector3(28, 14, -26)], trs)
			_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(54, 0, 0), Vector3(62, 0, 0), Vector3(34, 0, 0), Vector3(38, 0, 0), Vector3(54, 0, 0)], trs)
		1:
			# Dagger 2: Left reverse cross-slash (L->R)
			_add_rot_track(a, SPINE_PATH, ts, [Vector3(-8, -10, 0), Vector3(-12, 44, -6), Vector3(-16, -48, 6), Vector3(-12, -54, 4), Vector3(-8, -10, 0)], trs)
			_add_rot_track(a, CHEST_PATH, ts, [Vector3(-4, -6, 0), Vector3(-8, 32, -4), Vector3(-10, -34, 4), Vector3(-6, -40, 2), Vector3(-4, -6, 0)], trs)
			_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(84, 74, -48), Vector3(68, -76, -30), Vector3(58, -82, -26), Vector3(28, 14, -26)], trs)
			_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(54, 0, 0), Vector3(44, 0, 0), Vector3(12, 0, 0), Vector3(18, 0, 0), Vector3(54, 0, 0)], trs)
			_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(-24, -20, 26), Vector3(36, 18, 26), Vector3(32, 14, 24), Vector3(24, -14, 28)], trs)
			_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(34, 0, 0), Vector3(58, 0, 0), Vector3(52, 0, 0), Vector3(52, 0, 0)], trs)
		2:
			# Dagger 3: Twin X-scissor rip
			_add_rot_track(a, SPINE_PATH, ts, [Vector3(-8, -10, 0), Vector3(10, 0, 0), Vector3(-24, 0, 0), Vector3(-28, 0, 0), Vector3(-8, -10, 0)], trs)
			_add_rot_track(a, CHEST_PATH, ts, [Vector3(-4, -6, 0), Vector3(8, 0, 0), Vector3(-18, 0, 0), Vector3(-22, 0, 0), Vector3(-4, -6, 0)], trs)
			_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(114, -48, 56), Vector3(52, 74, 34), Vector3(46, 80, 38), Vector3(24, -14, 28)], trs)
			_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(68, 0, 0), Vector3(10, 0, 0), Vector3(16, 0, 0), Vector3(52, 0, 0)], trs)
			_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(114, 48, -56), Vector3(52, -74, -34), Vector3(46, -80, -38), Vector3(28, 14, -26)], trs)
			_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(54, 0, 0), Vector3(68, 0, 0), Vector3(10, 0, 0), Vector3(16, 0, 0), Vector3(54, 0, 0)], trs)
		3:
			# Dagger 4: Spinning twin-blade cyclone
			_add_rot_track(a, SPINE_PATH, ts, [Vector3(-10, -10, 0), Vector3(-16, -60, 8), Vector3(-18, 66, -8), Vector3(-14, 74, -6), Vector3(-8, -10, 0)], trs)
			_add_rot_track(a, CHEST_PATH, ts, [Vector3(-6, -6, 0), Vector3(-10, -44, 6), Vector3(-12, 52, -6), Vector3(-8, 58, -4), Vector3(-4, -6, 0)], trs)
			_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(78, -58, 76), Vector3(74, 64, 72), Vector3(68, 72, 64), Vector3(24, -14, 28)], trs)
			_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(18, 0, 0), Vector3(12, 0, 0), Vector3(18, 0, 0), Vector3(52, 0, 0)], trs)
			_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(78, 58, -76), Vector3(74, -64, -72), Vector3(68, -72, -64), Vector3(28, 14, -26)], trs)
			_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(54, 0, 0), Vector3(18, 0, 0), Vector3(12, 0, 0), Vector3(18, 0, 0), Vector3(54, 0, 0)], trs)
		_:
			# Dagger 5: Dual lunge execution stab & tear
			_add_rot_track(a, SPINE_PATH, ts, [Vector3(-8, -10, 0), Vector3(14, 0, 0), Vector3(-30, 0, 0), Vector3(-34, 0, 0), Vector3(-8, -10, 0)], trs)
			_add_rot_track(a, CHEST_PATH, ts, [Vector3(-4, -6, 0), Vector3(12, 0, 0), Vector3(-24, 0, 0), Vector3(-28, 0, 0), Vector3(-4, -6, 0)], trs)
			_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(42, -52, 42), Vector3(92, 42, 22), Vector3(88, 62, 34), Vector3(24, -14, 28)], trs)
			_add_rot_track(a, ELBOW_R_PATH, ts, [Vector3(52, 0, 0), Vector3(76, 0, 0), Vector3(6, 0, 0), Vector3(14, 0, 0), Vector3(52, 0, 0)], trs)
			_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(42, 52, -42), Vector3(92, -42, -22), Vector3(88, -62, -34), Vector3(28, 14, -26)], trs)
			_add_rot_track(a, ELBOW_L_PATH, ts, [Vector3(54, 0, 0), Vector3(76, 0, 0), Vector3(6, 0, 0), Vector3(14, 0, 0), Vector3(54, 0, 0)], trs)

	_add_rot_track(a, HIP_L_PATH, ts, [Vector3(14, 0, -6), Vector3(28, 0, -6), Vector3(46, 0, -6), Vector3(38, 0, -6), Vector3(14, 0, -6)], trs)
	_add_rot_track(a, KNEE_L_PATH, ts, [Vector3(-20, 0, 0), Vector3(-34, 0, 0), Vector3(-52, 0, 0), Vector3(-44, 0, 0), Vector3(-20, 0, 0)], trs)
	_add_rot_track(a, HIP_R_PATH, ts, [Vector3(-12, 0, 6), Vector3(-24, 0, 6), Vector3(-36, 0, 6), Vector3(-30, 0, 6), Vector3(-12, 0, 6)], trs)
	_add_rot_track(a, KNEE_R_PATH, ts, [Vector3(-18, 0, 0), Vector3(-24, 0, 0), Vector3(-30, 0, 0), Vector3(-24, 0, 0), Vector3(-18, 0, 0)], trs)
	return a

func _build_dodge_anim(dur: float) -> Animation:
	var d: float = maxf(0.16, dur)
	var a := Animation.new()
	a.length = d
	a.loop_mode = Animation.LOOP_NONE
	var ts: Array[float] = [0.0, d * 0.25, d * 0.72, d]
	var trs: Array[float] = [0.25, -2.0, -2.0, -2.0]
	_add_pos_track(a, ROOT_MOTION_PATH, ts, [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], trs)
	_add_pos_track(a, PELVIS_PATH, ts, [Vector3(0, 0.89, 0), Vector3(0, 0.72, 0), Vector3(0, 0.78, 0), Vector3(0, 0.89, 0)], trs)
	_add_rot_track(a, SPINE_PATH, ts, [Vector3(-10, 0, 0), Vector3(-38, 0, 0), Vector3(-24, 0, 0), Vector3(-8, -10, 0)], trs)
	_add_rot_track(a, HIP_L_PATH, ts, [Vector3(14, 0, -6), Vector3(58, 0, -6), Vector3(36, 0, -6), Vector3(14, 0, -6)], trs)
	_add_rot_track(a, KNEE_L_PATH, ts, [Vector3(-20, 0, 0), Vector3(-68, 0, 0), Vector3(-42, 0, 0), Vector3(-20, 0, 0)], trs)
	_add_rot_track(a, HIP_R_PATH, ts, [Vector3(-12, 0, 6), Vector3(-44, 0, 6), Vector3(-26, 0, 6), Vector3(-12, 0, 6)], trs)
	return a

func _build_hitstun_anim(dur: float) -> Animation:
	var d: float = maxf(0.18, dur)
	var a := Animation.new()
	a.length = d
	a.loop_mode = Animation.LOOP_NONE
	var ts: Array[float] = [0.0, d * 0.22, d * 0.65, d]
	var trs: Array[float] = [0.28, -2.0, -2.0, -2.0]
	_add_pos_track(a, ROOT_MOTION_PATH, ts, [Vector3.ZERO, Vector3(0, 0, 0.25), Vector3(0, 0, 0.34), Vector3(0, 0, 0.34)], trs)
	_add_pos_track(a, PELVIS_PATH, ts, [Vector3(0, 0.89, 0), Vector3(0, 0.83, 0), Vector3(0, 0.86, 0), Vector3(0, 0.89, 0)], trs)
	_add_rot_track(a, SPINE_PATH, ts, [Vector3(-8, 0, 0), Vector3(24, -14, 10), Vector3(12, -8, 4), Vector3(-8, -10, 0)], trs)
	_add_rot_track(a, SHOULDER_R_PATH, ts, [Vector3(24, -14, 28), Vector3(64, -36, 48), Vector3(34, -18, 32), Vector3(24, -14, 28)], trs)
	_add_rot_track(a, SHOULDER_L_PATH, ts, [Vector3(28, 14, -26), Vector3(54, 34, -44), Vector3(28, 18, -30), Vector3(28, 14, -26)], trs)
	return a

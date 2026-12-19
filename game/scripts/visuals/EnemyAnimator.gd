extends RefCounted
class_name EnemyAnimator

## Full articulated keyframe + procedural animation engine for all 10 enemy archetypes & 3 bosses.
## Rig keys: root, body, lid, l_arm, r_arm, l_leg, r_leg, wings (Array[Node3D]).
## Convention: -Z = FRONT, +Z = BACK. arm.x > 0 swings forward/up; l_arm.z < 0 flares left (-X); r_arm.z > 0 flares right (+X).

const TRACKS: Dictionary = {
	# --- Windup telegraphs (distinct per attack archetype) ---
	"windup_punch": [
		[0.0, {"bx": -4, "by": 0, "bz": 10, "rx": -22, "rz": 26, "lx": 18, "lz": -16, "llx": 16, "rlx": -14, "lid": 28}],
		[0.65, {"bx": -10, "by": -24, "bz": 0, "rx": -68, "rz": 38, "lx": 28, "lz": -22, "llx": 22, "rlx": -22, "lid": 48}],
		[1.0, {"bx": -12, "by": -32, "bz": 0, "rx": -85, "rz": 42, "lx": 34, "lz": -26, "llx": 26, "rlx": -26, "lid": 56}],
	],
	"windup_slam": [
		[0.0, {"bx": -10, "by": 0, "bz": 0, "lx": 95, "lz": -24, "rx": 95, "rz": 24, "llx": -16, "rlx": -16, "lid": 62, "py": 0.10}],
		[0.7, {"bx": -22, "by": 0, "bz": 0, "lx": 148, "lz": -16, "rx": 148, "rz": 16, "llx": -28, "rlx": -28, "lid": 84, "py": 0.24}],
		[1.0, {"bx": -26, "by": 0, "bz": 0, "lx": 156, "lz": -12, "rx": 156, "rz": 12, "llx": -30, "rlx": -30, "lid": 88, "py": 0.26}],
	],
	"windup_charge": [
		[0.0, {"bx": 18, "by": 0, "bz": 0, "lx": -45, "lz": -28, "rx": -45, "rz": 28, "llx": 30, "rlx": -30, "lid": 44, "py": -0.08}],
		[1.0, {"bx": 30, "by": 0, "bz": 0, "lx": -68, "lz": -36, "rx": -68, "rz": 36, "llx": 42, "rlx": -40, "lid": 68, "py": -0.14}],
	],
	"windup_sweep": [
		[0.0, {"bx": 6, "by": 38, "bz": 0, "rx": 48, "rz": 68, "lx": -26, "lz": -34, "llx": 18, "rlx": -18, "lid": 52}],
		[1.0, {"bx": 10, "by": 62, "bz": -6, "rx": 64, "rz": 88, "lx": -34, "lz": -42, "llx": 24, "rlx": -24, "lid": 72}],
	],
	"windup_summon": [
		[0.0, {"bx": -14, "by": 0, "bz": 0, "lx": 115, "lz": -34, "rx": 115, "rz": 34, "llx": -10, "rlx": -10, "lid": 78, "py": 0.16}],
		[0.5, {"bx": -22, "by": 10, "bz": 0, "lx": 142, "lz": -18, "rx": 142, "rz": 18, "llx": -14, "rlx": -14, "lid": 92, "py": 0.30}],
		[1.0, {"bx": -24, "by": -10, "bz": 0, "lx": 148, "lz": -22, "rx": 148, "rz": 22, "llx": -16, "rlx": -16, "lid": 96, "py": 0.34}],
	],
	# --- Normal Enemy & Archetype Attacks ---
	"atk_punch_l": [
		[0.0, {"bx": 8, "by": 28, "bz": 0, "lx": -50, "lz": -24, "rx": 16, "rz": 24, "llx": -22, "rlx": 24, "lid": 46}],
		[0.35, {"bx": 22, "by": -38, "bz": -6, "lx": 118, "lz": 18, "rx": -32, "rz": 28, "llx": 30, "rlx": -28, "lid": 72, "pz": -0.18}],
		[1.0, {"bx": 10, "by": -16, "bz": 0, "lx": 42, "lz": -12, "rx": -10, "rz": 22, "llx": 14, "rlx": -14, "lid": 28, "pz": -0.05}],
	],
	"atk_punch_r": [
		[0.0, {"bx": 8, "by": -28, "bz": 0, "rx": -50, "rz": 24, "lx": 16, "lz": -24, "llx": 24, "rlx": -22, "lid": 46}],
		[0.35, {"bx": 22, "by": 38, "bz": 6, "rx": 118, "rz": -18, "lx": -32, "lz": -28, "llx": -28, "rlx": 30, "lid": 72, "pz": -0.18}],
		[1.0, {"bx": 10, "by": 16, "bz": 0, "rx": 42, "rz": 12, "lx": -10, "lz": -22, "llx": -14, "rlx": 14, "lid": 28, "pz": -0.05}],
	],
	"atk_slam": [
		[0.0, {"bx": -22, "by": 0, "bz": 0, "lx": 148, "lz": -14, "rx": 148, "rz": 14, "llx": -24, "rlx": -24, "lid": 84, "py": 0.22}],
		[0.38, {"bx": 34, "by": 0, "bz": 0, "lx": 36, "lz": -8, "rx": 36, "rz": 8, "llx": 34, "rlx": 34, "lid": 18, "py": -0.18, "pz": -0.12}],
		[1.0, {"bx": 14, "by": 0, "bz": 0, "lx": 16, "lz": -14, "rx": 16, "rz": 14, "llx": 16, "rlx": 16, "lid": 10, "py": -0.04}],
	],
	"atk_shield_bash": [
		[0.0, {"bx": 12, "by": -22, "bz": 0, "lx": 62, "lz": 18, "rx": -32, "rz": 26, "llx": -24, "rlx": 28, "lid": 36, "pz": 0.12}],
		[0.35, {"bx": 26, "by": 18, "bz": 8, "lx": 84, "lz": 26, "rx": 28, "rz": 34, "llx": 32, "rlx": -34, "lid": 62, "pz": -0.26}],
		[1.0, {"bx": 10, "by": 8, "bz": 0, "lx": 44, "lz": 8, "rx": 0, "rz": 20, "llx": 12, "rlx": -12, "lid": 22}],
	],
	"atk_assassin_cross": [
		[0.0, {"bx": 16, "by": 32, "bz": 0, "lx": 96, "lz": -52, "rx": 96, "rz": 52, "llx": -28, "rlx": 28, "lid": 58, "py": 0.14}],
		[0.35, {"bx": 28, "by": -24, "bz": 0, "lx": 86, "lz": 42, "rx": 86, "rz": -42, "llx": 34, "rlx": -34, "lid": 76, "py": 0.04, "pz": -0.22}],
		[0.68, {"bx": 22, "by": 0, "bz": 0, "lx": 28, "lz": -64, "rx": 28, "rz": 64, "llx": 22, "rlx": -22, "lid": 48, "pz": -0.14}],
		[1.0, {"bx": 8, "by": 0, "bz": 0, "lx": 12, "lz": -22, "rx": 12, "rz": 22, "llx": 8, "rlx": -8, "lid": 16}],
	],
	"atk_whip_lash": [
		[0.0, {"bx": -10, "by": -46, "bz": 0, "lx": 52, "lz": -54, "rx": -32, "rz": 38, "llx": 20, "rlx": -20, "lid": 44}],
		[0.42, {"bx": 18, "by": 62, "bz": 10, "lx": 102, "lz": 26, "rx": 78, "rz": -18, "llx": -24, "rlx": 26, "lid": 68, "pz": -0.16}],
		[1.0, {"bx": 8, "by": 14, "bz": 0, "lx": 24, "lz": -20, "rx": 18, "rz": 20, "llx": 10, "rlx": -10, "lid": 22}],
	],
	"atk_spit": [
		[0.0, {"bx": -22, "by": 0, "bz": 0, "lx": -28, "lz": -26, "rx": -28, "rz": 26, "lid": 72, "py": 0.06}],
		[0.36, {"bx": 28, "by": 0, "bz": 0, "lx": 36, "lz": -44, "rx": 36, "rz": 44, "lid": 96, "py": -0.06, "pz": -0.14}],
		[1.0, {"bx": 6, "by": 0, "bz": 0, "lx": 0, "lz": -20, "rx": 0, "rz": 20, "lid": 24}],
	],
	# --- Bosses Choreographed Combos ---
	"atk_warden_sweep": [
		[0.0, {"bx": 10, "by": 58, "bz": 0, "rx": 74, "rz": 84, "lx": -28, "lz": -36, "llx": 22, "rlx": -22, "lid": 66}],
		[0.36, {"bx": 24, "by": -68, "bz": -10, "rx": 88, "rz": -62, "lx": 34, "lz": -26, "llx": -28, "rlx": 32, "lid": 82, "pz": -0.22}],
		[0.72, {"bx": 18, "by": -42, "bz": -4, "rx": 56, "rz": -24, "lx": 18, "lz": -22, "llx": -16, "rlx": 18, "lid": 48, "pz": -0.10}],
		[1.0, {"bx": 8, "by": 0, "bz": 0, "rx": 14, "rz": 24, "lx": 14, "lz": -24, "llx": 0, "rlx": 0, "lid": 24}],
	],
	"atk_warden_chop": [
		[0.0, {"bx": -24, "by": 0, "bz": 0, "rx": 154, "rz": 18, "lx": 134, "lz": -18, "llx": -20, "rlx": -20, "lid": 88, "py": 0.28}],
		[0.35, {"bx": 38, "by": -12, "bz": 0, "rx": 28, "rz": -6, "lx": 22, "lz": 6, "llx": 34, "rlx": 34, "lid": 16, "py": -0.16, "pz": -0.20}],
		[1.0, {"bx": 16, "by": 0, "bz": 0, "rx": 18, "rz": 16, "lx": 18, "lz": -16, "llx": 14, "rlx": 14, "lid": 14}],
	],
	"atk_warden_whirlwind": [
		[0.0, {"bx": 18, "by": 0, "bz": 0, "rx": 78, "rz": 74, "lx": 78, "lz": -74, "llx": 20, "rlx": -20, "lid": 72, "py": 0.12}],
		[0.25, {"bx": 18, "by": 90, "bz": 0, "rx": 82, "rz": 78, "lx": 82, "lz": -78, "llx": -20, "rlx": 20, "lid": 78, "py": 0.14}],
		[0.50, {"bx": 18, "by": 180, "bz": 0, "rx": 82, "rz": 78, "lx": 82, "lz": -78, "llx": 20, "rlx": -20, "lid": 84, "py": 0.14}],
		[0.75, {"bx": 18, "by": 270, "bz": 0, "rx": 82, "rz": 78, "lx": 82, "lz": -78, "llx": -20, "rlx": 20, "lid": 78, "py": 0.14}],
		[1.0, {"bx": 8, "by": 360, "bz": 0, "rx": 16, "rz": 24, "lx": 16, "lz": -24, "llx": 0, "rlx": 0, "lid": 28, "py": 0.0}],
	],
	"atk_warden_quake": [
		[0.0, {"bx": -28, "by": 0, "bz": 0, "lx": 158, "lz": -14, "rx": 158, "rz": 14, "llx": -28, "rlx": -28, "lid": 94, "py": 0.42}],
		[0.38, {"bx": 42, "by": 0, "bz": 0, "lx": 22, "lz": -10, "rx": 22, "rz": 10, "llx": 38, "rlx": 38, "lid": 10, "py": -0.22, "pz": -0.18}],
		[0.72, {"bx": 34, "by": 0, "bz": 0, "lx": 26, "lz": -12, "rx": 26, "rz": 12, "llx": 32, "rlx": 32, "lid": 14, "py": -0.16}],
		[1.0, {"bx": 10, "by": 0, "bz": 0, "lx": 14, "lz": -18, "rx": 14, "rz": 18, "llx": 12, "rlx": 12, "lid": 20}],
	],
	"atk_matriarch_dive": [
		[0.0, {"bx": 28, "by": 0, "bz": 0, "lx": -44, "lz": -68, "rx": -44, "rz": 68, "llx": -34, "rlx": -34, "lid": 62, "py": 0.55}],
		[0.45, {"bx": 46, "by": 0, "bz": 0, "lx": 96, "lz": -28, "rx": 96, "rz": 28, "llx": -48, "rlx": -48, "lid": 88, "py": 0.08, "pz": -0.28}],
		[1.0, {"bx": 14, "by": 0, "bz": 0, "lx": 22, "lz": -36, "rx": 22, "rz": 36, "llx": -18, "rlx": -18, "lid": 34, "py": 0.25}],
	],
	"atk_arch_slam_l": [
		[0.0, {"bx": -16, "by": 32, "bz": 0, "lx": 148, "lz": -22, "rx": -24, "rz": 34, "llx": -20, "rlx": 20, "lid": 76, "py": 0.16}],
		[0.36, {"bx": 34, "by": -36, "bz": -8, "lx": 34, "lz": 12, "rx": -32, "rz": 28, "llx": 32, "rlx": -24, "lid": 24, "py": -0.14, "pz": -0.16}],
		[1.0, {"bx": 12, "by": 0, "bz": 0, "lx": 22, "lz": -18, "rx": 12, "rz": 22, "llx": 10, "rlx": -10, "lid": 22}],
	],
	"atk_arch_slam_r": [
		[0.0, {"bx": -16, "by": -32, "bz": 0, "rx": 148, "lz": -34, "rz": 22, "lx": -24, "llx": 20, "rlx": -20, "lid": 76, "py": 0.16}],
		[0.36, {"bx": 34, "by": 36, "bz": 8, "rx": 34, "rz": -12, "lx": -32, "lz": -28, "llx": -24, "rlx": 32, "lid": 24, "py": -0.14, "pz": -0.16}],
		[1.0, {"bx": 12, "by": 0, "bz": 0, "rx": 22, "rz": 18, "lx": 12, "lz": -22, "llx": -10, "rlx": 10, "lid": 22}],
	],
	"atk_arch_summon": [
		[0.0, {"bx": -20, "by": 0, "bz": 0, "lx": 134, "lz": -24, "rx": 134, "rz": 24, "lid": 86, "py": 0.24}],
		[0.45, {"bx": -28, "by": 0, "bz": 0, "lx": 152, "lz": -38, "rx": 152, "rz": 38, "lid": 98, "py": 0.40}],
		[1.0, {"bx": 8, "by": 0, "bz": 0, "lx": 34, "lz": -28, "rx": 34, "rz": 28, "lid": 36, "py": 0.08}],
	],
	# --- Reactions, Phase Roar, Death ---
	"poise_broken_kneel": [
		[0.0, {"bx": 28, "by": 0, "bz": 0, "lx": -14, "lz": -28, "rx": -14, "rz": 28, "llx": 42, "rlx": -42, "lid": 88, "py": -0.22}],
		[0.5, {"bx": 36, "by": 10, "bz": 6, "lx": -8, "lz": -36, "rx": -8, "rz": 36, "llx": 48, "rlx": -48, "lid": 64, "py": -0.28}],
		[1.0, {"bx": 32, "by": -8, "bz": -6, "lx": -12, "lz": -32, "rx": -12, "rz": 32, "llx": 44, "rlx": -44, "lid": 72, "py": -0.24}],
	],
	"boss_phase_roar": [
		[0.0, {"bx": 22, "by": 0, "bz": 0, "lx": 42, "lz": 22, "rx": 42, "rz": -22, "llx": 20, "rlx": 20, "lid": 22, "py": -0.14}],
		[0.25, {"bx": -30, "by": 0, "bz": 0, "lx": 116, "lz": -58, "rx": 116, "rz": 58, "llx": -22, "rlx": -22, "lid": 96, "py": 0.24}],
		[0.72, {"bx": -26, "by": 6, "bz": 0, "lx": 124, "lz": -64, "rx": 124, "rz": 64, "llx": -20, "rlx": -20, "lid": 94, "py": 0.22}],
		[1.0, {"bx": -8, "by": 0, "bz": 0, "lx": 34, "lz": -28, "rx": 34, "rz": 28, "llx": 0, "rlx": 0, "lid": 42, "py": 0.0}],
	],
	"death_collapse": [
		[0.0, {"bx": -18, "by": 0, "bz": 0, "lx": 62, "lz": -44, "rx": 62, "rz": 44, "llx": -18, "rlx": 18, "lid": 86, "py": 0.06}],
		[0.45, {"bx": 38, "by": 24, "bz": 14, "lx": 18, "lz": -58, "rx": -18, "rz": 58, "llx": 36, "rlx": -36, "lid": 48, "py": -0.26}],
		[1.0, {"bx": 86, "by": 32, "bz": 22, "lx": -14, "lz": -72, "rx": -24, "rz": 72, "llx": 54, "rlx": -28, "lid": 16, "py": -0.68}],
	],
	"windup_delayed_heavy": [
		[0.0, {"bx": -8, "by": 10, "bz": 0, "rx": 64, "rz": 42, "lx": 28, "lz": -28, "llx": 16, "rlx": -14, "lid": 48, "py": 0.04, "pz": 0.06}],
		[0.32, {"bx": -22, "by": 38, "bz": -6, "rx": 136, "rz": 56, "lx": 74, "lz": -30, "llx": -18, "rlx": 16, "lid": 76, "py": 0.16, "pz": 0.16}],
		[0.64, {"bx": -32, "by": 58, "bz": -10, "rx": 168, "rz": 34, "lx": 108, "lz": -24, "llx": -28, "rlx": 22, "lid": 96, "py": 0.28, "pz": 0.22}],
		[0.86, {"bx": 14, "by": -14, "bz": 6, "rx": 92, "rz": 6, "lx": 44, "lz": 12, "llx": 26, "rlx": -22, "lid": 46, "py": -0.02, "pz": -0.14}],
		[1.0, {"bx": 38, "by": -40, "bz": 10, "rx": 28, "rz": -14, "lx": 16, "lz": 22, "llx": 38, "rlx": -34, "lid": 16, "py": -0.14, "pz": -0.28}],
	],
	# --- Continuous 1.0s Regular Mob Swings (smooth athletic motion from start to impact, zero static hold!) ---
	"swing_heavy_1s": [
		[0.0, {"bx": 4, "by": -8, "bz": 0, "rx": 24, "rz": 26, "lx": 20, "lz": -22, "llx": 10, "rlx": -10, "lid": 42, "pz": 0.02}],
		[0.30, {"bx": -16, "by": -44, "bz": -8, "rx": -52, "rz": 56, "lx": 48, "lz": -32, "llx": -18, "rlx": 22, "lid": 64, "py": 0.08, "pz": 0.14}],
		[0.64, {"bx": -26, "by": -68, "bz": -12, "rx": 148, "rz": 62, "lx": 68, "lz": -36, "llx": -28, "rlx": 30, "lid": 88, "py": 0.20, "pz": 0.18}],
		[0.86, {"bx": 14, "by": 18, "bz": 6, "rx": 108, "rz": 12, "lx": -14, "lz": -28, "llx": 24, "rlx": -22, "lid": 56, "py": 0.02, "pz": -0.12}],
		[1.0, {"bx": 34, "by": 52, "bz": 10, "rx": 46, "rz": -24, "lx": -34, "lz": -34, "llx": 36, "rlx": -34, "lid": 22, "py": -0.10, "pz": -0.26}],
	],
	"swing_sweep_1s": [
		[0.0, {"bx": 4, "by": 18, "bz": 0, "rx": 36, "rz": 42, "lx": -10, "lz": -24, "llx": 12, "rlx": -12, "lid": 44, "pz": 0.02}],
		[0.32, {"bx": -10, "by": 54, "bz": -8, "rx": 78, "rz": 76, "lx": -34, "lz": -38, "llx": -22, "rlx": 24, "lid": 68, "py": 0.08, "pz": 0.12}],
		[0.66, {"bx": -16, "by": 78, "bz": -10, "rx": 92, "rz": 88, "lx": -46, "lz": -44, "llx": -26, "rlx": 26, "lid": 90, "py": 0.16, "pz": 0.16}],
		[0.88, {"bx": 16, "by": -28, "bz": 6, "rx": 88, "rz": -18, "lx": 22, "lz": -22, "llx": 22, "rlx": -24, "lid": 58, "py": 0.02, "pz": -0.14}],
		[1.0, {"bx": 26, "by": -72, "bz": 10, "rx": 78, "rz": -62, "lx": 44, "lz": -18, "llx": 32, "rlx": -32, "lid": 26, "py": -0.06, "pz": -0.26}],
	],
	"swing_slam_1s": [
		[0.0, {"bx": -4, "by": 0, "bz": 0, "lx": 44, "lz": -24, "rx": 44, "rz": 24, "llx": -8, "rlx": -8, "lid": 48, "py": 0.02, "pz": 0.02}],
		[0.32, {"bx": -18, "by": 0, "bz": 0, "lx": 112, "lz": -20, "rx": 112, "rz": 20, "llx": -22, "rlx": -22, "lid": 74, "py": 0.16, "pz": 0.12}],
		[0.66, {"bx": -32, "by": 0, "bz": 0, "lx": 164, "lz": -14, "rx": 164, "rz": 14, "llx": -32, "rlx": -32, "lid": 98, "py": 0.34, "pz": 0.18}],
		[0.88, {"bx": 18, "by": 0, "bz": 0, "lx": 76, "lz": -10, "rx": 76, "rz": 10, "llx": 22, "rlx": 22, "lid": 44, "py": -0.02, "pz": -0.14}],
		[1.0, {"bx": 40, "by": 0, "bz": 0, "lx": 24, "lz": -8, "rx": 24, "rz": 8, "llx": 38, "rlx": 38, "lid": 12, "py": -0.18, "pz": -0.26}],
	],
	"swing_thrust_1s": [
		[0.0, {"bx": 8, "by": -10, "bz": 0, "rx": 24, "rz": 20, "lx": 24, "lz": -20, "llx": 14, "rlx": -12, "lid": 46, "pz": 0.02}],
		[0.32, {"bx": -6, "by": -38, "bz": -6, "rx": -28, "rz": 34, "lx": 52, "lz": -28, "llx": -24, "rlx": 24, "lid": 66, "py": -0.04, "pz": 0.16}],
		[0.66, {"bx": 14, "by": -46, "bz": -8, "rx": -44, "rz": 24, "lx": 74, "lz": 18, "llx": -34, "rlx": 32, "lid": 84, "py": -0.10, "pz": 0.22}],
		[0.88, {"bx": 26, "by": 16, "bz": 4, "rx": 86, "rz": 6, "lx": 44, "lz": 14, "llx": 36, "rlx": -34, "lid": 62, "py": -0.06, "pz": -0.14}],
		[1.0, {"bx": 34, "by": 34, "bz": 8, "rx": 112, "rz": 0, "lx": -24, "lz": -28, "llx": 46, "rlx": -42, "lid": 28, "py": -0.08, "pz": -0.30}],
	],
	"shield_recoil": [
		[0.0, {"bx": -24, "by": -28, "bz": -14, "lx": 42, "lz": -62, "rx": -18, "rz": 38, "llx": -22, "rlx": 18, "lid": 68, "pz": 0.16}],
		[0.5, {"bx": -18, "by": -22, "bz": -10, "lx": 48, "lz": -48, "rx": -10, "rz": 32, "lid": 56, "pz": 0.12}],
		[1.0, {"bx": 6, "by": 10, "bz": 0, "lx": 66, "lz": 12, "rx": 8, "rz": 22, "lid": 48}],
	],
	"riposte_victim": [
		[0.0, {"bx": 26, "by": 0, "bz": 0, "lx": -28, "lz": -38, "rx": -28, "rz": 38, "llx": 42, "rlx": -42, "lid": 92, "py": -0.24}],
		[0.45, {"bx": -24, "by": 8, "bz": 0, "lx": -34, "lz": -52, "rx": -34, "rz": 52, "llx": 38, "rlx": -38, "lid": 96, "py": -0.18}],
		[1.0, {"bx": 38, "by": -12, "bz": 6, "lx": -20, "lz": -44, "rx": -20, "rz": 44, "llx": 46, "rlx": -46, "lid": 76, "py": -0.28}],
	],
	"atk_lance_dash": [
		[0.0, {"bx": 22, "by": -24, "bz": 0, "rx": 92, "rz": 8, "lx": -38, "lz": -28, "llx": 38, "rlx": -34, "lid": 68, "pz": -0.10}],
		[0.45, {"bx": 32, "by": -28, "bz": 0, "rx": 106, "rz": 4, "lx": -54, "lz": -34, "llx": 46, "rlx": -42, "lid": 82, "pz": -0.34}],
		[1.0, {"bx": 10, "by": -8, "bz": 0, "rx": 54, "rz": 18, "lx": -14, "lz": -20, "lid": 48}],
	],
	"atk_frost_fan": [
		[0.0, {"bx": -24, "by": 0, "bz": 0, "lx": 74, "lz": -48, "rx": 74, "rz": 48, "lid": 84, "py": 0.14}],
		[0.42, {"bx": 26, "by": 0, "bz": 0, "lx": 38, "lz": -58, "rx": 38, "rz": 58, "lid": 98, "pz": -0.18}],
		[1.0, {"bx": 8, "by": 0, "bz": 0, "lx": 18, "lz": -24, "rx": 18, "rz": 24, "lid": 54}],
	],
	"atk_vortex_pull": [
		[0.0, {"bx": -18, "by": 0, "bz": 0, "lx": 128, "lz": -56, "rx": 128, "rz": 56, "lid": 92, "py": 0.24}],
		[0.55, {"bx": 14, "by": 180, "bz": 0, "lx": 96, "lz": -74, "rx": 96, "rz": 74, "lid": 96, "py": 0.30}],
		[1.0, {"bx": 26, "by": 360, "bz": 0, "lx": 28, "lz": -18, "rx": 28, "rz": 18, "lid": 36, "py": -0.12}],
	],
	"atk_mirror_volley": [
		[0.0, {"bx": -10, "by": -32, "bz": 0, "lx": 108, "lz": -36, "rx": 108, "rz": 36, "lid": 76, "py": 0.20}],
		[0.48, {"bx": 16, "by": 32, "bz": 0, "lx": 84, "lz": -62, "rx": 84, "rz": 62, "lid": 88, "pz": -0.18}],
		[1.0, {"bx": 6, "by": 0, "bz": 0, "lx": 18, "lz": -22, "rx": 18, "rz": 22, "lid": 52}],
	],
}

static func _eval_track(track_name: String, t: float) -> Dictionary:
	var frames: Array = TRACKS.get(track_name, [])
	if frames.is_empty():
		return {}
	var tc: float = clampf(t, 0.0, 1.0)
	var prev_t: float = frames[0][0]
	var prev_p: Dictionary = frames[0][1]
	if tc <= prev_t:
		return prev_p.duplicate()
	for i in range(1, frames.size()):
		var cur_t: float = frames[i][0]
		var cur_p: Dictionary = frames[i][1]
		if tc <= cur_t:
			var span: float = maxf(0.0001, cur_t - prev_t)
			var u: float = clampf((tc - prev_t) / span, 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			var out: Dictionary = {}
			for k in prev_p:
				out[k] = lerpf(float(prev_p[k]), float(cur_p.get(k, 0.0)), u)
			for k in cur_p:
				if not out.has(k):
					out[k] = lerpf(0.0, float(cur_p[k]), u)
			return out
		prev_t = cur_t
		prev_p = cur_p
	return frames[-1][1].duplicate()

static func apply_pose(rig: Dictionary, anim: String, progress: float, time_acc: float, delta: float = 0.016, flinch_dir: float = 0.0) -> void:
	if rig.is_empty():
		return
	var p: Dictionary = {}
	var blend: float = clampf(delta * 18.0, 0.08, 0.85)
	var is_winged: bool = rig.has("wings") and (rig["wings"] as Array).size() > 0

	if TRACKS.has(anim):
		p = _eval_track(anim, progress)
		if anim == "boss_phase_roar":
			p["by"] = float(p.get("by", 0.0)) + sin(time_acc * 48.0) * 3.5
			p["lid"] = float(p.get("lid", 90.0)) + sin(time_acc * 42.0) * 6.0
			blend = clampf(delta * 26.0, 0.14, 0.92)
		elif anim == "windup_delayed_heavy" or anim.ends_with("_1s"):
			# Fluid continuous anticipation-to-strike tracking (zero frozen pause)
			blend = clampf(delta * 20.0, 0.12, 0.90)
		elif anim == "death_collapse":
			blend = clampf(delta * 14.0, 0.08, 0.80)
		elif anim.begins_with("atk_"):
			blend = clampf(delta * 26.0, 0.14, 0.92)
		else:
			blend = clampf(delta * 18.0, 0.10, 0.85)
	else:
		match anim:
			"walk_heavy":
				var c := sin(time_acc * 6.5)
				var lift := absf(cos(time_acc * 6.5))
				p = {"bx": 10.0 + lift * 4.0, "by": c * 6.0, "bz": -c * 4.5,
					"lx": -c * 34.0 + 10.0, "lz": -22.0, "rx": c * 34.0 + 10.0, "rz": 22.0,
					"llx": c * 36.0, "rlx": -c * 36.0, "lid": 52.0 + lift * 14.0, "py": lift * 0.06}
			"walk_agile":
				var c := sin(time_acc * 11.5)
				var lift := absf(cos(time_acc * 11.5))
				p = {"bx": 22.0, "by": c * 9.0, "bz": -c * 6.0,
					"lx": -c * 52.0 + 22.0, "lz": -30.0, "rx": c * 52.0 + 22.0, "rz": 30.0,
					"llx": c * 52.0, "rlx": -c * 52.0, "lid": 58.0 + lift * 16.0, "py": lift * 0.10}
			"walk_shield":
				var c := sin(time_acc * 5.8)
				var lift := absf(cos(time_acc * 5.8))
				p = {"bx": 8.0, "by": 14.0 + c * 4.0, "bz": -c * 3.5,
					"lx": 68.0, "lz": 14.0, "rx": c * 28.0 - 12.0, "rz": 26.0,
					"llx": c * 32.0, "rlx": -c * 32.0, "lid": 48.0 + lift * 10.0, "py": lift * 0.04}
			"walk_frantic":
				var c := sin(time_acc * 14.5)
				var lift := absf(cos(time_acc * 14.5))
				p = {"bx": 18.0 + sin(time_acc * 29.0) * 6.0, "by": c * 14.0, "bz": -c * 8.0,
					"lx": -c * 64.0 + 36.0, "lz": -42.0, "rx": c * 64.0 + 36.0, "rz": 42.0,
					"llx": c * 58.0, "rlx": -c * 58.0, "lid": 68.0 + sin(time_acc * 24.0) * 18.0, "py": lift * 0.14}
			"hover_fly", "hover_cast":
				var hov := sin(time_acc * 4.4)
				var cast_boost := 34.0 if anim == "hover_cast" else 0.0
				p = {"bx": 12.0 + sin(time_acc * 2.2) * 5.0, "by": sin(time_acc * 2.0) * 8.0,
					"lx": 22.0 + cast_boost, "lz": -36.0 - hov * 8.0, "rx": 22.0 + cast_boost, "rz": 36.0 + hov * 8.0,
					"llx": -22.0 - hov * 8.0, "rlx": -28.0 + hov * 8.0,
					"lid": 58.0 + (20.0 if anim == "hover_cast" else hov * 10.0), "py": 0.44 + hov * 0.14}
			"idle_boss":
				var br := sin(time_acc * 2.6)
				p = {"bx": 4.0 + br * 3.0, "by": sin(time_acc * 1.1) * 5.0,
					"lx": 18.0 + br * 6.0, "lz": -28.0, "rx": 22.0 + br * 6.0, "rz": 28.0,
					"llx": -4.0, "rlx": 4.0, "lid": 56.0 + br * 10.0, "py": br * 0.03}
			"hit_flinch":
				var recoil := sin(clampf(progress, 0.0, 1.0) * PI)
				p = {"bx": -28.0 * recoil, "by": flinch_dir * 34.0 * recoil, "bz": -flinch_dir * 16.0 * recoil,
					"lx": -34.0 * recoil, "lz": -42.0 * recoil - 18.0, "rx": -34.0 * recoil, "rz": 42.0 * recoil + 18.0,
					"llx": -18.0 * recoil, "rlx": -18.0 * recoil, "lid": 68.0 * recoil, "py": 0.05 * recoil}
				blend = clampf(delta * 30.0, 0.18, 0.95)
			"air_juggle_spin":
				var spin_a := fposmod(time_acc * 340.0, 360.0)
				p = {"bx": -22.0 + sin(time_acc * 12.0) * 16.0, "by": spin_a, "bz": 14.0,
					"lx": 54.0, "lz": -52.0, "rx": 54.0, "rz": 52.0,
					"llx": -42.0, "rlx": 38.0, "lid": 82.0, "py": 0.12}
				blend = clampf(delta * 28.0, 0.16, 0.92)
			"strafe_circle":
				var c := sin(time_acc * 5.2)
				p = {"bx": 8.0, "by": c * 8.0, "bz": 6.0,
					"lx": 32.0 - c * 14.0, "lz": -26.0, "rx": 36.0 + c * 14.0, "rz": 26.0,
					"llx": c * 22.0, "rlx": -c * 22.0, "lid": 56.0 + absf(c) * 10.0, "py": absf(c) * 0.04}
				blend = clampf(delta * 14.0, 0.08, 0.80)
			_: # "idle_normal"
				var br := sin(time_acc * 3.1)
				p = {"bx": 3.0 + br * 2.5, "by": sin(time_acc * 1.4) * 3.5,
					"lx": 8.0 + br * 4.0, "lz": -18.0, "rx": 8.0 + br * 4.0, "rz": 18.0,
					"llx": 0.0, "rlx": 0.0, "lid": 52.0 + br * 8.0, "py": br * 0.02}

	var body: Node3D = rig.get("body", null)
	if body:
		if anim == "atk_warden_whirlwind" or anim == "air_juggle_spin":
			body.rotation_degrees = Vector3(float(p.get("bx", 0.0)), float(p.get("by", 0.0)), float(p.get("bz", 0.0)))
		else:
			body.rotation_degrees.x = lerpf(body.rotation_degrees.x, float(p.get("bx", 0.0)), blend)
			body.rotation_degrees.y = lerpf(body.rotation_degrees.y, float(p.get("by", 0.0)), blend)
			body.rotation_degrees.z = lerpf(body.rotation_degrees.z, float(p.get("bz", 0.0)), blend)
		body.position.y = lerpf(body.position.y, float(p.get("py", 0.0)), blend)
		body.position.z = lerpf(body.position.z, float(p.get("pz", 0.0)), blend)

	var l_arm: Node3D = rig.get("l_arm", null)
	if l_arm:
		l_arm.rotation_degrees.x = lerpf(l_arm.rotation_degrees.x, float(p.get("lx", 0.0)), blend)
		l_arm.rotation_degrees.z = lerpf(l_arm.rotation_degrees.z, float(p.get("lz", -18.0)), blend)
	var r_arm: Node3D = rig.get("r_arm", null)
	if r_arm:
		r_arm.rotation_degrees.x = lerpf(r_arm.rotation_degrees.x, float(p.get("rx", 0.0)), blend)
		r_arm.rotation_degrees.z = lerpf(r_arm.rotation_degrees.z, float(p.get("rz", 18.0)), blend)
	var l_leg: Node3D = rig.get("l_leg", null)
	if l_leg:
		l_leg.rotation_degrees.x = lerpf(l_leg.rotation_degrees.x, float(p.get("llx", 0.0)), blend)
	var r_leg: Node3D = rig.get("r_leg", null)
	if r_leg:
		r_leg.rotation_degrees.x = lerpf(r_leg.rotation_degrees.x, float(p.get("rlx", 0.0)), blend)
	var lid: Node3D = rig.get("lid", null)
	if lid:
		lid.rotation_degrees.x = lerpf(lid.rotation_degrees.x, float(p.get("lid", 54.0)), blend)
	if is_winged:
		var wings: Array = rig.get("wings", [])
		var flap_speed: float = 16.0 if anim == "atk_matriarch_dive" or anim == "boss_phase_roar" else 11.0
		var flap_amp: float = 34.0 if anim == "atk_matriarch_dive" else 22.0
		var flap := sin(time_acc * flap_speed) * flap_amp
		for i in range(wings.size()):
			var w: Node3D = wings[i] as Node3D
			if w:
				var sign_x := -1.0 if i % 2 == 0 else 1.0
				w.rotation_degrees.y = lerpf(w.rotation_degrees.y, sign_x * (18.0 + flap), blend)
				w.rotation_degrees.z = lerpf(w.rotation_degrees.z, sign_x * (12.0 + flap * 0.45), blend)

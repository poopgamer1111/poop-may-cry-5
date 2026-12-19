class_name HeroAnimator
extends RefCounted

# Exact Anatomical Godot 3D Sign Convention (-Z = FORWARD, +Z = BACK, +X = RIGHT, -X = LEFT, +Y = UP):
#   shoulder.x > 0 -> swing arm FORWARD (-Z) & UP (+Y) | shoulder.z > 0 -> lift RIGHT arm outward (+X) (left < 0 -> -X)
#   elbow.x > 0    -> flex forearm FORWARD naturally
#   hip.x > 0      -> swing thigh FORWARD (-Z) | knee.x < 0 -> flex shin BACKWARD (+Z) naturally
#   spine.x < 0    -> lean torso FORWARD (-Z)  | spine.y > 0 -> twist LEFT, spine.y < 0 -> twist RIGHT
#   coat_back.x < 0 -> flare back coat tail BACKWARD (+Z)

const TRACKS: Dictionary = {
	# === GREATSWORD WEIGHTY 10-HIT DMC5 FENCING COMBO ===
	# Every hit is deliberate, heavy, grounded (analytical 2-bone foot-grounding),
	# with per-keyframe easing (in -> snap -> overshoot -> inout), hip lunge (pz/px),
	# counter-rotating head, wrist edge alignment, and exact match to PmcData slash tilts!
	"combo_1": [ # Upper-Right -> Lower-Left diagonal forehand (tilt.z=+28, rev=true)
		{"t": 0.00, "ease": "in", "pz": 0.08, "px": 0.06, "sp": Vector3(-6, -56, 4), "ch": Vector3(-4, -36, 4), "hd": Vector3(6, 58, -4), "sr": Vector3(94, -78, 46), "er": Vector3(44, 0, 0), "wr": Vector3(0, -14, -52), "sl": Vector3(28, 30, -26), "el": Vector3(54, 0, 0), "hl": Vector3(30, 8, -8), "kl": Vector3(-38, 0, 0), "hr": Vector3(-24, -8, 10), "kr": Vector3(-26, 0, 0)},
		{"t": 0.24, "ease": "snap", "pz": -0.06, "px": -0.02, "sp": Vector3(-16, -8, -4), "ch": Vector3(-8, -14, -2), "hd": Vector3(14, 18, 2), "sr": Vector3(96, -26, 44), "er": Vector3(14, 0, 0), "wr": Vector3(8, -6, -72), "sl": Vector3(18, 16, -30), "el": Vector3(46, 0, 0), "hl": Vector3(42, 8, -8), "kl": Vector3(-52, 0, 0), "hr": Vector3(-32, -8, 10), "kr": Vector3(-26, 0, 0)},
		{"t": 0.48, "ease": "overshoot", "pz": -0.16, "px": -0.06, "sp": Vector3(-24, 60, -8), "ch": Vector3(-12, 42, -6), "hd": Vector3(20, -62, 6), "sr": Vector3(68, 80, 30), "er": Vector3(6, 0, 0), "wr": Vector3(16, 12, -62), "sl": Vector3(-38, -28, -28), "el": Vector3(32, 0, 0), "hl": Vector3(18, 6, -8), "kl": Vector3(-26, 0, 0), "hr": Vector3(48, -6, 10), "kr": Vector3(-56, 0, 0)},
		{"t": 0.74, "ease": "out", "pz": -0.12, "px": -0.05, "sp": Vector3(-20, 66, -6), "ch": Vector3(-10, 44, -4), "hd": Vector3(16, -66, 4), "sr": Vector3(52, 86, 26), "er": Vector3(16, 0, 0), "wr": Vector3(10, 14, -46), "sl": Vector3(-30, -24, -24), "el": Vector3(36, 0, 0), "hl": Vector3(20, 6, -8), "kl": Vector3(-28, 0, 0), "hr": Vector3(44, -6, 10), "kr": Vector3(-52, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": -0.04, "px": -0.03, "sp": Vector3(-14, 54, -4), "ch": Vector3(-6, 36, -2), "hd": Vector3(12, -52, 2), "sr": Vector3(40, 74, 32), "er": Vector3(26, 0, 0), "wr": Vector3(0, 10, 52), "sl": Vector3(22, -16, -24), "el": Vector3(44, 0, 0), "hl": Vector3(32, 6, -8), "kl": Vector3(-42, 0, 0), "hr": Vector3(-20, -6, 8), "kr": Vector3(-22, 0, 0)},
	],
	"combo_2": [ # Lower-Left -> Upper-Right rising diagonal backhand (tilt.z=+32, rev=false)
		{"t": 0.00, "ease": "in", "pz": 0.06, "px": -0.06, "sp": Vector3(-18, 58, -6), "ch": Vector3(-8, 36, -4), "hd": Vector3(16, -54, 4), "sr": Vector3(36, 78, 34), "er": Vector3(30, 0, 0), "wr": Vector3(0, 12, 58), "sl": Vector3(36, -22, -26), "el": Vector3(48, 0, 0), "hl": Vector3(38, 6, -8), "kl": Vector3(-48, 0, 0), "hr": Vector3(-24, -6, 10), "kr": Vector3(-24, 0, 0)},
		{"t": 0.24, "ease": "snap", "pz": -0.08, "px": 0.02, "sp": Vector3(-6, 14, 2), "ch": Vector3(-2, 6, 2), "hd": Vector3(6, -12, -2), "sr": Vector3(88, 14, 36), "er": Vector3(10, 0, 0), "wr": Vector3(14, 4, 66), "sl": Vector3(10, 8, -26), "el": Vector3(38, 0, 0), "hl": Vector3(24, 6, -8), "kl": Vector3(-34, 0, 0), "hr": Vector3(30, -6, 10), "kr": Vector3(-38, 0, 0)},
		{"t": 0.48, "ease": "overshoot", "pz": -0.14, "px": 0.07, "sp": Vector3(10, -58, 8), "ch": Vector3(10, -38, 6), "hd": Vector3(-6, 56, -6), "sr": Vector3(138, -64, 30), "er": Vector3(6, 0, 0), "wr": Vector3(22, -10, 46), "sl": Vector3(-32, 26, -24), "el": Vector3(30, 0, 0), "hl": Vector3(-26, 6, -8), "kl": Vector3(-24, 0, 0), "hr": Vector3(50, -6, 10), "kr": Vector3(-56, 0, 0)},
		{"t": 0.74, "ease": "out", "pz": -0.10, "px": 0.05, "sp": Vector3(6, -62, 6), "ch": Vector3(6, -40, 4), "hd": Vector3(-2, 60, -4), "sr": Vector3(128, -58, 34), "er": Vector3(16, 0, 0), "wr": Vector3(14, -8, 12), "sl": Vector3(-24, 20, -22), "el": Vector3(34, 0, 0), "hl": Vector3(-22, 6, -8), "kl": Vector3(-26, 0, 0), "hr": Vector3(44, -6, 10), "kr": Vector3(-50, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": 0.02, "px": 0.04, "sp": Vector3(-12, -52, 0), "ch": Vector3(-6, -32, 0), "hd": Vector3(10, 52, 0), "sr": Vector3(88, -68, 52), "er": Vector3(16, 0, 0), "wr": Vector3(0, 0, -82), "sl": Vector3(58, 30, -32), "el": Vector3(44, 0, 0), "hl": Vector3(28, 6, -8), "kl": Vector3(-38, 0, 0), "hr": Vector3(-20, -6, 8), "kr": Vector3(-24, 0, 0)},
	],
	"combo_3": [ # Wide Horizontal R->L sweep (tilt.z=+4, rev=true)
		{"t": 0.00, "ease": "in", "pz": 0.08, "px": 0.06, "sp": Vector3(-14, -66, 2), "ch": Vector3(-6, -42, 0), "hd": Vector3(12, 64, 0), "sr": Vector3(88, -82, 54), "er": Vector3(24, 0, 0), "wr": Vector3(0, 0, -84), "sl": Vector3(64, 42, -26), "el": Vector3(48, 0, 0), "hl": Vector3(36, 8, -10), "kl": Vector3(-50, 0, 0), "hr": Vector3(-26, -8, 10), "kr": Vector3(-30, 0, 0)},
		{"t": 0.30, "ease": "snap", "pz": -0.06, "px": 0.0, "sp": Vector3(-20, 6, -2), "ch": Vector3(-10, 4, 0), "hd": Vector3(16, -6, 0), "sr": Vector3(90, 4, 58), "er": Vector3(8, 0, 0), "wr": Vector3(4, 0, -88), "sl": Vector3(24, 12, -32), "el": Vector3(38, 0, 0), "hl": Vector3(46, 8, -10), "kl": Vector3(-62, 0, 0), "hr": Vector3(-28, -8, 10), "kr": Vector3(-30, 0, 0)},
		{"t": 0.56, "ease": "overshoot", "pz": -0.16, "px": -0.07, "sp": Vector3(-24, 68, -4), "ch": Vector3(-12, 46, 0), "hd": Vector3(20, -68, 0), "sr": Vector3(88, 86, 48), "er": Vector3(6, 0, 0), "wr": Vector3(8, 0, -84), "sl": Vector3(-36, -28, -32), "el": Vector3(26, 0, 0), "hl": Vector3(20, 6, -10), "kl": Vector3(-30, 0, 0), "hr": Vector3(52, -6, 10), "kr": Vector3(-60, 0, 0)},
		{"t": 0.80, "ease": "out", "pz": -0.10, "px": -0.05, "sp": Vector3(-18, 62, -2), "ch": Vector3(-8, 38, 0), "hd": Vector3(14, -60, 0), "sr": Vector3(82, 82, 46), "er": Vector3(14, 0, 0), "wr": Vector3(4, 0, 66), "sl": Vector3(-24, -18, -26), "el": Vector3(34, 0, 0), "hl": Vector3(24, 6, -10), "kl": Vector3(-36, 0, 0), "hr": Vector3(44, -6, 10), "kr": Vector3(-52, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": 0.04, "px": -0.05, "sp": Vector3(-16, 60, -4), "ch": Vector3(-8, 38, 0), "hd": Vector3(14, -58, 0), "sr": Vector3(86, 78, 50), "er": Vector3(24, 0, 0), "wr": Vector3(0, 0, 82), "sl": Vector3(42, -24, -26), "el": Vector3(46, 0, 0), "hl": Vector3(34, 6, -10), "kl": Vector3(-46, 0, 0), "hr": Vector3(-22, -6, 10), "kr": Vector3(-28, 0, 0)},
	],
	"combo_4": [ # Heavy Horizontal L->R return sweep (tilt.z=-6, rev=false)
		{"t": 0.00, "ease": "in", "pz": 0.08, "px": -0.06, "sp": Vector3(-16, 64, -4), "ch": Vector3(-8, 40, 0), "hd": Vector3(14, -62, 0), "sr": Vector3(88, 80, 52), "er": Vector3(24, 0, 0), "wr": Vector3(0, 0, 84), "sl": Vector3(46, -26, -28), "el": Vector3(48, 0, 0), "hl": Vector3(38, 6, -10), "kl": Vector3(-52, 0, 0), "hr": Vector3(-24, -6, 10), "kr": Vector3(-30, 0, 0)},
		{"t": 0.30, "ease": "snap", "pz": -0.06, "px": 0.02, "sp": Vector3(-18, -8, 2), "ch": Vector3(-8, -4, 0), "hd": Vector3(14, 8, 0), "sr": Vector3(92, -10, 58), "er": Vector3(8, 0, 0), "wr": Vector3(6, 0, 86), "sl": Vector3(14, 8, -28), "el": Vector3(38, 0, 0), "hl": Vector3(24, 6, -10), "kl": Vector3(-36, 0, 0), "hr": Vector3(36, -6, 10), "kr": Vector3(-48, 0, 0)},
		{"t": 0.56, "ease": "overshoot", "pz": -0.16, "px": 0.07, "sp": Vector3(-14, -68, 6), "ch": Vector3(-6, -46, 2), "hd": Vector3(12, 66, -2), "sr": Vector3(94, -84, 52), "er": Vector3(6, 0, 0), "wr": Vector3(10, 0, 82), "sl": Vector3(-34, 28, -28), "el": Vector3(28, 0, 0), "hl": Vector3(-24, 6, -10), "kl": Vector3(-26, 0, 0), "hr": Vector3(52, -6, 10), "kr": Vector3(-62, 0, 0)},
		{"t": 0.80, "ease": "out", "pz": -0.06, "px": 0.04, "sp": Vector3(12, -38, 2), "ch": Vector3(6, -24, 0), "hd": Vector3(-10, 38, 0), "sr": Vector3(138, -42, 34), "er": Vector3(14, 0, 0), "wr": Vector3(-6, 0, 24), "sl": Vector3(114, 22, -22), "el": Vector3(22, 0, 0), "hl": Vector3(18, 4, -8), "kl": Vector3(-30, 0, 0), "hr": Vector3(28, -4, 8), "kr": Vector3(-40, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": 0.08, "px": 0.0, "sp": Vector3(28, -10, 0), "ch": Vector3(14, -6, 0), "hd": Vector3(-22, 10, 0), "sr": Vector3(172, -10, 14), "er": Vector3(12, 0, 0), "wr": Vector3(-12, 0, 0), "sl": Vector3(158, 10, -14), "el": Vector3(16, 0, 0), "hl": Vector3(26, 0, -8), "kl": Vector3(-44, 0, 0), "hr": Vector3(-18, 0, 8), "kr": Vector3(-30, 0, 0)},
	],
	"combo_5": [ # Crushing Top->Bottom Overhead Cleave (tilt.z=+88, rev=true, crater!)
		{"t": 0.00, "ease": "in", "pz": 0.10, "sp": Vector3(32, -8, 0), "ch": Vector3(16, -6, 0), "hd": Vector3(-24, 8, 0), "sr": Vector3(174, -8, 14), "er": Vector3(14, 0, 0), "wr": Vector3(-14, 0, 0), "sl": Vector3(162, 8, -14), "el": Vector3(18, 0, 0), "hl": Vector3(26, 0, -8), "kl": Vector3(-46, 0, 0), "hr": Vector3(-18, 0, 8), "kr": Vector3(-32, 0, 0)},
		{"t": 0.30, "ease": "in", "pz": 0.14, "sp": Vector3(38, 0, 0), "ch": Vector3(20, 0, 0), "hd": Vector3(-30, 0, 0), "sr": Vector3(178, 0, 10), "er": Vector3(6, 0, 0), "wr": Vector3(-20, 0, 0), "sl": Vector3(168, 0, -10), "el": Vector3(10, 0, 0), "hl": Vector3(38, 0, -10), "kl": Vector3(-66, 0, 0), "hr": Vector3(-26, 0, 10), "kr": Vector3(-40, 0, 0)},
		{"t": 0.56, "ease": "snap", "pz": -0.22, "sp": Vector3(-48, 0, 0), "ch": Vector3(-20, 0, 0), "hd": Vector3(38, 0, 0), "sr": Vector3(-28, 0, 10), "er": Vector3(6, 0, 0), "wr": Vector3(28, 0, 0), "sl": Vector3(-20, 0, -12), "el": Vector3(12, 0, 0), "hl": Vector3(60, 0, -10), "kl": Vector3(-88, 0, 0), "hr": Vector3(-42, 0, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 0.80, "ease": "out", "pz": -0.18, "sp": Vector3(-40, 0, 0), "ch": Vector3(-16, 0, 0), "hd": Vector3(32, 0, 0), "sr": Vector3(-24, 0, 14), "er": Vector3(14, 0, 0), "wr": Vector3(18, 0, 0), "sl": Vector3(-16, 0, -14), "el": Vector3(20, 0, 0), "hl": Vector3(54, 0, -10), "kl": Vector3(-80, 0, 0), "hr": Vector3(-36, 0, 10), "kr": Vector3(-30, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": -0.06, "sp": Vector3(-32, 22, 0), "ch": Vector3(-12, 12, 0), "hd": Vector3(26, -20, 0), "sr": Vector3(-18, 22, 22), "er": Vector3(28, 0, 0), "wr": Vector3(6, 0, 0), "sl": Vector3(28, -14, -22), "el": Vector3(42, 0, 0), "hl": Vector3(48, 0, -10), "kl": Vector3(-72, 0, 0), "hr": Vector3(-28, 0, 10), "kr": Vector3(-30, 0, 0)},
	],
	"combo_6": [ # Floor->Sky Rising Uppercut (tilt.z=+86, rev=false)
		{"t": 0.00, "ease": "in", "pz": 0.06, "sp": Vector3(-36, 26, 0), "ch": Vector3(-14, 16, 0), "hd": Vector3(28, -24, 0), "sr": Vector3(-24, 24, 24), "er": Vector3(34, 0, 0), "wr": Vector3(22, 0, 0), "sl": Vector3(36, -18, -22), "el": Vector3(46, 0, 0), "hl": Vector3(56, 0, -10), "kl": Vector3(-86, 0, 0), "hr": Vector3(-30, 0, 10), "kr": Vector3(-36, 0, 0)},
		{"t": 0.30, "ease": "snap", "pz": -0.10, "sp": Vector3(-8, 6, 0), "ch": Vector3(-4, 4, 0), "hd": Vector3(8, -6, 0), "sr": Vector3(92, 6, 18), "er": Vector3(12, 0, 0), "wr": Vector3(12, 0, 0), "sl": Vector3(82, -6, -20), "el": Vector3(18, 0, 0), "hl": Vector3(34, 0, -10), "kl": Vector3(-52, 0, 0), "hr": Vector3(-18, 0, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 0.56, "ease": "overshoot", "pz": -0.16, "sp": Vector3(28, -18, 0), "ch": Vector3(14, -10, 0), "hd": Vector3(-20, 18, 0), "sr": Vector3(172, -12, 16), "er": Vector3(6, 0, 0), "wr": Vector3(-14, 0, 0), "sl": Vector3(148, 12, -18), "el": Vector3(14, 0, 0), "hl": Vector3(-20, 0, -8), "kl": Vector3(-24, 0, 0), "hr": Vector3(42, 0, 8), "kr": Vector3(-52, 0, 0)},
		{"t": 0.82, "ease": "out", "pz": -0.06, "sp": Vector3(14, -24, 0), "ch": Vector3(6, -16, 0), "hd": Vector3(-10, 24, 0), "sr": Vector3(138, -24, 34), "er": Vector3(14, 0, 0), "wr": Vector3(0, 0, -48), "sl": Vector3(98, 22, -26), "el": Vector3(28, 0, 0), "hl": Vector3(22, 0, -8), "kl": Vector3(-34, 0, 0), "hr": Vector3(-18, 0, 8), "kr": Vector3(-28, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": 0.04, "sp": Vector3(-14, -30, 0), "ch": Vector3(-6, -18, 0), "hd": Vector3(12, 30, 0), "sr": Vector3(88, -32, 62), "er": Vector3(12, 0, 0), "wr": Vector3(0, 0, -82), "sl": Vector3(62, 0, -50), "el": Vector3(32, 0, 0), "hl": Vector3(34, 4, -10), "kl": Vector3(-48, 0, 0), "hr": Vector3(-20, -4, 10), "kr": Vector3(-30, 0, 0)},
	],
	"combo_7": [ # Grounded Heavy 360° Cathedral Spin (UNWRAPPED pr.y: 0 -> 130 -> 280 -> 352 -> 360)
		{"t": 0.00, "ease": "in", "pz": 0.04, "pr": Vector3(0, 0, 0), "sp": Vector3(-16, -28, -4), "ch": Vector3(-8, -16, 0), "hd": Vector3(14, 28, 0), "sr": Vector3(86, -34, 62), "er": Vector3(12, 0, 0), "wr": Vector3(0, 0, -82), "sl": Vector3(66, 0, -50), "el": Vector3(34, 0, 0), "hl": Vector3(36, 4, -10), "kl": Vector3(-52, 0, 0), "hr": Vector3(-22, -4, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 0.28, "ease": "snap", "pz": -0.08, "pr": Vector3(0, 130, -4), "sp": Vector3(-22, 18, -6), "ch": Vector3(-10, 12, 0), "hd": Vector3(18, -18, 0), "sr": Vector3(90, 10, 72), "er": Vector3(6, 0, 0), "wr": Vector3(6, 0, -88), "sl": Vector3(74, -10, -60), "el": Vector3(20, 0, 0), "hl": Vector3(42, 4, -12), "kl": Vector3(-64, 0, 0), "hr": Vector3(-18, -4, 12), "kr": Vector3(-38, 0, 0)},
		{"t": 0.58, "ease": "overshoot", "pz": -0.14, "pr": Vector3(0, 280, -4), "sp": Vector3(-20, 22, -4), "ch": Vector3(-8, 16, 0), "hd": Vector3(16, -22, 0), "sr": Vector3(90, 18, 70), "er": Vector3(8, 0, 0), "wr": Vector3(6, 0, -86), "sl": Vector3(70, -14, -56), "el": Vector3(24, 0, 0), "hl": Vector3(42, 4, -12), "kl": Vector3(-62, 0, 0), "hr": Vector3(-18, -4, 12), "kr": Vector3(-36, 0, 0)},
		{"t": 0.82, "ease": "out", "pz": -0.06, "pr": Vector3(0, 352, 0), "sp": Vector3(-12, -26, 0), "ch": Vector3(-4, -18, 0), "hd": Vector3(10, 26, 0), "sr": Vector3(114, -44, 42), "er": Vector3(18, 0, 0), "wr": Vector3(0, 0, -52), "sl": Vector3(58, 26, -28), "el": Vector3(38, 0, 0), "hl": Vector3(28, 4, -8), "kl": Vector3(-42, 0, 0), "hr": Vector3(-16, -4, 8), "kr": Vector3(-28, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": 0.06, "pr": Vector3(0, 360, 0), "sp": Vector3(-8, -60, 4), "ch": Vector3(-4, -38, 2), "hd": Vector3(6, 60, -2), "sr": Vector3(122, -68, 44), "er": Vector3(22, 0, 0), "wr": Vector3(0, 0, -48), "sl": Vector3(52, 34, -24), "el": Vector3(48, 0, 0), "hl": Vector3(32, 6, -8), "kl": Vector3(-44, 0, 0), "hr": Vector3(-22, -6, 8), "kr": Vector3(-28, 0, 0)},
	],
	"combo_8": [ # Twin X-Cross Execution Slash (H1: +38 R->L, H2: -38 L->R)
		{"t": 0.00, "ease": "in", "pz": 0.08, "sp": Vector3(-10, -60, 4), "ch": Vector3(-4, -38, 2), "hd": Vector3(10, 58, -2), "sr": Vector3(124, -68, 42), "er": Vector3(22, 0, 0), "wr": Vector3(0, 0, -46), "sl": Vector3(88, 44, -26), "el": Vector3(36, 0, 0), "hl": Vector3(34, 6, -10), "kl": Vector3(-48, 0, 0), "hr": Vector3(-22, -6, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 0.30, "ease": "snap", "pz": -0.14, "sp": Vector3(-28, 62, -6), "ch": Vector3(-12, 40, -4), "hd": Vector3(22, -60, 4), "sr": Vector3(32, 74, 30), "er": Vector3(8, 0, 0), "wr": Vector3(14, 0, -64), "sl": Vector3(-26, -24, -28), "el": Vector3(30, 0, 0), "hl": Vector3(24, 6, -10), "kl": Vector3(-36, 0, 0), "hr": Vector3(44, -6, 10), "kr": Vector3(-54, 0, 0)},
		{"t": 0.54, "ease": "in", "pz": -0.04, "sp": Vector3(-14, 58, -4), "ch": Vector3(-6, 36, -2), "hd": Vector3(12, -56, 2), "sr": Vector3(118, 64, 36), "er": Vector3(20, 0, 0), "wr": Vector3(0, 0, 46), "sl": Vector3(68, -26, -28), "el": Vector3(38, 0, 0), "hl": Vector3(36, 6, -10), "kl": Vector3(-50, 0, 0), "hr": Vector3(-20, -6, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 0.80, "ease": "snap", "pz": -0.18, "sp": Vector3(-28, -64, 6), "ch": Vector3(-12, -40, 4), "hd": Vector3(22, 62, -4), "sr": Vector3(26, -74, 34), "er": Vector3(8, 0, 0), "wr": Vector3(14, 0, 62), "sl": Vector3(-28, 22, -26), "el": Vector3(28, 0, 0), "hl": Vector3(50, 6, -10), "kl": Vector3(-72, 0, 0), "hr": Vector3(-34, -6, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": 0.08, "sp": Vector3(-22, -40, 0), "ch": Vector3(-10, -24, 0), "hd": Vector3(18, 38, 0), "sr": Vector3(38, -28, 22), "er": Vector3(76, 0, 0), "wr": Vector3(0, 0, -82), "sl": Vector3(56, 24, -18), "el": Vector3(64, 0, 0), "hl": Vector3(44, 0, -8), "kl": Vector3(-62, 0, 0), "hr": Vector3(-26, 0, 8), "kr": Vector3(-34, 0, 0)},
	],
	"combo_9": [ # Heavy Two-Handed Lunging Abyssal Thrust (tilt.z=+90, lunge=11.5)
		{"t": 0.00, "ease": "in", "pz": 0.14, "sp": Vector3(-24, -44, 0), "ch": Vector3(-10, -24, 0), "hd": Vector3(20, 40, 0), "sr": Vector3(36, -30, 18), "er": Vector3(86, 0, 0), "wr": Vector3(0, 0, -88), "sl": Vector3(62, 28, -16), "el": Vector3(72, 0, 0), "hl": Vector3(50, 0, -8), "kl": Vector3(-72, 0, 0), "hr": Vector3(-36, 0, 8), "kr": Vector3(-38, 0, 0)},
		{"t": 0.28, "ease": "in", "pz": 0.16, "sp": Vector3(-28, -48, 0), "ch": Vector3(-12, -26, 0), "hd": Vector3(24, 42, 0), "sr": Vector3(32, -32, 16), "er": Vector3(92, 0, 0), "wr": Vector3(0, 0, -90), "sl": Vector3(64, 30, -14), "el": Vector3(76, 0, 0), "hl": Vector3(54, 0, -8), "kl": Vector3(-78, 0, 0), "hr": Vector3(-38, 0, 8), "kr": Vector3(-40, 0, 0)},
		{"t": 0.54, "ease": "snap", "pz": -0.26, "sp": Vector3(-40, -12, 0), "ch": Vector3(-16, -6, 0), "hd": Vector3(34, 14, 0), "sr": Vector3(94, 12, 6), "er": Vector3(4, 0, 0), "wr": Vector3(0, 0, -88), "sl": Vector3(-56, -20, -34), "el": Vector3(16, 0, 0), "hl": Vector3(62, 0, -8), "kl": Vector3(-86, 0, 0), "hr": Vector3(-56, 0, 8), "kr": Vector3(-20, 0, 0)},
		{"t": 0.80, "ease": "out", "pz": -0.18, "sp": Vector3(-30, -18, 0), "ch": Vector3(-12, -10, 0), "hd": Vector3(24, 18, 0), "sr": Vector3(82, 6, 14), "er": Vector3(16, 0, 0), "wr": Vector3(0, 0, -86), "sl": Vector3(-36, -14, -28), "el": Vector3(28, 0, 0), "hl": Vector3(52, 0, -8), "kl": Vector3(-74, 0, 0), "hr": Vector3(-42, 0, 8), "kr": Vector3(-26, 0, 0)},
		{"t": 1.00, "ease": "inout", "pz": 0.06, "sp": Vector3(-20, -72, 4), "ch": Vector3(-10, -40, 4), "hd": Vector3(16, 70, -4), "sr": Vector3(84, -78, 48), "er": Vector3(36, 0, 0), "wr": Vector3(0, 0, -84), "sl": Vector3(62, 44, -24), "el": Vector3(50, 0, 0), "hl": Vector3(48, 0, -10), "kl": Vector3(-70, 0, 0), "hr": Vector3(-26, 0, 10), "kr": Vector3(-30, 0, 0)},
	],
	"combo_10": [ # Grand DMC5 Finisher: Grounded 360° Spin (H1) -> Colossal Top->Bottom Execution Cleave (H2)
		{"t": 0.00, "ease": "in", "pz": 0.08, "pr": Vector3(0, 0, 0), "sp": Vector3(-22, -74, 4), "ch": Vector3(-10, -42, 4), "hd": Vector3(18, 72, -4), "sr": Vector3(84, -80, 48), "er": Vector3(38, 0, 0), "wr": Vector3(0, 0, -84), "sl": Vector3(64, 46, -24), "el": Vector3(52, 0, 0), "hl": Vector3(48, 0, -10), "kl": Vector3(-72, 0, 0), "hr": Vector3(-26, 0, 10), "kr": Vector3(-30, 0, 0)},
		{"t": 0.24, "ease": "snap", "pz": -0.10, "pr": Vector3(0, 175, -6), "sp": Vector3(-26, 46, -6), "ch": Vector3(-12, 28, 0), "hd": Vector3(22, -46, 0), "sr": Vector3(94, 70, 56), "er": Vector3(6, 0, 0), "wr": Vector3(16, 0, -86), "sl": Vector3(80, -48, -46), "el": Vector3(16, 0, 0), "hl": Vector3(46, 0, -10), "kl": Vector3(-68, 0, 0), "hr": Vector3(-22, 0, 10), "kr": Vector3(-34, 0, 0)},
		{"t": 0.50, "ease": "in", "pz": 0.06, "pr": Vector3(0, 355, 0), "sp": Vector3(34, -18, 4), "ch": Vector3(16, -10, 2), "hd": Vector3(-24, 18, -2), "sr": Vector3(176, -14, 18), "er": Vector3(8, 0, 0), "wr": Vector3(-16, 0, -12), "sl": Vector3(164, 14, -18), "el": Vector3(12, 0, 0), "hl": Vector3(38, 0, -10), "kl": Vector3(-62, 0, 0), "hr": Vector3(-22, 0, 10), "kr": Vector3(-36, 0, 0)},
		{"t": 0.72, "ease": "snap", "pz": -0.24, "pr": Vector3(0, 360, -2), "sp": Vector3(-54, 10, -2), "ch": Vector3(-22, 6, 0), "hd": Vector3(40, -10, 0), "sr": Vector3(-32, 8, 14), "er": Vector3(6, 0, 0), "wr": Vector3(28, 0, -10), "sl": Vector3(-28, -8, -14), "el": Vector3(12, 0, 0), "hl": Vector3(66, 0, -10), "kl": Vector3(-94, 0, 0), "hr": Vector3(-46, 0, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": -0.02, "pr": Vector3(0, 360, 0), "sp": Vector3(-10, -20, 0), "ch": Vector3(-4, -12, 0), "hd": Vector3(8, 26, 0), "sr": Vector3(-22, -16, 22), "er": Vector3(26, 0, 0), "wr": Vector3(0, 0, 0), "sl": Vector3(24, 16, -18), "el": Vector3(52, 0, 0), "hl": Vector3(22, 8, -9), "kl": Vector3(-28, 0, 0), "hr": Vector3(-18, -8, 9), "kr": Vector3(-18, 0, 0)},
	],
	"cross_cleave": [
		{"t": 0.00, "p": 0.88, "sp": Vector3(-14, -44, 0), "sr": Vector3(118, -58, 38), "er": Vector3(14, 0, 0), "wr": Vector3(0, 0, -42), "sl": Vector3(92, 42, -26)},
		{"t": 0.48, "p": 0.82, "sp": Vector3(-24, 56, 0), "sr": Vector3(28, 66, 28), "er": Vector3(10, 0, 0), "wr": Vector3(12, 0, -56), "sl": Vector3(32, -45, -28)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-10, 20, 0), "sr": Vector3(64, 28, 24), "er": Vector3(22, 0, 0), "wr": Vector3(6, 0, -24), "sl": Vector3(22, 18, -18)},
	],
	"crimson_breaker": [
		{"t": 0.00, "p": 0.92, "sp": Vector3(28, -22, 0), "sr": Vector3(165, -18, 16), "sl": Vector3(150, 18, -16)},
		{"t": 0.44, "p": 1.46, "sp": Vector3(10, 0, 0), "sr": Vector3(158, 0, 10), "sl": Vector3(144, 0, -10)},
		{"t": 0.72, "p": 0.72, "sp": Vector3(-44, 0, 0), "sr": Vector3(-26, 0, 10), "sl": Vector3(-20, 0, -12), "hl": Vector3(58, 0, -10), "kl": Vector3(-86, 0, 0), "hr": Vector3(-38, 0, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 1.00, "p": 0.88, "sp": Vector3(-22, 0, 0), "sr": Vector3(12, 0, 14), "sl": Vector3(10, 0, -14)},
	],
	"sword_overdrive": [
		{"t": 0.00, "p": 0.80, "sp": Vector3(-14, -68, 0), "ch": Vector3(-8, -36, 0), "sr": Vector3(88, -74, 48), "er": Vector3(36, 0, 0), "wr": Vector3(0, 0, -65), "sl": Vector3(72, 42, -20), "el": Vector3(48, 0, 0), "hl": Vector3(44, 0, -10), "kl": Vector3(-62, 0, 0)},
		{"t": 0.42, "p": 0.84, "sp": Vector3(-26, 62, 0), "ch": Vector3(-12, 40, 0), "sr": Vector3(92, 76, 36), "er": Vector3(6, 0, 0), "wr": Vector3(14, 0, -76), "sl": Vector3(-32, -32, -26), "hr": Vector3(52, 0, 10), "kr": Vector3(-64, 0, 0)},
		{"t": 0.75, "p": 0.88, "sp": Vector3(-14, 42, 0), "sr": Vector3(72, 62, 30), "er": Vector3(16, 0, 0), "wr": Vector3(6, 0, -52)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-8, 18, 0), "sr": Vector3(36, 28, 22), "er": Vector3(24, 0, 0)},
	],
	"high_time": [
		{"t": 0.00, "p": 0.68, "sp": Vector3(-34, 24, 0), "sr": Vector3(-20, 18, 24), "er": Vector3(34, 0, 0), "hl": Vector3(56, 0, -10), "kl": Vector3(-82, 0, 0), "hr": Vector3(34, 0, 10), "kr": Vector3(-64, 0, 0)},
		{"t": 0.46, "p": 1.44, "sp": Vector3(28, -20, 0), "sr": Vector3(170, -10, 16), "er": Vector3(10, 0, 0), "hl": Vector3(38, 0, -8), "kl": Vector3(-62, 0, 0), "hr": Vector3(-16, 0, 8), "kr": Vector3(-24, 0, 0)},
		{"t": 1.00, "p": 1.12, "sp": Vector3(12, -10, 0), "sr": Vector3(142, -6, 14), "er": Vector3(20, 0, 0)},
	],
	"dual_rising_fang": [
		{"t": 0.00, "p": 0.66, "pr": Vector3(-12, 0, 0), "sp": Vector3(-36, 0, 0), "sr": Vector3(12, -40, 38), "sl": Vector3(12, 40, -38), "hl": Vector3(58, 0, -10), "kl": Vector3(-88, 0, 0)},
		{"t": 0.50, "p": 1.48, "pr": Vector3(0, 180, 0), "sp": Vector3(22, 0, 0), "sr": Vector3(156, 20, 28), "sl": Vector3(156, -20, -28), "hl": Vector3(38, 0, -8), "kl": Vector3(-72, 0, 0)},
		{"t": 1.00, "p": 1.12, "pr": Vector3(0, 360, 0), "sp": Vector3(8, 0, 0), "sr": Vector3(110, 14, 24), "sl": Vector3(110, -14, -24)},
	],
	"ham_golf_launch": [
		{"t": 0.00, "p": 0.64, "sp": Vector3(-28, -58, 0), "sr": Vector3(-32, -42, 34), "er": Vector3(26, 0, 0), "sl": Vector3(44, 34, -20), "el": Vector3(48, 0, 0), "hl": Vector3(56, 0, -10), "kl": Vector3(-84, 0, 0)},
		{"t": 0.45, "p": 1.38, "sp": Vector3(26, 48, 0), "sr": Vector3(170, 28, 18), "er": Vector3(8, 0, 0), "sl": Vector3(135, -18, -22), "hl": Vector3(38, 0, -8), "kl": Vector3(-68, 0, 0)},
		{"t": 1.00, "p": 0.94, "sp": Vector3(8, 22, 0), "sr": Vector3(122, 12, 22), "er": Vector3(34, 0, 0)},
	],

	# === LANDINGS, DODGES, FLOURISHES & DT ===
	"land_soft": [
		{"t": 0.00, "p": 0.78, "sp": Vector3(-22, 0, 0), "sr": Vector3(-16, -12, 24), "sl": Vector3(22, 12, -24), "hl": Vector3(44, 0, -8), "kl": Vector3(-64, 0, 0), "hr": Vector3(28, 0, 8), "kr": Vector3(-50, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-8, -14, 0), "sr": Vector3(-22, -16, 22), "sl": Vector3(24, 14, -18), "hl": Vector3(18, 6, -8), "kl": Vector3(-24, 0, 0), "hr": Vector3(-16, -6, 8), "kr": Vector3(-16, 0, 0)},
	],
	"land_heavy": [
		{"t": 0.00, "p": 0.64, "sp": Vector3(-38, 14, 0), "sr": Vector3(-18, -20, 28), "er": Vector3(22, 0, 0), "sl": Vector3(52, 18, -22), "el": Vector3(72, 0, 0), "hl": Vector3(66, 0, -10), "kl": Vector3(-96, 0, 0), "hr": Vector3(-36, 0, 10), "kr": Vector3(-64, 0, 0)},
		{"t": 0.50, "p": 0.72, "sp": Vector3(-28, 10, 0), "sr": Vector3(-12, -14, 24), "er": Vector3(24, 0, 0), "sl": Vector3(40, 14, -20), "el": Vector3(62, 0, 0), "hl": Vector3(54, 0, -10), "kl": Vector3(-80, 0, 0), "hr": Vector3(-26, 0, 10), "kr": Vector3(-48, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-10, -10, 0), "sr": Vector3(-22, -14, 22), "er": Vector3(28, 0, 0), "hl": Vector3(18, 6, -8), "kl": Vector3(-24, 0, 0), "hr": Vector3(-14, -6, 8), "kr": Vector3(-16, 0, 0)},
	],
	"dodge_fwd": [
		{"t": 0.00, "p": 0.76, "pr": Vector3(-24, 0, 0), "sp": Vector3(-26, 0, 0), "sr": Vector3(-56, 0, 28), "sl": Vector3(-56, 0, -28), "hl": Vector3(48, 0, -8), "kl": Vector3(-72, 0, 0)},
		{"t": 0.50, "p": 0.80, "pr": Vector3(-30, 180, 0), "sp": Vector3(-28, 0, 0), "sr": Vector3(-64, 0, 32), "sl": Vector3(-64, 0, -32)},
		{"t": 1.00, "p": 0.86, "pr": Vector3(-10, 360, 0), "sp": Vector3(-16, 0, 0), "sr": Vector3(-24, 0, 22), "sl": Vector3(20, 0, -20)},
	],
	"dodge_back": [
		{"t": 0.00, "p": 0.78, "pr": Vector3(18, 0, 0), "sp": Vector3(20, 0, 0), "sr": Vector3(88, 0, 28), "sl": Vector3(88, 0, -28), "hl": Vector3(42, 0, -10), "kl": Vector3(-76, 0, 0)},
		{"t": 0.50, "p": 1.24, "pr": Vector3(180, 0, 0), "sp": Vector3(18, 0, 0), "sr": Vector3(68, 0, 44), "sl": Vector3(68, 0, -44)},
		{"t": 1.00, "p": 0.86, "pr": Vector3(360, 0, 0), "sp": Vector3(-12, 0, 0), "sr": Vector3(-20, 0, 22), "sl": Vector3(24, 0, -20)},
	],
	"dodge_left": [
		{"t": 0.00, "p": 0.80, "pr": Vector3(0, 0, 28), "sp": Vector3(-12, 18, 16), "sr": Vector3(24, -18, 42), "sl": Vector3(-36, 12, -38), "hl": Vector3(36, 0, -16), "kl": Vector3(-62, 0, 0)},
		{"t": 1.00, "p": 0.88, "pr": Vector3(0, 0, 6), "sp": Vector3(-10, 0, 4), "sr": Vector3(-18, -14, 22), "sl": Vector3(22, 14, -18)},
	],
	"dodge_right": [
		{"t": 0.00, "p": 0.80, "pr": Vector3(0, 0, -28), "sp": Vector3(-12, -18, -16), "sr": Vector3(-36, -12, 38), "sl": Vector3(24, 18, -42), "hr": Vector3(36, 0, 16), "kr": Vector3(-62, 0, 0)},
		{"t": 1.00, "p": 0.88, "pr": Vector3(0, 0, -6), "sp": Vector3(-10, 0, -4), "sr": Vector3(-18, -14, 22), "sl": Vector3(22, 14, -18)},
	],
	"double_jump": [
		{"t": 0.00, "p": 0.92, "pr": Vector3(-20, 0, 0), "sp": Vector3(-24, 0, 0), "sr": Vector3(44, 0, 24), "sl": Vector3(44, 0, -24), "hl": Vector3(72, 0, -8), "kl": Vector3(-110, 0, 0), "hr": Vector3(72, 0, 8), "kr": Vector3(-110, 0, 0)},
		{"t": 0.50, "p": 0.98, "pr": Vector3(-180, 0, 0), "sp": Vector3(-28, 0, 0)},
		{"t": 1.00, "p": 0.94, "pr": Vector3(-360, 0, 0), "sp": Vector3(-14, 0, 0), "sr": Vector3(-28, 0, 24), "sl": Vector3(24, 0, -24)},
	],
	"dt_transform": [
		{"t": 0.00, "p": 0.72, "sp": Vector3(-34, 0, 0), "hd": Vector3(-20, 0, 0), "sr": Vector3(48, 22, 18), "er": Vector3(74, 0, 0), "sl": Vector3(48, -22, -18), "el": Vector3(74, 0, 0), "hl": Vector3(46, 0, -10), "kl": Vector3(-72, 0, 0)},
		{"t": 0.45, "p": 0.98, "sp": Vector3(32, 0, 0), "ch": Vector3(14, 0, 0), "hd": Vector3(28, 0, 0), "sr": Vector3(-32, -28, 72), "er": Vector3(14, 0, 0), "sl": Vector3(-32, 28, -72), "el": Vector3(14, 0, 0), "hl": Vector3(18, 0, -12), "kl": Vector3(-28, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-8, -16, 0), "sr": Vector3(-22, -16, 24), "sl": Vector3(24, 16, -20)},
	],
	"victory_flourish": [
		{"t": 0.00, "p": 0.90, "sp": Vector3(-8, -24, 0), "sr": Vector3(84, 34, 32), "er": Vector3(28, 0, 0), "ws": Vector3(0, 0, 180), "sl": Vector3(18, 16, -22)},
		{"t": 0.48, "p": 0.92, "sp": Vector3(8, 24, 0), "hd": Vector3(10, -24, 0), "sr": Vector3(122, -18, 26), "er": Vector3(92, 0, 0), "ws": Vector3(-24, 0, 360), "sl": Vector3(-16, 12, -24), "el": Vector3(68, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(6, 16, 0), "hd": Vector3(8, -16, 0), "sr": Vector3(114, -18, 24), "er": Vector3(86, 0, 0), "ws": Vector3(-24, 0, 360)},
	],
	"idle_flourish": [
		{"t": 0.00, "p": 0.89, "sp": Vector3(-6, -20, 0), "sr": Vector3(44, -22, 26), "er": Vector3(66, 0, 0), "ws": Vector3(0, 0, 180)},
		{"t": 0.50, "p": 0.91, "sp": Vector3(6, 14, 0), "sr": Vector3(98, -14, 24), "er": Vector3(84, 0, 0), "ws": Vector3(-20, 0, 360)},
		{"t": 1.00, "p": 0.89, "sp": Vector3(-8, -22, 0), "sr": Vector3(-24, -18, 22), "er": Vector3(26, 0, 0), "ws": Vector3(-14, 0, 12)},
	],
	"parry_guard": [
		{"t": 0.00, "p": 0.82, "sp": Vector3(-10, -28, 0), "sr": Vector3(80, 42, 42), "er": Vector3(62, 0, 0), "wr": Vector3(0, 0, -70), "sl": Vector3(74, 24, -22), "el": Vector3(60, 0, 0), "hl": Vector3(38, 0, -10), "kl": Vector3(-56, 0, 0), "hr": Vector3(-28, 0, 10), "kr": Vector3(-34, 0, 0)},
		{"t": 1.00, "p": 0.82, "sp": Vector3(-12, -28, 0), "sr": Vector3(84, 44, 44), "er": Vector3(64, 0, 0), "wr": Vector3(0, 0, -72), "sl": Vector3(78, 26, -22), "el": Vector3(62, 0, 0), "hl": Vector3(38, 0, -10), "kl": Vector3(-56, 0, 0)},
	],
	"parry_counter": [
		{"t": 0.00, "p": 0.84, "sp": Vector3(-12, -50, 0), "sr": Vector3(84, -55, 36), "er": Vector3(38, 0, 0)},
		{"t": 0.48, "p": 0.88, "sp": Vector3(-24, 58, 0), "sr": Vector3(92, 72, 32), "er": Vector3(8, 0, 0), "wr": Vector3(10, 0, -64)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-10, 22, 0), "sr": Vector3(56, 32, 22), "er": Vector3(22, 0, 0)},
	],
	"royal_release": [
		{"t": 0.00, "p": 0.78, "sp": Vector3(12, -40, 0), "sr": Vector3(62, -32, 22), "er": Vector3(88, 0, 0), "sl": Vector3(42, 18, -22), "el": Vector3(64, 0, 0), "hl": Vector3(48, 0, -10), "kl": Vector3(-74, 0, 0)},
		{"t": 0.34, "p": 0.84, "sp": Vector3(-32, 28, 0), "sr": Vector3(94, 6, 6), "er": Vector3(4, 0, 0), "ws": Vector3(-12, 0, 0), "sl": Vector3(-38, -24, -36), "el": Vector3(22, 0, 0), "hl": Vector3(54, 0, -10), "kl": Vector3(-68, 0, 0), "hr": Vector3(-42, 0, 10), "kr": Vector3(-22, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-14, 14, 0), "sr": Vector3(66, 12, 16), "er": Vector3(18, 0, 0), "sl": Vector3(-16, 0, -24)},
	],

	# === DUAL BLADES 5-HIT MASTERPIECE COMBO ===
	"dual_1": [
		{"t": 0.00, "p": 0.84, "sp": Vector3(-14, -52, 0), "sr": Vector3(88, -48, 36), "er": Vector3(24, 0, 0), "wr": Vector3(0, 0, -56), "sl": Vector3(22, 30, -28), "el": Vector3(56, 0, 0), "hl": Vector3(44, 0, -10), "kl": Vector3(-58, 0, 0)},
		{"t": 0.30, "p": 0.81, "sp": Vector3(-24, 24, 0), "sr": Vector3(86, 48, 32), "er": Vector3(10, 0, 0), "wr": Vector3(12, 0, -64), "sl": Vector3(54, -22, -30), "el": Vector3(32, 0, 0)},
		{"t": 0.62, "p": 0.83, "sp": Vector3(-26, 52, 0), "sr": Vector3(82, 72, 30), "er": Vector3(12, 0, 0), "sl": Vector3(68, -42, -36), "el": Vector3(20, 0, 0), "hr": Vector3(46, 0, 10), "kr": Vector3(-54, 0, 0)},
		{"t": 1.00, "p": 0.86, "sp": Vector3(-16, 42, 0), "sr": Vector3(32, 34, 24), "sl": Vector3(82, 38, -32), "el": Vector3(24, 0, 0)},
	],
	"dual_2": [
		{"t": 0.00, "p": 0.84, "sp": Vector3(-16, 54, 0), "sr": Vector3(22, 34, 26), "sl": Vector3(92, 48, -36), "el": Vector3(24, 0, 0)},
		{"t": 0.34, "p": 0.80, "sp": Vector3(-24, -18, 0), "sr": Vector3(62, -26, 30), "sl": Vector3(88, -38, -34), "el": Vector3(10, 0, 0)},
		{"t": 0.66, "p": 0.82, "sp": Vector3(-26, -54, 0), "sr": Vector3(72, -52, 34), "sl": Vector3(84, -70, -30), "el": Vector3(12, 0, 0)},
		{"t": 1.00, "p": 0.85, "sp": Vector3(-18, -32, 0), "sr": Vector3(104, -48, 38), "sl": Vector3(104, 48, -38), "er": Vector3(24, 0, 0), "el": Vector3(24, 0, 0)},
	],
	"dual_3": [
		{"t": 0.00, "p": 0.84, "sp": Vector3(-18, -34, 0), "sr": Vector3(118, -58, 44), "sl": Vector3(118, 58, -44), "er": Vector3(24, 0, 0), "el": Vector3(24, 0, 0)},
		{"t": 0.32, "p": 0.78, "sp": Vector3(-28, 12, 0), "sr": Vector3(78, 48, 38), "sl": Vector3(78, -48, -38), "er": Vector3(10, 0, 0), "el": Vector3(10, 0, 0)},
		{"t": 0.64, "p": 0.76, "sp": Vector3(-30, 38, 0), "sr": Vector3(42, 72, 38), "sl": Vector3(42, -72, -38), "er": Vector3(10, 0, 0), "el": Vector3(10, 0, 0)},
		{"t": 1.00, "p": 0.88, "sp": Vector3(-18, 0, 0), "sr": Vector3(84, 0, 68), "sl": Vector3(84, 0, -68)},
	],
	"dual_4": [
		{"t": 0.00, "p": 0.94, "pr": Vector3(-10, 0, 0), "sp": Vector3(-22, 0, 0), "sr": Vector3(86, 0, 76), "sl": Vector3(86, 0, -76)},
		{"t": 0.33, "p": 1.06, "pr": Vector3(-14, 240, 0), "sp": Vector3(-26, 0, 0), "sr": Vector3(88, 0, 84), "sl": Vector3(88, 0, -84), "hl": Vector3(42, 0, -10), "kl": Vector3(-74, 0, 0)},
		{"t": 0.66, "p": 1.08, "pr": Vector3(-14, 480, 0), "sp": Vector3(-26, 0, 0), "sr": Vector3(88, 0, 84), "sl": Vector3(88, 0, -84)},
		{"t": 1.00, "p": 0.84, "pr": Vector3(-8, 720, 0), "sp": Vector3(-32, 0, 0), "sr": Vector3(-34, -28, 32), "sl": Vector3(-34, 28, -32)},
	],
	"dual_5": [
		{"t": 0.00, "p": 0.70, "pr": Vector3(0, 0, 0), "sp": Vector3(-38, 0, 0), "sr": Vector3(-42, -32, 34), "er": Vector3(68, 0, 0), "sl": Vector3(-42, 32, -34), "el": Vector3(68, 0, 0), "hl": Vector3(60, 0, -10), "kl": Vector3(-88, 0, 0)},
		{"t": 0.25, "p": 0.92, "pr": Vector3(-16, 180, 0), "sp": Vector3(-30, 24, 0), "sr": Vector3(98, 56, 72), "er": Vector3(8, 0, 0), "sl": Vector3(98, -56, -72), "el": Vector3(8, 0, 0)},
		{"t": 0.52, "p": 1.12, "pr": Vector3(-20, 360, 0), "sp": Vector3(-24, -28, 0), "sr": Vector3(132, -62, 54), "er": Vector3(10, 0, 0), "sl": Vector3(132, 62, -54), "el": Vector3(10, 0, 0)},
		{"t": 0.76, "p": 0.74, "pr": Vector3(0, 360, 0), "sp": Vector3(-44, 0, 0), "sr": Vector3(54, 72, 24), "er": Vector3(8, 0, 0), "sl": Vector3(54, -72, -24), "el": Vector3(8, 0, 0), "hl": Vector3(56, 0, -10), "kl": Vector3(-86, 0, 0)},
		{"t": 1.00, "p": 0.85, "pr": Vector3(0, 360, 0), "sp": Vector3(-18, 0, 0), "sr": Vector3(38, -22, 32), "sl": Vector3(42, 22, -32)},
	],
	"dual_shadow_blitz": [
		{"t": 0.00, "p": 0.72, "sp": Vector3(-36, 0, 0), "sr": Vector3(42, -32, 30), "er": Vector3(64, 0, 0), "sl": Vector3(42, 32, -30), "el": Vector3(64, 0, 0), "hl": Vector3(56, 0, -10), "kl": Vector3(-84, 0, 0)},
		{"t": 0.35, "p": 0.84, "pr": Vector3(-18, 180, 0), "sp": Vector3(-30, 0, 0), "sr": Vector3(-48, 0, 74), "er": Vector3(8, 0, 0), "sl": Vector3(-48, 0, -74), "el": Vector3(8, 0, 0)},
		{"t": 0.72, "p": 0.86, "pr": Vector3(-12, 360, 0), "sp": Vector3(-22, 0, 0), "sr": Vector3(88, 52, 42), "sl": Vector3(88, -52, -42)},
		{"t": 1.00, "p": 0.90, "pr": Vector3(0, 360, 0), "sp": Vector3(-12, 0, 0), "sr": Vector3(42, 22, 28), "sl": Vector3(42, -22, -28)},
	],

	# === HEAVY HAMMER 5-HIT MASTERPIECE COMBO ===
	"ham_1": [
		{"t": 0.00, "p": 0.86, "sp": Vector3(-8, -68, 0), "sr": Vector3(72, -78, 50), "er": Vector3(34, 0, 0), "wr": Vector3(0, 0, -75), "sl": Vector3(56, 48, -16), "el": Vector3(38, 0, 0), "hl": Vector3(40, 0, -10), "kl": Vector3(-58, 0, 0)},
		{"t": 0.30, "p": 0.82, "sp": Vector3(-18, -12, 0), "sr": Vector3(82, -12, 46), "er": Vector3(12, 0, 0), "wr": Vector3(6, 0, -80)},
		{"t": 0.58, "p": 0.80, "sp": Vector3(-30, 64, 0), "sr": Vector3(80, 72, 42), "er": Vector3(10, 0, 0), "wr": Vector3(10, 0, -78), "sl": Vector3(70, 44, -14), "el": Vector3(24, 0, 0), "hr": Vector3(46, 0, 10), "kr": Vector3(-56, 0, 0)},
		{"t": 1.00, "p": 0.86, "sp": Vector3(-18, 48, 0), "sr": Vector3(52, 58, 32), "wr": Vector3(0, 0, -45), "sl": Vector3(46, 38, -16)},
	],
	"ham_2": [
		{"t": 0.00, "p": 0.86, "sp": Vector3(-20, 58, 0), "sr": Vector3(52, 66, 32), "sl": Vector3(48, 48, -18)},
		{"t": 0.34, "p": 0.83, "sp": Vector3(-8, 4, 0), "sr": Vector3(92, 0, 34), "sl": Vector3(78, 8, -20)},
		{"t": 0.62, "p": 0.85, "sp": Vector3(14, -60, 0), "sr": Vector3(132, -60, 36), "sl": Vector3(102, -26, -22)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(20, -24, 0), "sr": Vector3(156, -24, 22), "sl": Vector3(142, 18, -20)},
	],
	"ham_3": [
		{"t": 0.00, "p": 0.90, "sp": Vector3(28, 0, 0), "sr": Vector3(170, -16, 18), "sl": Vector3(158, 16, -18)},
		{"t": 0.36, "p": 1.24, "sp": Vector3(14, 0, 0), "sr": Vector3(164, -10, 14), "sl": Vector3(150, 10, -14)},
		{"t": 0.68, "p": 0.72, "sp": Vector3(-48, 0, 0), "sr": Vector3(-26, -10, 10), "sl": Vector3(-18, 10, -10), "hl": Vector3(60, 0, -10), "kl": Vector3(-86, 0, 0)},
		{"t": 1.00, "p": 0.82, "sp": Vector3(-24, -22, 0), "sr": Vector3(84, -34, 62), "sl": Vector3(76, 34, -52)},
	],
	"ham_4": [
		{"t": 0.00, "p": 0.82, "pr": Vector3(-10, 0, 0), "sp": Vector3(-24, -26, 0), "sr": Vector3(88, -28, 72), "er": Vector3(12, 0, 0), "sl": Vector3(78, 22, -56), "el": Vector3(24, 0, 0)},
		{"t": 0.34, "p": 0.94, "pr": Vector3(-14, 180, 0), "sp": Vector3(-26, 12, 0), "sr": Vector3(92, 16, 78), "er": Vector3(8, 0, 0), "sl": Vector3(82, -16, -64)},
		{"t": 0.68, "p": 0.96, "pr": Vector3(-12, 360, 0), "sp": Vector3(-20, 24, 0), "sr": Vector3(96, 22, 74), "er": Vector3(10, 0, 0), "sl": Vector3(86, -22, -62)},
		{"t": 1.00, "p": 0.92, "pr": Vector3(0, 360, 0), "sp": Vector3(26, 0, 0), "sr": Vector3(168, -12, 18), "sl": Vector3(162, 12, -18)},
	],
	"ham_5": [
		{"t": 0.00, "p": 0.98, "pr": Vector3(10, 0, 0), "sp": Vector3(34, 0, 0), "sr": Vector3(178, -16, 14), "er": Vector3(8, 0, 0), "sl": Vector3(172, 16, -14), "el": Vector3(10, 0, 0)},
		{"t": 0.36, "p": 1.56, "pr": Vector3(-18, 0, 0), "sp": Vector3(18, 0, 0), "sr": Vector3(172, -10, 10), "er": Vector3(4, 0, 0), "sl": Vector3(166, 10, -10), "hl": Vector3(48, 0, -10), "kl": Vector3(-86, 0, 0)},
		{"t": 0.64, "p": 0.64, "pr": Vector3(0, 0, 0), "sp": Vector3(-56, 0, 0), "sr": Vector3(-34, -8, 8), "er": Vector3(6, 0, 0), "sl": Vector3(-28, 8, -8), "hl": Vector3(66, 0, -10), "kl": Vector3(-98, 0, 0), "hr": Vector3(-44, 0, 10), "kr": Vector3(-34, 0, 0)},
		{"t": 0.84, "p": 0.72, "sp": Vector3(-40, 0, 0), "sr": Vector3(-12, -8, 12), "sl": Vector3(-8, 8, -12)},
		{"t": 1.00, "p": 0.88, "sp": Vector3(-8, -18, 0), "sr": Vector3(112, -18, 26), "er": Vector3(86, 0, 0), "ws": Vector3(-24, 0, 0)},
	],
	"ham_quake": [
		{"t": 0.00, "p": 1.05, "pr": Vector3(8, 0, 0), "sp": Vector3(30, 0, 0), "sr": Vector3(174, -14, 14), "sl": Vector3(168, 14, -14)},
		{"t": 0.44, "p": 1.52, "pr": Vector3(-12, 0, 0), "sp": Vector3(10, 0, 0), "sr": Vector3(165, -8, 10), "sl": Vector3(158, 8, -10)},
		{"t": 0.70, "p": 0.68, "pr": Vector3(0, 0, 0), "sp": Vector3(-52, 0, 0), "sr": Vector3(-30, -8, 8), "sl": Vector3(-24, 8, -8), "hl": Vector3(62, 0, -10), "kl": Vector3(-92, 0, 0)},
		{"t": 1.00, "p": 0.84, "sp": Vector3(-26, 0, 0), "sr": Vector3(10, -8, 12), "sl": Vector3(10, 8, -12)},
	],
	"hammer_real_impact": [
		{"t": 0.00, "p": 0.66, "sp": Vector3(-38, -56, 0), "sr": Vector3(-28, -24, 24), "er": Vector3(76, 0, 0), "sl": Vector3(54, 24, -22), "el": Vector3(68, 0, 0), "hl": Vector3(58, 0, -10), "kl": Vector3(-86, 0, 0), "hr": Vector3(-32, 0, 10), "kr": Vector3(-48, 0, 0)},
		{"t": 0.36, "p": 1.48, "sp": Vector3(24, 22, 0), "sr": Vector3(172, 16, 12), "er": Vector3(6, 0, 0), "ws": Vector3(-18, 0, 0), "sl": Vector3(145, -16, -18), "hl": Vector3(44, 0, -8), "kl": Vector3(-78, 0, 0)},
		{"t": 0.74, "p": 0.80, "sp": Vector3(-32, 32, 0), "sr": Vector3(124, 20, 18), "er": Vector3(18, 0, 0)},
		{"t": 1.00, "p": 0.88, "sp": Vector3(-12, 14, 0), "sr": Vector3(76, 10, 20), "er": Vector3(36, 0, 0)},
	],

	# === SKILLS, TAUNT, SWITCH & RECOIL ===
	"taunt": [
		{"t": 0.00, "p": 0.90, "sp": Vector3(8, -18, 0), "sr": Vector3(-18, -15, 22), "er": Vector3(26, 0, 0), "sl": Vector3(32, 16, -24), "el": Vector3(68, 0, 0)},
		{"t": 0.45, "p": 0.92, "sp": Vector3(12, 24, 0), "hd": Vector3(10, -18, 0), "sr": Vector3(-24, 24, 34), "er": Vector3(18, 0, 0), "ws": Vector3(0, 0, 22), "sl": Vector3(88, 22, -28), "el": Vector3(82, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-8, 14, 0), "sr": Vector3(-16, 10, 22), "sl": Vector3(38, -10, -20), "el": Vector3(48, 0, 0)},
	],
	"taunt_s_rank": [
		{"t": 0.00, "p": 0.90, "sp": Vector3(-6, -32, 0), "sr": Vector3(86, -42, 42), "er": Vector3(14, 0, 0), "ws": Vector3(0, 0, 180), "sl": Vector3(22, 18, -24)},
		{"t": 0.50, "p": 0.92, "pr": Vector3(0, 180, 0), "sp": Vector3(12, 24, 0), "sr": Vector3(110, 32, 36), "er": Vector3(44, 0, 0), "ws": Vector3(0, 0, 360), "sl": Vector3(-18, 22, -26)},
		{"t": 1.00, "p": 0.90, "pr": Vector3(0, 360, 0), "sp": Vector3(8, -16, 0), "sr": Vector3(-20, -14, 22), "er": Vector3(28, 0, 0)},
	],
	"weapon_switch": [
		{"t": 0.00, "p": 0.90, "sp": Vector3(-8, -28, 0), "sr": Vector3(34, -22, 28), "er": Vector3(68, 0, 0), "ws": Vector3(0, 0, 180), "sl": Vector3(26, 14, -24)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-6, 16, 0), "sr": Vector3(-20, 14, 20), "er": Vector3(34, 0, 0), "ws": Vector3(0, 0, 360), "sl": Vector3(22, -14, -18)},
	],
	"judgment_cut": [
		{"t": 0.00, "p": 0.78, "sp": Vector3(-24, 36, 0), "sr": Vector3(28, 48, 12), "er": Vector3(78, 0, 0), "sl": Vector3(46, 22, -14), "el": Vector3(68, 0, 0), "hl": Vector3(48, 0, -10), "kl": Vector3(-72, 0, 0)},
		{"t": 0.36, "p": 0.76, "sp": Vector3(-28, 44, 0), "sr": Vector3(24, 54, 10), "er": Vector3(86, 0, 0)},
		{"t": 0.68, "p": 0.92, "sp": Vector3(-12, -52, 0), "sr": Vector3(118, -64, 38), "er": Vector3(8, 0, 0), "wr": Vector3(0, 0, -52), "sl": Vector3(-24, 28, -26)},
		{"t": 1.00, "p": 0.88, "sp": Vector3(-10, -28, 0), "sr": Vector3(64, -36, 26), "er": Vector3(22, 0, 0)},
	],
	"meteor_rain": [
		{"t": 0.00, "p": 0.92, "sp": Vector3(16, -24, 0), "sr": Vector3(172, 0, 10), "er": Vector3(6, 0, 0), "ws": Vector3(14, 0, 0), "sl": Vector3(145, 0, -16)},
		{"t": 0.45, "p": 1.04, "sp": Vector3(20, 0, 0), "sr": Vector3(178, 0, 6), "er": Vector3(4, 0, 0), "ws": Vector3(18, 0, 0), "sl": Vector3(156, 0, -12)},
		{"t": 1.00, "p": 0.84, "sp": Vector3(-28, 12, 0), "sr": Vector3(32, 18, 22), "er": Vector3(18, 0, 0)},
	],
	"hurt": [
		{"t": 0.00, "p": 0.86, "sp": Vector3(28, -18, 0), "hd": Vector3(18, 0, 0), "sr": Vector3(-24, 0, 44), "er": Vector3(22, 0, 0), "sl": Vector3(-24, 0, -44), "el": Vector3(22, 0, 0)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(8, 0, 0), "sr": Vector3(-14, 0, 24), "sl": Vector3(14, 0, -24)},
	],
	"hurt_heavy": [
		{"t": 0.00, "p": 0.78, "sp": Vector3(44, -26, 0), "hd": Vector3(26, 0, 0), "sr": Vector3(-38, 0, 62), "er": Vector3(28, 0, 0), "sl": Vector3(-38, 0, -62), "el": Vector3(28, 0, 0), "hl": Vector3(24, 0, -10), "kl": Vector3(-42, 0, 0)},
		{"t": 0.50, "p": 0.72, "sp": Vector3(36, 12, 0), "sr": Vector3(-28, 0, 52), "sl": Vector3(-28, 0, -52), "hl": Vector3(36, 0, -10), "kl": Vector3(-64, 0, 0)},
		{"t": 1.00, "p": 0.88, "sp": Vector3(10, 0, 0), "sr": Vector3(-16, 0, 26), "sl": Vector3(14, 0, -24)},
	],
	"enemy_step": [
		{"t": 0.00, "p": 0.84, "pr": Vector3(18, 0, 0), "sp": Vector3(-18, 0, 0), "hl": Vector3(82, 0, -10), "kl": Vector3(-118, 0, 0), "hr": Vector3(12, 0, 10), "kr": Vector3(-24, 0, 0), "sr": Vector3(-26, 0, 34), "sl": Vector3(38, 0, -34)},
		{"t": 0.45, "p": 0.96, "pr": Vector3(140, 0, 0), "sp": Vector3(-14, 0, 0), "hl": Vector3(54, 0, -10), "kl": Vector3(-86, 0, 0)},
		{"t": 1.00, "p": 0.92, "pr": Vector3(360, 0, 0), "sp": Vector3(-8, 0, 0), "hl": Vector3(28, 0, -8), "kl": Vector3(-44, 0, 0)},
	],
	"air_trick": [
		{"t": 0.00, "p": 0.90, "pr": Vector3(0, 0, 0), "sp": Vector3(-34, 0, 0), "sr": Vector3(-44, -22, 22), "er": Vector3(18, 0, 0), "sl": Vector3(52, 0, -24)},
		{"t": 0.55, "p": 0.92, "pr": Vector3(0, 180, 0), "sp": Vector3(-24, 0, 0), "sr": Vector3(86, 22, 26), "sl": Vector3(-24, 0, -28)},
		{"t": 1.00, "p": 0.90, "pr": Vector3(0, 360, 0), "sp": Vector3(-12, 0, 0), "sr": Vector3(32, 0, 22), "sl": Vector3(22, 0, -22)},
	],
	"sword_back_slash": [
		{"t": 0.00, "p": 0.88, "pr": Vector3(0, 0, 0), "sp": Vector3(-14, 58, 0), "sr": Vector3(68, 74, 38), "er": Vector3(18, 0, 0), "sl": Vector3(-24, 24, -28)},
		{"t": 0.45, "p": 0.86, "pr": Vector3(0, -180, 0), "sp": Vector3(-24, -68, 0), "sr": Vector3(92, -78, 32), "er": Vector3(8, 0, 0), "sl": Vector3(44, -28, -32)},
		{"t": 1.00, "p": 0.90, "pr": Vector3(0, -360, 0), "sp": Vector3(-10, -18, 0), "sr": Vector3(42, -24, 22), "sl": Vector3(20, 14, -20)},
	],
	"guard_counter": [
		{"t": 0.00, "p": 0.78, "sp": Vector3(-18, -46, 0), "sr": Vector3(46, -42, 34), "er": Vector3(78, 0, 0), "sl": Vector3(62, 42, -16), "el": Vector3(64, 0, 0), "hl": Vector3(52, 0, -10), "kl": Vector3(-76, 0, 0)},
		{"t": 0.34, "p": 0.90, "sp": Vector3(-28, 56, 0), "sr": Vector3(132, 68, 28), "er": Vector3(8, 0, 0), "wr": Vector3(0, 0, -68), "sl": Vector3(-34, 22, -28)},
		{"t": 0.72, "p": 0.86, "sp": Vector3(-16, 42, 0), "sr": Vector3(96, 54, 24), "er": Vector3(16, 0, 0), "sl": Vector3(-24, 14, -22)},
		{"t": 1.00, "p": 0.90, "sp": Vector3(-8, 16, 0), "sr": Vector3(42, 18, 20), "er": Vector3(28, 0, 0)},
	],
	"critical_riposte": [
		{"t": 0.00, "p": 0.82, "sp": Vector3(-22, -48, 0), "sr": Vector3(-26, -34, 28), "er": Vector3(68, 0, 0), "sl": Vector3(44, 26, -18), "hl": Vector3(46, 0, -10), "kl": Vector3(-68, 0, 0)},
		{"t": 0.28, "p": 0.78, "sp": Vector3(-36, 18, 0), "sr": Vector3(96, 12, 8), "er": Vector3(4, 0, 0), "wr": Vector3(0, 0, -82), "sl": Vector3(72, -14, -14), "hl": Vector3(56, 0, -8), "kl": Vector3(-78, 0, 0), "hr": Vector3(-48, 0, 8)},
		{"t": 0.56, "p": 0.76, "sp": Vector3(-32, 16, 0), "sr": Vector3(94, 10, 8), "er": Vector3(6, 0, 0), "wr": Vector3(0, 0, -80)},
		{"t": 0.78, "p": 0.94, "pr": Vector3(0, -18, 0), "sp": Vector3(18, -58, 0), "sr": Vector3(114, -74, 42), "er": Vector3(14, 0, 0), "sl": Vector3(-36, 22, -32)},
		{"t": 1.00, "p": 0.90, "pr": Vector3(0, 0, 0), "sp": Vector3(-8, -12, 0), "sr": Vector3(36, -14, 22), "sl": Vector3(20, 12, -20)},
	],
	"dodge_roll": [
		{"t": 0.00, "p": 0.74, "pr": Vector3(-38, 0, 0), "sp": Vector3(-34, 0, 0), "sr": Vector3(64, 0, 26), "er": Vector3(84, 0, 0), "sl": Vector3(64, 0, -26), "el": Vector3(84, 0, 0), "hl": Vector3(74, 0, -10), "kl": Vector3(-115, 0, 0), "hr": Vector3(74, 0, 10), "kr": Vector3(-115, 0, 0)},
		{"t": 0.38, "p": 0.58, "pr": Vector3(-175, 0, 0), "sp": Vector3(-42, 0, 0), "sr": Vector3(76, 0, 20), "er": Vector3(96, 0, 0), "sl": Vector3(76, 0, -20), "el": Vector3(96, 0, 0), "hl": Vector3(86, 0, -8), "kl": Vector3(-124, 0, 0), "hr": Vector3(86, 0, 8), "kr": Vector3(-124, 0, 0)},
		{"t": 0.74, "p": 0.68, "pr": Vector3(-320, 0, 0), "sp": Vector3(-28, 0, 0), "hl": Vector3(58, 0, -10), "kl": Vector3(-92, 0, 0), "hr": Vector3(32, 0, 10), "kr": Vector3(-62, 0, 0)},
		{"t": 1.00, "p": 0.86, "pr": Vector3(-360, 0, 0), "sp": Vector3(-14, 0, 0), "sr": Vector3(-18, 0, 24), "sl": Vector3(24, 0, -22), "hl": Vector3(32, 0, -8), "kl": Vector3(-48, 0, 0)},
	],
	# === ETAP 2 & 3: RMB 360 WHIRLWIND + STARTER Q + 5 EPIC DMC5 SHOP SKILLS ===
	"sword_whirlwind": [
		{"t": 0.00, "ease": "in", "pz": 0.06, "pr": Vector3(0, 0, 0), "sp": Vector3(-18, -32, -4), "ch": Vector3(-8, -18, 0), "hd": Vector3(14, 32, 0), "sr": Vector3(86, -34, 66), "er": Vector3(10, 0, 0), "wr": Vector3(0, 0, -84), "sl": Vector3(62, 0, -52), "el": Vector3(28, 0, 0), "hl": Vector3(38, 6, -10), "kl": Vector3(-56, 0, 0), "hr": Vector3(-22, -6, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 0.28, "ease": "snap", "pz": -0.06, "pr": Vector3(0, 140, -6), "sp": Vector3(-22, 16, -6), "ch": Vector3(-10, 10, 0), "hd": Vector3(18, -16, 0), "sr": Vector3(90, 12, 74), "er": Vector3(6, 0, 0), "wr": Vector3(8, 0, -88), "sl": Vector3(72, -12, -60), "el": Vector3(20, 0, 0), "hl": Vector3(44, 6, -12), "kl": Vector3(-66, 0, 0), "hr": Vector3(-18, -6, 12), "kr": Vector3(-40, 0, 0)},
		{"t": 0.62, "ease": "overshoot", "pz": -0.08, "pr": Vector3(0, 300, -4), "sp": Vector3(-20, 22, -4), "ch": Vector3(-8, 14, 0), "hd": Vector3(16, -22, 0), "sr": Vector3(88, 18, 72), "er": Vector3(8, 0, 0), "wr": Vector3(6, 0, -86), "sl": Vector3(66, -14, -56), "el": Vector3(24, 0, 0), "hl": Vector3(42, 6, -12), "kl": Vector3(-62, 0, 0), "hr": Vector3(-20, -6, 12), "kr": Vector3(-36, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": 0.0, "pr": Vector3(0, 360, 0), "sp": Vector3(-10, -18, 0), "ch": Vector3(-4, -12, 0), "hd": Vector3(8, 22, 0), "sr": Vector3(-22, -16, 22), "er": Vector3(26, 0, 0), "wr": Vector3(0, 0, 0), "sl": Vector3(26, 16, -18), "el": Vector3(54, 0, 0), "hl": Vector3(22, 8, -9), "kl": Vector3(-28, 0, 0), "hr": Vector3(-18, -8, 9), "kr": Vector3(-18, 0, 0)},
	],
	"claw_waves": [
		{"t": 0.00, "ease": "in", "pz": 0.12, "sp": Vector3(-14, -66, 6), "ch": Vector3(-8, -42, 4), "hd": Vector3(12, 62, -6), "sr": Vector3(72, -82, 48), "er": Vector3(46, 0, 0), "wr": Vector3(0, -18, -68), "sl": Vector3(60, 48, -26), "el": Vector3(54, 0, 0), "hl": Vector3(44, 8, -10), "kl": Vector3(-62, 0, 0), "hr": Vector3(-26, -8, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 0.34, "ease": "snap", "pz": -0.18, "sp": Vector3(-34, 62, -8), "ch": Vector3(-16, 40, -6), "hd": Vector3(26, -62, 6), "sr": Vector3(92, 78, 36), "er": Vector3(6, 0, 0), "wr": Vector3(20, 14, -76), "sl": Vector3(-32, -26, -34), "el": Vector3(24, 0, 0), "hl": Vector3(56, 8, -10), "kl": Vector3(-80, 0, 0), "hr": Vector3(-38, -8, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 0.72, "ease": "overshoot", "pz": -0.14, "sp": Vector3(-26, 66, -6), "ch": Vector3(-12, 44, -4), "hd": Vector3(20, -64, 4), "sr": Vector3(68, 84, 30), "er": Vector3(16, 0, 0), "wr": Vector3(12, 10, -52), "sl": Vector3(-24, -18, -24), "el": Vector3(36, 0, 0), "hl": Vector3(44, 6, -10), "kl": Vector3(-62, 0, 0), "hr": Vector3(-30, -6, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": 0.0, "sp": Vector3(-10, -18, 0), "sr": Vector3(-22, -16, 22), "er": Vector3(26, 0, 0), "sl": Vector3(24, 16, -18), "hl": Vector3(22, 8, -9), "kl": Vector3(-28, 0, 0), "hr": Vector3(-18, -8, 9), "kr": Vector3(-18, 0, 0)},
	],
	"phantom_stinger": [
		{"t": 0.00, "ease": "in", "pz": 0.10, "sp": Vector3(-28, -32, 0), "hd": Vector3(22, 30, 0), "sr": Vector3(42, -26, 20), "er": Vector3(72, 0, 0), "sl": Vector3(-32, 18, -26), "el": Vector3(36, 0, 0), "hl": Vector3(48, 0, -8), "kl": Vector3(-68, 0, 0), "hr": Vector3(-34, 0, 8), "kr": Vector3(-36, 0, 0)},
		{"t": 0.35, "ease": "snap", "pz": -0.22, "sp": Vector3(-36, -16, 0), "hd": Vector3(30, 18, 0), "sr": Vector3(94, 14, 6), "er": Vector3(4, 0, 0), "wr": Vector3(0, 0, -88), "sl": Vector3(-54, -18, -32), "el": Vector3(18, 0, 0), "hl": Vector3(58, 0, -8), "kl": Vector3(-78, 0, 0), "hr": Vector3(-52, 0, 8), "kr": Vector3(-22, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": -0.02, "sp": Vector3(-12, -16, 0), "sr": Vector3(14, -12, 22), "er": Vector3(28, 0, 0), "sl": Vector3(18, 12, -20), "hl": Vector3(24, 6, -8), "kl": Vector3(-34, 0, 0), "hr": Vector3(-18, -6, 8), "kr": Vector3(-20, 0, 0)},
	],
	"crimson_vortex": [
		# Magic Bow summon (0.00-0.20) -> deep draw & aim (0.20-0.66) -> release recoil (0.68-0.84) -> settle (0.84-1.00)
		{"t": 0.00, "ease": "in", "pz": 0.06, "sp": Vector3(-8, -28, 0), "ch": Vector3(-4, -18, 0), "hd": Vector3(4, 34, 0), "sl": Vector3(68, 42, -16), "el": Vector3(38, 0, 0), "sr": Vector3(24, -22, 24), "er": Vector3(68, 0, 0), "hl": Vector3(30, 0, -10), "kl": Vector3(-42, 0, 0), "hr": Vector3(-22, 0, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 0.20, "ease": "out", "pz": 0.04, "sp": Vector3(-10, -48, 0), "ch": Vector3(-4, -28, 0), "hd": Vector3(6, 62, 0), "sl": Vector3(90, 44, -8), "el": Vector3(8, 0, 0), "wl": Vector3(0, 0, 0), "sr": Vector3(86, 22, 28), "er": Vector3(42, 0, 0), "hl": Vector3(38, 0, -10), "kl": Vector3(-50, 0, 0), "hr": Vector3(-28, 0, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 0.66, "ease": "in", "pz": 0.14, "sp": Vector3(-14, -56, -4), "ch": Vector3(-6, -34, 0), "hd": Vector3(8, 72, 0), "sl": Vector3(92, 48, -6), "el": Vector3(6, 0, 0), "wl": Vector3(0, 0, 0), "sr": Vector3(88, 52, 42), "er": Vector3(114, 0, 0), "hl": Vector3(44, 0, -12), "kl": Vector3(-58, 0, 0), "hr": Vector3(-34, 0, 12), "kr": Vector3(-36, 0, 0)},
		{"t": 0.74, "ease": "snap", "pz": 0.22, "sp": Vector3(-4, -64, 6), "ch": Vector3(4, -38, 4), "hd": Vector3(4, 78, 0), "sl": Vector3(106, 46, -12), "el": Vector3(14, 0, 0), "sr": Vector3(64, -48, 62), "er": Vector3(24, 0, 0), "hl": Vector3(32, 0, -10), "kl": Vector3(-42, 0, 0), "hr": Vector3(-24, 0, 10), "kr": Vector3(-30, 0, 0)},
		{"t": 0.88, "ease": "out", "pz": 0.10, "sp": Vector3(-8, -32, 0), "ch": Vector3(-2, -16, 0), "hd": Vector3(4, 40, 0), "sl": Vector3(66, 28, -18), "el": Vector3(32, 0, 0), "sr": Vector3(28, -26, 32), "er": Vector3(42, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": 0.0, "sp": Vector3(-8, -14, 0), "ch": Vector3(0, 0, 0), "hd": Vector3(0, 12, 0), "sr": Vector3(-18, -12, 22), "er": Vector3(28, 0, 0), "sl": Vector3(22, 12, -20), "el": Vector3(24, 0, 0), "hl": Vector3(20, 6, -8), "kl": Vector3(-28, 0, 0), "hr": Vector3(-16, -6, 8), "kr": Vector3(-18, 0, 0)},
	],
	"dimension_rend": [
		{"t": 0.00, "ease": "in", "pz": 0.08, "sp": Vector3(-26, 42, 0), "hd": Vector3(22, -40, 0), "sr": Vector3(26, 54, 12), "er": Vector3(84, 0, 0), "sl": Vector3(52, 24, -14), "el": Vector3(72, 0, 0), "hl": Vector3(52, 0, -10), "kl": Vector3(-76, 0, 0), "hr": Vector3(-26, 0, 10), "kr": Vector3(-34, 0, 0)},
		{"t": 0.34, "ease": "in", "pz": 0.10, "sp": Vector3(-30, 50, 0), "hd": Vector3(24, -46, 0), "sr": Vector3(22, 60, 10), "er": Vector3(90, 0, 0), "sl": Vector3(56, 28, -12), "el": Vector3(78, 0, 0), "hl": Vector3(54, 0, -10), "kl": Vector3(-80, 0, 0), "hr": Vector3(-28, 0, 10), "kr": Vector3(-36, 0, 0)},
		{"t": 0.58, "ease": "snap", "pz": -0.18, "sp": Vector3(-12, -58, -6), "hd": Vector3(12, 56, 6), "sr": Vector3(118, -72, 42), "er": Vector3(6, 0, 0), "wr": Vector3(0, 0, -64), "sl": Vector3(-32, 30, -28), "el": Vector3(28, 0, 0), "hl": Vector3(36, 0, -10), "kl": Vector3(-52, 0, 0), "hr": Vector3(44, 0, 10), "kr": Vector3(-56, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": -0.04, "sp": Vector3(-10, -28, 0), "sr": Vector3(58, -32, 26), "er": Vector3(24, 0, 0), "sl": Vector3(16, 18, -20), "hl": Vector3(24, 6, -8), "kl": Vector3(-32, 0, 0), "hr": Vector3(-18, -6, 8), "kr": Vector3(-22, 0, 0)},
	],
	"abyss_rain": [
		{"t": 0.00, "ease": "in", "pz": 0.04, "sp": Vector3(22, -26, 0), "hd": Vector3(-18, 22, 0), "sr": Vector3(174, 0, 12), "er": Vector3(6, 0, 0), "ws": Vector3(16, 0, 0), "sl": Vector3(148, 0, -16), "el": Vector3(14, 0, 0), "hl": Vector3(26, 6, -10), "kl": Vector3(-38, 0, 0), "hr": Vector3(-20, -6, 10), "kr": Vector3(-26, 0, 0)},
		{"t": 0.42, "ease": "snap", "pz": 0.0, "sp": Vector3(30, 0, 0), "hd": Vector3(-24, 0, 0), "sr": Vector3(178, 0, 8), "er": Vector3(4, 0, 0), "ws": Vector3(20, 0, 0), "sl": Vector3(164, 0, -12), "el": Vector3(10, 0, 0), "hl": Vector3(30, 6, -10), "kl": Vector3(-44, 0, 0), "hr": Vector3(-22, -6, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 0.78, "ease": "overshoot", "pz": -0.14, "sp": Vector3(-34, 18, 0), "hd": Vector3(28, -14, 0), "sr": Vector3(32, 22, 24), "er": Vector3(16, 0, 0), "ws": Vector3(-10, 0, 0), "sl": Vector3(-24, -18, -24), "el": Vector3(32, 0, 0), "hl": Vector3(48, 6, -10), "kl": Vector3(-70, 0, 0), "hr": Vector3(-32, -6, 10), "kr": Vector3(-28, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": 0.0, "sp": Vector3(-10, -16, 0), "sr": Vector3(-20, -14, 22), "er": Vector3(26, 0, 0)},
	],
	"apocalypse_judgment": [
		{"t": 0.00, "ease": "in", "pz": 0.10, "sp": Vector3(-38, 0, 0), "ch": Vector3(-16, 0, 0), "hd": Vector3(-22, 0, 0), "sr": Vector3(52, 28, 22), "er": Vector3(82, 0, 0), "sl": Vector3(52, -28, -22), "el": Vector3(82, 0, 0), "hl": Vector3(58, 0, -10), "kl": Vector3(-86, 0, 0), "hr": Vector3(-28, 0, 10), "kr": Vector3(-36, 0, 0)},
		{"t": 0.30, "ease": "snap", "pz": 0.04, "sp": Vector3(34, 0, 0), "ch": Vector3(16, 0, 0), "hd": Vector3(26, 0, 0), "sr": Vector3(-30, -32, 78), "er": Vector3(10, 0, 0), "sl": Vector3(-30, 32, -78), "el": Vector3(10, 0, 0), "hl": Vector3(28, 0, -12), "kl": Vector3(-42, 0, 0), "hr": Vector3(-18, 0, 12), "kr": Vector3(-24, 0, 0)},
		{"t": 0.54, "ease": "in", "pz": 0.06, "sp": Vector3(32, -24, 0), "hd": Vector3(-24, 20, 0), "sr": Vector3(174, -18, 16), "er": Vector3(8, 0, 0), "sl": Vector3(166, 18, -16), "el": Vector3(10, 0, 0), "hl": Vector3(38, 0, -10), "kl": Vector3(-60, 0, 0), "hr": Vector3(-22, 0, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 0.78, "ease": "snap", "pz": -0.22, "sp": Vector3(-52, 14, 0), "ch": Vector3(-20, 8, 0), "hd": Vector3(36, -10, 0), "sr": Vector3(-30, -8, 10), "er": Vector3(6, 0, 0), "wr": Vector3(22, 0, 0), "sl": Vector3(-26, 8, -10), "el": Vector3(10, 0, 0), "hl": Vector3(64, 0, -10), "kl": Vector3(-94, 0, 0), "hr": Vector3(-44, 0, 10), "kr": Vector3(-32, 0, 0)},
		{"t": 1.00, "ease": "out", "pz": -0.02, "sp": Vector3(-14, -16, 0), "sr": Vector3(-18, -12, 24), "er": Vector3(26, 0, 0), "sl": Vector3(22, 12, -20), "hl": Vector3(24, 6, -8), "kl": Vector3(-32, 0, 0), "hr": Vector3(-18, -6, 8), "kr": Vector3(-20, 0, 0)},
	],
}

const AERIAL_OR_FLIP_TRACKS: Array[String] = [
	"high_time", "dual_rising_fang", "ham_golf_launch", "dodge_back", "double_jump", "enemy_step", "dodge_roll"
]

const SPIN_TRACKS: Array[String] = [
	"combo_7", "combo_10", "sword_whirlwind", "dual_4", "dual_5", "ham_4", "dodge_fwd", "dodge_back", "dodge_roll",
	"double_jump", "enemy_step", "air_trick", "sword_back_slash", "taunt_s_rank"
]

static func _ease_curve(u: float, mode: String) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	match mode:
		"in":
			return x * x * x
		"out":
			return 1.0 - pow(1.0 - x, 3.0)
		"snap":
			return 1.0 - pow(1.0 - x, 4.0)
		"overshoot":
			var t: float = x - 1.0
			return 1.0 + 2.15 * (t * t * t) + 1.15 * (t * t)
		_:
			# Quintic ease-in-out
			return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

static func _compute_grounded_pelvis_y(hl: Vector3, kl: Vector3, hr: Vector3, kr: Vector3) -> float:
	# Rig exact lengths: thigh = 0.44m, shin/boot = 0.48m, hip socket Y offset = -0.02m
	var lh: float = 0.44 * cos(deg_to_rad(hl.x)) + 0.48 * cos(deg_to_rad(hl.x + kl.x))
	var rh: float = 0.44 * cos(deg_to_rad(hr.x)) + 0.48 * cos(deg_to_rad(hr.x + kr.x))
	return clampf(0.02 + maxf(lh, rh), 0.58, 0.94)

static func _sample(track: Array, p: float) -> Dictionary:
	var n: int = track.size()
	if n == 1:
		return track[0]
	var prev: Dictionary = track[0]
	var nxt: Dictionary = track[n - 1]
	for i in range(n - 1):
		if p >= float(track[i]["t"]) and p <= float(track[i + 1]["t"]):
			prev = track[i]
			nxt = track[i + 1]
			break
	var span: float = maxf(0.001, float(nxt["t"]) - float(prev["t"]))
	var u: float = clampf((p - float(prev["t"])) / span, 0.0, 1.0)
	var ease_mode: String = String(prev.get("ease", "inout"))
	var sm: float = _ease_curve(u, ease_mode)
	var out: Dictionary = {}
	for k in ["sp", "ch", "hd", "sr", "er", "wr", "sl", "el", "wl", "hl", "kl", "hr", "kr", "pr", "ws"]:
		var a: Vector3 = prev.get(k, Vector3.ZERO)
		var b: Vector3 = nxt.get(k, Vector3.ZERO)
		out[k] = a.lerp(b, sm)
	out["p"] = lerpf(float(prev.get("p", 0.90)), float(nxt.get("p", 0.90)), sm)
	out["px"] = lerpf(float(prev.get("px", 0.0)), float(nxt.get("px", 0.0)), sm)
	out["pz"] = lerpf(float(prev.get("pz", 0.0)), float(nxt.get("pz", 0.0)), sm)
	return out

static func _lerp_deg(cur: Vector3, tgt: Vector3, weight: float) -> Vector3:
	return Vector3(
		rad_to_deg(lerp_angle(deg_to_rad(cur.x), deg_to_rad(tgt.x), weight)),
		rad_to_deg(lerp_angle(deg_to_rad(cur.y), deg_to_rad(tgt.y), weight)),
		rad_to_deg(lerp_angle(deg_to_rad(cur.z), deg_to_rad(tgt.z), weight)),
	)

static func apply_pose(rig: Dictionary, anim: String, progress: float, time_acc: float, speed_ratio: float, delta: float = 0.016, weapon_id: String = "sword", vel_y: float = 0.0, turn_lean: float = 0.0) -> void:
	if not rig.has("pelvis"):
		return
	var pelvis: Node3D = rig["pelvis"]
	var spine: Node3D = rig["spine"]
	var chest: Node3D = rig["chest"]
	var head: Node3D = rig["head"]
	var sr: Node3D = rig["shoulder_r"]
	var er: Node3D = rig["elbow_r"]
	var wr: Node3D = rig["wrist_r"]
	var sl: Node3D = rig["shoulder_l"]
	var el: Node3D = rig["elbow_l"]
	var wl: Node3D = rig["wrist_l"]
	var hl: Node3D = rig["hip_l"]
	var kl: Node3D = rig["knee_l"]
	var hr: Node3D = rig["hip_r"]
	var kr: Node3D = rig["knee_r"]
	var cb: Node3D = rig["coat_back"]
	var cl: Node3D = rig["coat_l"]
	var cr: Node3D = rig["coat_r"]
	var ws: Node3D = rig.get("weapon_socket", null)

	var p_pos := Vector3(0, 0.92, 0)
	var p_rot := Vector3.ZERO
	var sp_rot := Vector3.ZERO
	var ch_rot := Vector3.ZERO
	var hd_rot := Vector3.ZERO
	var sr_rot := Vector3(-18, 0, 20)
	var er_rot := Vector3(26, 0, 0)
	var wr_rot := Vector3.ZERO
	var sl_rot := Vector3(14, 0, -18)
	var el_rot := Vector3(36, 0, 0)
	var wl_rot := Vector3.ZERO
	var hl_rot := Vector3(14, 6, -6)
	var kl_rot := Vector3(-20, 0, 0)
	var hr_rot := Vector3(-14, -6, 6)
	var kr_rot := Vector3(-16, 0, 0)
	var ws_off := Vector3.ZERO
	var coat_flare: float = 10.0 + speed_ratio * 24.0
	var blend_speed: float = 24.0

	var p: float = clampf(progress, 0.0, 1.0)
	var e_out: float = 1.0 - pow(1.0 - p, 3.0)

	var is_spin_track: bool = false
	if TRACKS.has(anim):
		var pose: Dictionary = _sample(TRACKS[anim], p)
		p_pos.x = float(pose["px"])
		p_pos.z = float(pose["pz"])
		p_rot = pose["pr"]
		sp_rot = pose["sp"]
		ch_rot = pose["ch"]
		hd_rot = pose["hd"]
		sr_rot = pose["sr"]
		er_rot = pose["er"]
		wr_rot = pose["wr"]
		sl_rot = pose["sl"]
		el_rot = pose["el"] if pose["el"] != Vector3.ZERO else Vector3(24, 0, 0)
		wl_rot = pose["wl"]
		hl_rot = pose["hl"] if pose["hl"] != Vector3.ZERO else Vector3(28, 0, -8)
		kl_rot = pose["kl"] if pose["kl"] != Vector3.ZERO else Vector3(-42, 0, 0)
		hr_rot = pose["hr"] if pose["hr"] != Vector3.ZERO else Vector3(-24, 0, 8)
		kr_rot = pose["kr"] if pose["kr"] != Vector3.ZERO else Vector3(-26, 0, 0)
		ws_off = pose["ws"]
		if anim in AERIAL_OR_FLIP_TRACKS:
			p_pos.y = float(pose["p"])
		else:
			# Analytical 2-bone leg foot grounding: boots NEVER levitate above y = 0!
			p_pos.y = _compute_grounded_pelvis_y(hl_rot, kl_rot, hr_rot, kr_rot)
		is_spin_track = (anim in SPIN_TRACKS) or absf(p_rot.y) > 150.0 or absf(p_rot.x) > 150.0
		coat_flare = 46.0 + sin(p * PI) * 26.0
		# Torso-lead anticipation twist: spine yaw leads the arm swing on wind-up!
		if p < 0.28 and not (anim in ["dodge_roll", "dodge_fwd", "dodge_back", "dodge_left", "dodge_right", "double_jump", "enemy_step", "hurt", "hurt_heavy"]):
			sp_rot.y += (sr_rot.y - sp_rot.y) * 0.22 * (1.0 - p / 0.28)
		# Variable blend speed: explosive snap during active cut, fluid settle in recovery
		if p >= 0.18 and p <= 0.64:
			blend_speed = 54.0
		elif p >= 0.72:
			blend_speed = 26.0
		else:
			blend_speed = 40.0
	else:
		match anim:
			"idle_combat":
				var b: float = sin(time_acc * 2.5)
				p_pos.y = 0.89 + b * 0.015
				hl_rot = Vector3(22, 8, -9); kl_rot = Vector3(-28, 0, 0)
				hr_rot = Vector3(-18, -8, 9); kr_rot = Vector3(-18, 0, 0)
				if weapon_id == "dual":
					p_pos.y = 0.84 + b * 0.015
					sp_rot = Vector3(-18 + b * 2, 0, 0); ch_rot = Vector3(-8, 0, 0); hd_rot = Vector3(18, 0, 0)
					sr_rot = Vector3(38, -22, 32); er_rot = Vector3(72, 0, 0)
					sl_rot = Vector3(42, 22, -32); el_rot = Vector3(68, 0, 0)
					hl_rot = Vector3(32, 10, -10); kl_rot = Vector3(-42, 0, 0)
					hr_rot = Vector3(-26, -10, 10); kr_rot = Vector3(-26, 0, 0)
				elif weapon_id == "hammer":
					sp_rot = Vector3(-6 + b * 1.5, -18, 0); ch_rot = Vector3(-2, -12, 0); hd_rot = Vector3(6, 26, 0)
					sr_rot = Vector3(118, -20, 26); er_rot = Vector3(88, 0, 0); ws_off = Vector3(-26, 0, 0)
					sl_rot = Vector3(14, 18, -22); el_rot = Vector3(64, 0, 0)
				else:
					sp_rot = Vector3(-8 + b * 2, -22, 0); ch_rot = Vector3(-4, -14, 0); hd_rot = Vector3(6, 30, 0)
					sr_rot = Vector3(-24, -18, 22); er_rot = Vector3(26, 0, 0); ws_off = Vector3(-14, 0, 12)
					sl_rot = Vector3(26, 18, -18); el_rot = Vector3(58, 0, 0)
				blend_speed = 14.0
			"run":
				var c: float = sin(time_acc * 14.0); var c2: float = cos(time_acc * 14.0)
				p_pos.y = 0.88 + absf(c2) * 0.048
				hl_rot = Vector3(50 * c, 0, -4); kl_rot = Vector3(-(maxf(0.0, -58.0 * c) + 14.0), 0, 0)
				hr_rot = Vector3(-50 * c, 0, 4); kr_rot = Vector3(-(maxf(0.0, 58.0 * c) + 14.0), 0, 0)
				if weapon_id == "dual":
					sp_rot = Vector3(-28, c * 10, turn_lean * 14.0); ch_rot = Vector3(-8, 0, 0); hd_rot = Vector3(24, 0, 0)
					sr_rot = Vector3(-48 + 14 * c, -12, 26); er_rot = Vector3(24, 0, 0)
					sl_rot = Vector3(-48 - 14 * c, 12, -26); el_rot = Vector3(24, 0, 0)
				elif weapon_id == "hammer":
					sp_rot = Vector3(-18, -14 + c * 6, turn_lean * 10.0); ch_rot = Vector3(-6, -12, 0); hd_rot = Vector3(18, 18, 0)
					sr_rot = Vector3(88, -16, 22); er_rot = Vector3(68, 0, 0); ws_off = Vector3(-20, 0, 0)
					sl_rot = Vector3(42 * c, 0, -18); el_rot = Vector3(66, 0, 0)
				else:
					sp_rot = Vector3(-22, c * 8, turn_lean * 14.0); ch_rot = Vector3(-6, -20, 0); hd_rot = Vector3(20, 18, 0)
					sr_rot = Vector3(-48, -16, 24); er_rot = Vector3(26, 0, 0)
					sl_rot = Vector3(44 * c, 0, -16); el_rot = Vector3(68, 0, 0)
				p_rot = Vector3(0, 0, turn_lean * 10.0)
				coat_flare = 40.0 + absf(c) * 18.0; blend_speed = 20.0
			"sprint_fast":
				var c: float = sin(time_acc * 18.0); var c2: float = cos(time_acc * 18.0)
				p_pos.y = 0.84 + absf(c2) * 0.055
				p_rot = Vector3(-14, 0, turn_lean * 16.0)
				sp_rot = Vector3(-34, c * 10, turn_lean * 14.0); ch_rot = Vector3(-10, -16, 0); hd_rot = Vector3(36, 12, 0)
				sr_rot = Vector3(-64, -18, 30); er_rot = Vector3(22, 0, 0)
				sl_rot = Vector3(-56 + 18 * c, 12, -26); el_rot = Vector3(32, 0, 0)
				hl_rot = Vector3(62 * c, 0, -4); kl_rot = Vector3(-(maxf(0.0, -72.0 * c) + 18.0), 0, 0)
				hr_rot = Vector3(-62 * c, 0, 4); kr_rot = Vector3(-(maxf(0.0, 72.0 * c) + 18.0), 0, 0)
				coat_flare = 72.0 + absf(c) * 14.0; blend_speed = 22.0
			"charge_stance":
				var jit: float = sin(time_acc * 42.0) * 2.2
				p_pos.y = 0.76 + sin(time_acc * 26.0) * 0.012
				sp_rot = Vector3(-24, -44 + jit, 0); ch_rot = Vector3(-10, -24, 0)
				sr_rot = Vector3(-22, -20, 24); er_rot = Vector3(74 + jit, 0, 0); ws_off = Vector3(-12, 0, 0)
				sl_rot = Vector3(48, 22, -20); el_rot = Vector3(72, 0, 0)
				hl_rot = Vector3(52, 0, -10); kl_rot = Vector3(-76, 0, 0)
				hr_rot = Vector3(-28, 0, 10); kr_rot = Vector3(-44, 0, 0)
				coat_flare = 52.0; blend_speed = 22.0
			"jump", "jump_rise", "air_idle", "air_fall":
				p_pos.y = 0.94; sp_rot = Vector3(-14 if vel_y >= 0.0 else -6, -10, 0)
				hl_rot = Vector3(48 if vel_y >= 0.0 else 28, 0, -8); kl_rot = Vector3(-76 if vel_y >= 0.0 else -42, 0, 0)
				hr_rot = Vector3(18, 0, 8); kr_rot = Vector3(-38, 0, 0)
				sr_rot = Vector3(-32, -14, 24 if vel_y >= 0.0 else 44); sl_rot = Vector3(28, 0, -24 if vel_y >= 0.0 else -44); el_rot = Vector3(48, 0, 0)
				coat_flare = 52.0 + clampf(-vel_y * 2.4, -12.0, 28.0); blend_speed = 18.0
			"dodge":
				p_pos.y = 0.78; p_rot = Vector3(-26, e_out * 180, 0); sp_rot = Vector3(-22, 0, 0)
				sr_rot = Vector3(-54, 0, 26); sl_rot = Vector3(-42, 0, -24); coat_flare = 72.0
			"million_stab", "dual_flurry":
				var jab: float = sin(p * TAU * 6.0)
				p_pos.y = 0.84; sp_rot = Vector3(-20, jab * 15, 0)
				sr_rot = Vector3(84 + jab * 26, jab * 14, 10); er_rot = Vector3(44 - jab * 34, 0, 0)
				sl_rot = Vector3(58 - jab * 22, -20, -18); el_rot = Vector3(44 + jab * 30, 0, 0)
				hl_rot = Vector3(38, 0, -10); kl_rot = Vector3(-50, 0, 0); coat_flare = 48.0
			"final_piercer", "stinger":
				p_pos.y = 0.78; sp_rot = Vector3(-32, -24, 0); sr_rot = Vector3(92, 16, 4); er_rot = Vector3(4, 0, 0)
				sl_rot = Vector3(-44, 0, -26); hl_rot = Vector3(48, 0, -8); kl_rot = Vector3(-58, 0, 0); hr_rot = Vector3(-52, 0, 8); coat_flare = 76.0
			"air_1", "air_2", "air_3", "air_4", "dual_air_1", "dual_air_2", "dual_air_3":
				var is_flip: bool = (anim == "air_4" or anim == "dual_air_3")
				var spin_deg: float = 360.0 if (anim == "air_3" or is_flip) else 125.0
				var flip_x: float = (-360.0 * e_out) if is_flip else -10.0
				p_rot = Vector3(flip_x, e_out * spin_deg, 0)
				sr_rot = Vector3(86, lerpf(-64, 68, e_out), 34); er_rot = Vector3(16, 0, 0)
				sl_rot = Vector3(72, lerpf(48, -48, e_out), -30); el_rot = Vector3(24, 0, 0)
				hl_rot = Vector3(40, 0, -12); kl_rot = Vector3(-72, 0, 0); coat_flare = 68.0
			"helm_breaker", "ham_air_1", "ham_air_2":
				p_rot = Vector3(-32, 0, 0); sr_rot = Vector3(148, 0, 10); sl_rot = Vector3(140, 0, -10); coat_flare = 82.0
			"drive":
				sp_rot = Vector3(-18, lerpf(-60, 65, e_out), 0); sr_rot = Vector3(84, lerpf(-74, 74, e_out), 28); er_rot = Vector3(14, 0, 0); coat_flare = 56.0
			"round_trip":
				sp_rot = Vector3(-12, lerpf(48, -48, e_out), 0); sr_rot = Vector3(88, lerpf(-42, 82, e_out), 30); er_rot = Vector3(14, 0, 0); coat_flare = 48.0
			"stink_revolver":
				p_rot = Vector3(-8, p * 720, 0); sr_rot = Vector3(88, 0, 68); sl_rot = Vector3(88, 0, -68); coat_flare = 84.0
			"poop_gun":
				sp_rot = Vector3(-8, 22, 0); sl_rot = Vector3(88 + sin(p * PI) * 16, -10, -8); el_rot = Vector3(8, 0, 0); coat_flare = 28.0

	# Procedural foot-grounding knee/hip bend compensation when airborne/crouching or landing
	if not TRACKS.has(anim) and anim in ["idle_combat", "charge_stance", "land_soft", "land_heavy"]:
		var crouch: float = maxf(0.0, 0.90 - p_pos.y)
		hl_rot.x += crouch * 185.0
		kl_rot.x -= crouch * 260.0
		hr_rot.x += crouch * 120.0
		kr_rot.x -= crouch * 195.0

	var w: float = clampf(delta * blend_speed, 0.08, 1.0)
	pelvis.position = pelvis.position.lerp(p_pos, w)
	if is_spin_track:
		# Unwrapped continuous spin (no 180-degree wrap glitches!)
		if p < 0.08:
			pelvis.rotation_degrees = p_rot
		else:
			pelvis.rotation_degrees = pelvis.rotation_degrees.lerp(p_rot, w)
	else:
		pelvis.rotation_degrees = _lerp_deg(pelvis.rotation_degrees, p_rot, w)
	spine.rotation_degrees = _lerp_deg(spine.rotation_degrees, sp_rot, w)
	chest.rotation_degrees = _lerp_deg(chest.rotation_degrees, ch_rot, w)
	head.rotation_degrees = _lerp_deg(head.rotation_degrees, hd_rot, w)
	sr.rotation_degrees = _lerp_deg(sr.rotation_degrees, sr_rot, w)
	er.rotation_degrees = _lerp_deg(er.rotation_degrees, er_rot, w)
	wr.rotation_degrees = _lerp_deg(wr.rotation_degrees, wr_rot, w)
	sl.rotation_degrees = _lerp_deg(sl.rotation_degrees, sl_rot, w)
	el.rotation_degrees = _lerp_deg(el.rotation_degrees, el_rot, w)
	wl.rotation_degrees = _lerp_deg(wl.rotation_degrees, wl_rot, w)
	hl.rotation_degrees = _lerp_deg(hl.rotation_degrees, hl_rot, w)
	kl.rotation_degrees = _lerp_deg(kl.rotation_degrees, kl_rot, w)
	hr.rotation_degrees = _lerp_deg(hr.rotation_degrees, hr_rot, w)
	kr.rotation_degrees = _lerp_deg(kr.rotation_degrees, kr_rot, w)
	if ws != null:
		ws.rotation_degrees = _lerp_deg(ws.rotation_degrees, Vector3(-90, 0, 0) + ws_off, w)
	SculptedMeshes.update_magic_bow_visual(rig, anim == "crimson_vortex", p)

	# Spring-damper secondary physics for flowing coat flaps & hair/head recoil
	if not rig.has("_spring"):
		rig["_spring"] = {"cb_a": -coat_flare, "cb_v": 0.0, "cl_a": -coat_flare * 0.5, "cl_v": 0.0, "cr_a": coat_flare * 0.5, "cr_v": 0.0, "hd_a": 0.0, "hd_v": 0.0}
	var sp_st: Dictionary = rig["_spring"]
	var dt_c: float = clampf(delta, 0.001, 0.05)
	var wind: float = sin(time_acc * 3.1) * 6.5 + sin(time_acc * 7.3) * 2.5 + clampf(-vel_y * 2.0, -14.0, 22.0)
	var tgt_cb: float = -(coat_flare + wind)
	var tgt_cl: float = -(coat_flare * 0.54 + clampf(turn_lean * 18.0, -16.0, 16.0) + wind * 0.45)
	var tgt_cr: float = coat_flare * 0.54 - clampf(turn_lean * 18.0, -16.0, 16.0) + wind * 0.45
	sp_st["cb_v"] = (float(sp_st["cb_v"]) + (tgt_cb - float(sp_st["cb_a"])) * 95.0 * dt_c) * exp(-11.0 * dt_c)
	sp_st["cb_a"] = clampf(float(sp_st["cb_a"]) + float(sp_st["cb_v"]) * dt_c, -110.0, 18.0)
	sp_st["cl_v"] = (float(sp_st["cl_v"]) + (tgt_cl - float(sp_st["cl_a"])) * 105.0 * dt_c) * exp(-12.0 * dt_c)
	sp_st["cl_a"] = clampf(float(sp_st["cl_a"]) + float(sp_st["cl_v"]) * dt_c, -95.0, 18.0)
	sp_st["cr_v"] = (float(sp_st["cr_v"]) + (tgt_cr - float(sp_st["cr_a"])) * 105.0 * dt_c) * exp(-12.0 * dt_c)
	sp_st["cr_a"] = clampf(float(sp_st["cr_a"]) + float(sp_st["cr_v"]) * dt_c, -18.0, 95.0)
	sp_st["hd_v"] = (float(sp_st["hd_v"]) - float(sp_st["hd_a"]) * 120.0 * dt_c) * exp(-10.0 * dt_c)
	sp_st["hd_a"] = clampf(float(sp_st["hd_a"]) + float(sp_st["hd_v"]) * dt_c, -22.0, 22.0)

	head.rotation_degrees.x += float(sp_st["hd_a"]) * 0.45
	cb.rotation_degrees.x = float(sp_st["cb_a"])
	cl.rotation_degrees.z = float(sp_st["cl_a"])
	cr.rotation_degrees.z = float(sp_st["cr_a"])

	if rig.has("wing_l") and rig.has("wing_r"):
		var beat: float = sin(time_acc * 4.2) * 12.0
		if TRACKS.has(anim) or anim == "stinger" or anim == "charge_stance" or anim == "sprint_fast":
			beat += 22.0
		var wl_wing: Node3D = rig["wing_l"]
		var wr_wing: Node3D = rig["wing_r"]
		wl_wing.rotation_degrees.y = lerpf(wl_wing.rotation_degrees.y, 24.0 + beat, clampf(delta * 8.0, 0.05, 0.35))
		wr_wing.rotation_degrees.y = lerpf(wr_wing.rotation_degrees.y, -24.0 - beat, clampf(delta * 8.0, 0.05, 0.35))

static func apply_shockwave_impulse(rig: Dictionary, strength: float = 28.0) -> void:
	if not rig.has("_spring"):
		return
	var sp_st: Dictionary = rig["_spring"]
	sp_st["cb_v"] = float(sp_st["cb_v"]) - strength * 12.0
	sp_st["cl_v"] = float(sp_st["cl_v"]) - strength * 9.0
	sp_st["cr_v"] = float(sp_st["cr_v"]) + strength * 9.0
	sp_st["hd_v"] = float(sp_st["hd_v"]) + strength * 6.5

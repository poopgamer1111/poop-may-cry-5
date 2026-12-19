extends Node

const STYLE_RANKS: Array[Dictionary] = [
	{"letter": "D", "title": "Drobny Bobek", "color": Color("#9E9689"), "mult": 1.00, "threshold": 0.0},
	{"letter": "C", "title": "Ciepły Kloc", "color": Color("#78B354"), "mult": 1.18, "threshold": 24.0},
	{"letter": "B", "title": "Brutalny Brąz", "color": Color("#4E9EE0"), "mult": 1.38, "threshold": 56.0},
	{"letter": "A", "title": "Apokalipsa Smrodu", "color": Color("#E8792E"), "mult": 1.65, "threshold": 96.0},
	{"letter": "S", "title": "Super Kupsztal!", "color": Color("#FFD046"), "mult": 2.00, "threshold": 142.0},
]

const WEAPONS: Dictionary = {
	"dual": {"id": "dual", "key": "1", "name": "Sztylety Otchłani", "dmg_mult": 1.00, "base_poise": 38.0, "stam_mult": 0.72, "cost": 0, "starter": true, "core": Color("#F5A2BE"), "tail": Color("#A8143A"), "desc": "Podwójne sztylety zabójcy: błyskawiczne, mięsiste 5-ciosowe combo z podwójnymi smugami i Wirem 360°."},
}
const WEAPON_ORDER: Array[String] = ["dual"]

const ARMORS: Dictionary = {
	"armor_hunter": {"id": "armor_hunter", "name": "Płaszcz Łowcy", "cost": 0, "starter": true, "hp_bonus": 0.0, "poise_bonus": 0.0, "dr": 0.0, "dmg_bonus": 0.0, "desc": "Lekki skórzany płaszcz startowy."},
	"armor_iron_sewer": {"id": "armor_iron_sewer", "name": "Zbroja Kanałowa", "cost": 90, "starter": false, "hp_bonus": 50.0, "poise_bonus": 18.0, "dr": 0.10, "dmg_bonus": 0.0, "desc": "+50 HP, +18 Poise, -10% otrzymywanych obrażeń."},
	"armor_crimson_knight": {"id": "armor_crimson_knight", "name": "Pancerz Krwawego Rycerza", "cost": 180, "starter": false, "hp_bonus": 110.0, "poise_bonus": 35.0, "dr": 0.20, "dmg_bonus": 0.05, "desc": "+110 HP, +35 Poise, -20% obrażeń, +5% DMG."},
	"armor_abyss_lord": {"id": "armor_abyss_lord", "name": "Zbroja Władcy Otchłani", "cost": 320, "starter": false, "hp_bonus": 180.0, "poise_bonus": 55.0, "dr": 0.30, "dmg_bonus": 0.15, "desc": "+180 HP, +55 Poise, -30% obrażeń, +15% DMG."},
}
const ARMOR_ORDER: Array[String] = ["armor_hunter", "armor_iron_sewer", "armor_crimson_knight", "armor_abyss_lord"]

const CHARMS: Dictionary = {
	"charm_none": {"id": "charm_none", "name": "Brak Talizmanu", "cost": 0, "starter": true, "heal_on_kill": 0.0, "coin_mult": 1.0, "dt_mult": 1.0, "atk_spd": 1.0, "desc": "Wolny slot na relikwię."},
	"charm_vamp": {"id": "charm_vamp", "name": "Amulet Wampira", "cost": 110, "starter": false, "heal_on_kill": 8.0, "coin_mult": 1.0, "dt_mult": 1.0, "atk_spd": 1.0, "desc": "Leczy +8 HP za każdego zabitego przeciwnika."},
	"charm_greed": {"id": "charm_greed", "name": "Pierścień Chciwości", "cost": 130, "starter": false, "heal_on_kill": 0.0, "coin_mult": 1.35, "dt_mult": 1.0, "atk_spd": 1.0, "desc": "+35% więcej monet z mobów i bossów!"},
	"charm_fury": {"id": "charm_fury", "name": "Sygnatura Furii", "cost": 180, "starter": false, "heal_on_kill": 0.0, "coin_mult": 1.0, "dt_mult": 1.35, "atk_spd": 1.12, "desc": "+35% ładowania Triggera oraz +12% szybkości ataków!"},
}
const CHARM_ORDER: Array[String] = ["charm_none", "charm_vamp", "charm_greed", "charm_fury"]

const MOVES: Dictionary = {
	# === WEAPON 1: GREATSWORD (WEIGHTY 10-HIT DMC5 CHOREOGRAPHED COMBO!) ===
	# Exact Godot right-hand +Z roll convention:
	#   rev=true  (+X -> -X): R->L cut | tilt.z=+28° Upper-Right->Lower-Left | tilt.z=+88° Top->Bottom cleave
	#   rev=false (-X -> +X): L->R cut | tilt.z=+32° Lower-Left->Upper-Right | tilt.z=+86° Bottom->Top uppercut
	"combo_1": {"name": "Otwarcie Cienia", "anim": "combo_1", "mult": 1.05, "poise": 22.0, "reach": 3.9, "arc": 150.0, "dur": 0.40, "hit_at": 0.16, "hits": 1, "lunge": 5.4, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 28.0), "rev": true, "arc_r": 3.3, "arc_deg": 165.0, "style": 18.0, "dt": 6.0, "sfx": "combo_1", "guard_break": false},
	"combo_2": {"name": "Wznoszący Łuk", "anim": "combo_2", "mult": 1.15, "poise": 24.0, "reach": 4.0, "arc": 155.0, "dur": 0.40, "hit_at": 0.16, "hits": 1, "lunge": 5.8, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 32.0), "rev": false, "arc_r": 3.4, "arc_deg": 170.0, "style": 20.0, "dt": 7.0, "sfx": "combo_2", "guard_break": false},
	"combo_3": {"name": "Poziome Rozcięcie", "anim": "combo_3", "mult": 1.25, "poise": 28.0, "reach": 4.2, "arc": 185.0, "dur": 0.42, "hit_at": 0.17, "hits": 1, "lunge": 6.2, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 4.0), "rev": true, "arc_r": 3.6, "arc_deg": 185.0, "style": 22.0, "dt": 8.0, "sfx": "combo_3", "guard_break": false},
	"combo_4": {"name": "Odwrotny Zamach", "anim": "combo_4", "mult": 1.35, "poise": 32.0, "reach": 4.3, "arc": 195.0, "dur": 0.42, "hit_at": 0.17, "hits": 1, "lunge": 6.6, "launch": 0.0, "tilt": Vector3(0.0, 0.0, -6.0), "rev": false, "arc_r": 3.7, "arc_deg": 190.0, "style": 24.0, "dt": 9.0, "sfx": "combo_2", "guard_break": false},
	"combo_5": {"name": "Młot Ołtarza", "anim": "combo_5", "mult": 1.65, "poise": 52.0, "reach": 4.5, "arc": 165.0, "dur": 0.48, "hit_at": 0.21, "hits": 1, "lunge": 7.4, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 88.0), "rev": true, "arc_r": 3.9, "arc_deg": 175.0, "style": 30.0, "dt": 12.0, "sfx": "combo_4", "guard_break": true, "crater": true},
	"combo_6": {"name": "Wstający Kieł", "anim": "combo_6", "mult": 1.45, "poise": 44.0, "reach": 4.2, "arc": 160.0, "dur": 0.44, "hit_at": 0.18, "hits": 1, "lunge": 6.8, "launch": 3.6, "tilt": Vector3(0.0, 0.0, 86.0), "rev": false, "arc_r": 3.6, "arc_deg": 175.0, "style": 28.0, "dt": 11.0, "sfx": "launcher", "guard_break": false},
	"combo_7": {"name": "Piruet Katedry", "anim": "combo_7", "mult": 1.55, "poise": 48.0, "reach": 4.6, "arc": 360.0, "dur": 0.50, "hit_at": 0.16, "hits": 2, "lunge": 7.2, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 8.0), "arc_2_tilt": Vector3(0.0, 0.0, -10.0), "rev": true, "arc_r": 4.0, "arc_deg": 330.0, "style": 34.0, "dt": 13.0, "sfx": "slash_spin", "guard_break": true},
	"combo_8": {"name": "Krzyż Pokuty", "anim": "combo_8", "mult": 1.75, "poise": 58.0, "reach": 4.6, "arc": 220.0, "dur": 0.50, "hit_at": 0.16, "hits": 2, "lunge": 8.0, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 38.0), "arc_2_tilt": Vector3(0.0, 0.0, -38.0), "rev": true, "arc_r": 4.0, "arc_deg": 200.0, "style": 38.0, "dt": 14.0, "sfx": "combo_4", "guard_break": true},
	"combo_9": {"name": "Przebicie Otchłani", "anim": "combo_9", "mult": 2.05, "poise": 68.0, "reach": 5.2, "arc": 130.0, "dur": 0.48, "hit_at": 0.18, "hits": 1, "lunge": 11.5, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 90.0), "rev": true, "arc_r": 4.2, "arc_deg": 135.0, "style": 42.0, "dt": 16.0, "sfx": "stinger", "guard_break": true},
	"combo_10": {"name": "Wyrok Kupsztala", "anim": "combo_10", "mult": 2.85, "poise": 110.0, "reach": 5.5, "arc": 360.0, "dur": 0.62, "hit_at": 0.18, "hits": 2, "lunge": 9.8, "launch": 5.0, "tilt": Vector3(0.0, 0.0, 10.0), "arc_2_tilt": Vector3(0.0, 0.0, 88.0), "rev": true, "arc_r": 4.5, "arc_deg": 345.0, "style": 60.0, "dt": 24.0, "sfx": "combo_5", "guard_break": true, "crater": true},
	"million_stab": {"name": "Milion Pchnięć Kupy", "anim": "million_stab", "mult": 0.48, "poise": 10.0, "reach": 3.8, "arc": 100.0, "dur": 0.62, "hit_at": 0.06, "hits": 6, "lunge": 4.8, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 0.0), "arc_r": 2.4, "arc_deg": 95.0, "style": 28.0, "dt": 14.0, "sfx": "million_stab", "guard_break": true},
	"final_piercer": {"name": "Przebicie Szamba", "anim": "final_piercer", "mult": 2.25, "poise": 60.0, "reach": 4.6, "arc": 115.0, "dur": 0.36, "hit_at": 0.12, "hits": 1, "lunge": 11.0, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 18.0), "arc_r": 3.5, "arc_deg": 140.0, "style": 34.0, "dt": 12.0, "sfx": "stinger", "guard_break": true},
	"cross_cleave": {"name": "Krzyżowe Rozcięcie", "anim": "cross_cleave", "mult": 1.52, "poise": 36.0, "reach": 4.0, "arc": 165.0, "dur": 0.30, "hit_at": 0.11, "hits": 2, "lunge": 6.2, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 44.0), "arc_r": 3.2, "arc_deg": 180.0, "style": 26.0, "dt": 9.0, "sfx": "combo_3", "guard_break": true},
	"crimson_breaker": {"name": "Miazga Kupsztala", "anim": "crimson_breaker", "mult": 2.35, "poise": 70.0, "reach": 4.6, "arc": 220.0, "dur": 0.40, "hit_at": 0.16, "hits": 1, "lunge": 7.0, "launch": 4.8, "tilt": Vector3(0.0, 0.0, 88.0), "arc_r": 3.6, "arc_deg": 180.0, "style": 35.0, "dt": 14.0, "sfx": "combo_5", "guard_break": true, "crater": true},
	"sword_back_slash": {"name": "Odwrotne Piętno", "anim": "sword_back_slash", "mult": 1.65, "poise": 42.0, "reach": 4.2, "arc": 250.0, "dur": 0.30, "hit_at": 0.11, "hits": 1, "lunge": -3.5, "launch": 4.0, "tilt": Vector3(0.0, 0.0, -32.0), "arc_r": 3.4, "arc_deg": 240.0, "style": 32.0, "dt": 11.0, "sfx": "combo_3", "guard_break": true},
	"sword_overdrive": {"name": "Ostrze Zagłady", "anim": "sword_overdrive", "mult": 2.40, "poise": 84.0, "reach": 5.0, "arc": 180.0, "dur": 0.44, "hit_at": 0.16, "hits": 1, "lunge": 8.0, "launch": 4.0, "tilt": Vector3(0.0, 0.0, 14.0), "arc_r": 3.8, "arc_deg": 210.0, "style": 44.0, "dt": 16.0, "sfx": "drive_wave", "guard_break": true, "crater": true},
	"high_time": {"name": "Wyrzut Kupsztala", "anim": "high_time", "mult": 1.35, "poise": 46.0, "reach": 3.7, "arc": 135.0, "dur": 0.30, "hit_at": 0.10, "hits": 1, "lunge": 4.6, "launch": 9.8, "tilt": Vector3(0.0, 0.0, -84.0), "arc_r": 2.8, "arc_deg": 160.0, "style": 26.0, "dt": 9.0, "sfx": "launcher", "guard_break": true},
	"dual_rising_fang": {"name": "Kieł Wznoszący", "anim": "dual_rising_fang", "mult": 1.28, "poise": 42.0, "reach": 3.5, "arc": 220.0, "dur": 0.28, "hit_at": 0.08, "hits": 2, "lunge": 5.0, "launch": 10.2, "tilt": Vector3(0.0, 0.0, -76.0), "arc_r": 2.7, "arc_deg": 240.0, "style": 28.0, "dt": 10.0, "sfx": "launcher", "guard_break": true},
	"ham_golf_launch": {"name": "Wystrzał Kafarowy", "anim": "ham_golf_launch", "mult": 1.80, "poise": 80.0, "reach": 4.2, "arc": 150.0, "dur": 0.36, "hit_at": 0.13, "hits": 1, "lunge": 5.2, "launch": 11.2, "tilt": Vector3(0.0, 0.0, -88.0), "arc_r": 3.2, "arc_deg": 180.0, "style": 32.0, "dt": 12.0, "sfx": "launcher", "guard_break": true},
	"air_1": {"name": "Powietrzne Cięcie I", "anim": "air_1", "mult": 1.06, "poise": 18.0, "reach": 3.5, "arc": 145.0, "dur": 0.22, "hit_at": 0.08, "hits": 1, "lunge": 2.2, "launch": 3.0, "tilt": Vector3(0.0, 0.0, 22.0), "arc_r": 2.6, "arc_deg": 155.0, "style": 22.0, "dt": 7.0, "sfx": "combo_1", "guard_break": false},
	"air_2": {"name": "Powietrzne Cięcie II", "anim": "air_2", "mult": 1.18, "poise": 18.0, "reach": 3.5, "arc": 145.0, "dur": 0.22, "hit_at": 0.08, "hits": 1, "lunge": 2.2, "launch": 3.0, "tilt": Vector3(0.0, 0.0, -28.0), "arc_r": 2.6, "arc_deg": 155.0, "style": 24.0, "dt": 8.0, "sfx": "combo_2", "guard_break": false},
	"air_3": {"name": "Powietrzne Cięcie III", "anim": "air_3", "mult": 1.38, "poise": 24.0, "reach": 3.7, "arc": 185.0, "dur": 0.24, "hit_at": 0.09, "hits": 1, "lunge": 2.4, "launch": 3.1, "tilt": Vector3(0.0, 0.0, 12.0), "arc_r": 2.8, "arc_deg": 220.0, "style": 26.0, "dt": 9.0, "sfx": "combo_3", "guard_break": false},
	"air_4": {"name": "Powietrzny Finał", "anim": "air_4", "mult": 1.85, "poise": 40.0, "reach": 4.0, "arc": 260.0, "dur": 0.30, "hit_at": 0.12, "hits": 1, "lunge": 3.6, "launch": 3.6, "tilt": Vector3(0.0, 0.0, -6.0), "arc_r": 3.1, "arc_deg": 280.0, "style": 32.0, "dt": 11.0, "sfx": "combo_5", "guard_break": true},
	"helm_breaker": {"name": "Rozłupanie Muszli", "anim": "helm_breaker", "mult": 2.35, "poise": 76.0, "reach": 4.8, "arc": 360.0, "dur": 0.38, "hit_at": 0.07, "hits": 1, "lunge": 0.0, "launch": -12.0, "tilt": Vector3(0.0, 0.0, 88.0), "arc_r": 3.4, "arc_deg": 165.0, "style": 34.0, "dt": 12.0, "sfx": "helm_breaker", "guard_break": true, "crater": true},

	# === WEAPON 2: DUAL BLADES (5-HIT CHOREOGRAPHED COMBO!) ===
	"dual_1": {"name": "Cięcie Żmii", "anim": "dual_1", "mult": 0.88, "poise": 15.0, "reach": 3.2, "arc": 140.0, "dur": 0.18, "hit_at": 0.06, "hits": 1, "lunge": 6.0, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 18.0), "arc_r": 2.4, "arc_deg": 145.0, "style": 18.0, "dt": 6.0, "sfx": "combo_1", "guard_break": false},
	"dual_2": {"name": "Bliźniacze Kły", "anim": "dual_2", "mult": 0.96, "poise": 17.0, "reach": 3.3, "arc": 150.0, "dur": 0.18, "hit_at": 0.06, "hits": 1, "lunge": 6.4, "launch": 0.0, "tilt": Vector3(0.0, 0.0, -24.0), "arc_r": 2.5, "arc_deg": 150.0, "style": 20.0, "dt": 7.0, "sfx": "combo_2", "guard_break": false},
	"dual_3": {"name": "Nożyce Otchłani", "anim": "dual_3", "mult": 1.08, "poise": 22.0, "reach": 3.5, "arc": 180.0, "dur": 0.21, "hit_at": 0.07, "hits": 2, "lunge": 6.8, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 42.0), "arc_r": 2.7, "arc_deg": 185.0, "style": 25.0, "dt": 8.0, "sfx": "combo_3", "guard_break": true},
	"dual_4": {"name": "Tornado Sztyletów", "anim": "dual_4", "mult": 0.78, "poise": 18.0, "reach": 3.8, "arc": 360.0, "dur": 0.30, "hit_at": 0.06, "hits": 3, "lunge": 7.6, "launch": 2.6, "tilt": Vector3(0.0, 0.0, 8.0), "arc_r": 3.0, "arc_deg": 320.0, "style": 30.0, "dt": 10.0, "sfx": "combo_4", "guard_break": true},
	"dual_5": {"name": "Rozprucie Cienia", "anim": "dual_5", "mult": 1.32, "poise": 38.0, "reach": 4.4, "arc": 300.0, "dur": 0.38, "hit_at": 0.08, "hits": 3, "lunge": 12.2, "launch": 4.2, "tilt": Vector3(0.0, 0.0, -28.0), "arc_r": 3.4, "arc_deg": 300.0, "style": 44.0, "dt": 16.0, "sfx": "combo_5", "guard_break": true, "crater": true},
	"dual_flurry": {"name": "Taniec Ostrzy", "anim": "dual_flurry", "mult": 0.44, "poise": 11.0, "reach": 3.6, "arc": 145.0, "dur": 0.56, "hit_at": 0.05, "hits": 7, "lunge": 5.0, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 14.0), "arc_r": 2.5, "arc_deg": 160.0, "style": 32.0, "dt": 14.0, "sfx": "million_stab", "guard_break": true},
	"dual_shadow_blitz": {"name": "Rozpruwacz Cieni", "anim": "dual_shadow_blitz", "mult": 0.80, "poise": 19.0, "reach": 4.3, "arc": 220.0, "dur": 0.40, "hit_at": 0.05, "hits": 4, "lunge": 18.5, "launch": 2.2, "tilt": Vector3(0.0, 0.0, 16.0), "arc_r": 3.1, "arc_deg": 240.0, "style": 44.0, "dt": 16.0, "sfx": "stinger", "guard_break": true},
	"dual_air_1": {"name": "Podniebne Sztylety I", "anim": "dual_air_1", "mult": 0.90, "poise": 14.0, "reach": 3.2, "arc": 150.0, "dur": 0.19, "hit_at": 0.06, "hits": 1, "lunge": 2.4, "launch": 3.0, "tilt": Vector3(0.0, 0.0, 26.0), "arc_r": 2.3, "arc_deg": 160.0, "style": 22.0, "dt": 7.0, "sfx": "combo_1", "guard_break": false},
	"dual_air_2": {"name": "Podniebne Sztylety II", "anim": "dual_air_2", "mult": 1.00, "poise": 16.0, "reach": 3.3, "arc": 160.0, "dur": 0.19, "hit_at": 0.06, "hits": 1, "lunge": 2.4, "launch": 3.0, "tilt": Vector3(0.0, 0.0, -28.0), "arc_r": 2.4, "arc_deg": 165.0, "style": 24.0, "dt": 8.0, "sfx": "combo_2", "guard_break": false},
	"dual_air_3": {"name": "Podniebny Wir", "anim": "dual_air_3", "mult": 1.25, "poise": 28.0, "reach": 3.6, "arc": 360.0, "dur": 0.26, "hit_at": 0.08, "hits": 2, "lunge": 3.0, "launch": 3.4, "tilt": Vector3(0.0, 0.0, 6.0), "arc_r": 2.8, "arc_deg": 280.0, "style": 30.0, "dt": 10.0, "sfx": "combo_4", "guard_break": true},

	# === WEAPON 3: HEAVY HAMMER (5-HIT CHOREOGRAPHED COMBO!) ===
	"ham_1": {"name": "Kafar Szamba", "anim": "ham_1", "mult": 1.50, "poise": 48.0, "reach": 3.8, "arc": 145.0, "dur": 0.34, "hit_at": 0.13, "hits": 1, "lunge": 5.2, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 14.0), "arc_r": 3.0, "arc_deg": 155.0, "style": 24.0, "dt": 9.0, "sfx": "combo_1", "guard_break": true},
	"ham_2": {"name": "Łamacz Porcelany", "anim": "ham_2", "mult": 1.72, "poise": 60.0, "reach": 4.0, "arc": 160.0, "dur": 0.35, "hit_at": 0.14, "hits": 1, "lunge": 5.8, "launch": 0.0, "tilt": Vector3(0.0, 0.0, -32.0), "arc_r": 3.2, "arc_deg": 165.0, "style": 28.0, "dt": 11.0, "sfx": "combo_2", "guard_break": true},
	"ham_3": {"name": "Grzmot Młota", "anim": "ham_3", "mult": 2.05, "poise": 78.0, "reach": 4.5, "arc": 240.0, "dur": 0.40, "hit_at": 0.17, "hits": 1, "lunge": 6.6, "launch": 4.5, "tilt": Vector3(0.0, 0.0, 88.0), "arc_r": 3.5, "arc_deg": 200.0, "style": 34.0, "dt": 14.0, "sfx": "combo_3", "guard_break": true, "crater": true},
	"ham_4": {"name": "Wir Kowadła", "anim": "ham_4", "mult": 1.60, "poise": 68.0, "reach": 4.9, "arc": 360.0, "dur": 0.42, "hit_at": 0.12, "hits": 2, "lunge": 7.4, "launch": 3.2, "tilt": Vector3(0.0, 0.0, 10.0), "arc_r": 3.8, "arc_deg": 330.0, "style": 38.0, "dt": 15.0, "sfx": "combo_4", "guard_break": true},
	"ham_5": {"name": "Kowadło Zagłady", "anim": "ham_5", "mult": 3.10, "poise": 135.0, "reach": 5.6, "arc": 360.0, "dur": 0.48, "hit_at": 0.22, "hits": 1, "lunge": 8.4, "launch": 8.5, "tilt": Vector3(0.0, 0.0, 88.0), "arc_r": 4.3, "arc_deg": 360.0, "style": 52.0, "dt": 22.0, "sfx": "combo_5", "guard_break": true, "crater": true},
	"ham_quake": {"name": "Wstrząs Zagłady", "anim": "ham_quake", "mult": 2.85, "poise": 120.0, "reach": 5.3, "arc": 360.0, "dur": 0.50, "hit_at": 0.24, "hits": 1, "lunge": 7.2, "launch": 7.5, "tilt": Vector3(0.0, 0.0, 88.0), "arc_r": 4.0, "arc_deg": 320.0, "style": 44.0, "dt": 18.0, "sfx": "meteor", "guard_break": true, "crater": true},
	"hammer_real_impact": {"name": "Prawdziwe Uderzenie", "anim": "hammer_real_impact", "mult": 3.45, "poise": 145.0, "reach": 5.2, "arc": 360.0, "dur": 0.52, "hit_at": 0.20, "hits": 1, "lunge": 7.6, "launch": 10.5, "tilt": Vector3(0.0, 0.0, -86.0), "arc_r": 3.8, "arc_deg": 300.0, "style": 52.0, "dt": 20.0, "sfx": "royal_release", "guard_break": true, "crater": true},
	"ham_air_1": {"name": "Spadająca Kotwica", "anim": "ham_air_1", "mult": 1.65, "poise": 52.0, "reach": 3.9, "arc": 220.0, "dur": 0.28, "hit_at": 0.11, "hits": 1, "lunge": 2.6, "launch": 3.2, "tilt": Vector3(0.0, 0.0, 24.0), "arc_r": 3.0, "arc_deg": 200.0, "style": 28.0, "dt": 10.0, "sfx": "combo_3", "guard_break": true},
	"ham_air_2": {"name": "Krater Młota", "anim": "ham_air_2", "mult": 2.60, "poise": 95.0, "reach": 5.2, "arc": 360.0, "dur": 0.40, "hit_at": 0.07, "hits": 1, "lunge": 0.0, "launch": -13.0, "tilt": Vector3(0.0, 0.0, 88.0), "arc_r": 3.6, "arc_deg": 220.0, "style": 38.0, "dt": 14.0, "sfx": "helm_breaker", "guard_break": true, "crater": true},

	# === SPECIAL: RMB 360 WHIRLWIND, ROYAL RELEASE, GUARD COUNTER & CRITICAL RIPOSTE ===
	"sword_whirlwind": {"name": "Wir Miecza 360°", "anim": "sword_whirlwind", "mult": 1.38, "poise": 38.0, "reach": 4.6, "arc": 360.0, "dur": 0.34, "hit_at": 0.09, "hits": 2, "lunge": 2.4, "launch": 0.0, "tilt": Vector3(0.0, 0.0, 8.0), "arc_2_tilt": Vector3(0.0, 0.0, -14.0), "rev": true, "arc_r": 4.2, "arc_deg": 350.0, "style": 28.0, "dt": 10.0, "sfx": "slash_spin", "guard_break": true},
	"royal_release": {"name": "Królewskie Uwolnienie!", "anim": "royal_release", "mult": 3.10, "poise": 140.0, "reach": 7.5, "arc": 360.0, "dur": 0.46, "hit_at": 0.14, "hits": 1, "lunge": 9.0, "launch": 6.5, "tilt": Vector3(0.0, 0.0, 0.0), "arc_r": 4.2, "arc_deg": 360.0, "style": 60.0, "dt": 24.0, "sfx": "royal_release", "guard_break": true, "crater": true},
	"guard_counter": {"name": "Kontra z Bloku!", "anim": "guard_counter", "mult": 2.35, "poise": 115.0, "reach": 4.6, "arc": 190.0, "dur": 0.38, "hit_at": 0.12, "hits": 1, "lunge": 9.4, "launch": 2.8, "tilt": Vector3(0.0, 0.0, -24.0), "arc_r": 3.5, "arc_deg": 200.0, "style": 48.0, "dt": 16.0, "sfx": "royal_release", "guard_break": true, "crater": true},
	"critical_riposte": {"name": "Egzekucja Kupsztala!", "anim": "critical_riposte", "mult": 4.40, "poise": 160.0, "reach": 4.2, "arc": 180.0, "dur": 0.96, "hit_at": 0.28, "hits": 2, "lunge": 2.0, "launch": 4.5, "tilt": Vector3(0.0, 0.0, 12.0), "arc_r": 3.4, "arc_deg": 240.0, "style": 75.0, "dt": 30.0, "sfx": "helm_breaker", "guard_break": true, "crater": true},
}

static func get_move_meta(move_id: String) -> Dictionary:
	if move_id == "sword_whirlwind":
		return {"hitstop": 0.056, "hyper_armor": 1.4, "cancel_at": 0.52, "stam": 14.0}
	if move_id == "critical_riposte":
		return {"hitstop": 0.115, "hyper_armor": 99.0, "cancel_at": 0.88, "stam": 0.0}
	if move_id == "guard_counter":
		return {"hitstop": 0.095, "hyper_armor": 2.2, "cancel_at": 0.56, "stam": 14.0}
	if move_id == "royal_release":
		return {"hitstop": 0.100, "hyper_armor": 3.0, "cancel_at": 0.60, "stam": 0.0}
	if move_id == "combo_10":
		return {"hitstop": 0.115, "hyper_armor": 2.4, "cancel_at": 0.62, "stam": 18.0}
	if move_id in ["combo_5", "combo_8", "combo_9"]:
		return {"hitstop": 0.090, "hyper_armor": 1.9, "cancel_at": 0.56, "stam": 14.0}
	if move_id in ["combo_6", "combo_7"]:
		return {"hitstop": 0.075, "hyper_armor": 1.5, "cancel_at": 0.54, "stam": 12.0}
	if move_id in ["combo_1", "combo_2", "combo_3", "combo_4"]:
		return {"hitstop": 0.065, "hyper_armor": 1.2, "cancel_at": 0.50, "stam": 10.0}
	if move_id in ["sword_overdrive", "hammer_real_impact", "dual_shadow_blitz", "dual_5", "ham_5"]:
		return {"hitstop": 0.088, "hyper_armor": 2.0, "cancel_at": 0.54, "stam": 18.0}
	if move_id.begins_with("ham_") or move_id in ["combo_4", "crimson_breaker", "final_piercer", "helm_breaker", "ham_golf_launch"]:
		return {"hitstop": 0.080, "hyper_armor": 1.8, "cancel_at": 0.52, "stam": 14.0}
	if move_id.begins_with("dual_"):
		return {"hitstop": 0.042, "hyper_armor": 1.0, "cancel_at": 0.42, "stam": 8.0}
	return {"hitstop": 0.048, "hyper_armor": 1.15, "cancel_at": 0.44, "stam": 10.0}

const SKILLS: Dictionary = {
	"claw_waves": {"id": "claw_waves", "key": "PPM", "name": "Pazury Otchłani", "cd": 2.5, "mult": 2.55, "anim_dur": 0.34, "release_at": 0.12, "cost": 0, "starter": true, "desc": "Startowy skill pod PPM: potężne cięcie wysyłające 3 fale pazurów AoE przed siebie (2,55× DMG, CD 2,5s)."},
	"phantom_stinger": {"id": "phantom_stinger", "key": "Q", "name": "Tornado Przebicia", "cd": 3.6, "mult": 2.85, "anim_dur": 0.38, "release_at": 0.10, "cost": 100, "starter": false, "desc": "Tier I: Błyskawiczny doskok wywołujący Tornado Otchłani — wybija wrogów w powietrze i zawiesza ich na 1,7s do powietrznego combo!"},
	"crimson_vortex": {"id": "crimson_vortex", "key": "R", "name": "Łuk Otchłani", "cd": 5.0, "mult": 3.55, "anim_dur": 1.50, "release_at": 1.02, "cost": 150, "starter": false, "desc": "Tier II: Przyzywa magiczny łuk (1,5s animacji, 5s CD) i wystrzeliwuje jedną potężną strzałę wywołującą ogromną eksplozję AoE!"},
	"dimension_rend": {"id": "dimension_rend", "key": "C", "name": "Rozdarcie Wymiaru", "cd": 6.2, "mult": 4.45, "anim_dur": 0.44, "release_at": 0.14, "cost": 200, "starter": false, "desc": "Tier III (DMC5): Sfera przestrzennych cięć z 20 błyskami rozcinającymi wymiar i opóźnioną implozją."},
	"abyss_rain": {"id": "abyss_rain", "key": "T", "name": "Deszcz Ostrzy Otchłani", "cd": 7.8, "mult": 5.40, "anim_dur": 0.46, "release_at": 0.15, "cost": 250, "starter": false, "desc": "Tier IV: Przyzywa z nieba 8 płonących ostrzy-meteorów wywołujących serię eksplozji i kraterów."},
	"apocalypse_judgment": {"id": "apocalypse_judgment", "key": "X", "name": "Apokalipsa Kupsztala", "cd": 10.5, "mult": 7.20, "anim_dur": 0.62, "release_at": 0.16, "cost": 300, "starter": false, "desc": "Tier V (ULTIMATE): 3-fazowa zagłada w stylu DMC5 — potrójne rozdarcie przestrzeni i kolosalna nowa!"},
}

const SKILL_ORDER: Array[String] = ["claw_waves", "phantom_stinger", "crimson_vortex", "dimension_rend", "abyss_rain", "apocalypse_judgment"]
const SHOP_SKILL_ORDER: Array[String] = ["phantom_stinger", "crimson_vortex", "dimension_rend", "abyss_rain", "apocalypse_judgment"]

# 16 DISTINCT NORMAL TOILET ARCHETYPES (3-5 coins, 0.5x HP & 0.5x size) + 3 MULTI-PHASE BOSSES (100-120 coins)
const ENEMIES: Dictionary = {
	"butcher": {"name": "Kibel Rzeźnik", "max_hp": 240.0, "damage": 14.0, "poise": 30.0, "speed": 5.2, "orbs": 4, "scale": 0.52, "is_boss": false},
	"spitter": {"name": "Kibel Plujek", "max_hp": 192.0, "damage": 13.0, "poise": 22.0, "speed": 4.3, "orbs": 4, "scale": 0.48, "is_boss": false},
	"assassin": {"name": "Kibel Skrytobójca", "max_hp": 210.0, "damage": 17.0, "poise": 22.0, "speed": 6.9, "orbs": 4, "scale": 0.47, "is_boss": false},
	"shieldbearer": {"name": "Kibel Tarczownik", "max_hp": 360.0, "damage": 16.0, "poise": 48.0, "speed": 4.0, "orbs": 4, "scale": 0.56, "is_boss": false},
	"bomber": {"name": "Kibel Samobójca", "max_hp": 160.0, "damage": 28.0, "poise": 18.0, "speed": 6.4, "orbs": 4, "scale": 0.49, "is_boss": false},
	"fly_swarm": {"name": "Rój Szambowych Much", "max_hp": 176.0, "damage": 12.0, "poise": 16.0, "speed": 5.6, "orbs": 4, "scale": 0.46, "is_boss": false},
	"whip_horror": {"name": "Kibel Biczownik", "max_hp": 280.0, "damage": 18.0, "poise": 34.0, "speed": 4.8, "orbs": 4, "scale": 0.54, "is_boss": false},
	"necromancer": {"name": "Kapłan Szamba", "max_hp": 236.0, "damage": 15.0, "poise": 24.0, "speed": 4.1, "orbs": 4, "scale": 0.51, "is_boss": false},
	"titan": {"name": "Kibel Tytan", "max_hp": 520.0, "damage": 22.0, "poise": 68.0, "speed": 4.8, "orbs": 4, "scale": 0.70, "is_boss": false},
	"golem": {"name": "Golem Kupsztala", "max_hp": 570.0, "damage": 24.0, "poise": 76.0, "speed": 4.2, "orbs": 4, "scale": 0.73, "is_boss": false},
	# 6 NEW UNIQUE TOILET ARCHETYPES!
	"frost_bidet": {"name": "Lodowy Bidet", "max_hp": 256.0, "damage": 16.0, "poise": 28.0, "speed": 4.6, "orbs": 4, "scale": 0.50, "is_boss": false},
	"plunger_lancer": {"name": "Pikinier Przepychacz", "max_hp": 304.0, "damage": 19.0, "poise": 38.0, "speed": 5.8, "orbs": 4, "scale": 0.54, "is_boss": false},
	"mortar_cistern": {"name": "Moździerz Spłuczkowy", "max_hp": 330.0, "damage": 21.0, "poise": 42.0, "speed": 3.4, "orbs": 4, "scale": 0.59, "is_boss": false},
	"berserker_flush": {"name": "Kibel Berserker", "max_hp": 296.0, "damage": 20.0, "poise": 32.0, "speed": 6.6, "orbs": 4, "scale": 0.55, "is_boss": false},
	"vortex_drain": {"name": "Wirujący Odpływ", "max_hp": 350.0, "damage": 18.0, "poise": 46.0, "speed": 4.0, "orbs": 4, "scale": 0.58, "is_boss": false},
	"mirror_porcelain": {"name": "Lustrzany Kibel", "max_hp": 272.0, "damage": 17.0, "poise": 26.0, "speed": 5.4, "orbs": 4, "scale": 0.52, "is_boss": false},
	# 3 MULTI-PHASE BOSSES!
	"boss_warden": {"name": "BOSS I: STRAŻNIK KANALIZACJI", "max_hp": 1920.0, "damage": 26.0, "poise": 125.0, "speed": 5.0, "orbs": 110, "scale": 1.25, "is_boss": true},
	"boss_matriarch": {"name": "BOSS II: KRÓLOWA ROJU I SZLAMU", "max_hp": 2360.0, "damage": 28.0, "poise": 130.0, "speed": 5.6, "orbs": 110, "scale": 1.20, "is_boss": true},
	"boss_archtoilet": {"name": "BOSS III: ARCHI-KIBEL ZAGŁADY", "max_hp": 3360.0, "damage": 34.0, "poise": 165.0, "speed": 5.4, "orbs": 110, "scale": 1.45, "is_boss": true},
}

const NORMAL_ENEMY_POOL: Array[String] = [
	"butcher", "spitter", "assassin", "shieldbearer", "bomber", "fly_swarm",
	"whip_horror", "necromancer", "titan", "golem",
	"frost_bidet", "plunger_lancer", "mortar_cistern", "berserker_flush", "vortex_drain", "mirror_porcelain",
]

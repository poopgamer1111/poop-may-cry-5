extends Node

signal state_changed
signal style_changed(rank_idx: int, points: float, hits: int)
signal rank_s_reached
signal dt_changed(active: bool)
signal weapon_changed(weapon_id: String)
signal move_performed(move_name: String)
signal toast_requested(msg: String)
signal callout_requested(text: String, col: Color)
signal player_died
signal progress_changed(kills: int, needed: int, boss_active: bool)

const KILLS_TO_BOSS: int = 35

var hp: float = 220.0
var max_hp: float = 220.0
var stamina: float = 100.0
var max_stamina: float = 100.0
var stamina_regen_delay: float = 0.0
var player_poise: float = 38.0
var max_player_poise: float = 38.0
var poise_regen_delay: float = 0.0
var guard_counter_window: float = 0.0
var in_combat_timer: float = 0.0
var dt_gauge: float = 45.0
var max_dt: float = 100.0
var dt_active: bool = false
var active_weapon: String = "dual"

var royal_charges: int = 0
var max_royal_charges: int = 3
var charge_ratio: float = 0.0
var mouse_sens: float = 1.0
var camera_fov: float = 60.0
var cam_auto_follow: bool = true
var tips_enabled: bool = true
var touch_ui_debug: bool = false

# Economy & Unlocks (orbs = coins! Start with 0 coins, only Q claw_waves starter skill)
var orbs: int = 0
var sword_lv: int = 1
var dual_lv: int = 1
var hammer_lv: int = 1
var armor_lv: int = 1
var hp_lv: int = 1
var dt_lv: int = 1
var skill_lv: int = 1

var unlocked_skills: Array[String] = ["claw_waves"]
var owned_weapons: Array[String] = ["dual"]
var owned_armors: Array[String] = ["armor_hunter"]
var equipped_armor: String = "armor_hunter"
var owned_charms: Array[String] = ["charm_none"]
var equipped_charm: String = "charm_none"

# Progression Loop: 35 Mobs -> Boss -> Safe Sanctuary Hub!
var wave: int = 1
var max_wave_reached: int = 1
var kills_for_boss: int = 0
var boss_tier: int = 1
var boss_active_now: bool = false
var in_hub: bool = false
var kills_total: int = 0
var parry_count: int = 0
var rank_s_count: int = 0
var bosses_defeated: Array[String] = []

var skill_cooldowns: Dictionary = {
	"claw_waves": 0.0, "phantom_stinger": 0.0, "crimson_vortex": 0.0,
	"dimension_rend": 0.0, "abyss_rain": 0.0, "apocalypse_judgment": 0.0,
}

# DMC5 Style System
var style_points: float = 0.0
var style_rank: int = 0
var combo_hits: int = 0
var style_decay_grace: float = 0.0
var last_move_id: String = ""
var second_last_move_id: String = ""
var max_style_points: float = 195.0
var recent_moves: Array[String] = []
var _autosave_timer: float = 0.0

func _ready() -> void:
	load_from_disk()
	recalc_stats(true)

func is_smoke_mode() -> bool:
	return ("--smoke-test" in OS.get_cmdline_user_args()) or ("--smoke-test" in OS.get_cmdline_args())

func is_capture_mode() -> bool:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--capture-shot"): return true
	for a in OS.get_cmdline_args():
		if String(a).begins_with("--capture-shot"): return true
	return false

func _process(delta: float) -> void:
	if is_smoke_mode():
		return
	tick_pmc(delta)

func tick_pmc(delta: float) -> void:
	for sid in skill_cooldowns.keys():
		var cd: float = float(skill_cooldowns[sid])
		if cd > 0.0:
			skill_cooldowns[sid] = maxf(0.0, cd - delta)

	if dt_active:
		var drain: float = maxf(4.8, 9.2 - float(dt_lv - 1) * 1.0)
		dt_gauge = maxf(0.0, dt_gauge - drain * delta)
		hp = minf(max_hp, hp + 12.0 * delta)
		if dt_gauge <= 0.0:
			dt_active = false
			emit_signal("dt_changed", false)
			emit_signal("state_changed")

	if style_decay_grace > 0.0:
		style_decay_grace = maxf(0.0, style_decay_grace - delta)
	elif style_points > 0.0:
		var decay: float = 11.5 + float(style_rank) * 3.8
		style_points = maxf(0.0, style_points - decay * delta)
		_update_style_rank()
		if style_points <= 0.01:
			combo_hits = 0; last_move_id = ""; second_last_move_id = ""
			emit_signal("style_changed", style_rank, style_points, combo_hits)

	if stamina_regen_delay > 0.0:
		stamina_regen_delay = maxf(0.0, stamina_regen_delay - delta)
	elif stamina < max_stamina:
		stamina = minf(max_stamina, stamina + (58.0 if dt_active else 44.0) * delta)

	if poise_regen_delay > 0.0:
		poise_regen_delay = maxf(0.0, poise_regen_delay - delta)
	elif player_poise < max_player_poise:
		player_poise = minf(max_player_poise, player_poise + 26.0 * delta)

	if guard_counter_window > 0.0: guard_counter_window = maxf(0.0, guard_counter_window - delta)
	if in_combat_timer > 0.0: in_combat_timer = maxf(0.0, in_combat_timer - delta)

	_autosave_timer += delta
	if _autosave_timer >= 20.0:
		_autosave_timer = 0.0
		save_to_disk()

func recalc_stats(refill: bool = false) -> void:
	var arm: Dictionary = PmcData.ARMORS.get(equipped_armor, PmcData.ARMORS["armor_hunter"])
	max_hp = 220.0 + float(hp_lv - 1) * 35.0 + float(arm.get("hp_bonus", 0.0)) + float(armor_lv - 1) * 20.0
	max_stamina = 100.0 + float(hp_lv - 1) * 10.0
	max_dt = 100.0 + float(dt_lv - 1) * 15.0
	max_player_poise = float(PmcData.WEAPONS.get(active_weapon, {}).get("base_poise", 38.0)) + float(arm.get("poise_bonus", 0.0)) + float(armor_lv - 1) * 6.0
	if refill:
		hp = max_hp; stamina = max_stamina; player_poise = max_player_poise
	else:
		hp = minf(hp, max_hp); stamina = minf(stamina, max_stamina); player_poise = minf(player_poise, max_player_poise)

func get_active_weapon_lv() -> int:
	return dual_lv

func get_damage_reduction() -> float:
	var arm: Dictionary = PmcData.ARMORS.get(equipped_armor, PmcData.ARMORS["armor_hunter"])
	return clampf(float(arm.get("dr", 0.0)) + float(armor_lv - 1) * 0.03, 0.0, 0.50)

func get_coin_mult() -> float:
	var ch: Dictionary = PmcData.CHARMS.get(equipped_charm, PmcData.CHARMS["charm_none"])
	return float(ch.get("coin_mult", 1.0))

func get_attack_speed_mult() -> float:
	var ch: Dictionary = PmcData.CHARMS.get(equipped_charm, PmcData.CHARMS["charm_none"])
	return float(ch.get("atk_spd", 1.0)) * (1.14 if dt_active else 1.0)

func get_dt_gain_mult() -> float:
	var ch: Dictionary = PmcData.CHARMS.get(equipped_charm, PmcData.CHARMS["charm_none"])
	return float(ch.get("dt_mult", 1.0))

func on_enemy_killed_heal() -> void:
	var ch: Dictionary = PmcData.CHARMS.get(equipped_charm, PmcData.CHARMS["charm_none"])
	var h: float = float(ch.get("heal_on_kill", 0.0))
	if h > 0.0:
		hp = minf(max_hp, hp + h)

func is_skill_unlocked(sid: String) -> bool:
	return sid in unlocked_skills

func buy_skill(sid: String) -> bool:
	if not PmcData.SKILLS.has(sid) or is_skill_unlocked(sid):
		return false
	var cost: int = int(PmcData.SKILLS[sid].get("cost", 150))
	if orbs < cost:
		AudioManager.play_sfx("ui_locked", 0.05)
		return false
	orbs -= cost
	unlocked_skills.append(sid)
	AudioManager.play_sfx("shop_buy", 0.04)
	emit_signal("state_changed")
	save_to_disk()
	return true

func is_weapon_owned(wid: String) -> bool:
	return wid in owned_weapons

func buy_weapon(wid: String) -> bool:
	if not PmcData.WEAPONS.has(wid):
		return false
	if is_weapon_owned(wid):
		switch_weapon(wid)
		return true
	var cost: int = int(PmcData.WEAPONS[wid].get("cost", 200))
	if orbs < cost:
		AudioManager.play_sfx("ui_locked", 0.05)
		return false
	orbs -= cost
	owned_weapons.append(wid)
	switch_weapon(wid)
	AudioManager.play_sfx("shop_buy", 0.04)
	emit_signal("state_changed")
	save_to_disk()
	return true

func buy_or_equip_armor(aid: String) -> bool:
	if not PmcData.ARMORS.has(aid):
		return false
	if aid in owned_armors:
		equipped_armor = aid
		recalc_stats(true)
		emit_signal("state_changed")
		save_to_disk()
		return true
	var cost: int = int(PmcData.ARMORS[aid].get("cost", 150))
	if orbs < cost:
		AudioManager.play_sfx("ui_locked", 0.05)
		return false
	orbs -= cost
	owned_armors.append(aid)
	equipped_armor = aid
	recalc_stats(true)
	AudioManager.play_sfx("shop_buy", 0.04)
	emit_signal("state_changed")
	save_to_disk()
	return true

func buy_or_equip_charm(cid: String) -> bool:
	if not PmcData.CHARMS.has(cid):
		return false
	if cid in owned_charms:
		equipped_charm = cid
		emit_signal("state_changed")
		save_to_disk()
		return true
	var cost: int = int(PmcData.CHARMS[cid].get("cost", 180))
	if orbs < cost:
		AudioManager.play_sfx("ui_locked", 0.05)
		return false
	orbs -= cost
	owned_charms.append(cid)
	equipped_charm = cid
	AudioManager.play_sfx("shop_buy", 0.04)
	emit_signal("state_changed")
	save_to_disk()
	return true

func upgrade_eq(kind: String) -> bool:
	if kind == "heal":
		if orbs < 35 or hp >= max_hp: return false
		orbs -= 35; hp = max_hp
		AudioManager.play_sfx("orb_pickup", 0.04)
		emit_signal("state_changed")
		return true
	var cur: int = 1
	match kind:
		"sword", "dual": cur = dual_lv
		"armor": cur = armor_lv
		"hp": cur = hp_lv
		"dt": cur = dt_lv
		"skill": cur = skill_lv
		_: return false
	if cur >= 6:
		return false
	var cost: int = get_upgrade_cost(cur)
	if orbs < cost:
		AudioManager.play_sfx("ui_locked", 0.05)
		return false
	orbs -= cost
	match kind:
		"sword", "dual": dual_lv += 1
		"armor": armor_lv += 1
		"hp": hp_lv += 1
		"dt": dt_lv += 1
		"skill": skill_lv += 1
	recalc_stats(true)
	AudioManager.play_sfx("forge_upgrade", 0.04)
	emit_signal("state_changed")
	save_to_disk()
	return true

func buy_upgrade(kind: String) -> bool:
	return upgrade_eq(kind)

func register_mob_kill() -> bool:
	kills_total += 1
	on_enemy_killed_heal()
	if not boss_active_now and kills_for_boss < KILLS_TO_BOSS:
		kills_for_boss += 1
		emit_signal("progress_changed", kills_for_boss, KILLS_TO_BOSS, false)
		return kills_for_boss >= KILLS_TO_BOSS
	return false

func reset_boss_progress() -> void:
	kills_for_boss = 0
	boss_active_now = false
	emit_signal("progress_changed", 0, KILLS_TO_BOSS, false)

func consume_stamina(cost: float) -> bool:
	in_combat_timer = 5.5
	if cost <= 0.01: return true
	if stamina < 1.0: return false
	stamina = maxf(0.0, stamina - cost)
	stamina_regen_delay = 0.42
	return true

func damage_player_poise(amount: float) -> bool:
	poise_regen_delay = 1.8
	player_poise = maxf(0.0, player_poise - amount)
	return player_poise <= 0.0

func add_royal_charge(n: int = 1) -> void:
	royal_charges = clampi(royal_charges + n, 0, max_royal_charges)
	emit_signal("state_changed")

func consume_royal_charges() -> int:
	var c: int = royal_charges
	royal_charges = 0
	emit_signal("state_changed")
	return c

func push_callout(text: String, col: Color = Color("#FFD046")) -> void:
	emit_signal("callout_requested", text, col)

func switch_weapon(wid: String) -> void:
	if wid != "dual":
		return
	if active_weapon == "dual":
		return
	active_weapon = "dual"
	recalc_stats(false)
	emit_signal("weapon_changed", "dual")
	emit_signal("state_changed")

func get_base_sword_dmg() -> float:
	var arm: Dictionary = PmcData.ARMORS.get(equipped_armor, PmcData.ARMORS["armor_hunter"])
	var arm_dmg: float = 1.0 + float(arm.get("dmg_bonus", 0.0))
	var lv_mult: float = 1.0 + float(get_active_weapon_lv() - 1) * 0.24
	var style_mult: float = float(PmcData.STYLE_RANKS[style_rank]["mult"])
	var dt_mult: float = 1.50 if dt_active else 1.0
	return 28.0 * lv_mult * arm_dmg * style_mult * dt_mult

func get_skill_dmg(skill_id: String) -> float:
	var sk: Dictionary = PmcData.SKILLS[skill_id]
	var sk_mult: float = 1.0 + float(skill_lv - 1) * 0.25
	return get_base_sword_dmg() * float(sk["mult"]) * sk_mult

func can_cast_skill(skill_id: String) -> bool:
	return float(skill_cooldowns.get(skill_id, 0.0)) <= 0.0

func consume_skill_cd(skill_id: String) -> bool:
	if not can_cast_skill(skill_id): return false
	var base_cd: float = float(PmcData.SKILLS[skill_id]["cd"])
	skill_cooldowns[skill_id] = base_cd if skill_id in ["claw_waves", "crimson_vortex"] else base_cd * (0.80 if dt_active else 1.0)
	return true

func toggle_devil_trigger() -> bool:
	if dt_active:
		dt_active = false
		emit_signal("dt_changed", false)
		emit_signal("state_changed")
		return true
	if dt_gauge < max_dt - 0.1:
		var pct: int = int(round((dt_gauge / maxf(1.0, max_dt)) * 100.0))
		emit_signal("toast_requested", "Kupsztal Trigger wymaga 100% naładowania! (" + str(pct) + "%)")
		return false
	dt_active = true
	AudioManager.play_sfx("devil_trigger", 0.03)
	AudioManager.play_sfx("phase_roar", 0.04)
	emit_signal("dt_changed", true)
	push_callout("PRZEMIANA W DIABŁA! (+50% ATAKU!)", Color("#FF5A10"))
	emit_signal("toast_requested", "DIABEŁ AKTYWNY! +50% obrażeń, ogniste sztylety i piekielne cięcia!")
	emit_signal("state_changed")
	return true

func register_hit(move_id: String, move_display: String, style_pts: float, dt_gain: float) -> void:
	var mult: float = 1.25
	if move_id == last_move_id: mult = 0.42
	elif move_id == second_last_move_id: mult = 0.72
	second_last_move_id = last_move_id
	last_move_id = move_id

	combo_hits += 1
	style_decay_grace = 4.2
	if not dt_active:
		dt_gauge = minf(max_dt, dt_gauge + dt_gain * get_dt_gain_mult())

	if move_display != "":
		recent_moves.push_front(move_display)
		if recent_moves.size() > 3: recent_moves.pop_back()
		emit_signal("move_performed", move_display)

	var old_rank: int = style_rank
	style_points = clampf(style_points + style_pts * mult, 0.0, max_style_points)
	_update_style_rank()
	if style_rank == 4 and old_rank < 4:
		rank_s_count += 1
		AudioManager.play_sfx("rank_s", 0.02)
		emit_signal("rank_s_reached")
		push_callout("SUPER KUPSZTAL!", Color("#FFD046"))
		emit_signal("toast_requested", "RANGA S: SUPER KUPSZTAL! (x2,00 DMG!)")
	emit_signal("style_changed", style_rank, style_points, combo_hits)

func _update_style_rank() -> void:
	var nr: int = 0
	for i in range(PmcData.STYLE_RANKS.size()):
		if style_points >= float(PmcData.STYLE_RANKS[i]["threshold"]):
			nr = i
	style_rank = nr

func take_damage(amount: float) -> void:
	if hp <= 0.0 or in_hub:
		return
	var dr: float = get_damage_reduction()
	var actual: float = amount * (1.0 - dr) * (0.72 if dt_active else 1.0)
	hp = maxf(0.0, hp - actual)
	style_points = maxf(0.0, style_points - 34.0)
	_update_style_rank()
	emit_signal("style_changed", style_rank, style_points, combo_hits)
	emit_signal("state_changed")
	if hp <= 0.0:
		emit_signal("player_died")

func add_orbs(amount: int) -> void:
	orbs += int(round(float(amount) * get_coin_mult()))
	AudioManager.play_coin_pickup()
	emit_signal("state_changed")

func add_coins(amount: int) -> void:
	add_orbs(amount)

func get_upgrade_cost(cur_lv: int) -> int:
	return int(round(45.0 * pow(1.55, float(cur_lv - 1))))

func to_dict() -> Dictionary:
	return {
		"orbs": orbs, "sword_lv": sword_lv, "dual_lv": dual_lv, "hammer_lv": hammer_lv, "armor_lv": armor_lv,
		"hp_lv": hp_lv, "dt_lv": dt_lv, "skill_lv": skill_lv,
		"unlocked_skills": unlocked_skills, "owned_weapons": owned_weapons,
		"owned_armors": owned_armors, "equipped_armor": equipped_armor,
		"owned_charms": owned_charms, "equipped_charm": equipped_charm,
		"boss_tier": boss_tier, "wave": wave, "max_wave_reached": max_wave_reached, "kills_total": kills_total,
		"parry_count": parry_count, "rank_s_count": rank_s_count, "bosses_defeated": bosses_defeated,
		"sfx_volume": AudioManager.sfx_volume, "music_volume": AudioManager.music_volume,
		"mouse_sens": mouse_sens, "camera_fov": camera_fov, "cam_auto_follow": cam_auto_follow,
		"tips_enabled": tips_enabled,
	}

func save_to_disk() -> void:
	SaveManager.save_state(to_dict())

func load_from_disk() -> void:
	var d: Dictionary = SaveManager.load_state()
	if d.is_empty(): return
	orbs = int(d.get("orbs", 0))
	sword_lv = int(d.get("sword_lv", 1))
	dual_lv = int(d.get("dual_lv", 1))
	hammer_lv = int(d.get("hammer_lv", 1))
	armor_lv = int(d.get("armor_lv", 1))
	hp_lv = int(d.get("hp_lv", 1))
	dt_lv = int(d.get("dt_lv", 1))
	skill_lv = int(d.get("skill_lv", 1))
	boss_tier = maxi(1, int(d.get("boss_tier", 1)))
	wave = int(d.get("wave", 1))
	max_wave_reached = int(d.get("max_wave_reached", 1))
	kills_total = int(d.get("kills_total", 0))
	parry_count = int(d.get("parry_count", 0))
	rank_s_count = int(d.get("rank_s_count", 0))
	var us: Array = d.get("unlocked_skills", ["claw_waves"])
	unlocked_skills.clear()
	for s in us:
		var sid: String = String(s)
		if PmcData.SKILLS.has(sid) and not (sid in unlocked_skills):
			unlocked_skills.append(sid)
	if not ("claw_waves" in unlocked_skills):
		unlocked_skills.append("claw_waves")
	owned_weapons = ["dual"]
	active_weapon = "dual"
	var oa: Array = d.get("owned_armors", ["armor_hunter"])
	owned_armors.clear(); for a in oa: owned_armors.append(String(a))
	equipped_armor = String(d.get("equipped_armor", "armor_hunter"))
	var oc: Array = d.get("owned_charms", ["charm_none"])
	owned_charms.clear(); for c in oc: owned_charms.append(String(c))
	equipped_charm = String(d.get("equipped_charm", "charm_none"))
	var bd: Array = d.get("bosses_defeated", [])
	bosses_defeated.clear(); for b in bd: bosses_defeated.append(String(b))
	AudioManager.set_sfx_volume(float(d.get("sfx_volume", 0.85)))
	AudioManager.set_music_volume(float(d.get("music_volume", 0.50)))
	mouse_sens = clampf(float(d.get("mouse_sens", 1.0)), 0.25, 3.0)
	camera_fov = clampf(float(d.get("camera_fov", 60.0)), 50.0, 82.0)
	cam_auto_follow = bool(d.get("cam_auto_follow", true))
	tips_enabled = bool(d.get("tips_enabled", true))

func reset_all() -> void:
	orbs = 0; sword_lv = 1; dual_lv = 1; hammer_lv = 1; armor_lv = 1; hp_lv = 1; dt_lv = 1; skill_lv = 1
	unlocked_skills = ["claw_waves"]
	for sid in skill_cooldowns.keys():
		skill_cooldowns[sid] = 0.0
	owned_weapons = ["dual"]
	owned_armors = ["armor_hunter"]; equipped_armor = "armor_hunter"
	owned_charms = ["charm_none"]; equipped_charm = "charm_none"
	wave = 1; max_wave_reached = 1; kills_for_boss = 0; boss_tier = 1; boss_active_now = false
	kills_total = 0; parry_count = 0; rank_s_count = 0; bosses_defeated.clear()
	dt_active = false; dt_gauge = 45.0; active_weapon = "dual"; royal_charges = 0; charge_ratio = 0.0
	style_points = 0.0; style_rank = 0; combo_hits = 0; recent_moves.clear()
	recalc_stats(true)
	SaveManager.wipe_save()
	emit_signal("weapon_changed", "dual")
	emit_signal("style_changed", 0, 0.0, 0)
	emit_signal("progress_changed", 0, KILLS_TO_BOSS, false)
	emit_signal("state_changed")

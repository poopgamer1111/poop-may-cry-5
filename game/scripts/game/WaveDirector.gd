class_name WaveDirector
extends Node

signal wave_started(wave_num: int, title: String)
signal wave_cleared(wave_num: int)
signal enemy_spawned(en: DmcToiletEnemy3D)
signal boss_defeated(boss_kind: String, reward_coins: int)

var arena_ref: Node3D
var active_enemies: Array[DmcToiletEnemy3D] = []
var wave_cooldown: float = 0.0
var waiting_next_wave: bool = false
var run_mode_35: bool = false
var expedition_mode: bool = false
var expedition_kills: int = 0
var expedition_total_mobs: int = 42
var camp_count: int = 6
var boss_active: bool = false
var spawned_mob_count: int = 0
const TARGET_SIMULTANEOUS_MOBS: int = 20
const BOSS_CYCLE: Array[String] = ["boss_warden", "boss_matriarch", "boss_archtoilet"]

const WAVE_CONFIGS: Array[Dictionary] = [
	{"title": "FALA 1/10 — Przebudzenie Szamba", "spawns": ["butcher", "butcher", "butcher", "butcher", "spitter", "spitter", "butcher", "spitter"]},
	{"title": "FALA 2/10 — Skrytobójcy i Muchy", "spawns": ["assassin", "assassin", "assassin", "fly_swarm", "fly_swarm", "fly_swarm", "butcher", "butcher", "assassin"]},
	{"title": "FALA 3/10 — Bastion Tarczowników", "spawns": ["shieldbearer", "shieldbearer", "bomber", "bomber", "spitter", "spitter", "whip_horror", "whip_horror", "butcher"]},
	{"title": "FALA 4/10 — BOSS I: STRAŻNIK KANALIZACJI!", "spawns": ["boss_warden", "butcher", "butcher", "spitter", "spitter", "assassin"]},
	{"title": "FALA 5/10 — Kult Szamba", "spawns": ["necromancer", "necromancer", "shieldbearer", "shieldbearer", "whip_horror", "whip_horror", "assassin", "assassin", "fly_swarm"]},
	{"title": "FALA 6/10 — Tytani i Golemy", "spawns": ["titan", "titan", "golem", "golem", "bomber", "bomber", "fly_swarm", "fly_swarm", "berserker_flush"]},
	{"title": "FALA 7/10 — BOSS II: KRÓLOWA ROJU I SZLAMU!", "spawns": ["boss_matriarch", "fly_swarm", "fly_swarm", "fly_swarm", "necromancer", "necromancer"]},
	{"title": "FALA 8/10 — Legion Porcelanowej Grozy", "spawns": ["titan", "shieldbearer", "shieldbearer", "whip_horror", "whip_horror", "assassin", "assassin", "bomber", "bomber", "mirror_porcelain"]},
	{"title": "FALA 9/10 — Straż Przednia Tronu", "spawns": ["golem", "golem", "golem", "necromancer", "necromancer", "titan", "titan", "vortex_drain", "berserker_flush"]},
	{"title": "FALA 10/10 — BOSS III: ARCHI-KIBEL ZAGŁADY!", "spawns": ["boss_archtoilet", "necromancer", "necromancer", "shieldbearer", "shieldbearer", "plunger_lancer"]},
]

func setup(arena: Node3D) -> void:
	arena_ref = arena

func start_expedition_map() -> void:
	expedition_mode = true
	run_mode_35 = false
	boss_active = false
	waiting_next_wave = false
	expedition_kills = 0
	PmcState.reset_boss_progress()
	_clear_enemies()
	_clear_coins()
	if arena_ref != null and arena_ref.has_method("set_fog_gate_open"):
		arena_ref.call("set_fog_gate_open", false)

	var mult: float = 1.0 + float(maxi(0, PmcState.boss_tier - 1)) * 0.25
	var use_nav: bool = (arena_ref != null and arena_ref.has_method("get_safe_nav_point"))

	# Obozowisko I — Posterunek Zwiadowców (15 mobs, Z = +79..+60)
	var camp1: Array = [
		["butcher", Vector3(-4.5, 0.0, 78.0)], ["butcher", Vector3(4.5, 0.0, 78.0)], ["butcher", Vector3(0.0, 0.0, 76.0)],
		["butcher", Vector3(-7.0, 0.0, 74.0)], ["butcher", Vector3(7.0, 0.0, 74.0)],
		["spitter", Vector3(-10.5, 0.0, 70.5)], ["spitter", Vector3(10.5, 0.0, 70.5)], ["spitter", Vector3(-6.0, 0.0, 68.0)],
		["plunger_lancer", Vector3(0.0, 0.0, 64.5)], ["plunger_lancer", Vector3(5.5, 0.0, 66.0)], ["assassin", Vector3(-11.0, 0.0, 60.5)],
		["assassin", Vector3(11.0, 0.0, 60.5)], ["fly_swarm", Vector3(-4.0, 0.0, 61.5)], ["fly_swarm", Vector3(4.0, 0.0, 61.5)],
		["bomber", Vector3(0.0, 0.0, 72.5)],
	]
	for rec in camp1:
		var rp: Vector3 = rec[1]
		if use_nav and String(rec[0]) != "fly_swarm": rp = arena_ref.call("get_safe_nav_point", rp)
		var en := _spawn_one(String(rec[0]), rp, mult)
		en.camp_id = 1; en.is_aggroed = false; en.aggro_radius = 23.0

	# Obozowisko II — Ruiny Strażnicy (18 mobs, Z = +47..+27)
	var camp2: Array = [
		["shieldbearer", Vector3(-4.5, 0.0, 45.5)], ["shieldbearer", Vector3(4.5, 0.0, 45.5)], ["shieldbearer", Vector3(0.0, 0.0, 43.0)],
		["butcher", Vector3(-14.0, 0.0, 39.0)], ["butcher", Vector3(-9.5, 0.0, 42.5)], ["butcher", Vector3(9.5, 0.0, 36.0)],
		["whip_horror", Vector3(14.0, 0.0, 39.0)], ["whip_horror", Vector3(-6.5, 0.0, 37.0)],
		["frost_bidet", Vector3(-9.5, 0.0, 31.5)], ["frost_bidet", Vector3(9.5, 0.0, 31.5)],
		["spitter", Vector3(9.5, 0.0, 42.0)], ["spitter", Vector3(-13.5, 0.0, 44.5)],
		["assassin", Vector3(0.0, 0.0, 28.5)], ["assassin", Vector3(-5.0, 0.0, 29.0)], ["assassin", Vector3(5.0, 0.0, 29.0)],
		["bomber", Vector3(0.0, 0.0, 34.5)], ["fly_swarm", Vector3(-12.0, 0.0, 34.0)], ["fly_swarm", Vector3(12.0, 0.0, 34.0)],
	]
	for rec in camp2:
		var rp: Vector3 = rec[1]
		if use_nav and String(rec[0]) != "fly_swarm": rp = arena_ref.call("get_safe_nav_point", rp)
		var en := _spawn_one(String(rec[0]), rp, mult)
		en.camp_id = 2; en.is_aggroed = false; en.aggro_radius = 24.0

	# Obozowisko III — Blokada Mostu Popiołów (13 mobs, Z = +16..-4.5)
	var camp3: Array = [
		["shieldbearer", Vector3(-3.2, 0.0, 14.5)], ["shieldbearer", Vector3(3.2, 0.0, 14.5)], ["shieldbearer", Vector3(0.0, 0.0, 12.0)],
		["butcher", Vector3(-4.2, 0.0, 9.5)], ["butcher", Vector3(4.2, 0.0, 9.5)],
		["plunger_lancer", Vector3(-4.0, 0.0, 5.0)], ["plunger_lancer", Vector3(4.0, 0.0, 5.0)], ["plunger_lancer", Vector3(0.0, 0.0, 6.5)],
		["frost_bidet", Vector3(-3.0, 0.0, 0.5)], ["frost_bidet", Vector3(3.0, 0.0, 0.5)],
		["assassin", Vector3(-3.8, 0.0, -3.5)], ["assassin", Vector3(3.8, 0.0, -3.5)], ["bomber", Vector3(0.0, 0.0, -2.0)],
	]
	for rec in camp3:
		var rp: Vector3 = rec[1]
		if use_nav and String(rec[0]) != "fly_swarm": rp = arena_ref.call("get_safe_nav_point", rp)
		var en := _spawn_one(String(rec[0]), rp, mult)
		en.camp_id = 3; en.is_aggroed = false; en.aggro_radius = 21.0

	# Obozowisko IV — Cmentarzysko Kultu (19 mobs, Z = -16..-43)
	var camp4: Array = [
		["vortex_drain", Vector3(0.0, 0.0, -28.0)], ["vortex_drain", Vector3(-8.0, 0.0, -35.0)], ["vortex_drain", Vector3(8.0, 0.0, -35.0)],
		["whip_horror", Vector3(-6.5, 0.0, -23.5)], ["whip_horror", Vector3(6.5, 0.0, -23.5)], ["whip_horror", Vector3(0.0, 0.0, -20.5)],
		["mirror_porcelain", Vector3(14.5, 0.0, -24.0)], ["mirror_porcelain", Vector3(-14.5, 0.0, -32.0)], ["mirror_porcelain", Vector3(14.5, 0.0, -36.0)],
		["necromancer", Vector3(-6.5, 0.0, -42.0)], ["necromancer", Vector3(6.5, 0.0, -42.0)], ["necromancer", Vector3(0.0, 0.0, -40.5)],
		["fly_swarm", Vector3(-15.0, 0.0, -20.0)], ["fly_swarm", Vector3(15.0, 0.0, -20.0)], ["fly_swarm", Vector3(-15.0, 0.0, -36.0)], ["fly_swarm", Vector3(15.0, 0.0, -36.0)],
		["butcher", Vector3(-4.5, 0.0, -17.5)], ["butcher", Vector3(4.5, 0.0, -17.5)], ["bomber", Vector3(0.0, 0.0, -32.0)],
	]
	for rec in camp4:
		var rp: Vector3 = rec[1]
		if use_nav and String(rec[0]) != "fly_swarm": rp = arena_ref.call("get_safe_nav_point", rp)
		var en := _spawn_one(String(rec[0]), rp, mult)
		en.camp_id = 4; en.is_aggroed = false; en.aggro_radius = 26.0

	# Obozowisko V — Garnizon Maszyn (19 mobs, Z = -55..-83)
	var camp5: Array = [
		["berserker_flush", Vector3(-5.5, 0.0, -59.5)], ["berserker_flush", Vector3(5.5, 0.0, -59.5)], ["berserker_flush", Vector3(0.0, 0.0, -56.5)],
		["berserker_flush", Vector3(-9.5, 0.0, -64.5)], ["berserker_flush", Vector3(9.5, 0.0, -64.5)],
		["mortar_cistern", Vector3(-14.0, 0.0, -65.0)], ["mortar_cistern", Vector3(14.0, 0.0, -71.0)], ["mortar_cistern", Vector3(-14.0, 0.0, -76.5)],
		["bomber", Vector3(-12.5, 0.0, -72.5)], ["bomber", Vector3(12.5, 0.0, -63.0)], ["bomber", Vector3(-6.0, 0.0, -74.5)], ["bomber", Vector3(6.0, 0.0, -74.5)],
		["titan", Vector3(0.0, 0.0, -69.5)], ["titan", Vector3(-8.5, 0.0, -80.0)], ["titan", Vector3(8.5, 0.0, -80.0)],
		["shieldbearer", Vector3(0.0, 0.0, -82.5)], ["shieldbearer", Vector3(-4.5, 0.0, -66.0)], ["shieldbearer", Vector3(4.5, 0.0, -66.0)],
		["plunger_lancer", Vector3(0.0, 0.0, -63.0)],
	]
	for rec in camp5:
		var rp: Vector3 = rec[1]
		if use_nav and String(rec[0]) != "fly_swarm": rp = arena_ref.call("get_safe_nav_point", rp)
		var en := _spawn_one(String(rec[0]), rp, mult)
		en.camp_id = 5; en.is_aggroed = false; en.aggro_radius = 25.0

	# Obozowisko VI — Bastion Przedtronowy (19 elite mobs, Z = -94..-123)
	var camp6: Array = [
		["titan", Vector3(-5.5, 0.0, -96.0)], ["golem", Vector3(5.5, 0.0, -96.0)], ["titan", Vector3(0.0, 0.0, -99.5)],
		["berserker_flush", Vector3(-10.5, 0.0, -104.0)], ["berserker_flush", Vector3(10.5, 0.0, -104.0)], ["berserker_flush", Vector3(-6.0, 0.0, -109.0)],
		["mirror_porcelain", Vector3(10.0, 0.0, -109.5)], ["mirror_porcelain", Vector3(-10.0, 0.0, -112.5)], ["mirror_porcelain", Vector3(6.0, 0.0, -108.0)],
		["shieldbearer", Vector3(-4.5, 0.0, -114.5)], ["shieldbearer", Vector3(4.5, 0.0, -114.5)], ["golem", Vector3(0.0, 0.0, -113.0)],
		["golem", Vector3(-9.5, 0.0, -118.5)], ["golem", Vector3(9.5, 0.0, -118.5)],
		["vortex_drain", Vector3(-5.0, 0.0, -122.0)], ["vortex_drain", Vector3(5.0, 0.0, -122.0)],
		["necromancer", Vector3(-11.0, 0.0, -122.0)], ["necromancer", Vector3(11.0, 0.0, -122.0)], ["necromancer", Vector3(0.0, 0.0, -121.5)],
	]
	for rec in camp6:
		var rp: Vector3 = rec[1]
		if use_nav and String(rec[0]) != "fly_swarm": rp = arena_ref.call("get_safe_nav_point", rp)
		var en := _spawn_one(String(rec[0]), rp, mult)
		en.camp_id = 6; en.is_aggroed = false; en.aggro_radius = 25.0

	expedition_total_mobs = camp1.size() + camp2.size() + camp3.size() + camp4.size() + camp5.size() + camp6.size()

	# Boss waiting inside the expanded Cathedral at the end of the map!
	var b_idx: int = clampi((PmcState.boss_tier - 1) % BOSS_CYCLE.size(), 0, BOSS_CYCLE.size() - 1)
	var b_pos: Vector3 = arena_ref.boss_spawn_pos if (arena_ref != null and "boss_spawn_pos" in arena_ref) else Vector3(0.0, 0.0, -162.0)
	var boss_en := _spawn_one(BOSS_CYCLE[b_idx], b_pos, 1.0 + float(maxi(0, PmcState.boss_tier - 1)) * 0.30)
	boss_en.camp_id = 99; boss_en.is_aggroed = false; boss_en.aggro_radius = 34.0

	var title_txt: String = "DROGA POPIELNEJ KATEDRY — 6 Obozowisk i Boss w Katedrze!"
	emit_signal("wave_started", PmcState.boss_tier, title_txt)
	PmcState.emit_signal("toast_requested", title_txt)
	PmcState.emit_signal("progress_changed", 0, expedition_total_mobs, false)
	PmcState.emit_signal("state_changed")

func start_arena_run() -> void:
	expedition_mode = false
	run_mode_35 = true
	boss_active = false
	waiting_next_wave = false
	spawned_mob_count = 0
	PmcState.reset_boss_progress()
	_clear_enemies()
	_clear_coins()

	for _i in range(TARGET_SIMULTANEOUS_MOBS):
		_spawn_random_mob()

	var title_txt: String = "ARENA — Zabij 35 kibli, aby przyzwać Bossa! (Tier %d)" % PmcState.boss_tier
	emit_signal("wave_started", PmcState.boss_tier, title_txt)
	PmcState.emit_signal("toast_requested", title_txt)
	PmcState.emit_signal("state_changed")

func _spawn_random_mob() -> void:
	var pool: Array = PmcData.NORMAL_ENEMY_POOL
	if pool.is_empty():
		return
	var kind: String = String(pool[randi() % pool.size()])
	var ang: float = randf() * TAU
	var r: float = randf_range(9.5, 16.5)
	var pos := Vector3(clampf(sin(ang) * r, -16.5, 16.5), 0.0, clampf(-154.0 + cos(ang) * r * 0.75, -169.0, -138.0))
	if arena_ref != null and arena_ref.has_method("get_safe_nav_point"):
		pos = arena_ref.call("get_safe_nav_point", pos)
	var mult: float = 1.0 + float(maxi(0, PmcState.boss_tier - 1)) * 0.25
	_spawn_one(kind, pos, mult)
	spawned_mob_count += 1

func _trigger_boss_encounter() -> void:
	if boss_active:
		return
	boss_active = true
	PmcState.boss_active_now = true
	PmcState.emit_signal("progress_changed", PmcState.KILLS_TO_BOSS, PmcState.KILLS_TO_BOSS, true)
	# Dissolve/clear any leftover non-boss stragglers for dramatic boss entrance
	_clear_enemies()
	var b_idx: int = clampi((PmcState.boss_tier - 1) % BOSS_CYCLE.size(), 0, BOSS_CYCLE.size() - 1)
	var b_kind: String = BOSS_CYCLE[b_idx]
	var mult: float = 1.0 + float(maxi(0, PmcState.boss_tier - 1)) * 0.35
	var center_pos := Vector3(0.0, 0.0, -154.0)
	if arena_ref != null and arena_ref.has_method("get_safe_nav_point"):
		center_pos = arena_ref.call("get_safe_nav_point", center_pos)
	var boss_en: DmcToiletEnemy3D = _spawn_one(b_kind, center_pos, mult)
	# Two escort guards matching boss flavor
	_spawn_one("plunger_lancer" if b_idx == 0 else ("fly_swarm" if b_idx == 1 else "mirror_porcelain"), center_pos + Vector3(-6.5, 0.0, 2.0), mult * 0.9)
	_spawn_one("frost_bidet" if b_idx == 0 else ("vortex_drain" if b_idx == 1 else "berserker_flush"), center_pos + Vector3(6.5, 0.0, 2.0), mult * 0.9)
	AudioManager.play_sfx("phase_roar", 0.04)
	SlashVfx3D.spawn_shockwave(arena_ref, center_pos + Vector3(0.0, 0.1, 0.0), 11.0, Color("#FF4618"))
	var b_title: String = "%s!" % boss_en.display_name.to_upper()
	emit_signal("wave_started", PmcState.boss_tier, b_title)
	PmcState.push_callout(b_title, Color("#FF5A24"))
	PmcState.emit_signal("toast_requested", b_title)

func _clear_coins() -> void:
	for c in get_tree().get_nodes_in_group("coins"):
		if is_instance_valid(c):
			c.queue_free()

func start_wave(w_num: int) -> void:
	expedition_mode = false
	run_mode_35 = false
	boss_active = false
	PmcState.wave = w_num
	PmcState.max_wave_reached = maxi(PmcState.max_wave_reached, w_num)
	waiting_next_wave = false
	_clear_enemies()

	var idx: int = (w_num - 1) % WAVE_CONFIGS.size()
	var cfg: Dictionary = WAVE_CONFIGS[idx]
	var mult: float = 1.0 + float((w_num - 1) / WAVE_CONFIGS.size()) * 0.55
	var list: Array = cfg["spawns"]

	for i in range(list.size()):
		var kind: String = String(list[i])
		var ang: float = (float(i) / float(max(1, list.size()))) * TAU
		var dist: float = 13.5 if kind.begins_with("boss_") else 11.5
		var wpos := Vector3(sin(ang) * dist, 0.0, -154.0 + cos(ang) * 4.5)
		if arena_ref != null and arena_ref.has_method("get_safe_nav_point"):
			wpos = arena_ref.call("get_safe_nav_point", wpos)
		_spawn_one(kind, wpos, mult)

	var title_txt: String = String(cfg["title"])
	if w_num > 10:
		title_txt = "KRWAWY PAŁAC — FALA %d" % w_num
	emit_signal("wave_started", w_num, title_txt)
	PmcState.emit_signal("toast_requested", title_txt)
	PmcState.emit_signal("state_changed")

func spawn_showcase_enemies(kinds: Array[String]) -> void:
	_clear_enemies()
	for i in range(kinds.size()):
		var t: float = (float(i) / float(max(1, kinds.size() - 1))) - 0.5
		var spos := Vector3(t * 15.0, 0.0, -152.0 + absf(t) * 3.0)
		if arena_ref != null and arena_ref.has_method("get_safe_nav_point"):
			spos = arena_ref.call("get_safe_nav_point", spos)
		_spawn_one(kinds[i], spos, 1.0)

func _spawn_one(kind: String, pos: Vector3, mult: float) -> DmcToiletEnemy3D:
	var en := DmcToiletEnemy3D.new()
	en.setup(kind, pos, arena_ref.mats, mult)
	en.died.connect(_on_enemy_died)
	en.summon_minions_requested.connect(func(p: Vector3):
		_spawn_one("fly_swarm", p + Vector3(-2.5, 0, 1.5), 1.0)
		_spawn_one("fly_swarm", p + Vector3(2.5, 0, 1.5), 1.0)
		PmcState.emit_signal("toast_requested", "Królowa Roju przyzywa posiłki!")
	)
	arena_ref.add_child(en)
	active_enemies.append(en)
	emit_signal("enemy_spawned", en)
	return en

func _clear_enemies() -> void:
	DmcToiletEnemy3D.clear_all_tokens()
	for e in active_enemies:
		if is_instance_valid(e): e.queue_free()
	active_enemies.clear()

func _on_enemy_died(en: DmcToiletEnemy3D) -> void:
	if en != null and en.is_boss:
		for c in get_tree().get_nodes_in_group("coins"):
			if is_instance_valid(c) and c.has_method("force_collect"):
				c.call("force_collect")
		PmcState.boss_tier = (PmcState.boss_tier % BOSS_CYCLE.size()) + 1
		boss_active = false
		PmcState.boss_active_now = false
		AudioManager.play_sfx("victory", 0.04)
		PmcState.push_callout("BOSS POKONANY! +%d MONET!" % en.orbs_reward, Color("#FFE26A"))
		emit_signal("boss_defeated", en.kind, en.orbs_reward)
		return

	if expedition_mode:
		expedition_kills += 1
		PmcState.kills_total += 1
		PmcState.on_enemy_killed_heal()
		PmcState.kills_for_boss = clampi(int(round((float(expedition_kills) / float(maxi(1, expedition_total_mobs))) * float(PmcState.KILLS_TO_BOSS))), 0, PmcState.KILLS_TO_BOSS)
		PmcState.emit_signal("progress_changed", expedition_kills, expedition_total_mobs, false)
		if expedition_kills >= expedition_total_mobs and not boss_active:
			boss_active = true
			PmcState.boss_active_now = true
			if arena_ref != null and arena_ref.has_method("set_fog_gate_open"):
				arena_ref.call("set_fog_gate_open", true)
			PmcState.push_callout("MGŁA BOSSA ROZSTĘPUJE SIĘ! WEJDŹ DO KATEDRY!", Color("#FFE082"))
			PmcState.emit_signal("toast_requested", "Wszystkie 6 obozowisk oczyszczone! Wejdź do Katedry na północy!")
		return

	if run_mode_35:
		var trigger_boss: bool = PmcState.register_mob_kill()
		if trigger_boss and not boss_active:
			_trigger_boss_encounter()
			return
		if not boss_active:
			var alive_now: int = 0
			for e in active_enemies:
				if is_instance_valid(e) and e.is_alive():
					alive_now += 1
			var need: int = mini(TARGET_SIMULTANEOUS_MOBS - alive_now, maxi(0, PmcState.KILLS_TO_BOSS - spawned_mob_count))
			for _k in range(maxi(0, need)):
				_spawn_random_mob()
		return

	var alive: int = 0
	for e in active_enemies:
		if is_instance_valid(e) and e.is_alive():
			alive += 1
	if alive == 0 and not waiting_next_wave:
		waiting_next_wave = true
		wave_cooldown = 3.8
		PmcState.hp = minf(PmcState.max_hp, PmcState.hp + 65.0)
		AudioManager.play_sfx("victory", 0.04)
		emit_signal("wave_cleared", PmcState.wave)
		PmcState.emit_signal("toast_requested", "FALA OCZYSZCZONA! +65 HP! Kolejna za 3,8s...")

func _process(delta: float) -> void:
	if PmcState.is_smoke_mode() or run_mode_35 or expedition_mode:
		return
	if waiting_next_wave:
		wave_cooldown -= delta
		if wave_cooldown <= 0.0:
			start_wave(PmcState.wave + 1)

extends Node

var sfx_volume: float = 0.85
var music_volume: float = 0.50
var muted: bool = false

var _sounds: Dictionary = {}
var _bgm_streams: Dictionary = {}
var _bgm_player: AudioStreamPlayer
var _cur_bgm: String = ""
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _is_headless: bool = false
var _coin_streak: int = 0
var _coin_streak_t: float = 0.0

const SFX_FILES: Dictionary = {
	"combo_1": "res://assets/audio/sfx_combo_1.wav",
	"combo_2": "res://assets/audio/sfx_combo_2.wav",
	"combo_3": "res://assets/audio/sfx_combo_3.wav",
	"combo_4": "res://assets/audio/sfx_combo_4.wav",
	"combo_5": "res://assets/audio/sfx_combo_5.wav",
	"slash_light_1": "res://assets/audio/sfx_slash_light_1.wav",
	"slash_light_2": "res://assets/audio/sfx_slash_light_2.wav",
	"slash_spin": "res://assets/audio/sfx_slash_spin.wav",
	"slash_heavy": "res://assets/audio/sfx_slash_heavy.wav",
	"stinger": "res://assets/audio/sfx_stinger.wav",
	"million_stab": "res://assets/audio/sfx_million_stab.wav",
	"launcher": "res://assets/audio/sfx_launcher.wav",
	"helm_breaker": "res://assets/audio/sfx_helm_breaker.wav",
	"drive_wave": "res://assets/audio/sfx_drive_wave.wav",
	"round_trip": "res://assets/audio/sfx_round_trip.wav",
	"judgment_cut": "res://assets/audio/sfx_judgment_cut.wav",
	"stink_revolver": "res://assets/audio/sfx_stink_revolver.wav",
	"poop_gun": "res://assets/audio/sfx_poop_gun.wav",
	"trickster_dash": "res://assets/audio/sfx_trickster_dash.wav",
	"perfect_dodge": "res://assets/audio/sfx_perfect_dodge.wav",
	"devil_trigger": "res://assets/audio/sfx_devil_trigger.wav",
	"hit_light": "res://assets/audio/sfx_hit_light.wav",
	"hit_heavy": "res://assets/audio/sfx_hit_heavy.wav",
	"hit_crit": "res://assets/audio/sfx_hit_crit.wav",
	"rank_s": "res://assets/audio/sfx_rank_s.wav",
	"enemy_roar": "res://assets/audio/sfx_enemy_roar.wav",
	"boss_telegraph": "res://assets/audio/sfx_boss_telegraph.wav",
	"toilet_attack": "res://assets/audio/sfx_toilet_attack.wav",
	"orb_pickup": "res://assets/audio/sfx_orb_pickup.wav",
	"coin_drop": "res://assets/audio/sfx_coin_drop.wav",
	"coin_pickup": "res://assets/audio/sfx_coin_pickup.wav",
	"shop_buy": "res://assets/audio/sfx_shop_buy.wav",
	"forge_upgrade": "res://assets/audio/sfx_forge_upgrade.wav",
	"ui_locked": "res://assets/audio/sfx_ui_locked.wav",
	"parry": "res://assets/audio/sfx_parry.wav",
	"meteor": "res://assets/audio/sfx_meteor.wav",
	"weapon_switch": "res://assets/audio/sfx_weapon_switch.wav",
	"taunt": "res://assets/audio/sfx_taunt.wav",
	"royal_release": "res://assets/audio/sfx_royal_release.wav",
	"poise_break": "res://assets/audio/sfx_poise_break.wav",
	"deflect": "res://assets/audio/sfx_deflect.wav",
	"victory": "res://assets/audio/sfx_victory.wav",
	"phase_roar": "res://assets/audio/sfx_phase_roar.wav",
}

const BGM_FILES: Dictionary = {
	"combat": "res://assets/audio/bgm_dmc_combat.wav",
	"hub": "res://assets/audio/bgm_hub_sanctuary.wav",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_headless = DisplayServer.get_name() == "headless" or ("--smoke-test" in OS.get_cmdline_user_args()) or ("--smoke-test" in OS.get_cmdline_args())

	for key in SFX_FILES.keys():
		var path: String = String(SFX_FILES[key])
		if ResourceLoader.exists(path):
			_sounds[key] = load(path)

	for i in range(18):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	add_child(_bgm_player)

	for bk in BGM_FILES.keys():
		var bpath: String = String(BGM_FILES[bk])
		if ResourceLoader.exists(bpath):
			var stream: AudioStream = load(bpath)
			if stream is AudioStreamWAV:
				var wav := stream as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
			_bgm_streams[bk] = stream

	if not _is_headless:
		play_bgm("combat")

func _process(delta: float) -> void:
	if _coin_streak_t > 0.0:
		_coin_streak_t -= delta
		if _coin_streak_t <= 0.0:
			_coin_streak = 0

func play_bgm(track: String) -> void:
	if _is_headless or track == _cur_bgm or not _bgm_streams.has(track):
		return
	_cur_bgm = track
	_bgm_player.stream = _bgm_streams[track]
	_apply_volumes()
	_bgm_player.play()

func play_sfx(name_key: String, pitch_jitter: float = 0.08, vol_mult: float = 1.0) -> void:
	if muted or _is_headless or not _sounds.has(name_key):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = _sounds[name_key]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.volume_db = linear_to_db(maxf(0.001, sfx_volume * vol_mult))
	p.play()

func play_coin_pickup() -> void:
	if muted or _is_headless or not _sounds.has("coin_pickup"):
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = _sounds["coin_pickup"]
	p.pitch_scale = clampf(1.0 + float(_coin_streak) * 0.055, 1.0, 1.48)
	p.volume_db = linear_to_db(maxf(0.001, sfx_volume * 0.72))
	p.play()
	_coin_streak = mini(9, _coin_streak + 1)
	_coin_streak_t = 0.65

func play_impact_layered(tier: String, is_porcelain_crit: bool = false) -> void:
	if muted or _is_headless:
		return
	if is_porcelain_crit:
		play_sfx("hit_crit", 0.07, 1.0)
	elif tier == "heavy":
		play_sfx("hit_heavy", 0.08, 0.96)
	else:
		play_sfx("hit_light", 0.09, 0.82)
	get_tree().create_timer(0.020).timeout.connect(func():
		if is_porcelain_crit:
			play_sfx("deflect", 0.08, 0.44)
		elif tier == "heavy":
			play_sfx("parry", 0.08, 0.34)
	)

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()

func _apply_volumes() -> void:
	if _bgm_player == null:
		return
	_bgm_player.volume_db = -80.0 if (muted or music_volume <= 0.01) else linear_to_db(music_volume * 0.50)

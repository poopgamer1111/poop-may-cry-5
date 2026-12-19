extends ColorRect

signal modal_closed
signal jump_to_wave_requested(w_num: int)

var tab_btns: Array[Button] = []
var body_vbox: VBoxContainer
var cur_tab: int = 0

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.04, 0.03, 0.05, 0.84)

	var center := CenterContainer.new(); add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var pc := PanelContainer.new(); pc.custom_minimum_size = Vector2(820, 560); pc.add_theme_stylebox_override("panel", GothicUiTheme.panel_dark(18, 14)); center.add_child(pc)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 10); pc.add_child(vb)

	var hdr := HBoxContainer.new(); vb.add_child(hdr)
	var tl := Label.new(); tl.text = "POSĄG BOSKOŚCI — POOP MAY CRY 5"; tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_size_override("font_size", 20); tl.add_theme_color_override("font_color", Color("#FFD046")); hdr.add_child(tl)
	var cl := Button.new(); cl.text = "Zamknij (Esc)"; cl.custom_minimum_size = Vector2(130, 38)
	cl.pressed.connect(close_modal); hdr.add_child(cl)
	vb.add_child(GothicUiTheme.make_divider(12))

	var tabs := HBoxContainer.new(); tabs.add_theme_constant_override("separation", 8); vb.add_child(tabs)
	var tab_names: Array[String] = ["Ulepszenia (Posąg)", "Lista Ciosów (3 Bronie)", "Wybór Fali i Bossów"]
	for i in range(3):
		var b := Button.new()
		b.text = tab_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 40)
		var idx: int = i
		b.pressed.connect(func(): open_tab(idx))
		tabs.add_child(b); tab_btns.append(b)

	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; vb.add_child(sc)
	body_vbox = VBoxContainer.new(); body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL; body_vbox.add_theme_constant_override("separation", 8); sc.add_child(body_vbox)

	PmcState.state_changed.connect(func(): if visible: _rebuild())

func open_tab(idx: int) -> void:
	cur_tab = clampi(idx, 0, 2)
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_rebuild()

func close_modal() -> void:
	visible = false
	emit_signal("modal_closed")

func _rebuild() -> void:
	for c in body_vbox.get_children(): c.queue_free()
	if cur_tab == 0:
		var orbs_hdr := Label.new()
		orbs_hdr.text = "Dostępne Kule Kupsztala: %d | Pokonani Bossowie: %d/3" % [PmcState.orbs, PmcState.bosses_defeated.size()]
		orbs_hdr.add_theme_color_override("font_color", Color("#F08A38"))
		body_vbox.add_child(orbs_hdr)

		_add_card("Pełne Leczenie (Eliksir Boskości)", "Odnawia 100% HP natychmiast (%d/%d)." % [int(PmcState.hp), int(PmcState.max_hp)], "Ulecz (40 Kul)", PmcState.orbs >= 40 and PmcState.hp < PmcState.max_hp, func(): PmcState.buy_upgrade("heal"))

		var rows: Array[Dictionary] = [
			{"k": "dual", "lv": PmcState.dual_lv, "t": "Sztylety Otchłani", "d": "+24% bazowych obrażeń Sztyletów za poziom."},
			{"k": "hp", "lv": PmcState.hp_lv, "t": "Żelazne Flaki (Maks. HP)", "d": "+35 maksymalnego HP oraz +35 HP."},
			{"k": "dt", "lv": PmcState.dt_lv, "t": "Moc Kupsztal Trigger", "d": "+15 pojemności Triggera i dłuższe działanie."},
			{"k": "skill", "lv": PmcState.skill_lv, "t": "Mistrzostwo Skilli", "d": "+25% obrażeń wszystkich skilli kupowych (Q/E/R/T/C/X/F)."},
		]
		for r in rows:
			var lv: int = int(r["lv"])
			var cost: int = PmcState.get_upgrade_cost(lv)
			var key_s: String = String(r["k"])
			_add_card("%s (Lv %d/6)" % [String(r["t"]), lv], String(r["d"]), "MAKS" if lv >= 6 else "Ulepsz (%d Kul)" % cost, lv < 6 and PmcState.orbs >= cost, func(): PmcState.buy_upgrade(key_s))
	elif cur_tab == 1:
		var moves: Array[Array] = [
			["[LPM x5] Sztylety Otchłani — Szybkie 5-ciosowe Combo", "Cięcie Żmii → Lewy Kieł → Nożyce Otchłani → Wir Ostrzy → Rozprucie Cienia (bufor 120 ms, cancel w unik)."],
			["[PPM] 3 Pazury Otchłani (CD 2,5s) & [E] Kupsztal Trigger (Diabeł)", "PPM rzuca 3 fale pazurów AoE (czytelny pasek odnowienia). Przy 100% płonący pasek nad głową -> [E] daje +50% DMG, ogniste sztylety i potężny knockback!"],
			["[Shift / Ctrl] Unik z i-frames & [G / Alt] Royal Guard", "Anuluje późne Recovery w unik. Idealne parowanie ładuje Royal Guard (3/3) i otwiera Kontrę z Bloku!"],
			["Odbijanie Pocisków (Baseball Parry!) & Przełamanie Postawy", "Uderzenie lub parowanie w locie odbija pociski bossów (2,4x DMG i strąca Królową Roju)! Wyzerowanie paska postawy daje 1,5x DMG."],
			["[Spacja przy wrogu w powietrzu] Enemy Step + [E] Air-Trick", "Odbicie od wroga resetuje powietrzne combo; [E] w powietrzu teleportuje prosto do celu!"],
			["[G / Alt] Royal Guard (3 Ładunki) & Królewskie Uwolnienie", "Idealne parowanie daje +1 ładunek (max 3/3) i kontrę. Przy 3/3 naciśnij [G], aby wyzwolić niszczycielskie Królewskie Uwolnienie!"],
			["[Shift] Unik | [Z] Prowokacja | [E/Q/R/T/C/X/F] Skille | [V] Trigger", "Każdy skill ma pełną animację przerywalną unikiem. Skrzydła Triggera dają +45% DMG i Hyper-Armor!"],
		]
		for m in moves:
			_add_card(String(m[0]), String(m[1]), "", false, func(): pass)
	else:
		var w_list: Array[Dictionary] = [
			{"w": 1, "t": "Fala 1: Przebudzenie Szamba", "d": "Kible Rzeźniki + Kibel Plujek"},
			{"w": 3, "t": "Fala 3: Bastion Tarczowników", "d": "Tarczownicy, Samobójcy, Plujki i Biczownicy"},
			{"w": 4, "t": "Fala 4 — BOSS I: STRAŻNIK KANALIZACJI", "d": "Opancerzony Kat z Halabardą-Przepychaczką!"},
			{"w": 6, "t": "Fala 6: Tytani i Golemy", "d": "Potężni Tytani i Golemy Kupsztala"},
			{"w": 7, "t": "Fala 7 — BOSS II: KRÓLOWA ROJU I SZLAMU", "d": "Uskrzydlona Królowa + Przyzywanie Roju Much!"},
			{"w": 9, "t": "Fala 9: Straż Przednia Tronu", "d": "Podwójne Golemy, Kapłani Szamba i Tytani"},
			{"w": 10, "t": "Fala 10 — BOSS III: ARCHI-KIBEL ZAGŁADY", "d": "Finałowy Władca Kupy z Obsydianową Koroną!"},
		]
		for item in w_list:
			var wn: int = int(item["w"])
			_add_card(String(item["t"]), String(item["d"]), "Uruchom Falę %d" % wn, true, func():
				close_modal()
				emit_signal("jump_to_wave_requested", wn)
			)

func _add_card(t_txt: String, d_txt: String, btn_txt: String, enabled: bool, cb: Callable) -> void:
	var pc := PanelContainer.new(); body_vbox.add_child(pc)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10); pc.add_child(hb)
	var vb := VBoxContainer.new(); vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(vb)
	var tl := Label.new(); tl.text = t_txt; tl.add_theme_color_override("font_color", Color("#FFD046")); vb.add_child(tl)
	var dl := Label.new(); dl.text = d_txt; dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dl.add_theme_color_override("font_color", Color("#B8AF9E")); vb.add_child(dl)
	if btn_txt != "":
		var btn := Button.new(); btn.text = btn_txt; btn.custom_minimum_size = Vector2(155, 44); btn.disabled = not enabled
		btn.pressed.connect(cb); hb.add_child(btn)

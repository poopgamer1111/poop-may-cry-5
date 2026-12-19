extends ColorRect

signal modal_closed
signal enter_arena_requested

var title_lbl: Label
var stats_lbl: Label
var content_vb: VBoxContainer
var tab_btns: Array[Button] = []
var current_tab: int = 0

func _ready() -> void:
	visible = false
	color = Color(0.03, 0.02, 0.04, 0.86)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(900, 696)
	pc.add_theme_stylebox_override("panel", GothicUiTheme.panel_dark(20, 14))
	cc.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	title_lbl = Label.new()
	title_lbl.text = "SANKTUARIUM KUPSZTALA — SKLEP I KUŹNIA"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color("#FFE074"))
	hdr.add_child(title_lbl)

	var close_b := Button.new()
	close_b.text = "Zamknij (Esc)"
	close_b.custom_minimum_size = Vector2(130, 38)
	close_b.pressed.connect(close_modal)
	hdr.add_child(close_b)

	stats_lbl = Label.new()
	stats_lbl.add_theme_font_size_override("font_size", 15)
	stats_lbl.add_theme_color_override("font_color", Color("#F0C268"))
	vb.add_child(stats_lbl)
	vb.add_child(GothicUiTheme.make_divider(14))

	var tabs_hb := HBoxContainer.new()
	tabs_hb.add_theme_constant_override("separation", 8)
	vb.add_child(tabs_hb)
	var tab_names := ["Handlarz EQ", "Kowal Ulepszeń", "Mistrz Skilli"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 40)
		var ti: int = i
		tb.pressed.connect(func(): switch_tab(ti))
		tabs_hb.add_child(tb)
		tab_btns.append(tb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(0, 480)
	vb.add_child(sc)

	content_vb = VBoxContainer.new()
	content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vb.add_theme_constant_override("separation", 6)
	sc.add_child(content_vb)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	vb.add_child(foot)
	var arena_btn := Button.new()
	arena_btn.text = "Wejdź przez Portal Walki -> Droga Popielnej Katedry (3 Obozowiska + Boss)"
	arena_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_btn.custom_minimum_size = Vector2(0, 42)
	arena_btn.add_theme_color_override("font_color", Color("#74ECFF"))
	arena_btn.pressed.connect(func():
		close_modal()
		emit_signal("enter_arena_requested")
	)
	foot.add_child(arena_btn)

	PmcState.state_changed.connect(func(): if visible: _rebuild())

func open_tab(tab_idx: int) -> void:
	visible = true
	switch_tab(tab_idx)

func close_modal() -> void:
	visible = false
	emit_signal("modal_closed")

func switch_tab(tab_idx: int) -> void:
	current_tab = clampi(tab_idx, 0, 2)
	for i in range(tab_btns.size()):
		tab_btns[i].add_theme_color_override("font_color", Color("#FFE074") if i == current_tab else Color("#CFC7BC"))
	_rebuild()

func _add_section(txt: String, col: Color = Color("#FFD046")) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", col)
	content_vb.add_child(l)
	content_vb.add_child(GothicUiTheme.make_divider(10))

func _add_row(name_txt: String, desc_txt: String, btn_txt: String, btn_enabled: bool, on_click: Callable, accent: Color = Color("#F5EFE2")) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", GothicUiTheme.panel_dark(14, 6))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)

	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.add_theme_constant_override("separation", 1)
	var nl := Label.new()
	nl.text = name_txt
	nl.add_theme_font_size_override("font_size", 15)
	nl.add_theme_color_override("font_color", accent)
	tvb.add_child(nl)
	var dl := Label.new()
	dl.text = desc_txt
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_size_override("font_size", 12)
	dl.add_theme_color_override("font_color", Color("#C4BCB2"))
	tvb.add_child(dl)
	hb.add_child(tvb)

	var b := Button.new()
	b.text = btn_txt
	b.custom_minimum_size = Vector2(205, 36)
	b.disabled = not btn_enabled
	b.pressed.connect(on_click)
	hb.add_child(b)

	content_vb.add_child(pc)

func _rebuild() -> void:
	for c in content_vb.get_children():
		c.queue_free()

	stats_lbl.text = "Monety: %d  |  HP: %d/%d  |  DMG (baz.): %d  |  Poise: %d  |  Redukcja Obrażeń: %d%%  |  Następny Boss: Tier %d" % [
		PmcState.orbs,
		int(ceil(PmcState.hp)), int(PmcState.max_hp),
		int(round(PmcState.get_base_sword_dmg())),
		int(round(PmcState.max_player_poise)),
		int(round(PmcState.get_damage_reduction() * 100.0)),
		PmcState.boss_tier,
	]

	if current_tab == 0:
		title_lbl.text = "HANDLARZ EQ — SZTYLETY, ZBROJE I TALIZMANY"
		_add_section("BRONIE (Jedyna broń: Sztylety Otchłani)", Color("#FFE074"))
		for wid in PmcData.WEAPON_ORDER:
			var w: Dictionary = PmcData.WEAPONS[wid]
			_add_row(String(w["name"]), String(w["desc"]), "ZAŁOŻONO ✓", false, func(): pass, Color("#FFE074"))

		_add_section("ZBROJE I PŁASZCZE", Color("#8FD4FF"))
		for aid in PmcData.ARMOR_ORDER:
			var a: Dictionary = PmcData.ARMORS[aid]
			var owned: bool = (aid in PmcState.owned_armors)
			var eq: bool = (PmcState.equipped_armor == aid)
			var cost: int = int(a.get("cost", 0))
			var btxt: String = "ZAŁOŻONO ✓" if eq else ("ZAŁÓŻ" if owned else "KUP — %d Monet" % cost)
			var ben: bool = (not eq) and (owned or PmcState.orbs >= cost)
			var ak: String = aid
			_add_row(String(a["name"]), String(a["desc"]), btxt, ben, func(): PmcState.buy_or_equip_armor(ak), Color("#8FD4FF") if eq else Color("#F5EFE2"))

		_add_section("RELIKWIE / TALIZMANY", Color("#D29BFF"))
		for cid in PmcData.CHARM_ORDER:
			var ch: Dictionary = PmcData.CHARMS[cid]
			var owned: bool = (cid in PmcState.owned_charms)
			var eq: bool = (PmcState.equipped_charm == cid)
			var cost: int = int(ch.get("cost", 0))
			var btxt: String = "ZAŁOŻONO ✓" if eq else ("ZAŁÓŻ" if owned else "KUP — %d Monet" % cost)
			var ben: bool = (not eq) and (owned or PmcState.orbs >= cost)
			var ck: String = cid
			_add_row(String(ch["name"]), String(ch["desc"]), btxt, ben, func(): PmcState.buy_or_equip_charm(ck), Color("#D29BFF") if eq else Color("#F5EFE2"))

	elif current_tab == 1:
		title_lbl.text = "KOWAL ULEPSZEŃ — KUŹNIA MOCY"
		_add_section("ULEPSZENIA OBECNEGO EKWIPIUNKU (Lv. 1–6)", Color("#FF9A46"))
		var rows := [
			["dual", "Sztylety Otchłani Lv.%d" % PmcState.dual_lv, "+24% obrażeń Sztyletów za poziom.", PmcState.dual_lv, true],
			["armor", "Hartowanie Pancerza Lv.%d" % PmcState.armor_lv, "+20 Max HP, +6 Poise oraz +3% Redukcji Obrażeń za poziom.", PmcState.armor_lv, true],
			["hp", "Witalność Łowcy Lv.%d" % PmcState.hp_lv, "+35 Max HP oraz +10 Max Staminy za poziom.", PmcState.hp_lv, true],
			["dt", "Rdzeń Kupsztal Trigger Lv.%d" % PmcState.dt_lv, "+15 Max Triggera i wolniejsze zużycie.", PmcState.dt_lv, true],
			["skill", "Mistrzostwo Skilli Lv.%d" % PmcState.skill_lv, "+25% obrażeń wszystkich skilli za poziom.", PmcState.skill_lv, true],
		]
		for r in rows:
			var kind: String = String(r[0])
			var lv: int = int(r[3])
			var unlocked: bool = bool(r[4])
			var cost: int = PmcState.get_upgrade_cost(lv)
			var btxt: String = "ZABLOKOWANA BROŃ" if not unlocked else ("MAKS. POZIOM" if lv >= 6 else "ULEPSZ — %d Monet" % cost)
			var ben: bool = unlocked and lv < 6 and PmcState.orbs >= cost
			_add_row(String(r[1]), String(r[2]), btxt, ben, func(): PmcState.upgrade_eq(kind), Color("#FFB45E") if unlocked else Color("#8A8078"))

		_add_section("USŁUGI KOWALA", Color("#74E88A"))
		var can_heal: bool = (PmcState.orbs >= 35 and PmcState.hp < PmcState.max_hp)
		_add_row("Kąpiel w Świętym Szambie", "Natychmiast odnawia 100% HP bohatera.", "ULECZ — 35 Monet" if PmcState.hp < PmcState.max_hp else "PEŁNE HP ✓", can_heal, func(): PmcState.upgrade_eq("heal"), Color("#74E88A"))

	else:
		title_lbl.text = "MISTRZ SKILLI — 5 EPICKICH TECHNIK (DMC5)"
		_add_section("ODBLOKUJ 5 SKILLI (Startowo masz już: LPM Combo 5x, PPM 3 Pazury [CD 2,5s] i [E] Diabeł!)", Color("#C496FF"))
		var tier_names := ["TIER I", "TIER II", "TIER III", "TIER IV", "TIER V — ULTIMATE"]
		for i in range(PmcData.SHOP_SKILL_ORDER.size()):
			var sid: String = PmcData.SHOP_SKILL_ORDER[i]
			var sk: Dictionary = PmcData.SKILLS[sid]
			var owned: bool = PmcState.is_skill_unlocked(sid)
			var cost: int = int(sk.get("cost", 100))
			var btxt: String = "ODBLOKOWANY ✓" if owned else "KUP — %d Monet" % cost
			var ben: bool = (not owned) and (PmcState.orbs >= cost)
			var sk_k: String = sid
			var t_tag: String = tier_names[mini(i, tier_names.size() - 1)]
			_add_row("[%s] %s  •  %s" % [String(sk["key"]), String(sk["name"]), t_tag], "%s (CD: %.1fs | Moc: x%.2f)" % [String(sk["desc"]), float(sk["cd"]), float(sk["mult"])], btxt, ben, func(): PmcState.buy_skill(sk_k), Color("#FFE082") if (i == 4 and not owned) else (Color("#7CE8FF") if owned else Color("#F5EFE2")))

class_name SanctuaryHubBuilder
extends Node3D

# Dark Souls 3-inspired Gothic Sanctuary Chapel Lobby with sculpted .glb architecture & rich NPCs!

var mats: Dictionary = {}
var map_bounds: Rect2 = Rect2(-14.5, -14.5, 29.0, 29.0)
var _portal_ring: MeshInstance3D
var _portal_disc: MeshInstance3D
var _floating_orb: MeshInstance3D
var _orb_ring: MeshInstance3D
var _npcs: Array[Node3D] = []
var _flicker_lights: Array[Dictionary] = []
var _t: float = 0.0

func _std_mat(col: Color, rough: float = 0.65, metal: float = 0.0, em: Color = Color.BLACK, em_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = metal
	if em_e > 0.0:
		m.emission_enabled = true; m.emission = em; m.emission_energy_multiplier = em_e
	return m

func build_hub(shared_mats: Dictionary) -> void:
	mats = shared_mats
	name = "SanctuaryHub"

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, 28, 0)
	key.light_color = Color("#E8C89E"); key.light_energy = 1.15; key.shadow_enabled = true
	add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-28, -145, 0)
	rim.light_color = Color("#7C94B8"); rim.light_energy = 0.55; rim.shadow_enabled = false
	add_child(rim)

	# 2K Wet Cobble Sanctuary Floor + Collision
	var floor_body := StaticBody3D.new()
	var fcol := CollisionShape3D.new(); var fbox := BoxShape3D.new(); fbox.size = Vector3(34, 1, 34)
	fcol.shape = fbox; fcol.position = Vector3(0, -0.5, 0); floor_body.add_child(fcol)
	add_child(floor_body)

	var fmesh := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(34, 34)
	fmesh.mesh = pm
	fmesh.material_override = mats["wet_cobble"] if mats.has("wet_cobble") else _std_mat(Color("#2D2524"), 0.55, 0.1)
	add_child(fmesh)

	if mats.has("cathedral_mosaic"):
		var mos := MeshInstance3D.new(); var mq := QuadMesh.new(); mq.size = Vector2(12.0, 12.0)
		mos.mesh = mq; mos.rotation_degrees = Vector3(-90, 0, 0); mos.position = Vector3(0, 0.015, -2.8)
		mos.material_override = mats["cathedral_mosaic"]; add_child(mos)

	var wall_mat: Material = mats["gothic_stone"] if mats.has("gothic_stone") else _std_mat(Color("#362D2E"), 0.85, 0.08)
	var trim_mat: Material = mats["bronze_ornate"] if mats.has("bronze_ornate") else _std_mat(Color("#54402A"), 0.42, 0.72)

	# Enclosing Stone Walls
	for wd in [
		[Vector3(0, 4.5, -16.2), Vector3(34, 9, 1.4)],
		[Vector3(0, 4.5, 16.2), Vector3(34, 9, 1.4)],
		[Vector3(-16.2, 4.5, 0), Vector3(1.4, 9, 34)],
		[Vector3(16.2, 4.5, 0), Vector3(1.4, 9, 34)],
	]:
		var wb := StaticBody3D.new(); wb.position = wd[0]
		var wcs := CollisionShape3D.new(); var wbx := BoxShape3D.new(); wbx.size = wd[1]
		wcs.shape = wbx; wb.add_child(wcs)
		var wm := MeshInstance3D.new(); var wbm := BoxMesh.new(); wbm.size = wd[1]
		wm.mesh = wbm; wm.material_override = wall_mat; wb.add_child(wm); add_child(wb)

	# Real .glb Gothic Pillars, Arches, Candelabras & Banners!
	for pp in [Vector3(-11.5, 0, -11.5), Vector3(11.5, 0, -11.5), Vector3(-11.5, 0, 0), Vector3(11.5, 0, 0), Vector3(-11.5, 0, 9.5), Vector3(11.5, 0, 9.5)]:
		var pmi := MeshInstance3D.new(); pmi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_pillar.glb")
		pmi.material_override = wall_mat; pmi.position = pp; add_child(pmi)
	for bp in [Vector3(-15.0, 8.6, -5.0), Vector3(-15.0, 8.6, 5.0), Vector3(15.0, 8.6, -5.0), Vector3(15.0, 8.6, 5.0)]:
		var ban := MeshInstance3D.new(); ban.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/cathedral_banner.glb")
		ban.material_override = mats["banner_cloth"]; ban.position = bp; ban.rotation_degrees = Vector3(0, 90.0 if bp.x < 0 else -90.0, 0); add_child(ban)
	for cp in [Vector3(-5.2, 0, 4.5), Vector3(5.2, 0, 4.5), Vector3(-9.5, 0, -9.8), Vector3(9.5, 0, -9.8)]:
		_add_candelabra(cp)

	# Stained-glass Rose Window high behind the Battle Portal!
	if mats.has("stained_glass"):
		var rose := MeshInstance3D.new(); var rq := QuadMesh.new(); rq.size = Vector2(6.8, 6.8)
		rose.mesh = rq; rose.material_override = mats["stained_glass"]; rose.position = Vector3(0, 9.6, -15.3)
		add_child(rose)

	# Dark Burgundy Velvet Runner + Bronze Trim
	var rug := MeshInstance3D.new(); var rbm := BoxMesh.new(); rbm.size = Vector3(2.8, 0.03, 21.0)
	rug.mesh = rbm; rug.position = Vector3(0, 0.015, -1.8); rug.material_override = _std_mat(Color("#360E14"), 0.94, 0.0); add_child(rug)
	for bx in [-1.46, 1.46]:
		var st := MeshInstance3D.new(); var sbm := BoxMesh.new(); sbm.size = Vector3(0.11, 0.035, 21.0)
		st.mesh = sbm; st.position = Vector3(bx, 0.018, -1.8); st.material_override = trim_mat; add_child(st)

	# Central Sanctuary Bonfire Shrine!
	_build_bonfire_shrine(Vector3(0, 0, -1.6), wall_mat, trim_mat)

	# Banner Title overhead (cleanly above stained-glass rose window)
	var title_l := Label3D.new()
	title_l.text = "SANKTUARIUM POPIOŁÓW"
	title_l.position = Vector3(0, 13.7, -14.8); title_l.font_size = 56
	title_l.modulate = Color("#E8C884"); title_l.outline_size = 12
	add_child(title_l)

	# === BATTLE PORTAL (Return to DS3 Linear Map!) ===
	_build_portal(Vector3(0, 0, -13.2), wall_mat, trim_mat)

	# === 3 RICHLY SCULPTED .GLB DARK-FANTASY NPCs ===
	_build_npc_eq(Vector3(-7.6, 0, -4.4), trim_mat)
	_build_npc_forge(Vector3(-4.6, 0, -9.2), trim_mat)
	_build_npc_skills(Vector3(7.6, 0, -4.4), trim_mat)

	# Balancing Gothic Brazier Monument on right side of Portal
	_build_brazier_altar(Vector3(4.6, 0, -9.2), wall_mat, trim_mat)

	for rp in [Vector3(-13.2, 0, -12.5), Vector3(13.2, 0, -12.5)]:
		var rub := MeshInstance3D.new(); rub.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/stone_rubble.glb")
		rub.material_override = wall_mat; rub.position = rp; rub.scale = Vector3(1.2, 1.2, 1.2); add_child(rub)

func _build_bonfire_shrine(pos: Vector3, stone_m: Material, trim_m: Material) -> void:
	var bf := Node3D.new(); bf.position = pos; add_child(bf)
	var ash := MeshInstance3D.new(); var ac := CylinderMesh.new(); ac.top_radius = 0.85; ac.bottom_radius = 1.25; ac.height = 0.28
	ash.mesh = ac; ash.position = Vector3(0, 0.14, 0); ash.material_override = stone_m; bf.add_child(ash)
	# Coiled sword plunged into bonfire!
	var sw := MeshInstance3D.new(); sw.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/poop_sword_ornate.glb")
	sw.material_override = trim_m; sw.position = Vector3(0, 1.35, 0); sw.rotation_degrees = Vector3(172, 24, 10); sw.scale = Vector3(0.85, 0.85, 0.85)
	bf.add_child(sw)
	var fq := QuadMesh.new(); fq.size = Vector2(0.82, 1.28)
	for ry in [0.0, 60.0, 120.0]:
		var fl := MeshInstance3D.new(); fl.mesh = fq; fl.material_override = mats["fire_brazier"]
		fl.position = Vector3(0, 0.78, 0); fl.rotation_degrees = Vector3(0, ry, 0); bf.add_child(fl)
	var lt := OmniLight3D.new(); lt.position = Vector3(0, 1.6, 0)
	lt.light_color = Color("#FF9436"); lt.light_energy = 3.8; lt.omni_range = 14.0
	bf.add_child(lt); _flicker_lights.append({"light": lt, "base": 3.8, "phase": 0.4})

func _add_candelabra(pos: Vector3) -> void:
	var n := Node3D.new(); n.position = pos; add_child(n)
	var mi := MeshInstance3D.new(); mi.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/iron_candelabra.glb")
	mi.material_override = mats["wrought_iron"]; n.add_child(mi)
	var fq := QuadMesh.new(); fq.size = Vector2(0.28, 0.44)
	for cx in [-0.36, 0.0, 0.36]:
		var fl := MeshInstance3D.new(); fl.mesh = fq; fl.material_override = mats["fire_brazier"]
		fl.position = Vector3(cx, (2.48 if cx == 0.0 else 2.28) + 0.20, 0.0); n.add_child(fl)
	var cl := OmniLight3D.new(); cl.position = Vector3(0, 2.5, 0)
	cl.light_color = Color("#F09838"); cl.light_energy = 2.0; cl.omni_range = 9.0
	n.add_child(cl); _flicker_lights.append({"light": cl, "base": 2.0, "phase": randf() * TAU})

func _build_portal(pos: Vector3, stone_m: Material, trim_m: Material) -> void:
	var p := Node3D.new(); p.position = pos
	p.add_to_group("hub_interactables")
	p.set_meta("interact_id", "arena_portal")
	p.set_meta("interact_label", "Portal Wyprawy — Droga Popielnej Katedry [E]")

	var arch := MeshInstance3D.new(); arch.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/gothic_arch.glb")
	arch.material_override = stone_m; arch.scale = Vector3(1.15, 1.05, 1.15); p.add_child(arch)

	_portal_disc = MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 1.85; pm.bottom_radius = 1.85; pm.height = 0.06; pm.radial_segments = 32
	_portal_disc.mesh = pm; _portal_disc.rotation_degrees = Vector3(90, 0, 0); _portal_disc.position = Vector3(0, 2.6, 0)
	var pmat := _std_mat(Color(0.06, 0.26, 0.36, 0.78), 0.14, 0.35, Color("#24A2C4"), 1.4)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_portal_disc.material_override = pmat; p.add_child(_portal_disc)

	_portal_ring = MeshInstance3D.new()
	var trm := TorusMesh.new(); trm.inner_radius = 1.88; trm.outer_radius = 2.16; trm.rings = 28
	_portal_ring.mesh = trm; _portal_ring.rotation_degrees = Vector3(90, 0, 0); _portal_ring.position = Vector3(0, 2.6, 0.05)
	_portal_ring.material_override = trim_m; p.add_child(_portal_ring)

	var pl := OmniLight3D.new(); pl.position = Vector3(0, 2.6, 1.8)
	pl.light_color = Color("#34A6C4"); pl.light_energy = 2.8; pl.omni_range = 12.0; p.add_child(pl)

	var lbl := Label3D.new(); lbl.text = "PORTAL WYPRAWY\n[E] Droga Popielnej Katedry"
	lbl.position = Vector3(0, 5.45, 0.25); lbl.font_size = 38; lbl.modulate = Color("#7EC8E0"); lbl.outline_size = 10
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; p.add_child(lbl)
	add_child(p)

func _build_sculpted_npc(pos: Vector3, id: String, label_txt: String, title_txt: String, glow_col: Color, armor_mat: Material, trim_m: Material) -> Node3D:
	var n := Node3D.new(); n.position = pos
	n.add_to_group("hub_interactables")
	n.set_meta("interact_id", id); n.set_meta("interact_label", label_txt)

	var ped := MeshInstance3D.new(); var pc := CylinderMesh.new(); pc.top_radius = 1.3; pc.bottom_radius = 1.5; pc.height = 0.28; pc.radial_segments = 16
	ped.mesh = pc; ped.position = Vector3(0, 0.14, 0); ped.material_override = trim_m; n.add_child(ped)
	var ring := MeshInstance3D.new(); var rt := TorusMesh.new(); rt.inner_radius = 1.48; rt.outer_radius = 1.60; rt.rings = 24
	ring.mesh = rt; ring.position = Vector3(0, 0.04, 0); ring.material_override = _std_mat(glow_col, 0.25, 0.5, glow_col, 1.6); n.add_child(ring)

	# Full sculpted .glb dark-fantasy humanoid silhouette (torso armor, pauldrons, flowing coat, boots, head)
	var fig := Node3D.new(); fig.position = Vector3(0, 0.28, 0)
	var torso := MeshInstance3D.new(); torso.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/hero_torso_armor.glb")
	torso.material_override = armor_mat; torso.position = Vector3(0, 1.05, 0); fig.add_child(torso)
	var coat := MeshInstance3D.new(); coat.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/hero_coat_back.glb")
	coat.material_override = armor_mat; coat.position = Vector3(0, 0.98, 0.12); coat.rotation_degrees = Vector3(0, 180, 0); fig.add_child(coat)
	for sx in [-0.28, 0.28]:
		var pa := MeshInstance3D.new(); pa.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/hero_pauldron.glb")
		pa.material_override = trim_m; pa.position = Vector3(sx, 1.46, 0); pa.rotation_degrees = Vector3(0, 0, -signf(sx) * 14.0); fig.add_child(pa)
		var leg := MeshInstance3D.new(); leg.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/hero_boot.glb")
		leg.material_override = mats["dark_armor"]; leg.position = Vector3(sx * 0.42, 0.48, 0); fig.add_child(leg)
	var head := MeshInstance3D.new(); head.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/hero_head_face.glb")
	head.material_override = mats["hero_skin"]; head.position = Vector3(0, 1.56, 0); fig.add_child(head)
	var helm := MeshInstance3D.new(); helm.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/boss_crown.glb")
	helm.material_override = trim_m; helm.position = Vector3(0, 1.82, 0); helm.scale = Vector3(0.45, 0.45, 0.45); fig.add_child(helm)
	for ex in [-0.04, 0.04]:
		var eye := MeshInstance3D.new(); var es := SphereMesh.new(); es.radius = 0.018; es.height = 0.036
		eye.mesh = es; eye.position = Vector3(ex, 1.71, 0.12); eye.material_override = _std_mat(glow_col, 0.1, 0.0, glow_col, 3.2); fig.add_child(eye)

	n.add_child(fig); _npcs.append(fig)

	var lt := OmniLight3D.new(); lt.position = Vector3(0, 2.9, 1.3)
	lt.light_color = glow_col.lightened(0.25); lt.light_energy = 2.4; lt.omni_range = 7.5; n.add_child(lt)
	var lbl := Label3D.new(); lbl.text = title_txt; lbl.position = Vector3(0, 2.95, 0); lbl.font_size = 38
	lbl.modulate = glow_col.lightened(0.30); lbl.outline_size = 10; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.add_child(lbl)
	add_child(n)
	return n

func _build_npc_eq(pos: Vector3, trim_m: Material) -> void:
	var n := _build_sculpted_npc(pos, "npc_eq", "Kupiec Relikwii — Kup Bronie i Zbroje [E]", "KUPIEC RELIKWII\n[E] Bronie / Zbroje / Talizmany", Color("#D4A048"), mats["coat_leather"], trim_m)
	n.rotation_degrees = Vector3(0, 34, 0)
	var chest := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(1.15, 0.72, 0.74)
	chest.mesh = cb; chest.position = Vector3(1.4, 0.36, 0.3); chest.material_override = _std_mat(Color("#3A2212"), 0.65, 0.22); n.add_child(chest)
	var sw := MeshInstance3D.new(); sw.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/poop_sword_ornate.glb")
	sw.material_override = mats["poop_blade"]; sw.position = Vector3(-1.15, 1.15, 0.15); sw.rotation_degrees = Vector3(0, 0, -18); sw.scale = Vector3(0.75, 0.75, 0.75); n.add_child(sw)

func _build_npc_forge(pos: Vector3, trim_m: Material) -> void:
	var n := _build_sculpted_npc(pos, "npc_forge", "Kowal Popiołów — Ulepsz Obecne EQ [E]", "KOWAL POPIOŁÓW\n[E] Ulepsz Bronie / Zbroję", Color("#D86628"), mats["dark_armor"], trim_m)
	n.rotation_degrees = Vector3(0, 18, 0)
	var anvil := MeshInstance3D.new(); var ab := BoxMesh.new(); ab.size = Vector3(1.15, 0.58, 0.56)
	anvil.mesh = ab; anvil.position = Vector3(1.35, 0.29, 0.45); anvil.material_override = _std_mat(Color("#24242C"), 0.42, 0.88); n.add_child(anvil)
	var hot := MeshInstance3D.new(); var hb := BoxMesh.new(); hb.size = Vector3(0.48, 0.08, 0.14)
	hot.mesh = hb; hot.position = Vector3(1.35, 0.62, 0.45); hot.material_override = _std_mat(Color("#E87424"), 0.3, 0.2, Color("#D84A14"), 2.4); n.add_child(hot)
	var ham := MeshInstance3D.new(); ham.mesh = SculptedMeshes.get_glb_mesh("res://assets/models/sewer_breaker.glb")
	ham.material_override = mats["hammer_blade"]; ham.position = Vector3(-0.65, 1.15, 0.3); ham.rotation_degrees = Vector3(-16, 0, 14); ham.scale = Vector3(0.75, 0.75, 0.75); n.add_child(ham)

func _build_npc_skills(pos: Vector3, trim_m: Material) -> void:
	var n := _build_sculpted_npc(pos, "npc_skills", "Arcymag Otchłani — Kup 5 Epickich Skilli [E]", "ARCYMAG OTCHŁANI\n[E] Kup 5 Epickich Skilli", Color("#8C58CC"), mats["porcelain_dark"], trim_m)
	n.rotation_degrees = Vector3(0, -34, 0)
	_floating_orb = MeshInstance3D.new(); var om := SphereMesh.new(); om.radius = 0.26; om.height = 0.52
	_floating_orb.mesh = om; _floating_orb.position = Vector3(-1.2, 1.65, 0.55)
	_floating_orb.material_override = _std_mat(Color("#7C48B8"), 0.16, 0.3, Color("#6E3CB0"), 2.4); n.add_child(_floating_orb)
	_orb_ring = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.38; tm.outer_radius = 0.43; tm.rings = 20
	_orb_ring.mesh = tm; _orb_ring.position = Vector3(-1.2, 1.65, 0.55); _orb_ring.rotation_degrees = Vector3(32, 0, 18)
	_orb_ring.material_override = trim_m; n.add_child(_orb_ring)

func _build_brazier_altar(pos: Vector3, stone_m: Material, trim_m: Material) -> void:
	var a := Node3D.new(); a.position = pos
	var ped := MeshInstance3D.new(); var pc := CylinderMesh.new(); pc.top_radius = 1.15; pc.bottom_radius = 1.40; pc.height = 0.55; pc.radial_segments = 16
	ped.mesh = pc; ped.position = Vector3(0, 0.275, 0); ped.material_override = stone_m; a.add_child(ped)
	var col := MeshInstance3D.new(); var cc := CylinderMesh.new(); cc.top_radius = 0.48; cc.bottom_radius = 0.64; cc.height = 1.1; cc.radial_segments = 12
	col.mesh = cc; col.position = Vector3(0, 1.05, 0); col.material_override = trim_m; a.add_child(col)
	var bowl := MeshInstance3D.new(); var bc := CylinderMesh.new(); bc.top_radius = 0.92; bc.bottom_radius = 0.46; bc.height = 0.46; bc.radial_segments = 16
	bowl.mesh = bc; bowl.position = Vector3(0, 1.72, 0); bowl.material_override = trim_m; a.add_child(bowl)
	var fq := QuadMesh.new(); fq.size = Vector2(1.15, 1.65)
	for ry in [0.0, 60.0, 120.0]:
		var fl := MeshInstance3D.new(); fl.mesh = fq; fl.material_override = mats["fire_brazier"]
		fl.position = Vector3(0, 2.42, 0); fl.rotation_degrees = Vector3(0, ry, 0); a.add_child(fl)
	var lt := OmniLight3D.new(); lt.position = Vector3(0, 2.8, 0.2)
	lt.light_color = Color("#F08A32"); lt.light_energy = 3.2; lt.omni_range = 11.5
	a.add_child(lt); _flicker_lights.append({"light": lt, "base": 3.2, "phase": randf() * TAU}); add_child(a)

func _process(delta: float) -> void:
	if not visible: return
	_t += delta
	if _portal_ring != null: _portal_ring.rotation.z = _t * 1.15
	if _portal_disc != null:
		var s: float = 0.96 + sin(_t * 2.8) * 0.04
		_portal_disc.scale = Vector3(s, 1.0, s)
	if _floating_orb != null:
		_floating_orb.position.y = 1.65 + sin(_t * 2.6) * 0.16
		_floating_orb.rotate_y(delta * 2.0)
	if _orb_ring != null:
		_orb_ring.position.y = 1.65 + sin(_t * 2.6) * 0.16
		_orb_ring.rotate_y(delta * -1.8)
	for i in range(_npcs.size()):
		_npcs[i].position.y = 0.28 + sin(_t * 2.0 + float(i) * 1.7) * 0.03
	for rec in _flicker_lights:
		var lt: OmniLight3D = rec["light"]
		lt.light_energy = float(rec["base"]) + sin(_t * 7.5 + float(rec["phase"])) * 0.35 + cos(_t * 13.0 + float(rec["phase"])) * 0.18

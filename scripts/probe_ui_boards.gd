## Concept-board builder — renders the 4 UI concept directions as REAL
## Godot Control layouts at 1600x900 and screenshots each, so every board
## is by construction buildable with our nodes/shaders.
## TEMP harness for the UI concept round (agents/asset-agent/concepts/ui).
extends SceneTree

const W := 1600
const H := 900
const UIS := preload("res://scripts/ui_style.gd")

var _frame := preload("res://agents/asset-agent/concepts/ui/shaders/ui_concept_frame.gdshader")
var _astro := preload("res://agents/asset-agent/concepts/ui/shaders/ui_concept_astrolabe.gdshader")
var _orbit := preload("res://agents/asset-agent/concepts/ui/shaders/ui_concept_orbit.gdshader")
var _titlebg := preload("res://shaders/title_bg.gdshader")
var _gauge := preload("res://shaders/hud_gauge.gdshader")
var _vignette := preload("res://shaders/rylm_vignette.gdshader")
var _dagger := preload("res://shaders/icon_dagger.gdshader")
var _talisman := preload("res://shaders/icon_talisman.gdshader")

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	_board_a()
	await _shot("conceptA_astrolabe_court")
	_free()
	_board_b()
	await _shot("conceptB_etched_stone")
	_free()
	_board_c()
	await _shot("conceptC_celestial_cards")
	_free()
	_board_d()
	await _shot("conceptD_hud")
	_free()
	print("BOARDS done")
	quit()

func _free() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	await process_frame

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("/data/godot-project/agents/asset-agent/concepts/ui/" + name + ".png")
	print("SHOT ", name)

# --- helpers -----------------------------------------------------------------

func _layer() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 10
	root.add_child(l)
	return l

func _full(parent: Control) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.04, 0.035, 0.03)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(r)
	return r

func _bg_shader(parent: Control, shader: Shader, dim := 1.0) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = shader
	r.material = m
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate = Color(dim, dim, dim, 1.0)
	parent.add_child(r)
	return r

func _shader_rect(parent: Control, shader: Shader, x: float, y: float,
		w: float, h: float) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = shader
	r.material = m
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

func _label(parent: Control, text: String, x: float, y: float, size: int,
		col: Color, w := 0.0, centered := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(x, y)
	if w > 0.0:
		l.size = Vector2(w, size * 2)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func _spaced(text: String) -> String:
	var s := ""
	for ch in text:
		s += ch + "\u2009"
	return s.strip_edges()

func _caption(parent: Control, text: String) -> void:
	_label(parent, text, 24, 20, 17, Color(0.55, 0.52, 0.45), 700)
	_label(parent, "CONCEPT  —  buildable mockup rendered live in Godot 4.8 (1600x900)",
		24, 46, 13, Color(0.4, 0.38, 0.32), 700)

func _menu_line(parent: Control, text: String, x: float, y: float,
		size := 20, selected := false) -> Label:
	var t := ("» " + text) if selected else text
	var l := _label(parent, t, x, y, size,
		UIS.GOLD_BRIGHT if selected else UIS.GOLD)
	if selected:
		var streak := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/ui_streak.gdshader")
		streak.material = m
		streak.position = Vector2(x, y + size * 1.55)
		streak.size = Vector2(300, 4)
		parent.add_child(streak)
	return l

# --- BOARD A — ASTROLABE COURT (ornate full-frame) ---------------------------

func _board_a() -> void:
	var l := _layer()
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(holder)
	_bg_shader(holder, _titlebg)
	# Astrolabe emblem behind the logotype.
	_shader_rect(holder, _astro, W * 0.5 - 240.0, 40.0, 480.0, 480.0)
	var logo := _label(holder, "R Y L M", 0, 150, 96, UIS.GOLD_BRIGHT, W, true)
	logo.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02))
	logo.add_theme_constant_override("outline_size", 6)
	_label(holder, _spaced("ECHOES OF THE PLANES"), 0, 268, 21, UIS.GOLD, W, true)
	# Central ornate menu panel with the heavy frame shader.
	var px := 620.0
	var pw := 360.0
	var py := 380.0
	var ph := 330.0
	var panel := Panel.new()
	panel.position = Vector2(px, py)
	panel.size = Vector2(pw, ph)
	var sb := UIS.panel_style()
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 0
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	panel.add_theme_stylebox_override("panel", sb)
	holder.add_child(panel)
	_shader_rect(panel, _frame, 0, 0, pw, ph)
	var menu := ["CONTINUE", "NEW GAME", "OPTIONS", "EXIT GAME"]
	for i in menu.size():
		_menu_line(panel, menu[i], 60.0, 60.0 + i * 62.0, 22, i == 0)
	_label(holder, _spaced("ARROWS SELECT        ENTER CONFIRM"), 0, 840, 15, UIS.GREY, W, true)
	_label(holder, "v1.0.4", 20, 856, 14, UIS.GREY)
	_caption(holder, "A — ASTROLABE COURT: full-illustrated frame. Astrolabe emblem, arched ornate gold frame, constellation band. (ui_concept_frame + ui_concept_astrolabe)")

# --- BOARD B — ETCHED STONE (minimal) ----------------------------------------

func _board_b() -> void:
	var l := _layer()
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(holder)
	_bg_shader(holder, _titlebg, 0.45)
	# Giant centered logotype, no emblem — type IS the decoration.
	var logo := _label(holder, "R Y L M", 0, 210, 128, UIS.GOLD, W, true)
	logo.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.02))
	logo.add_theme_constant_override("outline_size", 3)
	_label(holder, _spaced("ECHOES OF THE PLANES"), 0, 355, 18, UIS.GOLD_DIM, W, true)
	# Hairline rule under the title.
	var rule := Panel.new()
	rule.position = Vector2(W * 0.5 - 260.0, 400.0)
	rule.size = Vector2(520.0, 1.0)
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = UIS.GOLD_DIM
	rule.add_theme_stylebox_override("panel", rsb)
	holder.add_child(rule)
	# Bare menu: no box, hairline-bordered slot only on the selected row.
	var menu := ["CONTINUE", "NEW GAME", "OPTIONS", "EXIT GAME"]
	for i in menu.size():
		var selected := i == 0
		var y := 480.0 + i * 70.0
		if selected:
			var sel := Panel.new()
			sel.position = Vector2(W * 0.5 - 300.0, y - 14.0)
			sel.size = Vector2(600.0, 52.0)
			var ssb := StyleBoxFlat.new()
			ssb.bg_color = Color(0.06, 0.05, 0.04, 0.55)
			ssb.border_color = UIS.GOLD_DIM
			ssb.set_border_width_all(1)
			ssb.set_corner_radius_all(2)
			sel.add_theme_stylebox_override("panel", ssb)
			holder.add_child(sel)
		_menu_line(holder, menu[i], W * 0.5 - 270.0, y, 24, selected)
	_label(holder, _spaced("ARROWS SELECT        ENTER CONFIRM"), 0, 840, 15, UIS.GREY, W, true)
	_caption(holder, "B — ETCHED STONE: minimal. Dim world behind, giant logotype, bare menu rows, gold hairlines only. (ui_streak + StyleBoxFlat)")

# --- BOARD C — CELESTIAL CARDS (character creator) ---------------------------

func _board_c() -> void:
	var l := _layer()
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(holder)
	_bg_shader(holder, _titlebg, 0.35)
	_label(holder, _spaced("FORGE YOUR TRAVELER"), 0, 46, 26, UIS.GOLD, W, true)
	# Connector dot row between the three cards.
	for i in 8:
		var d := _label(holder, "\u2726", W * 0.5 - 245.0 + i * 70.0, 130.0, 13, UIS.GOLD_DIM)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Left card — appearance.
	_card(holder, 90.0, 170.0, 430.0, 620.0, _orbit, "APPEARANCE",
		["CHARACTER BASE: TESTING DEV", "", "ARMOR TINT", "", "", "", "CLOTH TINT", "", "", "",
			"RAGS OF THE WASTREL — a lean silhouette,", "hood drawn, eyes pale with the mark."])
	var sw_a := [Color(0.32, 0.28, 0.26), Color(0.45, 0.12, 0.12),
		Color(0.16, 0.22, 0.32), Color(0.22, 0.3, 0.2)]
	var sw_c := [Color(0.5, 0.15, 0.9), Color(0.85, 0.7, 0.3),
		Color(0.2, 0.45, 0.55), Color(0.6, 0.2, 0.25)]
	_swatches(holder, 130.0, 170.0 + 150.0, sw_a)
	_swatches(holder, 130.0, 170.0 + 300.0, sw_c)
	# Center card — preview (large, dark; would hold the 3D SubViewport).
	_card(holder, 580.0, 170.0, 440.0, 620.0, _orbit, "PREVIEW",
		["", "", "", "", "", "", "", "", "", "",
			"3D preview viewport — the model turns", "slowly on stone under starlight."])
	_shader_rect(holder, _astro, 580.0 + 440.0 * 0.5 - 90.0, 240.0, 180.0, 180.0)
	# Right card — stats.
	_card(holder, 1080.0, 170.0, 430.0, 620.0, _orbit, "TRAVELER OF THE PLANES",
		["", "HEALTH            50 / 50", "MANA             20 / 20", "STAMINA          30 / 30",
			"MIGHT                    2", "DEXTERITY                2", "LIFE                     5",
			"DEATH                    5", "MATTER                   5", "SPIRIT                  5",
			"MOTES                    0"])
	# Accept button bottom-center.
	_menu_line(holder, _spaced("ACCEPT — BEGIN"), W * 0.5 - 150.0, 830.0, 22, true)
	_caption(holder, "C — CELESTIAL CARDS: three floating orbit-cards, constellation dots connect them, astrolabe over the preview. (ui_concept_orbit)")

func _card(holder: Control, x: float, y: float, w: float, h: float,
		bg_shader: Shader, title: String, lines: Array) -> void:
	var card := Panel.new()
	card.position = Vector2(x, y)
	card.size = Vector2(w, h)
	var sb := UIS.panel_style()
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 0
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	card.add_theme_stylebox_override("panel", sb)
	holder.add_child(card)
	_shader_rect(card, bg_shader, 0, 0, w, h)
	var ty := 34.0
	_label(card, _spaced(title), x * 0.0 + 0.0, ty, 19, UIS.GOLD, w, true)
	ty += 54.0
	for ln in lines:
		var is_stat := ("  " in String(ln)) and (":" in String(ln) or "/" in String(ln))
		var col := UIS.PALE if is_stat else UIS.GREY
		_label(card, String(ln), 30.0, ty, 15, col)
		ty += 26.0

func _swatches(holder: Control, x: float, y: float, colors: Array) -> void:
	for i in colors.size():
		var s := Panel.new()
		s.position = Vector2(x + i * 66.0, y)
		s.size = Vector2(52.0, 40.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = colors[i]
		sb.border_color = UIS.GOLD_DIM
		sb.set_border_width_all(1)
		s.add_theme_stylebox_override("panel", sb)
		holder.add_child(s)

# --- BOARD D — HUD + HOTBAR --------------------------------------------------

func _board_d() -> void:
	var l := _layer()
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(holder)
	_bg_shader(holder, _titlebg, 0.35)
	# Rylm vignette (Life = green edge glow).
	var vg := _shader_rect(holder, _vignette, 0, 0, W, H)
	(vg.material as ShaderMaterial).set_shader_parameter("edge_color",
		Color(0.25, 0.75, 0.35, 0.5))
	# --- Gauges, bottom-left: the live hud_gauge shader in a mid-combat state.
	var g := _shader_rect(holder, _gauge, 40.0, H - 250.0, 210.0, 210.0)
	var gm := g.material as ShaderMaterial
	gm.set_shader_parameter("health_fill", 0.55)
	gm.set_shader_parameter("bar_count", 4.0)
	gm.set_shader_parameter("glow_count", 1.0)
	gm.set_shader_parameter("fill0", 0.3)
	gm.set_shader_parameter("fill1", 1.0)
	gm.set_shader_parameter("fill2", 0.65)
	gm.set_shader_parameter("fill3", 0.0)
	gm.set_shader_parameter("stam_fill", 0.72)
	gm.set_shader_parameter("stam_color", Color(0.55, 0.8, 0.4))
	_label(holder, "LIFE RYLM", 120.0, H - 30.0, 13, UIS.GREY, 120.0, true)
	# --- Equipment slots beside the gauges (icon shaders, stone boxes).
	_slot(holder, 270.0, H - 190.0, _dagger, "GREATSWORD")
	_slot(holder, 270.0, H - 118.0, _talisman, "TALISMAN")
	# --- Spell slot indicator (diamond + key number).
	var sp := Panel.new()
	sp.position = Vector2(360.0, H - 190.0)
	sp.size = Vector2(64.0, 64.0)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.05, 0.04, 0.04, 0.8)
	ssb.border_color = Color(0.25, 0.5, 0.95, 0.9)
	ssb.set_border_width_all(1)
	sp.add_theme_stylebox_override("panel", ssb)
	holder.add_child(sp)
	_label(holder, "3", 384.0, H - 178.0, 22, Color(0.44, 0.84, 0.88))
	_label(holder, "SPELL", 350.0, H - 118.0, 12, UIS.GREY, 84.0, true)
	# --- Boss bar, top-center.
	var bw := 720.0
	var bx := W * 0.5 - bw * 0.5
	_label(holder, _spaced("THE HUNTSMAN"), bx, 36.0, 20, UIS.GOLD, bw, true)
	var boss := Panel.new()
	boss.position = Vector2(bx, 66.0)
	boss.size = Vector2(bw, 20.0)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.02, 0.02, 0.85)
	bsb.border_color = UIS.GOLD_DIM
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(1)
	boss.add_theme_stylebox_override("panel", bsb)
	holder.add_child(boss)
	var fill := Panel.new()
	fill.position = Vector2(bx + 2.0, 68.0)
	fill.size = Vector2((bw - 4.0) * 0.62, 16.0)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.72, 0.06, 0.06)
	fill.add_theme_stylebox_override("panel", fsb)
	holder.add_child(fill)
	# --- Consumable hotbar, bottom-center.
	var hw := 3.0
	var slot_w := 64.0
	var gap := 14.0
	var hb_x := W * 0.5 - (hw * slot_w + (hw - 1.0) * gap) * 0.5
	for i in hw:
		var sx := hb_x + i * (slot_w + gap)
		var box := Panel.new()
		box.position = Vector2(sx, H - 96.0)
		box.size = Vector2(slot_w, slot_w)
		var sbx := StyleBoxFlat.new()
		sbx.bg_color = Color(0.06, 0.05, 0.04, 0.85)
		sbx.border_color = UIS.GOLD_DIM if i != 0 else UIS.GOLD
		sbx.set_border_width_all(1)
		sbx.set_corner_radius_all(2)
		box.add_theme_stylebox_override("panel", sbx)
		holder.add_child(box)
		if i == 0:
			_shader_rect(holder, _talisman, sx, H - 96.0, slot_w, slot_w)
			var key := _label(holder, "1", sx + 4.0, H - 94.0, 14, UIS.GOLD_BRIGHT)
	_label(holder, _spaced("R — CONSUME"), hb_x - 70.0, H - 74.0, 14, UIS.GREY)
	_label(holder, _spaced("MOON EMBER        SILENT ROOT        —"),
		hb_x, H - 120.0, 12, UIS.GREY)
	_caption(holder, "D — HUD: live hud_gauge rings (mid-combat), stone equipment/spell slots, gold-framed boss bar, consumable hotbar (R), Life-Rylm vignette.")

func _slot(holder: Control, x: float, y: float, icon: Shader, name: String) -> void:
	var box := Panel.new()
	box.position = Vector2(x, y)
	box.size = Vector2(64.0, 64.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.04, 0.8)
	sb.border_color = UIS.GOLD_DIM
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	box.add_theme_stylebox_override("panel", sb)
	holder.add_child(box)
	_shader_rect(holder, icon, x, y, 64.0, 64.0)
	_label(holder, name, x - 16.0, y + 66.0, 11, UIS.GREY, 96.0, true)

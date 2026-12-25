## ROUND-2 concept-board builder — stylized variants on Concept A
## (Astrolabe Court), per Jarlen's "more astral, richer 3D" brief.
## Renders 4 live Godot Control boards at 1600x900 into
## agents/asset-agent/concepts/ui/round2/ — proof of buildability.
## TEMP harness (agents/asset-agent round-2 UI concepts).
extends SceneTree

const W := 1600
const H := 900
const UIS := preload("res://scripts/ui_style.gd")
const OUT := "/data/godot-project/agents/asset-agent/concepts/ui/round2/"

var _frame := preload("res://agents/asset-agent/concepts/ui/shaders/ui_concept_frame.gdshader")
var _astro := preload("res://agents/asset-agent/concepts/ui/shaders/ui_concept_astrolabe.gdshader")
var _orrery := preload("res://agents/asset-agent/concepts/ui/shaders/r2_orrery.gdshader")
var _galaxy := preload("res://agents/asset-agent/concepts/ui/shaders/r2_galaxy.gdshader")
var _court := preload("res://agents/asset-agent/concepts/ui/shaders/r2_courtframe.gdshader")
var _starmap := preload("res://agents/asset-agent/concepts/ui/shaders/r2_starmap.gdshader")
var _titlebg := preload("res://shaders/title_bg.gdshader")

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	_board1()
	await _shot("stylizedA1_gilded_orrery")
	_free()
	_board2()
	await _shot("stylizedA2_galaxy_cage")
	_free()
	_board3()
	await _shot("stylizedA3_court_of_wings")
	_free()
	_board4()
	await _shot("stylizedA4_void_astrolabe")
	_free()
	print("R2 BOARDS done")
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
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)

# --- helpers -----------------------------------------------------------------

func _layer() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 10
	root.add_child(l)
	return l

func _holder(l: CanvasLayer) -> Control:
	var h := Control.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(h)
	return h

func _bg(parent: Control, dim := 1.0) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = _titlebg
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
	_label(parent, text, 24, 20, 17, Color(0.55, 0.52, 0.45), 940)
	_label(parent, "STYLIZED ROUND 2 — buildable mockup rendered live in Godot 4.8 (1600x900)",
		24, 46, 13, Color(0.4, 0.38, 0.32), 940)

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

func _menu_panel(holder: Control, x: float, y: float, w: float, h: float,
		items: Array) -> void:
	var panel := Panel.new()
	panel.position = Vector2(x, y)
	panel.size = Vector2(w, h)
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
	_shader_rect(panel, _frame, 0, 0, w, h)
	for i in items.size():
		_menu_line(panel, items[i], 60.0, 56.0 + i * 60.0, 22, i == 0)

func _logo(holder: Control, y: float, size: int, center := true,
		cx := W * 0.5) -> void:
	var l := _label(holder, "R Y L M", 0, y, size, UIS.GOLD_BRIGHT, W, false)
	l.position = Vector2(cx - 350.0, y)
	l.size = Vector2(700.0, size * 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02))
	l.add_theme_constant_override("outline_size", 6)
	_label(holder, _spaced("ECHOES OF THE PLANES"), cx - 350.0, y + size * 1.24,
		21, UIS.GOLD, 700.0, true)

func _footer(holder: Control) -> void:
	_label(holder, _spaced("ARROWS SELECT        ENTER CONFIRM"), 0, 840, 15, UIS.GREY, W, true)
	_label(holder, "v1.0.4", 20, 856, 14, UIS.GREY)

# --- A1 — GILDED ORRERY (tilted 3D orrery emblem, halos, comet) ---------------

func _board1() -> void:
	var l := _layer()
	var holder := _holder(l)
	_bg(holder, 0.9)
	_shader_rect(holder, _orrery, W * 0.5 - 260.0, 30.0, 520.0, 520.0)
	_logo(holder, 150, 96)
	_menu_panel(holder, 620.0, 400.0, 360.0, 320.0,
		["CONTINUE", "NEW GAME", "OPTIONS", "EXIT GAME"])
	_footer(holder)
	_caption(holder, "A1 — GILDED ORRERY: tilted 3D orrery rings, haloed studs, comet, nebula core. (r2_orrery)")

# --- A2 — GALAXY CAGE (Realm-Tear galaxy inside the astrolabe) ---------------

func _board2() -> void:
	var l := _layer()
	var holder := _holder(l)
	_bg(holder, 0.42)
	_shader_rect(holder, _galaxy, W * 0.5 - 250.0, 20.0, 500.0, 500.0)
	_logo(holder, 150, 96)
	_menu_panel(holder, 620.0, 400.0, 360.0, 320.0,
		["CONTINUE", "NEW GAME", "OPTIONS", "EXIT GAME"])
	_footer(holder)
	_caption(holder, "A2 — GALAXY CAGE: the astrolabe holds a swirling Realm-Tear galaxy; rings glow in front. (r2_galaxy)")

# --- A3 — COURT OF WINGS (full-illustrated gilded frame, menu LEFT) ----------

func _board3() -> void:
	var l := _layer()
	var holder := _holder(l)
	_bg(holder, 0.62)
	# Gilded court frame over the world (wings, scrollwork, emblem).
	var cf := _shader_rect(holder, _court, 0, 0, W, H)
	(cf.material as ShaderMaterial).set_shader_parameter("frame_w", 0.045)
	# Small astrolabe behind the logotype, right-of-center per the reference
	# (menu lives on the LEFT third, like references/rylm1.webp).
	_shader_rect(holder, _astro, 1040.0 - 170.0, 60.0, 340.0, 340.0)
	_logo(holder, 150, 84, false, 1040.0)
	_menu_panel(holder, 200.0, 380.0, 340.0, 320.0,
		["CONTINUE", "NEW GAME", "OPTIONS", "EXIT GAME"])
	_footer(holder)
	_caption(holder, "A3 — COURT OF WINGS: full gilded frame with winged figures + scrollwork, menu left like the reference. (r2_courtframe)")

# --- A4 — VOID ASTROLABE (darkest, star-map menu, giant orrery) --------------

func _board4() -> void:
	var l := _layer()
	var holder := _holder(l)
	var bg := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = _starmap
	bg.material = m
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	# Giant orrery sweeping behind the logotype.
	_shader_rect(holder, _orrery, W * 0.5 - 330.0, 10.0, 660.0, 660.0)
	_logo(holder, 190, 92)
	# Bare star-map menu: gold rows floating on the void, selected row streaks.
	var menu := ["CONTINUE", "NEW GAME", "OPTIONS", "EXIT GAME"]
	for i in menu.size():
		if i == 0:
			var sel := Panel.new()
			sel.position = Vector2(W * 0.5 - 200.0, 462.0)
			sel.size = Vector2(400.0, 46.0)
			var ssb := StyleBoxFlat.new()
			ssb.bg_color = Color(0.05, 0.045, 0.04, 0.55)
			ssb.border_color = UIS.GOLD_DIM
			ssb.set_border_width_all(1)
			ssb.set_corner_radius_all(2)
			sel.add_theme_stylebox_override("panel", ssb)
			holder.add_child(sel)
		_menu_line(holder, menu[i], W * 0.5 - 170.0, 470.0 + i * 66.0, 24, i == 0)
	# Constellation dot row above the menu.
	for i in 5:
		_label(holder, "\u2726", W * 0.5 - 160.0 + i * 80.0, 430.0, 13, UIS.GOLD_DIM)
	_label(holder, _spaced("ARROWS SELECT        ENTER CONFIRM"), 0, 840, 15, UIS.GREY, W, true)
	_caption(holder, "A4 — VOID ASTROLABE: near-black void, constellation star-map, giant orrery, bare gold rows. (r2_starmap + r2_orrery)")

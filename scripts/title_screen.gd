## TitleScreen — the game's front door, styled after the Rylm1
## reference: nebula sky over pine silhouettes, the RYLM logotype, and
## a stone menu panel. Flow: TITLE (Start Game / Options / Exit Game)
## -> fade to black -> CHARACTER CREATOR (appearance left, read-only
## stats right) -> fade -> opening-cutscene placeholder -> fade into
## the game proper (player unfrozen, camera-linked to the sandbox).
class_name TitleScreen
extends CanvasLayer

const UIStyle := preload("res://scripts/ui_style.gd")
const UIFonts := preload("res://scripts/ui_fonts.gd")
const VoidBg := preload("res://shaders/title_void.gdshader")
const Orrery := preload("res://shaders/title_orrery.gdshader")

var game: Node
var state := "title"
var _black: ColorRect
var _cutscene: Label
var _title_root: Control
var _creator_root: Control
var _settings_root: Control
var _preview_model: Node = null
var _armor_pick: int = -1
var _cloth_pick: int = -1
var _armor_colors: Array = [Color(0.32, 0.28, 0.26), Color(0.45, 0.12, 0.12),
	Color(0.16, 0.22, 0.32), Color(0.22, 0.3, 0.2)]
var _cloth_colors: Array = [Color(0.5, 0.15, 0.9), Color(0.85, 0.7, 0.3),
	Color(0.2, 0.45, 0.55), Color(0.6, 0.2, 0.25)]

# Settings state.
var fov := 75.0
var brightness := 1.0
var sfx_vol := 1.0
var music_vol := 1.0


func setup(game_ref: Node) -> void:
	game = game_ref
	# The player stands frozen behind the curtain until the flow ends.
	if game.get("player") != null:
		game.player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 50
	# Project-wide fonts (Cinzel menus / Cormorant body) — install before
	# anything else so every later-created Control inherits the theme.
	UIFonts.install_default_theme()
	# A4 "Void Astrolabe" backdrop: star-map void + constellation.
	var bg := ColorRect.new()
	var bm := ShaderMaterial.new()
	bm.shader = VoidBg
	bg.material = bm
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# The giant gilded orrery sweeping behind the logotype — TIME-driven:
	# its rings rotate at staggered speeds with near/far depth grading, so
	# it reads as a slowly turning 3D astrolabe in flat 2D space.
	var orrery := ColorRect.new()
	var om := ShaderMaterial.new()
	om.shader = Orrery
	orrery.material = om
	orrery.anchor_left = 0.5
	orrery.anchor_right = 0.5
	orrery.anchor_top = 0.5
	orrery.anchor_bottom = 0.5
	orrery.offset_left = -330.0
	orrery.offset_right = 330.0
	orrery.offset_top = -440.0
	orrery.offset_bottom = 220.0
	orrery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(orrery)
	_build_title()
	_build_creator()
	_build_settings()
	# Fade curtain + cutscene text sit above everything.
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_cutscene = Label.new()
	_cutscene.text = "THE HUNT BEGINS"
	UIFonts.apply(_cutscene, UIFonts.CINZEL)
	_cutscene.add_theme_font_size_override("font_size", 56)
	_cutscene.add_theme_color_override("font_color", UIStyle.GOLD)
	_cutscene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutscene.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutscene.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cutscene.modulate.a = 0.0
	add_child(_cutscene)


# --- TITLE -------------------------------------------------------------------
func _build_title() -> void:
	_title_root = Control.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UIStyle.apply_theme(_title_root)
	add_child(_title_root)
	# Logotype: big spaced gold RYLM (Cinzel Decorative per the font picks)
	# centered over the orrery, with the subtitle rule beneath.
	var logo := Label.new()
	logo.text = "R Y L M"
	logo.add_theme_font_size_override("font_size", 110)
	UIFonts.apply(logo, UIFonts.LOGOTYPE)
	logo.add_theme_color_override("font_color", UIStyle.GOLD_BRIGHT)
	logo.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
	logo.add_theme_constant_override("outline_size", 6)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.anchor_left = 0.05
	logo.anchor_right = 0.95
	logo.anchor_top = 0.14
	logo.anchor_bottom = 0.34
	_title_root.add_child(logo)
	var sub := Label.new()
	sub.text = "ECHOES OF THE PLANES"
	sub.add_theme_font_size_override("font_size", 20)
	UIFonts.apply(sub, UIFonts.CINZEL)
	sub.add_theme_color_override("font_color", UIStyle.GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.anchor_left = 0.05
	sub.anchor_right = 0.95
	sub.anchor_top = 0.34
	sub.anchor_bottom = 0.42
	_title_root.add_child(sub)
	# A4 menu: bare gold rows floating on the void (no stone panel), below
	# the orrery. The menu_button's teal streak marks the selected row.
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.anchor_top = 0.5
	v.anchor_bottom = 0.5
	v.offset_left = -220.0
	v.offset_right = 220.0
	v.offset_top = 60.0
	v.offset_bottom = 330.0
	_title_root.add_child(v)
	for entry in ["Start Game", "Options", "Exit Game"]:
		var b := UIStyle.menu_button(entry, 22)
		b.pressed.connect(_on_title_entry.bind(entry))
		v.add_child(b)
	# Footer.
	var ver := Label.new()
	ver.text = "v1.0.4"
	ver.add_theme_font_size_override("font_size", 14)
	ver.add_theme_color_override("font_color", UIStyle.GREY)
	ver.anchor_left = 0.01
	ver.anchor_top = 0.95
	ver.anchor_bottom = 1.0
	ver.anchor_right = 0.1
	_title_root.add_child(ver)
	var hints := Label.new()
	hints.text = "Arrows Select      Enter Confirm"
	hints.add_theme_font_size_override("font_size", 14)
	hints.add_theme_color_override("font_color", UIStyle.GREY)
	hints.anchor_left = 0.35
	hints.anchor_right = 0.65
	hints.anchor_top = 0.95
	hints.anchor_bottom = 1.0
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_root.add_child(hints)


func _on_title_entry(entry: String) -> void:
	match entry:
		"Start Game":
			_fade(1.0, 0.6)
			await get_tree().create_timer(0.7).timeout
			_title_root.visible = false
			_fill_stats()
			_creator_root.visible = true
			_fade(0.0, 0.6)
		"Options":
			_title_root.visible = false
			_settings_root.visible = true
		"Exit Game":
			get_tree().quit()


# --- SETTINGS ----------------------------------------------------------------
func _build_settings() -> void:
	_settings_root = Control.new()
	_settings_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UIStyle.apply_theme(_settings_root)
	_settings_root.visible = false
	add_child(_settings_root)
	# The trimmed A3 gilded border frames every in-game UI surface.
	_settings_root.add_child(UIStyle.gilt_frame())
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	panel.add_child(UIStyle.backdrop())
	panel.anchor_left = 0.25
	panel.anchor_right = 0.75
	panel.anchor_top = 0.12
	panel.anchor_bottom = 0.88
	_settings_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(UIStyle.inset())
	panel.get_child(1).add_child(v)
	v.add_child(UIStyle.header("OPTIONS", 24))
	# Sliders: FOV, Brightness, SFX, Music.
	_add_slider(v, "FIELD OF VIEW", 60.0, 110.0, fov, func(val: float) -> void:
		fov = val
		var cam: Camera3D = null
		for c in get_tree().get_nodes_in_group("camera"):
			cam = c
		if cam == null:
			cam = get_tree().get_first_node_in_group("player").get_node_or_null("CameraRig/CameraOffset/Camera3D") as Camera3D
		if cam != null:
			cam.fov = val)
	_add_slider(v, "BRIGHTNESS", 0.6, 1.6, brightness, func(val: float) -> void:
		brightness = val
		for we in get_tree().get_nodes_in_group("env"):
			var e: Environment = we.environment
			e.adjustment_enabled = true
			e.adjustment_brightness = val)
	_add_slider(v, "SFX VOLUME", 0.0, 1.0, sfx_vol, func(val: float) -> void:
		sfx_vol = val
		_set_bus("SFX", val))
	_add_slider(v, "MUSIC VOLUME", 0.0, 1.0, music_vol, func(val: float) -> void:
		music_vol = val
		_set_bus("Music", val))
	# Controls readout (rebinding arrives with the proper settings pass).
	var controls := Label.new()
	controls.text = "CONTROLS\nW A S D — Move      Shift — Sprint\nCtrl + Arrows — Shift Rylms      E — Interact\nLeft Click — Attack      Right Click — Heavy\nMouse Wheel — Swap Weapon      1-5 — Spells\nTab — Lock On      Esc — Menu"
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", UIStyle.PALE)
	v.add_child(controls)
	var back := UIStyle.menu_button("Back", 18)
	back.pressed.connect(func() -> void:
		_settings_root.visible = false
		if state == "title":
			_title_root.visible = true)
	v.add_child(back)


func _add_slider(parent: VBoxContainer, label_text: String, mn: float, mx: float,
		initial: float, on_change: Callable) -> void:
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UIStyle.GOLD)
	parent.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 0.01
	s.value = initial
	s.custom_minimum_size = Vector2(0, 20)
	s.value_changed.connect(on_change)
	parent.add_child(s)


func _set_bus(bus_name: String, val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(val, 0.0001)))


# --- CHARACTER CREATOR -------------------------------------------------------

## Creator panels get extra content margins vs UIStyle.panel_style(): the
## stat numbers and swatches were brushing the container borders
## (Jarlen playtest, Dec 25) — tuck everything tighter inside the boxes.
func _roomy_panel_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = UIStyle.panel_style().duplicate()
	sb.content_margin_left = 48.0
	sb.content_margin_right = 48.0
	sb.content_margin_top = 32.0
	sb.content_margin_bottom = 32.0
	return sb


func _build_creator() -> void:
	_creator_root = Control.new()
	_creator_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UIStyle.apply_theme(_creator_root)
	_creator_root.visible = false
	add_child(_creator_root)
	# The trimmed A3 gilded border frames the creator too.
	_creator_root.add_child(UIStyle.gilt_frame())
	# LEFT — appearance.
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", _roomy_panel_style())
	left.add_child(UIStyle.backdrop())
	# APPEARANCE hugs the LEFT side with a fixed clearance from the
	# screen-edge gilt frame (~50px band): 90px edge margin. Canvas is
	# always the 1600x900 design (stretch "keep"), so fixed offsets are
	# safe at every resolution.
	left.anchor_left = 0.0
	left.anchor_right = 0.0
	left.anchor_top = 0.10
	left.anchor_bottom = 0.90
	left.offset_left = 90.0
	left.offset_right = 490.0
	_creator_root.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 16)
	left.add_child(UIStyle.inset(26))
	left.get_child(1).add_child(lv)
	lv.add_child(UIStyle.header("APPEARANCE", 26))
	var base_l := Label.new()
	base_l.text = "CHARACTER BASE:  TESTING DEV"
	base_l.add_theme_font_size_override("font_size", 19)
	base_l.add_theme_color_override("font_color", UIStyle.PALE)
	lv.add_child(base_l)
	lv.add_child(_make_pick_row("ARMOR TINT", _armor_colors, func(i: int) -> void:
		_armor_pick = i
		_apply_tints()))
	lv.add_child(_make_pick_row("CLOTH TINT", _cloth_colors, func(i: int) -> void:
		_cloth_pick = i
		_apply_tints()))
	var note := Label.new()
	note.text = "Visual bases will grow more realistic\nas the game proper takes shape."
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", UIStyle.GREY)
	lv.add_child(note)
	var accept := UIStyle.menu_button("Accept — Begin", 22)
	accept.pressed.connect(_on_accept)
	lv.add_child(accept)
	# RIGHT — read-only stats.
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", _roomy_panel_style())
	right.add_child(UIStyle.backdrop())
	# TRAVELER OF THE PLANES pulled AWAY from the right edge — same 90px
	# clearance from the gilt frame band, mirroring the left panel.
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 0.10
	right.anchor_bottom = 0.90
	right.offset_left = -490.0
	right.offset_right = -90.0
	_creator_root.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	right.add_child(UIStyle.inset(26))
	right.get_child(1).add_child(rv)
	rv.name = "Stats"
	rv.add_child(UIStyle.header("TRAVELER OF THE PLANES", 24))
	# Stats fill lazily via _fill_stats() when the creator opens.



func _fill_stats() -> void:
	var rv: VBoxContainer = _creator_root.find_child("Stats", true, false)
	for c in rv.get_children():
		if c.get_class() != "HBoxContainer":
			continue
		rv.remove_child(c)
		c.queue_free()
	var p = game.player
	var rows := [
		["HEALTH", "%d / %d" % [p.health, p.max_health]],
		["MANA", "%d / %d" % [p.mana, p.max_mana]],
		["STAMINA", "%d / %d" % [p.stamina, p.max_stamina]],
		["MIGHT", str(p.stats.get("might", 5))],
		["DEXTERITY", str(p.stats.get("dexterity", 5))],
		["LIFE", str(p.stats.get("life", 5))],
		["DEATH", str(p.stats.get("death", 5))],
		["MATTER", str(p.stats.get("matter", 5))],
		["SPIRIT", str(p.stats.get("spirit", 5))],
		["MOTES", str(p.motes)],
	]
	for row in rows:
		var h := HBoxContainer.new()
		var a := Label.new()
		a.text = row[0] + ":"
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_theme_font_size_override("font_size", 19)
		a.add_theme_color_override("font_color", UIStyle.GOLD)
		var b := Label.new()
		b.text = str(row[1])
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		# Numerical values: bold — Cinzel's 700 weight instance reads as
		# a strong gold-numbered ledger against the Cormorant labels.
		UIFonts.apply(b, UIFonts.CINZEL)
		b.add_theme_font_size_override("font_size", 19)
		b.add_theme_color_override("font_color", UIStyle.PALE)
		h.add_child(a)
		h.add_child(b)
		rv.add_child(h)


func _make_pick_row(label_text: String, colors: Array, on_pick: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", UIStyle.GOLD)
	box.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	box.add_child(h)
	for i in colors.size():
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(52, 40)
		var sb := StyleBoxFlat.new()
		sb.bg_color = colors[i]
		sb.border_color = UIStyle.GOLD_DIM
		sb.set_border_width_all(1)
		sw.add_theme_stylebox_override("normal", sb)
		var sb_on: StyleBoxFlat = sb.duplicate()
		sb_on.border_color = UIStyle.GOLD_BRIGHT
		sb_on.set_border_width_all(3)
		sw.add_theme_stylebox_override("hover", sb_on)
		sw.add_theme_stylebox_override("pressed", sb_on)
		sw.add_theme_stylebox_override("focus", sb_on)
		sw.pressed.connect(on_pick.bind(i))
		h.add_child(sw)
	return box


## Apply chosen tints live to the player model (preparing for real
## character customization; the model materials are the hook).
func _apply_tints() -> void:
	var model: Node = game.player.get_node_or_null("Model")
	if model == null:
		return
	if _armor_pick >= 0 and "mat_armor" in model:
		model.mat_armor.albedo_color = _armor_colors[_armor_pick]
	if _cloth_pick >= 0 and "mat_cloth" in model:
		model.mat_cloth.albedo_color = _cloth_colors[_cloth_pick]


func _on_accept() -> void:
	_fade(1.0, 0.7)
	await get_tree().create_timer(0.8).timeout
	_creator_root.visible = false
	# Opening-cutscene placeholder: black screen with a title card.
	var tw := create_tween()
	tw.tween_property(_cutscene, "modulate:a", 1.0, 1.2)
	tw.tween_interval(2.4)
	tw.tween_property(_cutscene, "modulate:a", 0.0, 1.2)
	await tw.finished
	await get_tree().create_timer(0.4).timeout
	_fade(0.0, 1.0)
	_begin_play()


func _begin_play() -> void:
	state = "playing"
	# The whole layer goes dark once the flow completes (also lets test
	# harnesses skip straight into the game).
	visible = false
	_title_root.visible = false
	_creator_root.visible = false
	_settings_root.visible = false
	_cutscene.modulate.a = 0.0
	if _black != null:
		_black.color.a = 0.0
	game.set("game_started", true)
	if game.get("player") != null:
		game.player.process_mode = Node.PROCESS_MODE_INHERIT
		game.player.input_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- helpers -----------------------------------------------------------------
func _fade(target: float, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "color:a", target, dur)
	await tw.finished


func _process(delta: float) -> void:
	# Slow turntable for the character preview.
	if _preview_model != null and _creator_root != null and _creator_root.visible:
		_preview_model.rotation.y += delta * 0.6

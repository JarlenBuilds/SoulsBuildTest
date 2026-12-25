## UIStyle — shared art-direction for every Rylm menu, taken from the
## Rylm1/Rylm3 reference shots: charcoal-stone panels with gold
## linework, star-stud corners, constellation motifs, gold serif caps,
## and teal-cyan highlight streaks under the selected entry.
class_name UIStyle

const UIFonts := preload("res://scripts/ui_fonts.gd")

const GOLD := Color(0.79, 0.66, 0.35)
const GOLD_BRIGHT := Color(0.93, 0.82, 0.55)
const GOLD_DIM := Color(0.48, 0.38, 0.22)
const TEAL := Color(0.44, 0.84, 0.88)
const PALE := Color(0.92, 0.90, 0.82)
const GREY := Color(0.55, 0.52, 0.45)
const RED := Color(0.85, 0.25, 0.25)


## The stone panel backdrop: a ColorRect with the ui_panel shader
## (grain + double gold border + star studs + constellation). Add FIRST
## as a child of a Panel/Control, then lay content above it.
static func backdrop() -> ColorRect:
	var rect := ColorRect.new()
	rect.material = _shader_mat("res://shaders/ui_panel.gdshader")
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Content inset for panels that carry a backdrop(): a PanelContainer
## stretches ALL children to the same content rect, so the backdrop's
## ornate border and the content share edges — text sat flush against
## the visible box border (Jarlen playtest, Dec 25). Wrap the content
## VBox/Control in this MarginContainer AFTER adding the backdrop, and
## the content floats clear of the backdrop border.
const INSET := 22
static func inset(margin: int = INSET) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", margin)
	mc.add_theme_constant_override("margin_right", margin)
	mc.add_theme_constant_override("margin_top", margin)
	mc.add_theme_constant_override("margin_bottom", margin)
	return mc


## Panel container stylebox: warm charcoal stone, single gold hairline.
static func panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.92)
	sb.border_color = Color(0.48, 0.38, 0.22, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 34.0
	sb.content_margin_right = 34.0
	sb.content_margin_top = 24.0
	sb.content_margin_bottom = 24.0
	return sb


## Header: gold caps, letter-spaced by hair spaces (the reference's
## wide-tracked serif look).
static func header(text: String, size: int = 22) -> Label:
	var l := Label.new()
	var spaced := ""
	for ch in text:
		spaced += ch + "\u2009"
	l.text = spaced.strip_edges()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	UIFonts.apply(l, UIFonts.CINZEL)
	l.add_theme_color_override("font_color", GOLD)
	return l


## Menu entry button: gold caps; hover/focus brightens and shows a teal
## underline streak + leading arrow, like the reference's CONTINUE.
## `dynamic` skips the arrow/rewrite (for buttons whose text the caller
## manages, e.g. stat rows).
static func menu_button(text: String, size: int = 18, centered := true,
		dynamic := false) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	UIFonts.apply(b, UIFonts.CINZEL)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", GOLD)
	b.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	b.add_theme_color_override("font_focus_color", GOLD_BRIGHT)
	b.add_theme_color_override("font_pressed_color", PALE)
	# Transparent chrome; the teal streak carries the selection look.
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = Color(0, 0, 0, 0)
		sb.set_border_width_all(0)
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		b.add_theme_stylebox_override(style_name, sb)
	var streak := ColorRect.new()
	streak.material = _streak_mat()
	streak.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	streak.offset_top = -3.0
	streak.offset_bottom = -1.0
	streak.offset_left = 8.0
	streak.offset_right = -8.0
	streak.visible = false
	streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(streak)
	var update := func() -> void:
		var selected := b.has_focus() or b.is_hovered()
		streak.visible = selected
		if not dynamic:
			b.text = ("» " + text.to_upper()) if selected else text.to_upper()
	b.mouse_entered.connect(update)
	b.mouse_exited.connect(update)
	b.focus_entered.connect(update)
	b.focus_exited.connect(update)
	return b


## Small gold-framed slot (equipment squares, item cells).
static func slot_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.04, 0.8)
	sb.border_color = Color(0.48, 0.38, 0.22, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	return sb


static func tinted_style(tint: Color) -> StyleBoxFlat:
	var sb := slot_style()
	sb.bg_color = Color(tint.r * 0.25, tint.g * 0.25, tint.b * 0.25, 0.85)
	return sb


## Fonts on a whole CanvasLayer UI subtree: CanvasLayers stop Window-theme
## propagation, so each root Control needs the theme applied directly.
static func apply_theme(ctrl: Control) -> void:
	UIFonts.apply_theme(ctrl)


## The A3 gilded border (trimmed per Jarlen: no winged figures, no central
## emblem, no curved corners) as a FULL-SCREEN overlay for in-game UI
## surfaces — pause, inventory, settings. Transparent center window; the
## caller owns visibility (add it once, toggle with the panel).
static func gilt_frame() -> ColorRect:
	var rect := ColorRect.new()
	rect.material = _shader_mat("res://shaders/ui_giltframe.gdshader")
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func _shader_mat(path: String) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load(path)
	return sm


static func _streak_mat() -> ShaderMaterial:
	return _shader_mat("res://shaders/ui_streak.gdshader")

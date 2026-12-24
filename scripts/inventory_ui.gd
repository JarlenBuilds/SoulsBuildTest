## InventoryUI — souls-style inventory: 2D knight silhouette with three
## equipment squares (hip / back / talisman), tabbed content (Bag / Key
## Items / Magik), a scrollable slot grid for the bag, right-click Inspect
## windows, and a spell sidebar with artwork + lore space.
class_name InventoryUI
extends CanvasLayer

signal closed

const GOLD := Color(0.80, 0.70, 0.44)
const PALE := Color(0.92, 0.90, 0.82)
const DIM := Color(0.0, 0.0, 0.0, 0.6)
const SLOT := 64

var player
var state := "closed"
var dim: ColorRect
var root: Control
var tab_btns: Dictionary = {}
var pages: Dictionary = {}
var inspect_panel: PanelContainer
var inv_button: Button


func _ready() -> void:
	layer = 28
	dim = ColorRect.new()
	dim.color = DIM
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	_build_character_panel()
	_build_tabs()
	_build_bag_page()
	_build_keyitems_page()
	_build_magik_page()
	_build_inspect_window()


func open(for_player) -> void:
	player = for_player
	state = "open"
	dim.visible = true
	root.visible = true
	_refresh_bag()
	_refresh_keyitems()
	_refresh_magik()
	_show_page("Bag")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	state = "closed"
	dim.visible = false
	root.visible = false
	inspect_panel.visible = false
	closed.emit()


# --- character panel ----------------------------------------------------------

func _build_character_panel() -> void:
	var panel := _panel()
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.offset_left = 40.0
	panel.offset_top = 90.0
	panel.offset_right = 380.0
	panel.offset_bottom = 620.0
	root.add_child(panel)
	# The 2D knight FILLS the representation box; the equipment squares
	# are overlaid at their anatomical positions (semi-transparent).
	var sil := ColorRect.new()
	sil.material = _silhouette_material()
	sil.anchor_left = 0.0
	sil.anchor_right = 0.0
	sil.anchor_top = 0.0
	sil.anchor_bottom = 0.0
	sil.offset_left = 8.0
	sil.offset_top = 8.0
	sil.offset_right = 332.0
	sil.offset_bottom = 522.0
	sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(sil)
	# Back weapon: over the (viewer's right) shoulder. Hip weapon: at the
	# hip. Talisman: by the right hand — the LEFT side of the 2D model.
	_overlay_eq_slot(panel, Vector2(258, 52), "Back")
	_overlay_eq_slot(panel, Vector2(248, 330), "Hip")
	_overlay_eq_slot(panel, Vector2(30, 300), "Talisman")


func _overlay_eq_slot(panel: PanelContainer, pos: Vector2, caption: String) -> void:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(58, 58)
	box.add_theme_stylebox_override("panel", _tinted_style(Color(0.05, 0.06, 0.1)))
	box.position = pos
	panel.add_child(box)
	var c := Label.new()
	c.text = caption
	c.add_theme_font_size_override("font_size", 12)
	c.add_theme_color_override("font_color", PALE)
	c.position = pos + Vector2(0, 60)
	panel.add_child(c)


func _silhouette_material() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/char_silhouette.gdshader")
	return sm


# --- tabs -----------------------------------------------------------------------

func _build_tabs() -> void:
	var h := HBoxContainer.new()
	h.anchor_left = 0.0
	h.anchor_top = 0.0
	h.offset_left = 420.0
	h.offset_top = 42.0
	h.offset_right = 900.0
	h.offset_bottom = 88.0
	h.add_theme_constant_override("separation", 10)
	root.add_child(h)
	for tab in ["Bag", "Key Items", "Magik"]:
		var b := Button.new()
		b.text = tab
		b.add_theme_font_size_override("font_size", 19)
		b.add_theme_color_override("font_color", PALE)
		b.add_theme_color_override("font_hover_color", GOLD)
		b.add_theme_color_override("font_focus_color", GOLD)
		b.pressed.connect(_show_page.bind(tab))
		h.add_child(b)
		tab_btns[tab] = b


func _show_page(tab: String) -> void:
	for key in pages:
		(pages[key] as Control).visible = key == tab


# --- bag ------------------------------------------------------------------------

func _build_bag_page() -> void:
	var scroll := ScrollContainer.new()
	scroll.anchor_left = 0.0
	scroll.anchor_right = 0.0
	scroll.anchor_top = 0.0
	scroll.anchor_bottom = 0.0
	scroll.offset_left = 420.0
	scroll.offset_top = 100.0
	scroll.offset_right = 900.0
	scroll.offset_bottom = 640.0
	root.add_child(scroll)
	pages["Bag"] = scroll
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	# Slots are (re)populated on open; input connected once by index.
	for i in 64:  # pool grows beyond base capacity when upgraded
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(SLOT, SLOT)
		slot.add_theme_stylebox_override("panel", _slot_style())
		var icon := ColorRect.new()
		icon.color = Color(0, 0, 0, 0)
		slot.add_child(icon)
		slot.gui_input.connect(_on_slot_input.bind(i))
		grid.add_child(slot)


func _refresh_bag() -> void:
	var scroll := pages["Bag"] as ScrollContainer
	var grid := scroll.get_child(0) as GridContainer
	var count: int = player.bag_capacity
	for i in grid.get_child_count():
		var slot := grid.get_child(i) as PanelContainer
		var icon := slot.get_child(0) as ColorRect
		slot.visible = i < count
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if i < count else Control.MOUSE_FILTER_IGNORE
		if i < player.bag.size():
			var item: Dictionary = player.bag[i]
			icon.color = item.get("tint", Color(0.4, 0.5, 0.6))
			slot.tooltip_text = item.get("name", "")
		else:
			icon.color = Color(0, 0, 0, 0)
			slot.tooltip_text = ""


func _on_slot_input(event: InputEvent, index: int) -> void:
	if player == null or index >= player.bag.size():
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		_open_inspect(player.bag[index])


# --- key items -----------------------------------------------------------------

func _build_keyitems_page() -> void:
	# Like Magik: a list on the left, detail sidebar on the right.
	var h := HBoxContainer.new()
	h.anchor_left = 0.0
	h.anchor_right = 0.0
	h.offset_left = 420.0
	h.offset_top = 100.0
	h.offset_right = 900.0
	h.offset_bottom = 640.0
	h.add_theme_constant_override("separation", 24)
	root.add_child(h)
	pages["Key Items"] = h
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.custom_minimum_size = Vector2(260, 0)
	h.add_child(list)
	list.set_meta("list", true)
	var side := _panel()
	side.custom_minimum_size = Vector2(340, 0)
	h.add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	side.add_child(sv)
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(280, 160)
	icon.add_theme_stylebox_override("panel", _slot_style())
	sv.add_child(icon)
	var name_l := _side_label("Name", "", 20)
	sv.add_child(name_l)
	var desc_l := _side_label("Desc", "", 15)
	sv.add_child(desc_l)
	side.set_meta("icon", icon)
	side.set_meta("name", name_l)
	side.set_meta("desc", desc_l)


func _refresh_keyitems() -> void:
	var h := pages["Key Items"] as HBoxContainer
	var list: VBoxContainer = null
	for child in h.get_children():
		if child.has_meta("list"):
			list = child
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if player.key_items.is_empty():
		_add_hint(list, "No key items held.")
	for item in player.key_items:
		var b := Button.new()
		b.text = item.get("name", "?")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", PALE)
		b.add_theme_color_override("font_hover_color", GOLD)
		b.pressed.connect(_show_keyitem.bind(item))
		list.add_child(b)


func _show_keyitem(item: Dictionary) -> void:
	var h := pages["Key Items"] as HBoxContainer
	var side: PanelContainer = null
	for child in h.get_children():
		if child is PanelContainer:
			side = child
	(side.get_meta("icon") as PanelContainer).add_theme_stylebox_override(
		"panel", _tinted_style(item.get("tint", Color(0.3, 0.35, 0.45))))
	(side.get_meta("name") as Label).text = item.get("name", "")
	(side.get_meta("desc") as Label).text = item.get("description", "")


# --- magik ----------------------------------------------------------------------

func _build_magik_page() -> void:
	var h := HBoxContainer.new()
	h.anchor_left = 0.0
	h.anchor_right = 0.0
	h.offset_left = 420.0
	h.offset_top = 100.0
	h.offset_right = 900.0
	h.offset_bottom = 640.0
	h.add_theme_constant_override("separation", 24)
	root.add_child(h)
	pages["Magik"] = h
	# Spell list (left).
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.custom_minimum_size = Vector2(260, 0)
	h.add_child(list)
	list.set_meta("list", true)
	# Sidebar (right): artwork + details + lore.
	var side := _panel()
	side.custom_minimum_size = Vector2(340, 0)
	h.add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	side.add_child(sv)
	var art := PanelContainer.new()
	art.custom_minimum_size = Vector2(280, 180)
	art.add_theme_stylebox_override("panel", _slot_style())
	sv.add_child(art)
	sv.add_child(_side_label("Name", "", 20))
	sv.add_child(_side_label("Desc", "", 15))
	sv.add_child(_side_label("Lore", "", 13))
	side.set_meta("art", art)


func _side_label(key: String, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", PALE)
	l.set_meta("key", key)
	return l


func _refresh_magik() -> void:
	var h := pages["Magik"] as HBoxContainer
	var list: VBoxContainer = null
	for child in h.get_children():
		if child.has_meta("list"):
			list = child
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if player.spells.is_empty():
		_add_hint(list, "No spells known.")
	for spell in player.spells:
		var b := Button.new()
		b.text = spell.get("name", "?")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", PALE)
		b.add_theme_color_override("font_hover_color", GOLD)
		b.pressed.connect(_show_spell.bind(spell))
		list.add_child(b)


func _show_spell(spell: Dictionary) -> void:
	var h := pages["Magik"] as HBoxContainer
	var side: PanelContainer = null
	for child in h.get_children():
		if child is PanelContainer:
			side = child
	var art := side.get_meta("art") as PanelContainer
	art.add_theme_stylebox_override("panel", _tinted_style(spell.get("art_tint", Color(0.15, 0.2, 0.4))))
	for l in _labels_of(side):
		match l.get_meta("key"):
			"Name":
				l.text = spell.get("name", "")
			"Desc":
				l.text = spell.get("description", "")
			"Lore":
				l.text = spell.get("lore", "")


func _labels_of(node: Node) -> Array:
	var out: Array = []
	for child in node.get_children():
		if child is Label and child.has_meta("key"):
			out.append(child)
		elif child is VBoxContainer:
			out.append_array(_labels_of(child))
	return out


# --- inspect --------------------------------------------------------------------

func _build_inspect_window() -> void:
	inspect_panel = _panel()
	inspect_panel.offset_left = 500.0
	inspect_panel.offset_top = 200.0
	inspect_panel.offset_right = 860.0
	inspect_panel.offset_bottom = 520.0
	inspect_panel.visible = false
	root.add_child(inspect_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	inspect_panel.add_child(v)
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(120, 120)
	icon.add_theme_stylebox_override("panel", _slot_style())
	v.add_child(icon)
	inspect_panel.set_meta("icon", icon)
	var name_l := Label.new()
	name_l.add_theme_font_size_override("font_size", 20)
	name_l.add_theme_color_override("font_color", GOLD)
	v.add_child(name_l)
	inspect_panel.set_meta("name", name_l)
	var desc_l := Label.new()
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.add_theme_font_size_override("font_size", 15)
	desc_l.add_theme_color_override("font_color", PALE)
	v.add_child(desc_l)
	inspect_panel.set_meta("desc", desc_l)


func _open_inspect(item: Dictionary) -> void:
	(inspect_panel.get_meta("icon") as PanelContainer).add_theme_stylebox_override(
		"panel", _tinted_style(item.get("tint", Color(0.3, 0.35, 0.45))))
	(inspect_panel.get_meta("name") as Label).text = item.get("name", "")
	(inspect_panel.get_meta("desc") as Label).text = item.get("description", "")
	inspect_panel.visible = true


# --- shared widgets ---------------------------------------------------------------

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_style())
	return p


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.09, 0.88)
	sb.border_color = Color(0.80, 0.70, 0.44, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	return sb


func _slot_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.1, 0.75)
	sb.border_color = Color(0.5, 0.45, 0.3, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	return sb


func _tinted_style(tint: Color) -> StyleBoxFlat:
	var sb := _slot_style()
	sb.bg_color = Color(tint.r, tint.g, tint.b, 0.85)
	return sb


func _style_line(c: ColorRect) -> void:
	c.add_theme_stylebox_override("panel", _slot_style())


func _add_hint(parent: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	parent.add_child(l)

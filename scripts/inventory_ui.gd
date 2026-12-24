## InventoryUI — souls-style inventory: 2D knight silhouette with three
## equipment squares (hip / back / talisman), tabbed content (Bag / Key
## Items / Magik), a scrollable slot grid for the bag, rich item tooltips
## (branch + stat requirements), right-click Inspect with Equip, and
## status-effect icons on the knight box.
class_name InventoryUI
extends CanvasLayer

signal closed

const GOLD := Color(0.80, 0.70, 0.44)
const PALE := Color(0.92, 0.90, 0.82)
const GREY := Color(0.55, 0.55, 0.55)
const RED := Color(0.85, 0.25, 0.25)
const DIM := Color(0.0, 0.0, 0.0, 0.6)
const SLOT := 64
const ROMAN := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
## Equipment square caption -> player slot key.
const EQ_SLOTS := {"Back": "back", "Hip": "hip", "Talisman": "talisman"}
## Status effect tooltips on the status boxes.
const STATUS_INFO := {
	"bolster": "Adds additional magika channels with which you can draw upon",
}

var player
var state := "closed"
var dim: ColorRect
var root: Control
var pages: Dictionary = {}
var inspect_panel: PanelContainer
var inspect_icon: PanelContainer
var inspect_equip_btn: Button
var inspect_msg: Label
var inspect_item: Dictionary = {}
var item_tooltip: PanelContainer
var equip_squares: Dictionary = {}  # player slot key -> {box, label}
var status_row: HBoxContainer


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
	_build_status_row()
	_build_tabs()
	_build_bag_page()
	_build_keyitems_page()
	_build_magik_page()
	_build_inspect_window()
	_build_item_tooltip()


func open(for_player) -> void:
	player = for_player
	state = "open"
	dim.visible = true
	root.visible = true
	_refresh_all()
	_show_page("Bag")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	state = "closed"
	dim.visible = false
	root.visible = false
	inspect_panel.visible = false
	item_tooltip.visible = false
	closed.emit()


func _refresh_all() -> void:
	_refresh_bag()
	_refresh_keyitems()
	_refresh_magik()
	_refresh_character_panel()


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
	for entry in [["Back", Vector2(258, 52)], ["Hip", Vector2(248, 330)],
			["Talisman", Vector2(30, 300)]]:
		var caption: String = entry[0]
		var pos: Vector2 = entry[1]
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(58, 58)
		box.add_theme_stylebox_override("panel", _tinted_style(Color(0.05, 0.06, 0.1, 0.75)))
		box.position = pos
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.gui_input.connect(_on_equip_square_input.bind(EQ_SLOTS[caption]))
		panel.add_child(box)
		var c := Label.new()
		c.text = caption
		c.add_theme_font_size_override("font_size", 12)
		c.add_theme_color_override("font_color", PALE)
		c.position = pos + Vector2(0, 60)
		panel.add_child(c)
		equip_squares[EQ_SLOTS[caption]] = {"box": box, "label": c}


func _refresh_character_panel() -> void:
	for slot in equip_squares:
		var box: PanelContainer = equip_squares[slot]["box"]
		var item = player.equipped.get(slot)
		if item != null:
			_set_icon(box, item, Color(0.07, 0.08, 0.14, 0.85))
		else:
			_clear_icon(box, Color(0.05, 0.06, 0.1, 0.75))
	# Status effects on the corner of the knight box.
	for child in status_row.get_children():
		status_row.remove_child(child)
		child.queue_free()
	for eff in player.status_effects():
		var icon := PanelContainer.new()
		icon.custom_minimum_size = Vector2(34, 34)
		icon.add_theme_stylebox_override("panel", _tinted_style(Color(0.05, 0.06, 0.1, 0.85)))
		var ic := ColorRect.new()
		ic.material = _bolster_material()
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(ic)
		var rank: int = eff.get("rank", 1)
		var roman := Label.new()
		roman.text = ROMAN[clampi(rank, 1, 10)]
		roman.add_theme_font_size_override("font_size", 13)
		roman.add_theme_color_override("font_color", GOLD)
		icon.add_child(roman)
		var tip: String = STATUS_INFO.get(eff.get("id", ""), "")
		if tip != "":
			icon.tooltip_text = tip
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		status_row.add_child(icon)


## Click an occupied equipment square to unequip it back to the bag.
func _on_equip_square_input(event: InputEvent, slot: String) -> void:
	if player == null or player.equipped.get(slot) == null:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		var err: String = player.unequip_slot(slot)
		if err == "":
			_refresh_all()
		else:
			inspect_msg.text = err


func _build_status_row() -> void:
	status_row = HBoxContainer.new()
	status_row.anchor_left = 0.0
	status_row.anchor_top = 0.0
	status_row.offset_left = 44.0
	status_row.offset_top = 528.0
	status_row.offset_right = 328.0
	status_row.offset_bottom = 566.0
	status_row.add_theme_constant_override("separation", 8)
	root.add_child(status_row)


func _silhouette_material() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/char_silhouette.gdshader")
	return sm


func _bolster_material() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/icon_bolster.gdshader")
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


func _show_page(tab: String) -> void:
	for key in pages:
		(pages[key] as Control).visible = key == tab


# --- item icons -------------------------------------------------------------------
## Render an item's icon shader inside a container; plain tint fallback.
func _set_icon(box: PanelContainer, item: Dictionary, bg: Color) -> void:
	_clear_icon(box, bg)
	var path: String = item.get("icon_shader", "")
	if path != "" and ResourceLoader.exists(path):
		var ic := ColorRect.new()
		var sm := ShaderMaterial.new()
		sm.shader = load(path)
		ic.material = sm
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ic)


func _clear_icon(box: PanelContainer, bg: Color) -> void:
	box.add_theme_stylebox_override("panel", _tinted_style(bg))
	for child in box.get_children():
		if child is ColorRect:
			box.remove_child(child)
			child.queue_free()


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
		slot.gui_input.connect(_on_slot_input.bind(i))
		slot.mouse_entered.connect(_on_slot_hover.bind(i))
		slot.mouse_exited.connect(func() -> void: item_tooltip.visible = false)
		grid.add_child(slot)


func _refresh_bag() -> void:
	var scroll := pages["Bag"] as ScrollContainer
	var grid := scroll.get_child(0) as GridContainer
	var count: int = player.bag_capacity
	for i in grid.get_child_count():
		var slot := grid.get_child(i) as PanelContainer
		slot.visible = i < count
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if i < count else Control.MOUSE_FILTER_IGNORE
		if i < player.bag.size():
			_set_icon(slot, player.bag[i], Color(0.07, 0.08, 0.14, 0.85))
		else:
			_clear_icon(slot, Color(0.05, 0.06, 0.1, 0.75))


func _on_slot_input(event: InputEvent, index: int) -> void:
	if player == null or index >= player.bag.size():
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		_open_inspect(player.bag[index])


func _on_slot_hover(index: int) -> void:
	if state != "open" or player == null or index >= player.bag.size():
		return
	_show_item_tooltip(player.bag[index])


# --- item tooltip ------------------------------------------------------------------
## Shared tooltip for equipment: grey branch line at the top (the branch
## that decides which slot an item may equip into), gold name, and a neat
## requirements box (red values when unmet).
func _build_item_tooltip() -> void:
	item_tooltip = _panel()
	item_tooltip.visible = false
	item_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_tooltip.z_index = 50
	root.add_child(item_tooltip)
	var branch := _tip_label(GREY, 13)
	item_tooltip.set_meta("branch", branch)
	item_tooltip.add_child(branch)
	var name_l := _tip_label(GOLD, 17)
	item_tooltip.set_meta("name", name_l)
	item_tooltip.add_child(name_l)
	var reqs := GridContainer.new()
	reqs.columns = 2
	reqs.add_theme_constant_override("h_separation", 14)
	reqs.add_theme_constant_override("v_separation", 2)
	var req_box := PanelContainer.new()
	req_box.add_theme_stylebox_override("panel", _req_box_style())
	req_box.add_child(reqs)
	item_tooltip.set_meta("reqs", reqs)
	item_tooltip.set_meta("req_box", req_box)
	item_tooltip.add_child(req_box)


func _tip_label(color: Color, size: int) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	return l


func _req_box_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.08, 0.9)
	sb.border_color = Color(0.5, 0.45, 0.3, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _show_item_tooltip(item: Dictionary) -> void:
	(item_tooltip.get_meta("branch") as Label).text = item.get("branch", "")
	(item_tooltip.get_meta("name") as Label).text = item.get("name", "")
	var reqs: GridContainer = item_tooltip.get_meta("reqs")
	for child in reqs.get_children():
		reqs.remove_child(child)
		child.queue_free()
	var req_map: Dictionary = item.get("requirements", {})
	for stat in req_map:
		var need: int = req_map[stat]
		var title := Label.new()
		title.text = _stat_title(stat)
		title.add_theme_font_size_override("font_size", 13)
		var val := Label.new()
		val.text = str(need)
		val.add_theme_font_size_override("font_size", 13)
		if player != null and player.stats.get(stat, 0) >= need:
			title.add_theme_color_override("font_color", PALE)
			val.add_theme_color_override("font_color", PALE)
		else:
			title.add_theme_color_override("font_color", RED)
			val.add_theme_color_override("font_color", RED)
		reqs.add_child(title)
		reqs.add_child(val)
	(item_tooltip.get_meta("req_box") as PanelContainer).visible = not req_map.is_empty()
	item_tooltip.reset_size()
	var mouse: Vector2 = root.get_global_mouse_position()
	var tip_size: Vector2 = item_tooltip.get_combined_minimum_size()
	item_tooltip.position = mouse + Vector2(18, -tip_size.y - 8)
	item_tooltip.visible = true


func _stat_title(stat: String) -> String:
	return {
		"life": "Life Rylm", "death": "Death Rylm",
		"matter": "Matter Rylm", "spirit": "Spiritual Rylm",
		"might": "Might", "dexterity": "Dexterity",
	}.get(stat, stat.capitalize())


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
	_set_icon(side.get_meta("icon"), item, Color(0.07, 0.08, 0.14, 0.85))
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
	art.add_theme_stylebox_override("panel",
		_tinted_style(spell.get("art_tint", Color(0.15, 0.2, 0.4))))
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
	inspect_panel.offset_top = 180.0
	inspect_panel.offset_right = 880.0
	inspect_panel.offset_bottom = 560.0
	inspect_panel.visible = false
	root.add_child(inspect_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	inspect_panel.add_child(v)
	inspect_icon = PanelContainer.new()
	inspect_icon.custom_minimum_size = Vector2(120, 120)
	inspect_icon.add_theme_stylebox_override("panel", _slot_style())
	v.add_child(inspect_icon)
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
	# Equip action (equipment items only) + message line.
	inspect_equip_btn = Button.new()
	inspect_equip_btn.text = "Equip"
	inspect_equip_btn.add_theme_font_size_override("font_size", 16)
	inspect_equip_btn.add_theme_color_override("font_color", GOLD)
	inspect_equip_btn.pressed.connect(_on_equip_pressed)
	v.add_child(inspect_equip_btn)
	inspect_msg = Label.new()
	inspect_msg.add_theme_font_size_override("font_size", 14)
	inspect_msg.add_theme_color_override("font_color", RED)
	v.add_child(inspect_msg)


func _open_inspect(item: Dictionary) -> void:
	inspect_item = item
	_set_icon(inspect_icon, item, Color(0.07, 0.08, 0.14, 0.85))
	(inspect_panel.get_meta("name") as Label).text = item.get("name", "")
	(inspect_panel.get_meta("desc") as Label).text = item.get("description", "")
	inspect_msg.text = ""
	inspect_equip_btn.visible = item.get("slot", "") != ""
	inspect_panel.visible = true


func _on_equip_pressed() -> void:
	if inspect_item.is_empty():
		return
	var err: String = player.equip_item(inspect_item)
	if err == "":
		inspect_panel.visible = false
		_refresh_all()
	else:
		inspect_msg.text = err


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


func _add_hint(parent: Node, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	parent.add_child(l)

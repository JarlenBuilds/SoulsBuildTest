## InventoryUI — souls-style inventory: 2D knight silhouette with three
## equipment squares (hip / back / talisman), tabbed content (Bag / Key
## Items / Magik). Bag items: hover for a rich tooltip, LEFT-drag to move
## (or drop on the knight's equipment boxes to equip), RIGHT-click for
## an Inspect option that fills the right-side detail window. Right-click
## an occupied equipment square to unequip.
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
var equip_squares: Dictionary = {}  # player slot key -> {box, label}
var status_row: HBoxContainer

## Shared rich tooltip for items (branch / name / requirements box).
var item_tooltip: PanelContainer
## Right-click context menu ("Inspect").
var ctx_menu: PanelContainer
## Bag detail window (right side, like the Key Items / Magik sidebars).
var bag_detail: PanelContainer
var bag_detail_icon: Panel
var bag_detail_msg: Label
## Drag state: index in bag of the item being carried, + ghost control.
var _drag_index := -1
var _drag_item: Dictionary = {}
var drag_ghost: Panel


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
	_build_item_tooltip()
	_build_context_menu()
	_build_drag_ghost()


func open(for_player) -> void:
	player = for_player
	state = "open"
	dim.visible = true
	root.visible = true
	_refresh_all()
	_show_page("Bag")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_end_drag()
	state = "closed"
	dim.visible = false
	root.visible = false
	item_tooltip.visible = false
	ctx_menu.visible = false
	closed.emit()


func _refresh_all() -> void:
	_refresh_bag()
	_refresh_keyitems()
	_refresh_magik()
	_refresh_character_panel()


# --- character panel ----------------------------------------------------------

func _build_character_panel() -> void:
	# NOTE: a plain Panel (NOT a PanelContainer) — containers stretch
	# every child to fill, which flattened the knight and boxes before.
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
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
	sil.position = Vector2(8, 8)
	sil.size = Vector2(324, 514)
	sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(sil)
	# Back weapon: over the (viewer's right) shoulder. Hip weapon: at the
	# hip. Talisman: by the right hand — the LEFT side of the 2D model.
	for entry in [["Back", Vector2(258, 52)], ["Hip", Vector2(248, 330)],
			["Talisman", Vector2(30, 300)]]:
		var caption: String = entry[0]
		var pos: Vector2 = entry[1]
		var box := Panel.new()
		box.size = Vector2(58, 58)
		box.position = pos
		box.add_theme_stylebox_override("panel", _tinted_style(Color(0.05, 0.06, 0.1, 0.75)))
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.gui_input.connect(_on_equip_square_input.bind(EQ_SLOTS[caption]))
		panel.add_child(box)
		var c := Label.new()
		c.text = caption
		c.add_theme_font_size_override("font_size", 12)
		c.add_theme_color_override("font_color", PALE)
		c.position = pos + Vector2(0, 60)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(c)
		equip_squares[EQ_SLOTS[caption]] = {"box": box, "label": c}


func _refresh_character_panel() -> void:
	for slot in equip_squares:
		var box: Panel = equip_squares[slot]["box"]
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
		var icon := Panel.new()
		icon.size = Vector2(34, 34)
		icon.add_theme_stylebox_override("panel", _tinted_style(Color(0.05, 0.06, 0.1, 0.85)))
		var ic := ColorRect.new()
		ic.material = _bolster_material()
		ic.size = Vector2(34, 34)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(ic)
		var rank: int = eff.get("rank", 1)
		var roman := Label.new()
		roman.text = ROMAN[clampi(rank, 1, 10)]
		roman.add_theme_font_size_override("font_size", 13)
		roman.add_theme_color_override("font_color", GOLD)
		roman.position = Vector2(19, -2)
		icon.add_child(roman)
		var tip: String = STATUS_INFO.get(eff.get("id", ""), "")
		if tip != "":
			icon.tooltip_text = tip
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		status_row.add_child(icon)


## Right-click an occupied equipment square to unequip it back to the bag.
func _on_equip_square_input(event: InputEvent, slot: String) -> void:
	if player == null or player.equipped.get(slot) == null:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		var err: String = player.unequip_slot(slot)
		if err == "":
			_refresh_all()
		else:
			_detail_msg(err)


func _build_status_row() -> void:
	status_row = HBoxContainer.new()
	status_row.anchor_left = 0.0
	status_row.anchor_top = 0.0
	status_row.offset_left = 44.0
	status_row.offset_top = 624.0
	status_row.offset_right = 328.0
	status_row.offset_bottom = 662.0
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
	h.offset_right = 940.0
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
	ctx_menu.visible = false
	for key in pages:
		(pages[key] as Control).visible = key == tab


# --- item icons -------------------------------------------------------------------
## Render an item's icon shader inside a panel; plain tint fallback.
func _set_icon(box: Panel, item: Dictionary, bg: Color) -> void:
	_clear_icon(box, bg)
	var path: String = item.get("icon_shader", "")
	if path != "" and ResourceLoader.exists(path):
		var ic := ColorRect.new()
		var sm := ShaderMaterial.new()
		sm.shader = load(path)
		ic.material = sm
		ic.size = box.size
		ic.position = Vector2.ZERO
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ic)


func _clear_icon(box: Panel, bg: Color) -> void:
	box.add_theme_stylebox_override("panel", _tinted_style(bg))
	for child in box.get_children():
		if child is ColorRect:
			box.remove_child(child)
			child.queue_free()


# --- bag ------------------------------------------------------------------------

func _build_bag_page() -> void:
	# Left: the scrollable slot grid. Right: the item detail window that
	# Inspect fills (mirrors the Key Items / Magik sidebars).
	var h := HBoxContainer.new()
	h.anchor_left = 0.0
	h.anchor_right = 0.0
	h.offset_left = 420.0
	h.offset_top = 100.0
	h.offset_right = 940.0
	h.offset_bottom = 700.0
	h.add_theme_constant_override("separation", 24)
	root.add_child(h)
	pages["Bag"] = h
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	# Slots are (re)populated on open; input connected once by index.
	for i in 64:  # pool grows beyond base capacity when upgraded
		var slot := Panel.new()
		slot.size = Vector2(SLOT, SLOT)
		slot.custom_minimum_size = Vector2(SLOT, SLOT)
		slot.add_theme_stylebox_override("panel", _slot_style())
		slot.gui_input.connect(_on_slot_input.bind(i))
		slot.mouse_entered.connect(_on_slot_hover.bind(i))
		slot.mouse_exited.connect(func() -> void:
			if _drag_index < 0:
				item_tooltip.visible = false)
		grid.add_child(slot)
	# Detail window (right side).
	bag_detail = _panel()
	bag_detail.custom_minimum_size = Vector2(320, 0)
	h.add_child(bag_detail)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	bag_detail.add_child(dv)
	bag_detail_icon = Panel.new()
	bag_detail_icon.size = Vector2(120, 120)
	bag_detail_icon.custom_minimum_size = Vector2(120, 120)
	bag_detail_icon.add_theme_stylebox_override("panel", _slot_style())
	dv.add_child(bag_detail_icon)
	var branch := Label.new()
	branch.add_theme_font_size_override("font_size", 13)
	branch.add_theme_color_override("font_color", GREY)
	dv.add_child(branch)
	bag_detail.set_meta("branch", branch)
	var name_l := Label.new()
	name_l.add_theme_font_size_override("font_size", 20)
	name_l.add_theme_color_override("font_color", GOLD)
	dv.add_child(name_l)
	bag_detail.set_meta("name", name_l)
	var desc_l := Label.new()
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.add_theme_font_size_override("font_size", 15)
	desc_l.add_theme_color_override("font_color", PALE)
	dv.add_child(desc_l)
	bag_detail.set_meta("desc", desc_l)
	var reqs := GridContainer.new()
	reqs.columns = 2
	reqs.add_theme_constant_override("h_separation", 14)
	reqs.add_theme_constant_override("v_separation", 2)
	var req_box := PanelContainer.new()
	req_box.add_theme_stylebox_override("panel", _req_box_style())
	req_box.add_child(reqs)
	dv.add_child(req_box)
	bag_detail.set_meta("reqs", reqs)
	bag_detail.set_meta("req_box", req_box)
	bag_detail_msg = Label.new()
	bag_detail_msg.add_theme_font_size_override("font_size", 14)
	bag_detail_msg.add_theme_color_override("font_color", RED)
	dv.add_child(bag_detail_msg)
	_clear_detail()


func _refresh_bag() -> void:
	var scroll := (pages["Bag"] as HBoxContainer).get_child(0) as ScrollContainer
	var grid := scroll.get_child(0) as GridContainer
	var count: int = player.bag_capacity
	for i in grid.get_child_count():
		var slot := grid.get_child(i) as Panel
		slot.visible = i < count
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if i < count else Control.MOUSE_FILTER_IGNORE
		if i < player.bag.size():
			_set_icon(slot, player.bag[i], Color(0.07, 0.08, 0.14, 0.85))
		else:
			_clear_icon(slot, Color(0.05, 0.06, 0.1, 0.75))
	_clear_drag_highlights()


## Slot input: left press starts a drag; right press offers Inspect.
func _on_slot_input(event: InputEvent, index: int) -> void:
	if player == null or index >= player.bag.size():
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_begin_drag(index)
			MOUSE_BUTTON_RIGHT:
				item_tooltip.visible = false
				_open_context_menu(player.bag[index])


func _on_slot_hover(index: int) -> void:
	if state != "open" or player == null or index >= player.bag.size():
		return
	if _drag_index < 0:
		_show_item_tooltip(player.bag[index])


# --- drag & drop -------------------------------------------------------------------

func _build_drag_ghost() -> void:
	drag_ghost = Panel.new()
	drag_ghost.size = Vector2(48, 48)
	drag_ghost.add_theme_stylebox_override("panel", _tinted_style(Color(0.07, 0.08, 0.14, 0.95)))
	drag_ghost.visible = false
	drag_ghost.z_index = 100
	drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(drag_ghost)


func _begin_drag(index: int) -> void:
	_drag_index = index
	_drag_item = player.bag[index]
	item_tooltip.visible = false
	ctx_menu.visible = false
	for child in drag_ghost.get_children():
		drag_ghost.remove_child(child)
		child.queue_free()
	var path: String = _drag_item.get("icon_shader", "")
	if path != "" and ResourceLoader.exists(path):
		var ic := ColorRect.new()
		var sm := ShaderMaterial.new()
		sm.shader = load(path)
		ic.material = sm
		ic.size = drag_ghost.size
		drag_ghost.add_child(ic)
	drag_ghost.visible = true
	drag_ghost.position = root.get_global_mouse_position() - Vector2(24, 24)


func _end_drag() -> void:
	_drag_index = -1
	_drag_item = {}
	drag_ghost.visible = false
	_clear_drag_highlights()


func _clear_drag_highlights() -> void:
	var scroll := (pages["Bag"] as HBoxContainer).get_child(0) as ScrollContainer
	var grid := scroll.get_child(0) as GridContainer
	for i in mini(player.bag_capacity, grid.get_child_count()):
		(grid.get_child(i) as Panel).add_theme_stylebox_override("panel", _slot_style())
	for slot in equip_squares:
		var box: Panel = equip_squares[slot]["box"]
		var item = player.equipped.get(slot)
		var bg := Color(0.07, 0.08, 0.14, 0.85) if item != null else Color(0.05, 0.06, 0.1, 0.75)
		box.add_theme_stylebox_override("panel", _tinted_style(bg))


## While dragging: the ghost follows the cursor, the hovered box (bag slot
## or equipment square) highlights, and releasing the left button drops.
func _process(_delta: float) -> void:
	if state != "open" or _drag_index < 0:
		return
	drag_ghost.position = root.get_global_mouse_position() - Vector2(24, 24)
	var mouse: Vector2 = root.get_global_mouse_position()
	var hover_slot := -1
	var scroll := (pages["Bag"] as HBoxContainer).get_child(0) as ScrollContainer
	var grid := scroll.get_child(0) as GridContainer
	for i in mini(player.bag_capacity, grid.get_child_count()):
		var slot := grid.get_child(i) as Panel
		var over: bool = slot.get_global_rect().has_point(mouse)
		if over and i != _drag_index:
			hover_slot = i
		slot.add_theme_stylebox_override("panel", _hl_style() if over else _slot_style())
	var eq_hover := ""
	for slot in equip_squares:
		var box: Panel = equip_squares[slot]["box"]
		if box.get_global_rect().has_point(mouse):
			eq_hover = slot
			box.add_theme_stylebox_override("panel", _hl_style())
	# Drop when the left button is released.
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var carried: Dictionary = _drag_item
		var from: int = _drag_index
		_end_drag()
		if eq_hover != "" and carried.get("slot", "") == eq_hover:
			# Dropped on the knight's matching equipment box = equip.
			var err: String = player.equip_item(carried)
			if err != "":
				_detail_msg(err)
			_refresh_all()
		elif hover_slot >= 0 and hover_slot != from:
			# Moved to another bag box.
			player.bag.remove_at(from)
			var to: int = hover_slot
			if to > from:
				to -= 1
			player.bag.insert(mini(to, player.bag.size()), carried)
			_refresh_all()


func _hl_style() -> StyleBoxFlat:
	var sb := _slot_style()
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.bg_color = Color(0.15, 0.15, 0.1, 0.85)
	return sb


# --- context menu (Inspect) ---------------------------------------------------------

func _build_context_menu() -> void:
	ctx_menu = PanelContainer.new()
	ctx_menu.add_theme_stylebox_override("panel", _panel_style())
	ctx_menu.visible = false
	ctx_menu.z_index = 60
	root.add_child(ctx_menu)
	var b := Button.new()
	b.text = "Inspect"
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.pressed.connect(_on_inspect_chosen)
	ctx_menu.add_child(b)


func _open_context_menu(item: Dictionary) -> void:
	ctx_menu.set_meta("item", item)
	ctx_menu.reset_size()
	ctx_menu.position = root.get_global_mouse_position() + Vector2(6, -10)
	ctx_menu.visible = true


func _on_inspect_chosen() -> void:
	var item: Dictionary = ctx_menu.get_meta("item", {})
	ctx_menu.visible = false
	_inspect_item(item)


## Fill the right-side detail window (icon, branch, name, requirements,
## description) — the same shape as the Key Items and Magik sidebars.
func _inspect_item(item: Dictionary) -> void:
	_set_icon(bag_detail_icon, item, Color(0.07, 0.08, 0.14, 0.85))
	(bag_detail.get_meta("branch") as Label).text = item.get("branch", "")
	(bag_detail.get_meta("name") as Label).text = item.get("name", "")
	(bag_detail.get_meta("desc") as Label).text = item.get("description", "")
	_fill_req_rows(bag_detail, item)
	bag_detail_msg.text = ""


func _clear_detail() -> void:
	(bag_detail.get_meta("branch") as Label).text = ""
	(bag_detail.get_meta("name") as Label).text = "Right-click an item"
	(bag_detail.get_meta("desc") as Label).text = "...and choose Inspect to view its details here. Drag items with the left button to move or equip them."
	(bag_detail.get_meta("req_box") as PanelContainer).visible = false
	_clear_icon(bag_detail_icon, Color(0.05, 0.06, 0.1, 0.75))
	bag_detail_msg.text = ""


func _detail_msg(msg: String) -> void:
	bag_detail_msg.text = msg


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
	ctx_menu.visible = false
	(item_tooltip.get_meta("branch") as Label).text = item.get("branch", "")
	(item_tooltip.get_meta("name") as Label).text = item.get("name", "")
	_fill_req_rows(item_tooltip, item)
	item_tooltip.reset_size()
	var mouse: Vector2 = root.get_global_mouse_position()
	var tip_size: Vector2 = item_tooltip.get_combined_minimum_size()
	item_tooltip.position = mouse + Vector2(18, -tip_size.y - 8)
	item_tooltip.visible = true


## Requirements rows, colored red while unmet (shared by tooltip + detail).
func _fill_req_rows(target: Control, item: Dictionary) -> void:
	var reqs: GridContainer = target.get_meta("reqs")
	var req_box: PanelContainer = target.get_meta("req_box")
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
	req_box.visible = not req_map.is_empty()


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
	h.offset_right = 940.0
	h.offset_bottom = 700.0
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
	var icon := Panel.new()
	icon.size = Vector2(280, 160)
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
	h.offset_right = 940.0
	h.offset_bottom = 700.0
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
	var art := Panel.new()
	art.size = Vector2(280, 180)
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
	var art := side.get_meta("art") as Panel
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

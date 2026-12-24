## TearMenu — the Reality Tear menu (our bonfire). Built in code so it
## stays one self-contained node. Styling: Dark Souls 2 menu bones with
## a Theros/Nyx starlit-gold direction; the Empower screen borrows
## Elden Ring's cleaner rows.
##
## States: main -> (meditate | rylmwalk | empower) -> back. Exit emits
## `exit_requested`; PhasingPoC handles fades and camera handoff.
class_name TearMenu
extends CanvasLayer

signal exit_requested

const GOLD := Color(0.80, 0.70, 0.44)
const PALE := Color(0.92, 0.90, 0.82)
const NYX_BG := Color(0.02, 0.03, 0.09, 0.88)
const IMPROVE := Color(0.35, 0.55, 0.95)   # blue for gains
const REDUCE := Color(0.85, 0.18, 0.18)     # red for deductions

const STAT_ORDER := ["health", "magika", "stamina", "might", "dexterity",
	"life", "death", "matter", "spirit"]
const STAT_TITLES := {
	"health": "Health",
	"magika": "Magika",
	"stamina": "Stamina",
	"might": "Might",
	"dexterity": "Dexterity",
	"life": "Life Rylm",
	"death": "Death Rylm",
	"matter": "Matter Rylm",
	"spirit": "Spiritual Rylm",
}
## Rylm opposition pairs: two points into one drain one from its opposite.
const OPPOSED := {"life": "death", "death": "life", "matter": "spirit", "spirit": "matter"}

var player  # untyped: no editor class cache in headless runs
## The PhasingPoC controller — provides Rylmwalk destinations/teleport.
var host
var state := "closed"

var fade: ColorRect
var panel: PanelContainer
var title: Label
var body: VBoxContainer
var msg: Label
var pending := {}      # stat -> pending points
var pending_cost := 0


func _ready() -> void:
	layer = 20
	# Full-screen fade rect (fade-to-black covers engine housekeeping).
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0)
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	# Left-anchored menu panel.
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _nyx_panel_style())
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = 48.0
	panel.offset_top = 96.0
	panel.offset_right = 448.0
	panel.offset_bottom = 560.0
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	title = _make_label("REALITY TEAR", 26)
	v.add_child(title)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	v.add_child(body)
	msg = _make_label("", 15)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(msg)


func _unhandled_input(event: InputEvent) -> void:
	if state != "closed" and event.is_action_pressed("ui_cancel"):
		match state:
			"main":
				_on_exit()
			_:
				_show_main()
		get_viewport().set_input_as_handled()


# --- public API ---------------------------------------------------------------

func open(for_player) -> void:
	player = for_player
	_show_main()
	panel.visible = true


func close() -> void:
	state = "closed"
	panel.visible = false


## Fade to black, run `mid` under cover, fade back in.
func transition(mid: Callable) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.45)
	tw.tween_callback(mid)
	tw.tween_interval(0.2)
	tw.tween_property(fade, "modulate:a", 0.0, 0.45)


# --- screens ------------------------------------------------------------------

func _clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	msg.text = ""


func _show_main() -> void:
	state = "main"
	_clear_body()
	title.text = "REALITY TEAR"
	body.add_child(_make_label("The tear hums with starlight.", 15))
	for entry in ["Exit", "Meditate", "Rylmwalk", "Empower"]:
		var b := _make_button(entry)
		b.pressed.connect(_on_main.bind(entry))
		body.add_child(b)
	_focus_first()


func _on_main(entry: String) -> void:
	match entry:
		"Exit":
			_on_exit()
		"Meditate":
			_show_meditate()
		"Rylmwalk":
			_show_rylmwalk()
		"Empower":
			_show_empower()


func _show_meditate() -> void:
	state = "meditate"
	_clear_body()
	title.text = "MEDITATE"
	for entry in ["Spells", "Powers", "Artifacts"]:
		var b := _make_button(entry)
		b.pressed.connect(func(): _set_msg("Nothing to attune yet."))
		body.add_child(b)
	body.add_child(_make_back_button(_show_main))
	_focus_first()


func _show_rylmwalk() -> void:
	state = "rylmwalk"
	_clear_body()
	title.text = "RYLMWALK"
	if host and host.has_method("get_rylmwalk_locations"):
		for loc in host.get_rylmwalk_locations():
			var b := _make_button(loc.name)
			b.pressed.connect(_on_rylmwalk_to.bind(loc.tear))
			body.add_child(b)
	else:
		_set_msg("The ways are murky here.")
	body.add_child(_make_back_button(_show_main))
	_focus_first()


func _on_rylmwalk_to(tear_node: Node3D) -> void:
	if host and host.has_method("rylmwalk_to"):
		host.rylmwalk_to(tear_node)


func _show_empower() -> void:
	state = "empower"
	pending.clear()
	_refresh_empower()


func _refresh_empower() -> void:
	_clear_body()
	title.text = "EMPOWER"
	var n_points := 0
	for v in pending.values():
		n_points += v
	pending_cost = 0
	for i in n_points:
		pending_cost += player.mote_cost_at_level(player.level + i)
	body.add_child(_make_label(
		"Level %d    Motes %d    Next level: %d Motes" % [
			player.level, player.motes, player.mote_cost_at_level(player.level + n_points),
		], 16))
	# Stat rows: value transitions colored blue (gain) / red (loss).
	for stat in STAT_ORDER:
		var cur: int = player.stats[stat]
		var delta: int = pending.get(stat, 0)
		# Opposition deduction preview: every 2 points into a Rylm.
		var ded := 0
		if OPPOSED.has(stat):
			var opp: String = OPPOSED[stat]
			ded = int(pending.get(opp, 0)) / 2
		var row := _make_button("")
		_style_stat_row(row, stat, cur, delta, ded)
		if ded > 0:
			row.disabled = true  # deduction rows are display-only (red)
		else:
			row.pressed.connect(_on_stat_pressed.bind(stat))
		body.add_child(row)
	if n_points > 0:
		var confirm := _make_button("Confirm  (-%d Motes)" % pending_cost)
		confirm.pressed.connect(_on_confirm)
		body.add_child(confirm)
		var cancel := _make_button("Discard")
		cancel.pressed.connect(func():
			pending.clear()
			_refresh_empower())
		body.add_child(cancel)
	body.add_child(_make_back_button(func():
		pending.clear()
		_show_main()))
	_focus_first()


func _style_stat_row(row: Button, stat: String, cur: int, delta: int, ded: int) -> void:
	if ded > 0:
		row.text = "%s    %d  >  %d" % [STAT_TITLES[stat], cur, cur - ded]
		row.add_theme_color_override("font_color", REDUCE)
		row.add_theme_color_override("font_disabled_color", REDUCE)
	elif delta > 0:
		row.text = "%s    %d  >  %d" % [STAT_TITLES[stat], cur, cur + delta]
		row.add_theme_color_override("font_color", IMPROVE)
	else:
		row.text = "%s    %d" % [STAT_TITLES[stat], cur]


func _on_stat_pressed(stat: String) -> void:
	pending[stat] = pending.get(stat, 0) + 1
	_refresh_empower()


func _on_confirm() -> void:
	var n_points := 0
	for v in pending.values():
		n_points += v
	if player.motes < pending_cost:
		_set_msg("Not enough Motes.")
		return
	player.motes -= pending_cost
	player.motes_changed.emit(player.motes)
	player.level += n_points
	for stat in pending:
		# change_stat enforces the 0-floor with held debt — reductions
		# past 0 pin the stat and absorb future increases.
		player.change_stat(stat, pending[stat])
		if OPPOSED.has(stat):
			var opp: String = OPPOSED[stat]
			player.change_stat(opp, -int(pending[stat]) / 2)
	pending.clear()
	player.apply_stats()
	_set_msg("You feel the starlight settle into your bones.")
	_refresh_empower()


func _on_exit() -> void:
	state = "closed"
	exit_requested.emit()


# --- widgets -------------------------------------------------------------------

func _set_msg(text: String) -> void:
	msg.text = text


func _make_back_button(cb: Callable) -> Button:
	var b := _make_button("Back")
	b.pressed.connect(cb)
	return b


func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_stylebox_override("normal", _flat_style(Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", _flat_style(Color(0.55, 0.5, 0.3, 0.25)))
	b.add_theme_stylebox_override("focus", _flat_style(Color(0.8, 0.7, 0.44, 0.12)))
	b.add_theme_stylebox_override("pressed", _flat_style(Color(0.3, 0.3, 0.2, 0.3)))
	return b


func _make_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", PALE if size < 20 else GOLD)
	return l


func _flat_style(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(3)
	return sb


func _nyx_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = NYX_BG
	sb.border_color = Color(0.80, 0.70, 0.44, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	return sb


func _focus_first() -> void:
	await get_tree().process_frame
	var buttons := body.find_children("*", "Button", true, false)
	for b in buttons:
		if b is Button and not (b as Button).disabled:
			(b as Button).grab_focus()
			break

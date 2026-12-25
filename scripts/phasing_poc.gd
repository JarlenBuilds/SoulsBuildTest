## PhasingPoC — Rylm-shifting Souls-like combat PoC. Godot 4.8, 3D.
##
## Physics layers (project.godot):
##   1 = Base                (the Real Rylm — physical world)
##   2 = Rylm_Life           (growth and vitality, green)
##   3 = Rylm_Death          (death, decay, rot, blackened)
##   4 = Rylm_Substance      (stone/rock + energized matter, earthy red)
##   5 = Rylm_Spirit         (auras and the divine, white/yellow/blue)
##
## CORE DESIGN: the player's BODY never leaves Base. Physics and visuals
## stay in the Real Rylm. What shifts is the HITBOX (child Area3D) plus
## the body's collision MASK (so Rylm-only test geometry becomes solid
## only in its matching Rylm).
##
## Controls: Ctrl+Up Life, Ctrl+Down Death, Ctrl+Left Substance, Ctrl+Right
## Spirit. Tapping the combo for the Rylm you are IN returns you to the
## Real Rylm. Shift = ground dash (no i-frames). Q = lock-on toggle.
class_name PhasingPoC
extends Node3D

enum Rylm { REAL = 0, LIFE = 1, DEATH = 2, SUBSTANCE = 3, SPIRIT = 4 }

const BASE_BIT := 1
## Lock-on reach: half the length of the play space (40 m ground).
const LOCK_MAX_DISTANCE := 20.0
## Layers that can occlude an enemy from view (Base + Environment_Solid).
const OCCLUDER_MASK := 1 | 32
## How close the player must be to the Reality Tear to interact.
const TEAR_INTERACT_RANGE := 3.0

## Top-level mode: normal play vs. parked in the Reality Tear menu.
enum Mode { IN_GAME, TEAR }

## Screen-edge tint per Rylm. Alpha drives vignette strength.
const RYLM_EDGE_COLORS: Dictionary = {
	Rylm.REAL: Color(0.0, 0.0, 0.0, 0.0),
	Rylm.LIFE: Color(0.15, 0.75, 0.25, 0.5),
	Rylm.DEATH: Color(0.02, 0.0, 0.04, 0.75),
	Rylm.SUBSTANCE: Color(0.6, 0.25, 0.08, 0.5),
	Rylm.SPIRIT: Color(1.0, 0.92, 0.55, 0.45),
}

## Stamina liquid tint per Rylm — noticeable, not over the top.
const STAM_LIQUID_COLORS: Dictionary = {
	Rylm.REAL: Color(0.75, 0.65, 0.25, 1.0),      # muted yellow
	Rylm.LIFE: Color(1.0, 0.95, 0.72, 1.0),       # glowing whitish yellow
	Rylm.DEATH: Color(0.42, 0.36, 0.12, 1.0),    # dirty blackened yellow
	Rylm.SUBSTANCE: Color(0.72, 0.5, 0.16, 1.0),  # brownish yellow
	Rylm.SPIRIT: Color(1.0, 0.86, 0.32, 1.0),     # bright yellow
}

## Input action -> Rylm it enters (pressing the ACTIVE one returns to Real).
const RYLM_ACTIONS: Dictionary = {
	"rylm_life": Rylm.LIFE,
	"rylm_death": Rylm.DEATH,
	"rylm_substance": Rylm.SUBSTANCE,
	"rylm_spirit": Rylm.SPIRIT,
}

var current_rylm: Rylm = Rylm.REAL
## Current lock-on target (null when unlocked).
var lock_target: Node3D = null
var mode: Mode = Mode.IN_GAME
var _tear_orbit := 0.0
## The last Reality Tear the player used (bonfire to return to on death).
var last_tear: Node3D = null
var _dying := false

## Death overlay UI (built in code): black curtain + centered words.
var death_black: ColorRect
var death_text: Label

## ESC options menu + inventory (built in code). NOTE: preload + untyped
## — cross-class_name references don't resolve in headless runs.
const OptionsMenuScript := preload("res://scripts/options_menu.gd")
const InventoryUIScript := preload("res://scripts/inventory_ui.gd")
var options_menu
var inv_ui
## Equipment slots UI (bottom-left): weapon box + spell box.
var equip_weapon_box: Panel
var weapon_caption: Label
var spell_caption: Label
## Pause between weapon swaps (wheel spam guard; room for a swap anim).
const WEAPON_SWAP_COOLDOWN := 2.0
var _swap_cd := 0.0

## NOTE: intentionally untyped — cross-class_name references require the
## editor's global class cache, which headless runs don't build.
@onready var player = $Player
## The player's damage hitbox — child Area3D named "Hitbox".
@onready var hitbox: Area3D = $Player/Hitbox
## Screen-edge vignette (CanvasLayer > ColorRect with rylm_vignette shader).
@onready var vignette: ColorRect = $RylmVignette/VignetteRect
## HUD gauge: red health ring, blue mana arcs, yellow stamina ball.
@onready var gauge: ColorRect = $HUD/Gauge
## Camera rig — receives lock_target for auto-tracking.
@onready var camera_rig = $Player/CameraRig
## Lock-on X marker, reparented over the locked target.
@onready var lock_marker = $LockOnMarker
## The Reality Tear orbit camera; the active tear is whichever one the
## player interacted with (groups: "tears").
@onready var tear_menu = $TearMenu
var active_tear: Node3D = null
## Mote counter (bottom-right).
@onready var mote_label: Label = $HUD/MoteLabel
@onready var tear_cam: Camera3D = $TearCamRig/TearCam


## True once the title flow (creator + cutscene placeholder) completes.
var game_started := false


func _ready() -> void:
	add_to_group("game")
	# The title screen owns the front door: its flow ends with
	# game_started = true and the player unfrozen.
	var TitleScript := preload("res://scripts/title_screen.gd")
	var title: CanvasLayer = TitleScript.new()
	add_child(title)
	title.setup(self)
	# Body LAYER permanently stays Base (physics + visuals never shift).
	player.collision_layer = BASE_BIT
	player.collision_mask = BASE_BIT
	player.health_changed.connect(_on_health_changed)
	player.equipment_changed.connect(func() -> void:
		gauge.material.set_shader_parameter("glow_count", float(player.bolster_rank())))
	player.mana_changed.connect(_on_mana_changed)
	player.stamina_changed.connect(_on_stamina_changed)
	player.motes_changed.connect(_on_motes_changed)
	tear_menu.exit_requested.connect(_exit_tear)
	tear_menu.host = self
	mote_label.text = str(player.motes)
	last_tear = get_tree().get_first_node_in_group("tears")
	_build_death_overlay()
	_build_menus()
	_build_equip_ui()
	_build_boss_bar()
	for boss in get_tree().get_nodes_in_group("bosses"):
		_connect_boss(boss)
	_apply_rylm(Rylm.REAL)
	lock_marker.visible = false


func _unhandled_input(event: InputEvent) -> void:
	# The title screen owns input until its flow completes.
	if not game_started:
		return
	# ESC: options <-> inventory <-> close. The game never pauses.
	if event.is_action_pressed("ui_cancel"):
		if inv_ui.state == "open":
			inv_ui.close()
			_after_menu_closed()
		elif options_menu.state == "open":
			options_menu.close()
			_after_menu_closed()
		elif mode == Mode.IN_GAME and not _dying:
			_open_options()
		return
	if mode != Mode.IN_GAME or not player.input_enabled:
		return
	# Number keys 1-5: swap the active spell (HUD right box).
	for n in range(1, 6):
		if event.is_action_pressed("spell_%d" % n):
			player.active_spell_index = n - 1
			_update_spell_caption()
	# Mouse wheel: swap weapons (2 s pause between swaps — room for a swap
	# animation later, and no white-flash spam).
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _swap_cd <= 0.0:
			var prev_slot: String = player.active_weapon_slot
			player.swap_weapon()
			if player.active_weapon_slot != prev_slot:
				# Draw animation: belt for hip weapons, shoulder for back.
				if player.model and player.model.has_method("play_draw"):
					player.model.play_draw(
						"belt" if player.active_weapon_slot == "hip" else "shoulder")
				_flash_equip_box()
				_update_weapon_caption()
			_swap_cd = WEAPON_SWAP_COOLDOWN
	if event.is_action_pressed("interact"):
		var t: Node3D = _nearest_tear()
		if t != null:
			active_tear = t
			_enter_tear()
		return
	for action: String in RYLM_ACTIONS:
		if event.is_action_pressed(action):
			var target: Rylm = RYLM_ACTIONS[action]
			# Toggle: same combo exits back to the Real Rylm.
			_apply_rylm(Rylm.REAL if current_rylm == target else target)
			return
	if event.is_action_pressed("lock_on"):
		_toggle_lock_on()


func _physics_process(delta: float) -> void:
	# Mana economy: Rylms drain (discounted by the matching Rylm stat —
	# every 5 points shaves 0.2 mana/s off upkeep); the Real Rylm regens.
	if current_rylm != Rylm.REAL:
		if not player.consume_mana(delta * player.rylm_upkeep(current_rylm)):
			_apply_rylm(Rylm.REAL)
	else:
		player.regen_mana(delta)
	# Weapon-swap cooldown.
	_swap_cd = maxf(_swap_cd - delta, 0.0)
	# Fell out of the world (sandbox edge, glitches): force a death return.
	if mode == Mode.IN_GAME and player.global_position.y < -20.0:
		drown_player()


func _process(_delta: float) -> void:
	_update_lock_marker()
	if mode == Mode.TEAR:
		orbit_tear_camera(_delta)


func _nearest_tear():
	var best = null
	var best_d := TEAR_INTERACT_RANGE
	for t in get_tree().get_nodes_in_group("tears"):
		var d: float = player.global_position.distance_to(t.global_position)
		if d <= best_d:
			best = t
			best_d = d
	return best


# --- Reality Tear -----------------------------------------------------------

func _enter_tear() -> void:
	mode = Mode.TEAR
	last_tear = active_tear
	# Activating a Tear fully restores the character (vitals + mana cap);
	# future negative effects will be cleared here too.
	player.restore_vitals()
	# Resting at a Tear resurrects any fallen ETERNAL enemies.
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.get("eternal") == true and enemy.get("dead") == true \
				and enemy.has_method("reset"):
			enemy.reset()
	tear_menu.transition(func() -> void:
		# Under cover of the fade: hide the player, freeze them, hand the
		# camera to the tear orbit, open the menu.
		player.set_model_visible(false)
		player.velocity = Vector3.ZERO
		player.set_physics_process(false)
		player.input_enabled = false
		lock_marker.visible = false
		tear_cam.current = true
		tear_menu.open(player)
	)


func _exit_tear() -> void:
	tear_menu.close()
	tear_menu.transition(func() -> void:
		_restore_from_tear()
	)


func _restore_from_tear() -> void:
	player.set_model_visible(true)
	player.set_physics_process(true)
	player.input_enabled = true
	camera_rig.get_node("SpringArm3D/CameraOffset/Camera3D").current = true
	mode = Mode.IN_GAME


## Rylmwalk: teleport to another Reality Tear (called by the menu).
func rylmwalk_to(tear_node: Node3D) -> void:
	tear_menu.close()
	tear_menu.transition(func() -> void:
		player.global_position = tear_node.global_position + Vector3(2.5, 0.2, 0)
		player.velocity = Vector3.ZERO
		_restore_from_tear()
	)


## Destinations for the Rylmwalk menu: every tear except this one.
func get_rylmwalk_locations() -> Array:
	var out: Array = []
	for t in get_tree().get_nodes_in_group("tears"):
		if t != active_tear:
			out.append({"name": t.destination_name, "tear": t})
	return out


func orbit_tear_camera(delta: float) -> void:
	if active_tear == null:
		return
	_tear_orbit += 0.12 * delta
	tear_cam.global_position = active_tear.global_position \
		+ Vector3(sin(_tear_orbit) * 4.5, 2.0, cos(_tear_orbit) * 4.5)
	tear_cam.look_at(active_tear.global_position + Vector3.UP * 1.6)
	# Nudge the aim left so the tear sits right-of-center on screen.
	tear_cam.rotate_y(-0.32)


# --- Menus (ESC: options / inventory) ---------------------------------------

func _build_menus() -> void:
	options_menu = OptionsMenuScript.new()
	add_child(options_menu)
	options_menu.exit_requested.connect(func() -> void: get_tree().quit())
	options_menu.inventory_requested.connect(_open_inventory)
	inv_ui = InventoryUIScript.new()
	add_child(inv_ui)
	inv_ui.closed.connect(_after_menu_closed)


func _open_options() -> void:
	options_menu.open()
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _open_inventory() -> void:
	options_menu.close()
	inv_ui.open(player)


func _after_menu_closed() -> void:
	player.input_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Equipment slots UI (bottom-left) ----------------------------------------

func _build_equip_ui() -> void:
	var hud := $HUD
	# Two semi-transparent boxes flush with the corner, each with a small
	# text rectangle above it: left = weapon (fist for now), right = spell.
	equip_weapon_box = _equip_box(hud, 12.0, Color(0.02, 0.03, 0.08, 0.55))
	var fist := ColorRect.new()
	fist.material = _fist_material()
	fist.set_anchors_preset(Control.PRESET_FULL_RECT)
	fist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	equip_weapon_box.add_child(fist)
	weapon_caption = _equip_caption(hud, 12.0, "Fists")
	var spell_box := _equip_box(hud, 104.0, Color(0.02, 0.03, 0.08, 0.55))
	spell_caption = _equip_caption(hud, 104.0, "—")
	_update_spell_caption()


## The HUD right box shows the active spell (abbreviated to fit the
## rectangle), or the em-dash when empty.
func _update_spell_caption() -> void:
	if spell_caption == null:
		return
	var spell = player.active_spell()
	if spell == null:
		spell_caption.text = "—"
	else:
		spell_caption.text = spell.get("short", spell.get("name", "—"))


func _update_weapon_caption() -> void:
	# An empty slot always reads as Fists — the default weapon.
	weapon_caption.text = player.active_weapon_name()
	# The equipment-box icon changes with the active weapon.
	var icon_shader := "res://shaders/icon_fist.gdshader"
	match player.active_weapon_slot:
		"hip":
			icon_shader = "res://shaders/icon_dagger.gdshader"
		"back":
			icon_shader = "res://shaders/icon_greatsword.gdshader"
	for child in equip_weapon_box.get_children():
		if child is ColorRect:
			var sm := ShaderMaterial.new()
			sm.shader = load(icon_shader)
			child.material = sm


func _equip_box(parent: Node, x: float, bg: Color) -> Panel:
	var box := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.8, 0.7, 0.44, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	box.add_theme_stylebox_override("panel", sb)
	box.anchor_left = 0.0
	box.anchor_top = 1.0
	box.anchor_right = 0.0
	box.anchor_bottom = 1.0
	box.offset_left = x
	box.offset_top = -98.0
	box.offset_right = x + 80.0
	box.offset_bottom = -14.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _equip_caption(parent: Node, x: float, text: String) -> Label:
	var cap := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.55)
	sb.border_color = Color(0.8, 0.7, 0.44, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	cap.add_theme_stylebox_override("panel", sb)
	cap.anchor_left = 0.0
	cap.anchor_top = 1.0
	cap.anchor_right = 0.0
	cap.anchor_bottom = 1.0
	cap.offset_left = x
	cap.offset_top = -124.0
	cap.offset_right = x + 80.0
	cap.offset_bottom = -102.0
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cap)
	if text != "":
		var l := Label.new()
		l.text = text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# Cinzel on the HUD captions (fonts pass; UI otherwise as-shipped).
		l.add_theme_font_override("font", preload("res://references/fonts/Cinzel-Bold.ttf"))
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color(0.92, 0.90, 0.82))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		cap.add_child(l)
		return l
	return null


func _fist_material() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/icon_fist.gdshader")
	return sm


## White flash on the weapon box when the wheel swaps weapons.
func _flash_equip_box() -> void:
	var tw := create_tween()
	tw.tween_property(equip_weapon_box, "self_modulate", Color(2.5, 2.5, 2.5), 0.08)
	tw.tween_property(equip_weapon_box, "self_modulate", Color(1, 1, 1), 0.25)


# --- Boss health bar (top of screen) --------------------------------------------

var boss_bar: PanelContainer
var boss_bar_fill: ColorRect
var boss_bar_label: Label


func _build_boss_bar() -> void:
	boss_bar = PanelContainer.new()
	boss_bar.add_theme_stylebox_override("panel", _panel_style_dark())
	boss_bar.anchor_left = 0.5
	boss_bar.anchor_right = 0.5
	boss_bar.anchor_top = 0.0
	boss_bar.anchor_bottom = 0.0
	boss_bar.offset_left = -220.0
	boss_bar.offset_right = 220.0
	boss_bar.offset_top = 14.0
	boss_bar.offset_bottom = 54.0
	boss_bar.visible = false
	$HUD.add_child(boss_bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	boss_bar.add_child(v)
	boss_bar_label = Label.new()
	boss_bar_label.text = "Rylm Sentinel"
	boss_bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Cinzel on the boss name (fonts pass; UI otherwise as-shipped).
	boss_bar_label.add_theme_font_override("font", preload("res://references/fonts/Cinzel-Bold.ttf"))
	boss_bar_label.add_theme_font_size_override("font_size", 16)
	boss_bar_label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.82))
	v.add_child(boss_bar_label)
	var track := Panel.new()
	track.custom_minimum_size = Vector2(400, 12)
	track.add_theme_stylebox_override("panel", _panel_style_dark())
	v.add_child(track)
	boss_bar_fill = ColorRect.new()
	boss_bar_fill.color = Color(0.7, 0.15, 0.1)
	boss_bar_fill.anchor_left = 0.0
	boss_bar_fill.anchor_right = 0.0
	boss_bar_fill.anchor_top = 0.0
	boss_bar_fill.anchor_bottom = 0.0
	boss_bar_fill.offset_left = 0.0
	boss_bar_fill.offset_right = 400.0
	boss_bar_fill.offset_top = 0.0
	boss_bar_fill.offset_bottom = 12.0
	boss_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(boss_bar_fill)


func _panel_style_dark() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.04, 0.85)
	sb.border_color = Color(0.55, 0.15, 0.1, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	return sb


var _boss_connected := false


func _connect_boss(boss) -> void:
	if boss == null or not boss.has_signal("boss_health_changed") or _boss_connected:
		return
	_boss_connected = true
	boss.boss_health_changed.connect(_on_boss_health)
	boss.boss_died.connect(_hide_boss_bar)


func _on_boss_health(hp: int, max_hp: int) -> void:
	boss_bar.visible = hp > 0 and max_hp > 0
	boss_bar_fill.offset_right = 400.0 * float(hp) / float(max_hp)


func _hide_boss_bar() -> void:
	boss_bar.visible = false


## Key item 'Use' effects (called by the inventory UI).
func use_key_item(item: Dictionary) -> void:
	match item.get("use", ""):
		"return_to_tear":
			# Rylm Shard: fade home to the last-used Reality Tear.
			tear_menu.close()
			tear_menu.transition(func() -> void:
				if last_tear == null:
					last_tear = get_tree().get_first_node_in_group("tears")
				player.global_position = last_tear.global_position + Vector3(2.5, 0.2, 0)
				player.velocity = Vector3.ZERO)
		_:
			pass



func _build_death_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	death_black = ColorRect.new()
	death_black.color = Color(0, 0, 0)
	death_black.modulate.a = 0.0
	death_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(death_black)
	death_text = Label.new()
	death_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_text.modulate.a = 0.0
	death_text.add_theme_font_size_override("font_size", 96)
	death_text.add_theme_color_override("font_color", Color(0.85, 0.8, 0.55))
	layer.add_child(death_text)


## Centered overlay text with a dust-dissolve exit. Async; safe to ignore.
func _play_text(text: String, color: Color, size: int, hold: float) -> void:
	death_text.text = text
	death_text.add_theme_font_size_override("font_size", size)
	death_text.add_theme_color_override("font_color", color)
	death_text.scale = Vector2.ONE
	death_text.modulate = Color(color.r, color.g, color.b, 0.0)
	var tw := create_tween()
	tw.tween_property(death_text, "modulate:a", 1.0, 0.5)
	# Starlight shimmer while held.
	for i in 3:
		tw.tween_property(death_text, "modulate", Color(0.95, 0.95, 1.0, 1.0), hold / 6.0)
		tw.tween_property(death_text, "modulate", color, hold / 6.0)
	# Turn to dust: bloom outward and vanish.
	tw.tween_property(death_text, "scale", Vector2(1.25, 1.25), 0.8)
	tw.parallel().tween_property(death_text, "modulate:a", 0.0, 0.8)
	await tw.finished


## Player health hit zero (called from player.take_damage).
func player_died() -> void:
	_do_death(player.global_position)


## Environmental death (river pane, out-of-control watchdog, world fall).
## `death_pos` overrides where the effigy lands (e.g. the river bank).
func drown_player(death_pos := Vector3.INF) -> void:
	var pos: Vector3 = player.global_position if death_pos == Vector3.INF else death_pos
	_do_death(pos)


func _do_death(dpos: Vector3) -> void:
	if _dying:
		return
	_dying = true
	var dropped: int = player.motes
	# Strip the damage box and freeze the body — no knockback flinging
	# during the death animation.
	hitbox.collision_layer = 0
	hitbox.collision_mask = 0
	player.velocity = Vector3.ZERO
	player.input_enabled = false
	player.set_physics_process(false)
	mode = Mode.TEAR
	# Kneel + crackle...
	if player.model and player.model.has_method("play_death"):
		player.model.play_death()
	await get_tree().create_timer(1.0).timeout
	# ...then the singularity swallows the knight (spin + shrink).
	if player.model:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(player.model, "scale",
			Vector3(0.01, 0.01, 0.01), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(player.model, "rotation:y", player.model.rotation.y + TAU * 3.0, 0.9)
	# Fade to black, then the words.
	var fade := create_tween()
	fade.tween_property(death_black, "modulate:a", 1.0, 0.8)
	await fade.finished
	_play_text("Inane Relegatus", Color(0.85, 0.8, 0.55), 96, 2.4)
	await get_tree().create_timer(0.4).timeout
	# -- Under cover of black: the world resets --
	dpos.y = maxf(dpos.y, 0.35)
	_spawn_death_effigy(dpos, dropped)
	player.motes = 0
	player.motes_changed.emit(0)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.has_method("reset"):
			enemy.reset()
	# Respawn at the NEAREST tear to where the player fell.
	var t := _nearest_tear_to(dpos)
	player.global_position = t.global_position + Vector3(2.5, 0.2, 0)
	last_tear = t
	player.is_dead = false
	player.restore_vitals()
	if player.model and player.model.has_method("reset_after_death"):
		player.model.reset_after_death()
	player.set_physics_process(true)
	player.input_enabled = true
	camera_rig.get_node("SpringArm3D/CameraOffset/Camera3D").current = true
	mode = Mode.IN_GAME
	# Fade back in.
	var fade2 := create_tween()
	fade2.tween_property(death_black, "modulate:a", 0.0, 0.9)
	await fade2.finished
	_dying = false


func _nearest_tear_to(pos: Vector3) -> Node3D:
	var best: Node3D = last_tear
	var best_d := INF
	if best == null:
		best = get_tree().get_first_node_in_group("tears")
		return best
	for t in get_tree().get_nodes_in_group("tears"):
		var d: float = pos.distance_to(t.global_position)
		if d < best_d:
			best = t
			best_d = d
	return best


func _spawn_death_effigy(pos: Vector3, amount: int) -> void:
	if amount <= 0:
		return
	var e := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.55)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/tear.gdshader")
	q.material = sm
	e.mesh = q
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.position = pos
	e.set_script(preload("res://scripts/death_effigy.gd"))
	add_child(e)
	e.setup(amount)


## Brief pale-blue flash used when collecting a death effigy.
func flash_effigy_text() -> void:
	_play_text("temporum collapsa", Color(0.55, 0.75, 1.0), 54, 1.2)


func _on_motes_changed(new_motes: int) -> void:
	mote_label.text = str(new_motes)


# --- HUD --------------------------------------------------------------------

func _on_health_changed(new_health: int, max_health: int) -> void:
	gauge.material.set_shader_parameter("health_fill", float(new_health) / float(max_health))


func _on_stamina_changed(new_stamina: float) -> void:
	gauge.material.set_shader_parameter("stam_fill", new_stamina / player.max_stamina)


func _on_mana_changed(new_mana: float) -> void:
	# Bar i (consumption order, drawn clockwise from the top) covers
	# mana [MAX - 5*(i+1), MAX - 5*i]; fill0..3 wired now, 4..6 ready
	# for the level-up arc expansions.
	gauge.material.set_shader_parameter("bar_count", float(player.max_mana / player.MANA_BAR))
	gauge.material.set_shader_parameter("glow_count", float(player.bolster_rank()))
	var bars := mini(int(player.max_mana / player.MANA_BAR), 7)
	for i in bars:
		var lo: float = player.max_mana - player.MANA_BAR * float(i + 1)
		var frac := clampf((new_mana - lo) / player.MANA_BAR, 0.0, 1.0)
		gauge.material.set_shader_parameter("fill%d" % i, frac)


# --- Rylm shifting -----------------------------------------------------------

## Shift the HITBOX into a Rylm. Body stays in Base; its mask gains the
## Rylm bit so Rylm-only geometry is solid only in that Rylm.
func _apply_rylm(rylm: Rylm) -> void:
	current_rylm = rylm
	var rylm_bit := BASE_BIT if rylm == Rylm.REAL else 1 << rylm
	hitbox.collision_layer = rylm_bit
	hitbox.collision_mask = rylm_bit
	player.collision_mask = BASE_BIT if rylm == Rylm.REAL else BASE_BIT | rylm_bit
	player.rylm = rylm
	vignette.material.set_shader_parameter("edge_color", RYLM_EDGE_COLORS[rylm])
	gauge.material.set_shader_parameter("stam_color", STAM_LIQUID_COLORS[rylm])
	# Phase geometry (ruins, plant doors, Rylm platforms, pillar walls)
	# follows the player's Rylm.
	for geo in get_tree().get_nodes_in_group("phase_geometry"):
		if geo.has_method("apply_rylm"):
			geo.apply_rylm(rylm)
	_refresh_hitbox_pairs()


## Godot does not re-evaluate Area pairs when layers/masks change at
## runtime — toggle monitoring across a physics frame to force a rebuild,
## so shifting INTO (or out of) a Rylm hazard registers immediately.
func _refresh_hitbox_pairs() -> void:
	hitbox.set_deferred("monitoring", false)
	await get_tree().physics_frame
	hitbox.set_deferred("monitoring", true)


# --- Lock-on ----------------------------------------------------------------

func _toggle_lock_on() -> void:
	if lock_target != null:
		_release_lock()
	else:
		_acquire_lock()


func _release_lock() -> void:
	lock_target = null
	camera_rig.lock_target = null
	lock_marker.visible = false


func _acquire_lock() -> void:
	var best: Node3D = null
	var best_dist := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var e := enemy as Node3D
		if e == null or not is_instance_valid(e) or _is_dead(e):
			continue
		var dist: float = player.global_position.distance_to(e.global_position)
		if dist <= LOCK_MAX_DISTANCE and dist < best_dist and _has_line_of_sight(e):
			best = e
			best_dist = dist
	lock_target = best
	camera_rig.lock_target = best
	lock_marker.visible = best != null


## Retarget when the locked enemy dies or leaves validity; drop the lock
## when nothing eligible remains.
func _check_lock_target() -> void:
	if lock_target == null:
		return
	if not is_instance_valid(lock_target) or _is_dead(lock_target):
		_acquire_lock()


func _is_dead(enemy: Node) -> bool:
	# Dormant until enemies gain health/death; future-proofs retargeting.
	return enemy.get("dead") == true


## Unobstructed ray from the player's head to the enemy.
func _has_line_of_sight(enemy: Node3D) -> bool:
	var from: Vector3 = player.global_position + Vector3.UP * 1.4
	var to := enemy.global_position + Vector3.UP * 1.2
	var exclude: Array[RID] = [player.get_rid(), enemy.get_rid()]
	var query := PhysicsRayQueryParameters3D.create(from, to, OCCLUDER_MASK, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _update_lock_marker() -> void:
	_check_lock_target()
	if lock_target == null:
		lock_marker.visible = false
		return
	lock_marker.visible = true
	lock_marker.global_position = lock_target.global_position + Vector3.UP * 2.3
	var cam := get_viewport().get_camera_3d()
	if cam:
		# Billboard: keep the X flat toward the camera.
		lock_marker.look_at(cam.global_position)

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


func _ready() -> void:
	add_to_group("game")
	# Body LAYER permanently stays Base (physics + visuals never shift).
	player.collision_layer = BASE_BIT
	player.collision_mask = BASE_BIT
	player.health_changed.connect(_on_health_changed)
	player.mana_changed.connect(_on_mana_changed)
	player.stamina_changed.connect(_on_stamina_changed)
	player.motes_changed.connect(_on_motes_changed)
	tear_menu.exit_requested.connect(_exit_tear)
	tear_menu.host = self
	mote_label.text = "Motes: %d" % player.motes
	last_tear = get_tree().get_first_node_in_group("tears")
	_apply_rylm(Rylm.REAL)
	lock_marker.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if mode != Mode.IN_GAME:
		return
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
	# Mana economy: Rylms drain; the Real Rylm regens (player handles the
	# 1 s regen delay and the cap). Running dry forces a return to Real.
	if current_rylm != Rylm.REAL:
		if not player.consume_mana(delta * player.RYLM_DRAIN_RATE):
			_apply_rylm(Rylm.REAL)
	else:
		player.regen_mana(delta)
	# Fell out of the world (sandbox edge, glitches): force a death return.
	if mode == Mode.IN_GAME and player.global_position.y < -20.0:
		drown_player()


## Death state: fade to black, return the player to the last-used Tear.
func drown_player() -> void:
	if _dying or mode != Mode.IN_GAME:
		return
	_dying = true
	tear_menu.transition(func() -> void:
		if last_tear == null:
			last_tear = get_tree().get_first_node_in_group("tears")
		player.global_position = last_tear.global_position + Vector3(2.5, 0.2, 0)
		player.velocity = Vector3.ZERO
		player.in_water = false
		_dying = false
	)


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


func _on_motes_changed(new_motes: int) -> void:
	mote_label.text = "Motes: %d" % new_motes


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

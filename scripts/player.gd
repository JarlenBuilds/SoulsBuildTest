## Player — greybox CharacterBody3D for the Rylm PoC.
## Armored-weight feel: heavy gravity, momentum-locked jumps (no air
## steering — leaps of faith commit), and a ground dash (Shift) that is
## pure repositioning with NO invulnerable frames.
## Body stays on the Base layer forever; Rylm shifting is handled by
## PhasingPoC via the "Hitbox" child Area3D.
## Scene layout expected:
##   Player (CharacterBody3D, player.gd)
##     +- CollisionShape3D
##     +- PlayerMesh (MeshInstance3D)
##     +- Hitbox (Area3D + CollisionShape3D — the thing that phases)
##     +- CameraRig (Node3D, camera_rig.gd) -> SpringArm3D -> Camera3D
class_name PhasePlayer
extends CharacterBody3D

## Emitted whenever health changes. Consumers read the fraction for UI.
signal health_changed(health: int, max_health: int)
## Emitted whenever mana changes.
signal mana_changed(mana: float)

## Armored, heavy movement tuning — light jog in armor.
const SPEED := 5.0
## ~2x jump height vs the old 4.0 (height scales with velocity squared:
## 4.0 * sqrt(2) ~= 5.66, rounded up against the 1.9x gravity multiplier).
const JUMP_SPEED := 5.7
const GRAVITY_MULT := 1.9
const ACCEL := 10.0

## Dash: burst of speed in the input direction. No i-frames — if an
## attack shares your Rylm it lands; evade by shifting Rylms instead.
const DASH_SPEED := 11.0
const DASH_TIME := 0.22
const DASH_COOLDOWN := 0.8

## Knockback when struck: lofted AWAY from the strike point, hard enough
## to clear the attacker's damage volume — no death spirals.
const KNOCKBACK_SPEED := 9.0
const KNOCKBACK_UP := 4.5
const KNOCKBACK_TIME := 0.4

const MAX_HEALTH := 50

## Mana: 20 total, four 5-mana bars. Being in a Rylm costs 1 per 2 s;
## the physical world regens 1 per 3 s after a 1 s pause — but only up
## to the regen cap (see mana_cap()).
const MAX_MANA := 20.0
const MANA_BAR := 5.0
const RYLM_DRAIN_RATE := 0.5
const MANA_REGEN_RATE := 1.0 / 3.0
const MANA_REGEN_DELAY := 1.0
## Dipping up to a quarter-bar into the next bar keeps it recoverable.
const MANA_GRACE_QUARTER := 1.25

var health := MAX_HEALTH
var mana := MAX_MANA
## Cumulative mana consumed (never reduced by regen) — sets the regen cap.
var _mana_consumed := 0.0
var _regen_delay := 0.0

var _dash_timer := 0.0
var _dash_cd := 0.0
var _knockback_timer := 0.0
var _flash_tween: Tween

@onready var mesh: MeshInstance3D = $PlayerMesh


func _ready() -> void:
	add_to_group("player")


func _physics_process(delta: float) -> void:
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	# Heavier gravity: armored characters should fall like they weigh something.
	velocity.y += get_gravity().y * GRAVITY_MULT * delta

	if _knockback_timer > 0.0:
		# Being knocked back: control suspended so the shove isn't
		# cancelled by input and the player lands clear of the attacker.
		_knockback_timer -= delta
		move_and_slide()
		return

	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED

	if _dash_timer > 0.0:
		# Mid-dash: keep the burst velocity, ignore input and steering.
		_dash_timer -= delta
		move_and_slide()
		return

	if is_on_floor():
		if Input.is_action_just_pressed("dash") and _dash_cd == 0.0:
			_start_dash()
			move_and_slide()
			return
		var target := _move_dir() * SPEED
		velocity.x = move_toward(velocity.x, target.x, ACCEL)
		velocity.z = move_toward(velocity.z, target.z, ACCEL)
	# Airborne (non-dash): momentum is LOCKED. No air steering — the leap
	# commits to the direction and distance it left the ground with.
	move_and_slide()


## Camera-relative WASD unit direction (Vector3.ZERO when idle).
func _move_dir() -> Vector3:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir == Vector2.ZERO:
		return Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var cam_basis := cam.global_transform.basis
	var forward := -cam_basis.z
	var right := cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	# NOTE: get_vector yields -1 for "up"/W, so flip the Y axis —
	# multiplying forward by raw input_dir.y inverted W/S.
	return (forward * -input_dir.y + right * input_dir.x).normalized()


func _start_dash() -> void:
	_dash_timer = DASH_TIME
	_dash_cd = DASH_COOLDOWN
	var dir := _move_dir()
	if dir == Vector3.ZERO:
		# No input: dash along current movement, else camera-forward.
		var flat := Vector3(velocity.x, 0, velocity.z)
		var cam := get_viewport().get_camera_3d()
		var fallback := -cam.global_transform.basis.z if cam else global_transform.basis.z
		dir = flat.normalized() if flat.length() > 0.1 else fallback
	velocity.x = dir.x * DASH_SPEED
	velocity.z = dir.z * DASH_SPEED


## Called by enemies/areas that land a hit on this player.
func take_damage(amount: int, from_position: Vector3) -> void:
	health = maxi(health - amount, 0)
	health_changed.emit(health, MAX_HEALTH)
	# Knockback: shoved AWAY from the strike point, lofted like a
	# backwards jump — far enough to exit the attacker's damage volume.
	var away := global_position - from_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -global_transform.basis.z
	velocity = away * KNOCKBACK_SPEED + Vector3.UP * KNOCKBACK_UP
	_knockback_timer = KNOCKBACK_TIME
	_dash_timer = 0.0
	_flash_red()


## Brief red flash across the character model — the only damage feedback
## on the model itself (no damage numbers).
func _flash_red() -> void:
	var mat := mesh.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	var orig := mat.albedo_color
	mat.albedo_color = Color(1.0, 0.12, 0.12)
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(mat, "albedo_color", orig, 0.45)


## --- Mana -----------------------------------------------------------------

## Spend mana (Rylm upkeep). Returns false when the pool ran dry — the
## caller forces a return to the physical world.
func consume_mana(amount: float) -> bool:
	_regen_delay = MANA_REGEN_DELAY
	if mana <= 0.0:
		return false
	mana = maxf(mana - amount, 0.0)
	_mana_consumed += amount
	mana_changed.emit(mana)
	return mana > 0.0


## Regain mana while in the physical world, after the regen delay.
func regen_mana(delta: float) -> void:
	if _regen_delay > 0.0:
		_regen_delay -= delta
		return
	var cap := mana_cap()
	if mana < cap:
		mana = minf(mana + MANA_REGEN_RATE * delta, cap)
		mana_changed.emit(mana)


## The regen cap, derived from TOTAL consumption so far:
##  - k full bars consumed, r spent into the current bar.
##  - r <= quarter: current bar still recoverable — cap refills up to the
##    top of the last fully consumed bar ("filled one of those bars").
##  - r > quarter: current bar committed — cap is where that bar began.
## e.g. consumed 10.0 -> cap 15; consumed 11.3 -> cap 10.
func mana_cap() -> float:
	if _mana_consumed <= 0.0:
		return MAX_MANA
	var k := int(_mana_consumed / MANA_BAR)  # floor: full bars consumed
	var r := fmod(_mana_consumed, MANA_BAR)
	var cap := MAX_MANA - float(k) * MANA_BAR + MANA_BAR if r <= MANA_GRACE_QUARTER \
		else MAX_MANA - float(k) * MANA_BAR
	return clampf(cap, 0.0, MAX_MANA)

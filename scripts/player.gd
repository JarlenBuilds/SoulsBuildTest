## Player — greybox CharacterBody3D for the Rylm PoC.
## Armored-weight feel: slower top speed, heavy gravity multiplier,
## sluggish air control — movement should feel like it carries mass.
## Body stays on the Base layer forever; Rylm shifting is handled by
## PhasingPoC via the "Hitbox" child Area3D.
## Scene layout expected:
##   Player (CharacterBody3D, player.gd)
##     +- CollisionShape3D
##     +- MeshInstance3D
##     +- Hitbox (Area3D + CollisionShape3D — the thing that phases)
##     +- CameraRig (Node3D, camera_rig.gd) -> SpringArm3D -> Camera3D
class_name PhasePlayer
extends CharacterBody3D

## Armored, heavy movement tuning — light jog in armor.
const SPEED := 5.0
## ~2x jump height vs the old 4.0 (height scales with velocity squared:
## 4.0 * sqrt(2) ~= 5.66, rounded up against the 1.9x gravity multiplier).
const JUMP_SPEED := 5.7
const GRAVITY_MULT := 1.9
const ACCEL := 10.0
const AIR_ACCEL := 3.0

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	# Heavier gravity: armored characters should fall like they weigh something.
	velocity.y += get_gravity().y * GRAVITY_MULT * delta
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED
	# WASD is camera-relative.
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam and input_dir != Vector2.ZERO:
		var cam_basis := cam.global_transform.basis
		var forward := -cam_basis.z
		var right := cam_basis.x
		forward.y = 0.0
		right.y = 0.0
		# NOTE: get_vector yields -1 for "up"/W, so flip the Y axis —
		# multiplying forward by raw input_dir.y inverted W/S.
		target = (forward * -input_dir.y + right * input_dir.x).normalized() * SPEED
	# Weighty acceleration: slow to start, slower still in the air.
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, target.x, accel)
	velocity.z = move_toward(velocity.z, target.z, accel)
	move_and_slide()

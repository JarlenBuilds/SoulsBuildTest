## CameraRig — third-person mouse-look around the player.
## Parent this Node3D at head height on the player; it owns yaw, the
## SpringArm3D child owns pitch, camera sits at the arm's end.
## Esc releases the mouse.
class_name CameraRig
extends Node3D

@export var mouse_sensitivity := 0.003
## Pitch limits: NEGATIVE pitch = camera raised above, looking down at the player.
@export var pitch_min := -1.1
@export var pitch_max := 0.2
## true = mouse up looks up (inverted from default pull-down look-down).
@export var invert_pitch := true

## When set, the rig auto-tracks this node (lock-on); mouse-look pauses.
var lock_target: Node3D = null

var _pitch := -0.3

@onready var spring: SpringArm3D = $SpringArm3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spring.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if lock_target == null or not is_instance_valid(lock_target):
		return
	# Swing the rig to face the target, keeping a slightly raised view.
	var dir := lock_target.global_position - global_position
	var desired_yaw := atan2(dir.x, dir.z) + PI
	var desired_pitch := clampf(
		atan2(dir.y, Vector2(dir.x, dir.z).length()) - 0.3, pitch_min, pitch_max
	)
	rotation.y = lerp_angle(rotation.y, desired_yaw, 8.0 * delta)
	_pitch = lerpf(_pitch, desired_pitch, 8.0 * delta)
	spring.rotation.x = _pitch


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and lock_target == null:
		rotate_y(-event.relative.x * mouse_sensitivity)
		var dir := 1.0 if invert_pitch else -1.0
		_pitch = clampf(_pitch + dir * event.relative.y * mouse_sensitivity, pitch_min, pitch_max)
		spring.rotation.x = _pitch
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

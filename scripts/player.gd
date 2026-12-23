## Player — minimal CharacterBody3D shell for the phasing PoC.
## Body stays on the Base layer forever (physics + visuals);
## phase shifting is handled by PhasingPoC via the "Hitbox" child Area3D.
## Scene layout expected:
##   Player (CharacterBody3D, player.gd)
##     +- CollisionShape3D
##     +- MeshInstance3D (visual medium — always visible, always Base)
##     +- Hitbox (Area3D + CollisionShape3D — the thing that phases)
class_name PhasePlayer
extends CharacterBody3D

const SPEED := 6.0

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	move_and_slide()

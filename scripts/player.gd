## Player — minimal CharacterBody2D movement shell for the phasing PoC.
## Collision layer/mask are driven by PhasingPoC (parent), not set here.
class_name PhasePlayer
extends CharacterBody2D

const SPEED := 220.0

func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

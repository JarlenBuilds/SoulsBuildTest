## PhaseGate — PoC geometry that only exists in one phase.
## Walking into a wall of it blocks you until you phase to match.
class_name PhaseGate
extends StaticBody2D

@export var phase: PhasingPoC.Phase = PhasingPoC.PHASE_1

func _ready() -> void:
	var phase_bit := 1 << phase
	collision_layer = PhasingPoC.WORLD_SHARED_BIT | phase_bit
	collision_mask = 0

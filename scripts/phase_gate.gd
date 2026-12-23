## PhaseGate — a zone that only registers in one phase.
##
## Hitbox-only interpretation: the player's body is always in Base, so
## phase-exclusive SOLID walls can't block the body without also
## blocking every phase. Instead PhaseGate is an Area3D trigger/hazard
## (damage field, phase-locked pickup, etc.) that only fires when the
## player's Hitbox shares its phase layer.
##
## For phase-exclusive solid geometry, you'd need a second physics body
## variant — noted as a follow-up design question, not in this PoC.
class_name PhaseGate
extends Area3D

@export var phase: PhasingPoC.Phase = PhasingPoC.PHASE_1

func _ready() -> void:
	var phase_bit := 1 << phase
	collision_layer = phase_bit
	collision_mask = phase_bit

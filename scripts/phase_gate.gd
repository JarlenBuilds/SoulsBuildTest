## PhaseGate — a zone that only registers in one Rylm.
##
## Hitbox-only interpretation: the player's body is always in Base, so
## Rylm-exclusive SOLID walls can't block the body without also blocking
## every Rylm. Instead PhaseGate is an Area3D trigger/hazard (damage
## field, Rylm-locked pickup, etc.) that only fires when the player's
## Hitbox shares its Rylm layer.
##
## Note: Rylm-exclusive solid geometry IS possible via the body-mask
## pattern used for the test walls — see PhasingPoC._apply_rylm.
class_name PhaseGate
extends Area3D

@export var rylm: PhasingPoC.Rylm = PhasingPoC.Rylm.LIFE

func _ready() -> void:
	var rylm_bit := PhasingPoC.BASE_BIT if rylm == PhasingPoC.Rylm.REAL else 1 << rylm
	collision_layer = rylm_bit
	collision_mask = rylm_bit

## PhaseEnemy — stub enemy that exists in exactly one phase.
## Set `phase` in the inspector; _ready wires the collision bits.
class_name PhaseEnemy
extends CharacterBody2D

@export var phase: PhasingPoC.Phase = PhasingPoC.PHASE_1
@export var speed := 90.0

@onready var target: Node2D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	add_to_group("enemies")
	var phase_bit := 1 << phase
	# Exists in World_Shared + its own phase; only threatens the same phase.
	collision_layer = PhasingPoC.WORLD_SHARED_BIT | phase_bit
	collision_mask = PhasingPoC.WORLD_SHARED_BIT | phase_bit


func _physics_process(_delta: float) -> void:
	if target == null:
		return
	velocity = (target.global_position - global_position).normalized() * speed
	move_and_slide()

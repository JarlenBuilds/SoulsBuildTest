## PhaseEnemy — enemy that attacks in exactly one phase.
## Its body navigates the Base world like everything else; its ATTACK
## volume lives on its phase layer, so it can only overlap the player's
## Hitbox when the player's hitbox occupies that same phase — and never
## while the player is phased out.
class_name PhaseEnemy
extends CharacterBody3D

@export var phase: PhasingPoC.Phase = PhasingPoC.PHASE_1
@export var speed := 3.0
@export var attack_damage := 10.0

@onready var target: Node3D = get_tree().get_first_node_in_group("player")
## Attack volume — expected as a child Area3D named "AttackArea".
@onready var attack_area: Area3D = $AttackArea

var _hit_available := true


func _ready() -> void:
	add_to_group("enemies")
	# Body navigates the Base world...
	collision_layer = PhasingPoC.BASE_BIT
	collision_mask = PhasingPoC.BASE_BIT
	# ...but its ATTACK registers only in its phase layer.
	var phase_bit := 1 << phase
	attack_area.collision_layer = phase_bit
	attack_area.collision_mask = phase_bit
	attack_area.body_entered.connect(_on_attack_hit)


func _physics_process(_delta: float) -> void:
	if target == null:
		return
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if to_target.length() > 1.5:
		velocity.x = to_target.normalized().x * speed
		velocity.z = to_target.normalized().z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	move_and_slide()


## Fires when the player's phased Hitbox overlaps our attack volume
## while sharing the same phase layer.
func _on_attack_hit(_body: Node) -> void:
	if _hit_available:
		_hit_available = false
		print("Player hit for %d damage (enemy attacking in phase %d)" % [attack_damage, phase])
		get_tree().create_timer(1.0).timeout.connect(func(): _hit_available = true)

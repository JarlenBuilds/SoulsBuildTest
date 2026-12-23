## RealityTear — the shimmering rift and our bonfire equivalent.
## Visual-only node (no collision): sways like smoke when the player
## brushes past. Interaction (E) is handled by PhasingPoC.
extends MeshInstance3D

## Name shown in Rylmwalk menus for this destination.
@export var destination_name := "Testing_arena"

@onready var _mat: ShaderMaterial = get_active_material(0)


func _ready() -> void:
	add_to_group("tears")


func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or _mat == null:
		return
	# Player within 4 m stirs the tear.
	var near := clampf(1.0 - global_position.distance_to(p.global_position) / 4.0, 0.0, 1.0)
	_mat.set_shader_parameter("sway_amt", near)

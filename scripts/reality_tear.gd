## RealityTear — the Rylm2 reference made real: a jagged galaxy shard
## with a molten rim, pouring light into a glowing pool on the floor,
## ember sparks, and a cool violet-blue light on everything around.
## Visual-only node (no collision): sways like smoke when the player
## brushes past. Interaction (E) is handled by PhasingPoC.
extends MeshInstance3D

## Name shown in Rylmwalk menus for this destination.
@export var destination_name := "Testing_arena"

@onready var _mat: ShaderMaterial = get_active_material(0)

const PoolShader := preload("res://shaders/tear_pool.gdshader")


func _ready() -> void:
	add_to_group("tears")
	# The shard: taller and wider than the old slit.
	if mesh is QuadMesh:
		mesh.size = Vector2(2.4, 4.0)
	_build_pool()
	_build_light()
	_build_embers()


## The glowing pool on the ground beneath the tear.
func _build_pool() -> void:
	var pool := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.6, 2.6)
	var pm := ShaderMaterial.new()
	pm.shader = PoolShader
	plane.material = pm
	pool.mesh = plane
	pool.position = Vector3(0, -0.97, 0)
	add_child(pool)


## Cool violet-blue light: the tear lights its surroundings like the
## reference — cold galaxy tones with warm rim accents.
func _build_light() -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(0.62, 0.52, 1.0)
	light.omni_range = 7.0
	light.light_energy = 2.0
	light.shadow_enabled = false
	light.position = Vector3(0, 0.2, 0.3)
	add_child(light)
	# Warm ember accent near the rim.
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.55, 0.2)
	warm.omni_range = 3.5
	warm.light_energy = 0.9
	warm.shadow_enabled = false
	warm.position = Vector3(0, 0.6, 0.3)
	add_child(warm)


## Ember sparks drifting off the molten rim.
func _build_embers() -> void:
	var parts := CPUParticles3D.new()
	parts.amount = 26
	parts.lifetime = 2.4
	parts.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	parts.emission_sphere_radius = 0.7
	parts.direction = Vector3(0, 1, 0)
	parts.spread = 40.0
	parts.gravity = Vector3(0, 0.6, 0)
	parts.initial_velocity_min = 0.2
	parts.initial_velocity_max = 0.7
	parts.scale_amount_min = 0.03
	parts.scale_amount_max = 0.08
	parts.color = Color(1.0, 0.6, 0.25)
	parts.position = Vector3(0, 0.4, 0.15)
	add_child(parts)


func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or _mat == null:
		return
	# Player within 4 m stirs the tear.
	var near := clampf(1.0 - global_position.distance_to(p.global_position) / 4.0, 0.0, 1.0)
	_mat.set_shader_parameter("sway_amt", near)

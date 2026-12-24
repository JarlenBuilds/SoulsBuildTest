## TotemTrap — a Rylm-bound pillar that lobs simple projectiles at the
## player while they stand in that totem's Rylm. The totem itself only
## exists (visible) in its Rylm; its shots only bite the player's hitbox
## while they are shifted there.
extends Node3D

## The Rylm (1-4) this totem lives in.
@export var rylm_index := 2
@export var fire_interval := 2.0
@export var damage := 5
@export var range := 14.0

var _t := 0.0
var _game: Node
var _mat: StandardMaterial3D


func _ready() -> void:
	_game = get_tree().get_first_node_in_group("game")
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.55
	cyl.height = 2.2
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.3, 0.15, 0.35)
	_mat.emission_enabled = true
	_mat.emission = Color(0.4, 0.15, 0.5)
	cyl.material = _mat
	mesh.mesh = cyl
	add_child(mesh)


func _physics_process(delta: float) -> void:
	# The totem only lives in its Rylm.
	var visible_in_rylm: bool = _game != null and _game.get("current_rylm") == rylm_index
	visible = visible_in_rylm
	if not visible_in_rylm or _game == null or _game.player == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	if global_position.distance_to(_game.player.global_position) > range:
		return
	_t = fire_interval
	_fire()


func _fire() -> void:
	var player = _game.player
	var dir: Vector3 = (player.global_position + Vector3.UP * 1.0
		- (global_position + Vector3.UP * 2.2)).normalized()
	var bolt := Area3D.new()
	bolt.collision_layer = 0
	# Mask only the player's HITBOX in this totem's Rylm — Real-space
	# players pass through untouched.
	bolt.collision_mask = 1 << rylm_index
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.3
	cs.shape = sph
	bolt.add_child(cs)
	var mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.3, 0.8)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.3, 0.8)
	sm.material = mat
	mesh.mesh = sm
	bolt.add_child(mesh)
	get_parent().add_child(bolt)
	bolt.global_position = global_position + Vector3.UP * 2.2
	# Fly a straight 18 m flight, then fade.
	var origin: Vector3 = bolt.global_position
	var flight_dir := dir
	var tw := create_tween()
	tw.tween_method(func(dist: float) -> void:
		if is_instance_valid(bolt):
			bolt.global_position = origin + flight_dir * dist, 0.0, 18.0, 1.0)
	tw.tween_callback(bolt.queue_free)
	bolt.area_entered.connect(func(area: Area3D) -> void:
		if area != null and area.get_parent() is Node3D \
				and (area.get_parent() as Node3D).is_in_group("player"):
			(area.get_parent() as Node3D).take_damage(damage, bolt.global_position)
			bolt.queue_free())

## AxeTrap — a pendulum blade swinging side to side under a ceiling
## pivot. The blade damages the player on contact (with a short
## per-victim cooldown so a graze isn't instadeath).
extends Node3D

@export var damage := 8
@export var swing_speed := 1.1
@export var swing_angle := 1.2

var _pivot: Node3D
var _arm: Node3D
var _blade_area: Area3D
var _t := 0.0
var _victim_cooldown := 0.0


func _ready() -> void:
	# Pivot at the ceiling, arm hanging, blade at the bottom.
	_pivot = Node3D.new()
	add_child(_pivot)
	_arm = MeshInstance3D.new()
	var beam := BoxMesh.new()
	beam.size = Vector3(0.25, 4.0, 0.25)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.2, 0.16)
	beam.material = mat
	_arm.mesh = beam
	_arm.position = Vector3(0, -2.0, 0)
	_pivot.add_child(_arm)
	var head := MeshInstance3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(1.6, 1.4, 0.25)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.55, 0.55, 0.6)
	bmat.metallic = 0.7
	blade.material = bmat
	head.mesh = blade
	head.position = Vector3(0, -4.2, 0)
	_pivot.add_child(head)
	_blade_area = Area3D.new()
	_blade_area.collision_layer = 0
	_blade_area.collision_mask = 1
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.1
	cs.shape = sph
	_blade_area.add_child(cs)
	_blade_area.position = Vector3(0, -4.2, 0)
	_pivot.add_child(_blade_area)
	_blade_area.body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	_t += delta * swing_speed
	_pivot.rotation.z = sin(_t) * swing_angle
	_victim_cooldown = maxf(_victim_cooldown - delta, 0.0)


func _on_body(body: Node3D) -> void:
	if _victim_cooldown > 0.0 or not body.is_in_group("player"):
		return
	_victim_cooldown = 1.0
	body.take_damage(damage, _blade_area.global_position)

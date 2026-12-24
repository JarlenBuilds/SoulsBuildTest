## SpellProjectile — bolt/shard flight: travels its maximum distance
## unless it hits a target (Pierce continues through). Homing steers
## toward the lock target with a limited turn rate. Rylm-school
## immunity: never harms a being aligned with the spell's own school.
extends Area3D

const SPEED := 24.0
const TURN_RATE := 2.5  # rad/s homing steering

var dir := Vector3.FORWARD
var damage := 0
var school := "Void"
var max_dist := 50.0
var travelled := 0.0
var homing := false
var pierce := false
var target: Node3D = null
var _hit: Array = []


func setup(origin: Vector3, direction: Vector3, dmg: int, dist: float,
		school_: String, lock_target, is_homing: bool, is_pierce: bool) -> void:
	global_position = origin
	dir = direction.normalized()
	damage = dmg
	max_dist = dist
	school = school_
	homing = is_homing and lock_target != null and is_instance_valid(lock_target)
	pierce = is_pierce
	target = lock_target
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	# Limited-steer homing toward the lock target.
	if homing and target != null and is_instance_valid(target):
		var want := (target.global_position + Vector3.UP * 1.0
			- global_position).normalized()
		dir = dir.slerp(want, minf(TURN_RATE * delta, 1.0)).normalized()
	var step := SPEED * delta
	global_position += dir * step
	travelled += step
	if travelled >= max_dist:
		queue_free()


func _on_body(body: Node3D) -> void:
	if body.is_in_group("player") or not body.has_method("take_damage"):
		return
	# Rylm-school immunity (Void hits everything).
	if body.get("rylm_alignment") == school:
		return
	if body in _hit:
		return
	_hit.append(body)
	body.take_damage(damage, global_position)
	if not pierce:
		queue_free()

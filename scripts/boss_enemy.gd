## BossBrute — our first real enemy: a huge one-armed construct. Sees
## the player in Real and two Rylms (Life/Death), blind in Substance and
## Spirit. Dormant until the player enters its room. Attacks:
##  1. HEAVY SLAM — telegraphed windup, the arm TRACKS the player for a
##     few seconds, locks position, then slams. The FIST is the damage
##     volume. Misses build frustration.
##  2. SPIN — after too many slams whiff, it slams its side and spins a
##     few full rotations, fist sweeping.
## The fist registers in Real + the two sighted Rylms, so shifting to a
## blind Rylm dodges both sight and steel. Eternal: respawns at Tear
## rests. Drops the Rylm Shard key item on death.
extends StaticBody3D

@export var max_health := 300
@export var damage := 15
@export var sight_rylms: Array[int] = [0, 1, 2]  # Real, Life, Death
@export var eternal := true
@export var track_time := 2.6
@export var slam_radius := 5.0
## Arena interior bounds [x_min, x_max, z_min, z_max] — the boss stays
## active only while the player is inside them.
@export var room_bounds: Array = []

enum State { DORMANT, IDLE, WINDUP, TRACKING, SLAMMING, SPINNING, RECOVERING, DEAD }

var health: int = max_health
var state: State = State.DORMANT
## Compatibility with the enemy reset/rest systems (reads `dead`).
var dead := false
## How many whiffed slams before a rampage — re-rolled after every spin.
var _spin_threshold := 3
var _game: Node
var _player = null
var _t := 0.0
var _misses := 0
var _spin_rotations := 0.0  # FLOAT — an int here eats the per-frame fraction and the spin never ends
var _target_pos := Vector3.ZERO
var _fist_area: Area3D
var _fist_mat: StandardMaterial3D
var _body_mat: StandardMaterial3D
var _shoulder: Node3D
var _fist: Node3D
var _initial_pos: Vector3
signal boss_health_changed(hp: int, max_hp: int)
signal boss_died


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	_game = get_tree().get_first_node_in_group("game")
	_initial_pos = global_position
	collision_layer = 1
	collision_mask = 0
	_build_body()
	# Register with the controller for the HUD health bar.
	if _game != null and _game.has_method("_connect_boss"):
		_game._connect_boss(self)


func _build_body() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.28, 0.26, 0.3)
	_fist_mat = StandardMaterial3D.new()
	_fist_mat.albedo_color = Color(0.4, 0.32, 0.28)
	# A big hittable body — without this the player's strikes pass
	# straight through.
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.2, 5.4, 2.2)
	cs.shape = shape
	cs.position = Vector3(0, 2.7, 0)
	add_child(cs)
	# Torso: a massive slab.
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(3.2, 4.2, 2.2)
	tm.material = _body_mat
	torso.mesh = tm
	torso.position = Vector3(0, 2.8, 0)
	add_child(torso)
	# Head lump.
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.3, 1.1, 1.1)
	hm.material = _body_mat
	head.mesh = hm
	head.position = Vector3(0, 5.5, 0)
	add_child(head)
	# A single eye that flares when it sees you.
	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.2
	em.height = 0.4
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(0.9, 0.2, 0.1)
	emat.emission_enabled = true
	emat.emission = Color(0.9, 0.2, 0.1)
	em.material = emat
	eye.mesh = em
	eye.position = Vector3(0, 5.5, -0.6)
	add_child(eye)
	# Stumpy legs.
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(1.1, 1.4, 1.2)
		lm.material = _body_mat
		leg.mesh = lm
		leg.position = Vector3(side * 0.85, 0.7, 0)
		add_child(leg)
	# THE ARM: shoulder pivot -> long arm -> heavy fist. The reach
	# covers a good slice of the arena floor.
	_shoulder = Node3D.new()
	_shoulder.position = Vector3(2.2, 4.6, 0)
	add_child(_shoulder)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.7, 3.4, 0.7)
	am.material = _body_mat
	arm.mesh = am
	arm.position = Vector3(0, -1.7, 0)
	_shoulder.add_child(arm)
	_fist = Node3D.new()
	_fist.position = Vector3(0, -3.9, 0)
	_shoulder.add_child(_fist)
	var fist_mesh := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.7, 1.7, 1.7)
	fm.material = _fist_mat
	fist_mesh.mesh = fm
	_fist.add_child(fist_mesh)
	_fist_area = Area3D.new()
	_fist_area.collision_layer = 0
	_fist_area.collision_mask = 1
	var fcs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.7
	fcs.shape = sph
	_fist_area.add_child(fcs)
	_fist_area.body_entered.connect(_on_fist_body)
	_fist.add_child(_fist_area)


## Player enters the room — wake up (called by the corridor's trigger).
func activate() -> void:
	if state == State.DORMANT:
		state = State.IDLE
		boss_health_changed.emit(health, max_health)


func can_see() -> bool:
	if _player == null or _game == null:
		return false
	return _game.get("current_rylm") in sight_rylms


func _physics_process(delta: float) -> void:
	# The controller registers itself in its own _ready — later than ours.
	if _game == null:
		_game = get_tree().get_first_node_in_group("game")
	if _player == null and _game != null:
		_player = _game.player
	if state in [State.DORMANT, State.DEAD]:
		return
	# Room discipline: leave the arena and the Sentinel goes back to
	# sleep (and its health bar with it).
	if not room_bounds.is_empty() and _player != null:
		var pp: Vector3 = _player.global_position
		if pp.x < room_bounds[0] or pp.x > room_bounds[1] \
				or pp.z < room_bounds[2] or pp.z > room_bounds[3]:
			state = State.DORMANT
			_shoulder.rotation.x = 0.0
			boss_health_changed.emit(0, max_health)
			return
	_t += delta
	var to_player: Vector3 = _player.global_position - global_position if _player != null \
		else Vector3.ZERO
	match state:
		State.IDLE:
			_shoulder.rotation.x = lerpf(_shoulder.rotation.x, 0.0, 3.0 * delta)
			_face(delta, to_player)
			if can_see() and to_player.length() < 17.0:
				state = State.WINDUP
				_t = 0.0
				_telegraph()
		State.WINDUP:
			# Arm rises — the windup telegraph.
			_shoulder.rotation.x = lerpf(_shoulder.rotation.x, -2.1, 2.5 * delta)
			_face(delta, to_player)
			if _t > 1.2:
				state = State.TRACKING
				_t = 0.0
		State.TRACKING:
			# Track the player for a few seconds...
			_face(delta, to_player)
			_arm_aim(to_player)
			if _t >= track_time:
				# ...then LOCK the position and commit.
				_target_pos = _player.global_position
				_target_pos.y = 0.0
				state = State.SLAMMING
				_t = 0.0
		State.SLAMMING:
			# The slam itself: arm whips down onto the locked spot.
			_shoulder.rotation.x = lerpf(_shoulder.rotation.x, 1.35, 14.0 * delta)
			if _t > 0.35:
				_resolve_slam()
		State.SPINNING:
			rotate_y(7.0 * delta)
			_shoulder.rotation.x = 1.1
			_spin_rotations += 7.0 * delta
			if _spin_rotations >= TAU * 2.5:
				# Spin over: RESET the missed-hit counter and re-roll the
				# rampage threshold, regardless of whether it landed.
				_misses = 0
				_spin_threshold = randi_range(2, 4)
				_fist_mat.emission = Color(0.0, 0.0, 0.0)
				state = State.RECOVERING
				_t = 0.0
		State.RECOVERING:
			# Brief recovery after the rampage: the arm winds down and
			# the boss catches its bearings before resuming the normal
			# idle -> slam rotation (no immediate re-trigger).
			_shoulder.rotation.x = lerpf(_shoulder.rotation.x, 0.0, 2.0 * delta)
			_face(delta, to_player)
			if _t > 1.2:
				state = State.IDLE
				_t = 0.0


func _face(delta: float, to_player: Vector3) -> void:
	if to_player.length() < 0.5:
		return
	var want := atan2(to_player.x, to_player.z)
	rotation.y = lerp_angle(rotation.y, want, 3.0 * delta)


func _arm_aim(to_player: Vector3) -> void:
	# Keep the shoulder roughly aimed over the player while tracking.
	var planar := Vector3(to_player.x, 0, to_player.z)
	var reach: float = clampf(planar.length(), 1.0, 4.5)
	_shoulder.rotation.x = lerpf(_shoulder.rotation.x, -1.6 - reach * 0.1, 3.0 * get_physics_process_delta_time())


## RED flicker on the fist — the "get ready" tell.
func _telegraph() -> void:
	var tw := create_tween().set_loops(3)
	tw.tween_property(_fist_mat, "emission", Color(0.9, 0.15, 0.05), 0.15)
	tw.tween_property(_fist_mat, "emission", Color(0.0, 0.0, 0.0), 0.15)


## The fist lands: does it catch anyone in Real + the sighted Rylms?
func _resolve_slam() -> void:
	_fist_mat.emission = Color(0.0, 0.0, 0.0)
	var hit_anyone := false
	if _player != null:
		var fist_pos: Vector3 = _fist.global_position
		var in_radius: bool = _player.global_position.distance_to(fist_pos) < slam_radius
		if in_radius and can_see():
			_player.take_damage(damage, fist_pos)
			hit_anyone = in_radius
	# Misses count ATTEMPTS SINCE THE LAST HIT — a landed slam clears
	# the frustration meter entirely.
	if hit_anyone:
		_misses = 0
		state = State.IDLE
		_t = 0.0
		return
	_misses += 1
	if _misses >= _spin_threshold:
		# Frustrated after (a random few) missed slams: sweep the room
		# with a spinning rampage, then settle back into slams.
		_misses = 0
		_spin_threshold = randi_range(2, 4)
		_spin_rotations = 0.0
		state = State.SPINNING
		_t = 0.0
		_fist_mat.emission = Color(0.9, 0.5, 0.05)
		return
	state = State.IDLE
	_t = 0.0


## Spin damage rides the fist area while SPINNING.
func _on_fist_body(body: Node3D) -> void:
	if body.is_in_group("player") and state == State.SPINNING and can_see():
		body.take_damage(int(damage * 0.6), _fist.global_position)


func take_damage(amount: int, _from: Vector3) -> void:
	if state == State.DEAD:
		return
	health = maxi(health - amount, 0)
	boss_health_changed.emit(health, max_health)
	_body_mat.albedo_color = Color(0.55, 0.15, 0.15)
	var tw := create_tween()
	tw.tween_property(_body_mat, "albedo_color", Color(0.28, 0.26, 0.3), 0.3)
	if health <= 0:
		_die()


func _die() -> void:
	state = State.DEAD
	dead = true
	boss_died.emit()
	# Leave behind the Rylm Shard.
	if _player != null:
		_player.key_items.append({
			"name": "Rylm Shard",
			"branch": "Key Item",
			"description": "A sliver of somewhere else, warm to the touch. "
				+ "Use it to return to the last Reality Tear.",
			"tint": Color(0.5, 0.6, 0.9),
			"use": "return_to_tear",
		})
	visible = false
	collision_layer = 0
	_fist_area.monitoring = false


## Eternal reset (Tear rest).
func reset() -> void:
	state = State.DORMANT
	dead = false
	health = max_health
	global_position = _initial_pos
	visible = true
	collision_layer = 1
	rotation = Vector3.ZERO
	_misses = 0
	boss_health_changed.emit(health, max_health)

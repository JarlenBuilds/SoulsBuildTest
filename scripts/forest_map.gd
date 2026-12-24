## ForestMap — the first real test grounds, built procedurally at
## runtime: a muddy, dank pine forest under an oppressive mist, reached
## by walking up the sandbox exit ramp. A winding dirt road hemmed in by
## tall pines, thorn shrubs and fallen logs, cut through by a
## fast-flowing river with a stepping-stone crossing and a downstream
## death pane, ending in a large circular clearing (future boss arena)
## ... its own Reality Tear.
##
## @tool: the forest also renders as a preview inside the Godot editor.
## Runtime-only logic (river current, player references, the death pane)
## is guarded with Engine.is_editor_hint(), and _ready clears any
## previously generated children first so reloading/saving the scene
## never stacks duplicate trees.
@tool
class_name ForestMap
extends Node3D

const MUD := Color(0.21, 0.15, 0.09)
const ROAD := Color(0.30, 0.22, 0.13)
const BARK := Color(0.14, 0.09, 0.06)
const NEEDLE := Color(0.04, 0.09, 0.05)
const SHRUB := Color(0.06, 0.10, 0.04)
const THORN := Color(0.10, 0.07, 0.04)
const WATER := Color(0.08, 0.16, 0.20)
const ROCK := Color(0.28, 0.28, 0.30)
const FALLEN := Color(0.20, 0.13, 0.08)

## Road geometry: winds eastward through the forest.
const RIVER_X := 120.0
const ARENA_CENTER := Vector3(205, 0, 5)
const ARENA_RADIUS := 26.0
## Where the death pane returns the player (just before the river).
const REST_POINT := Vector3(112.0, 1.0, -13.0)

var _rng := RandomNumberGenerator.new()
var _player
var _in_water := false
var _water_time := 0.0
var _water_entry_pos := Vector3.ZERO
var _dying := false


func _ready() -> void:
	_rng.seed = 20261223
	# Idempotent preview: free any children a previous editor load
	# generated before rebuilding, so nothing stacks on reload/save.
	for child in get_children():
		if child != null and is_instance_valid(child):
			child.free()
	# The player does not exist while editing — only resolve at runtime.
	if not Engine.is_editor_hint() and is_inside_tree() and get_tree() != null:
		_player = get_tree().get_first_node_in_group("player")
	_build_environment()
	_build_entry_plateau()
	_build_ground()
	_build_river()
	_build_road()
	_build_forest()
	_build_arena()
	_build_tear()


func _physics_process(delta: float) -> void:
	# Runtime only: the river current and the out-of-control watchdog
	# must not run while editing the scene.
	if Engine.is_editor_hint():
		return
	# River current: shove anyone in the water downstream (+Z).
	if _in_water and _player and not _dying:
		var push: float = (8.0 - _player.velocity.z) * 6.0
		_player.velocity.z += push * delta
		_player.velocity.x *= 1.0 - 3.0 * delta
		# Out-of-control watchdog: sliding/falling with no control for more
		# than 7 s (pinned against a log, stuck, washed) = death state.
		_water_time += delta
		if _water_time > 7.0:
			_death()
	else:
		_water_time = 0.0


# --- builders ----------------------------------------------------------------

func _mud_material(c: Color) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/ground_mud.gdshader")
	sm.set_shader_parameter("base_color", c)
	return sm


func _mat(c: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material,
		layer := 33, collide := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = layer
	body.collision_mask = 0
	parent.add_child(body)
	if collide:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	return body


func _box_mesh(size: Vector3, mat: Material) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	return b


func _build_environment() -> void:
	# Dark night sky + near-zero base volumetric fog; the forest itself
	# gets a dense local FogVolume so the mist stays hemmed in there.
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.05, 0.06, 0.08)
	env.ambient_light_energy = 1.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.005
	env.volumetric_fog_albedo = Color(0.25, 0.3, 0.35)
	we.environment = env
	add_child(we)
	var fv := FogVolume.new()
	fv.size = Vector3(190, 34, 170)
	fv.position = Vector3(140, 10, 0)
	var fm := FogMaterial.new()
	fm.density = 0.06
	fm.albedo = Color(0.30, 0.34, 0.38)
	fv.material = fm
	add_child(fv)


func _build_entry_plateau() -> void:
	# Landing where the sandbox ramp ends (top ~3.94), then a slope down
	# to the forest floor.
	var mud := _mat(MUD)
	_box(self, Vector3(14, 0.5, 12), Vector3(34, 3.7, 0), mud)
	var slope := _box(self, Vector3(17, 0.4, 12), Vector3(49, 1.9, 0), mud)
	slope.rotation = Vector3(0, 0, -0.24)


func _build_ground() -> void:
	# Forest floor in two slabs with an 8 m gap where the river runs.
	# Textured mud so it reads as wet dirt, not flat boxes.
	_box(self, Vector3(66, 1.0, 170), Vector3(83, -0.5, 0), _mud_material(MUD))
	_box(self, Vector3(106, 1.0, 170), Vector3(177, -0.5, 0), _mud_material(MUD))


func road_z(x: float) -> float:
	# The winding road's center line.
	return 18.0 * sin(x / 22.0) + 6.0 * sin(x / 7.3)


func _build_road() -> void:
	# Dirt ribbon following the winding center line, from the slope's base
	# to the arena. Slightly lighter, textured mud.
	var road_mat := _mud_material(ROAD)
	for i in range(60, 200, 4):
		# Skip segments over the river — no phantom walkways above water.
		if absf(float(i) + 2.0 - RIVER_X) < 6.0:
			continue
		var z := road_z(float(i))
		var seg := MeshInstance3D.new()
		seg.mesh = _box_mesh(Vector3(4.6, 0.06, 5.4), road_mat)
		seg.position = Vector3(float(i) + 2.0, 0.03, z)
		var dz := road_z(float(i) + 4.0) - z
		seg.rotation.y = -atan2(-dz, 4.0)
		add_child(seg)


func _pine(parent: Node3D, pos: Vector3, height: float, trunk_r := 0.45) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 33
	body.collision_mask = 0
	parent.add_child(body)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = trunk_r + 0.15
	cyl.height = height
	cs.shape = cyl
	body.add_child(cs)
	var bark := MeshInstance3D.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = trunk_r * 0.6
	trunk.bottom_radius = trunk_r * 1.15
	trunk.radial_segments = 7
	trunk.height = height * 0.48
	trunk.material = _mat(BARK)
	bark.mesh = trunk
	bark.position = Vector3(0, height * 0.24, 0)
	body.add_child(bark)
	# Stacked needle cones: WIDEST at the bottom of the foliage,
	# tapering narrower toward the top — proper pine silhouette.
	var cones := 4
	for c in cones:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 3.0 - 0.55 * float(c)
		cm.radial_segments = 8
		cm.height = height * 0.26
		cm.material = _mat(NEEDLE)
		cone.mesh = cm
		cone.position = Vector3(0, height * (0.40 + 0.185 * float(c)), 0)
		body.add_child(cone)


func _shrub(parent: Node3D, pos: Vector3, r: float, thorny := false) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 33
	body.collision_mask = 0
	parent.add_child(body)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = r
	cs.shape = sph
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.4
	sm.material = _mat(THORN if thorny else SHRUB)
	mi.mesh = sm
	mi.position.y = r * 0.2
	body.add_child(mi)
	# A few spikes on thorn bushes.
	if thorny:
		for k in 3:
			var spike := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.08, r * 1.6, 0.08)
			sb.material = _mat(THORN)
			spike.mesh = sb
			spike.position = Vector3(_rng.randf_range(-r, r), r * 0.7, _rng.randf_range(-r, r))
			spike.rotation = Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5))
			body.add_child(spike)


func _fallen_log(pos: Vector3, length := 7.0, yaw := 0.0, tilt := 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation = Vector3(0, yaw, tilt)
	body.collision_layer = 33
	body.collision_mask = 0
	add_child(body)
	# FLAT-TOP box collision so players can balance and walk the log,
	# instead of rolling off a rounded cylinder surface.
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length, 0.9, 0.8)
	cs.shape = box
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.45
	m.bottom_radius = 0.45
	m.height = length
	m.material = _mat(FALLEN)
	mi.mesh = m
	mi.rotation = Vector3(PI / 2, 0, 0)
	body.add_child(mi)


func _rock(parent: Node3D, pos: Vector3, r: float, flat := false) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 33
	body.collision_mask = 0
	parent.add_child(body)
	var cs := CollisionShape3D.new()
	var mi := MeshInstance3D.new()
	if flat:
		# Flat-topped boulder: cylinder collision + mesh, standable.
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = r * 1.6
		cs.shape = cyl
		var cm := CylinderMesh.new()
		cm.top_radius = r * 0.9
		cm.bottom_radius = r * 1.1
		cm.height = r * 1.6
		cm.material = _mat(ROCK)
		mi.mesh = cm
	else:
		var sph := SphereShape3D.new()
		sph.radius = r
		cs.shape = sph
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.3
		sm.material = _mat(ROCK)
		mi.mesh = sm
		mi.position.y = -r * 0.25
	body.add_child(cs)
	body.add_child(mi)


func _build_river() -> void:
	# A channel cut north-south across the forest floor at RIVER_X.
	# Sunken bed + banks + water plane + current area + death pane.
	_box(self, Vector3(8, 0.4, 170), Vector3(RIVER_X, -1.4, 0), _mat(Color(0.12, 0.09, 0.06)))
	# No flat bank squares — the floor slabs simply end at the channel and
	# the sunken bed catches anyone who falls in. Cross via stones or log.
	# Water plane (visual only; the current Area sits on top).
	var water := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(7.4, 0.05, 170)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = WATER
	wmat.roughness = 0.15
	wmat.metallic = 0.2
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.albedo_color.a = 0.8
	wm.material = wmat
	water.mesh = wm
	water.position = Vector3(RIVER_X, -1.05, 0)
	add_child(water)
	# Current: detect the player, drag them downstream.
	var current := Area3D.new()
	current.position = Vector3(RIVER_X, -0.2, 0)
	add_child(current)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.4, 1.6, 170)
	cs.shape = box
	current.add_child(cs)
	current.body_entered.connect(_on_water_entered)
	current.body_exited.connect(_on_water_exited)
	# Death pane further downstream.
	var pane := Area3D.new()
	pane.position = Vector3(RIVER_X, -0.6, 62)
	add_child(pane)
	var pcs := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(10, 3.0, 6)
	pcs.shape = pbox
	pane.add_child(pcs)
	pane.body_entered.connect(_on_death_pane)
	# Stepping stones at the road crossing.
	var rz := road_z(RIVER_X)
	for k in 6:
		_rock(self, Vector3(RIVER_X - 3.2 + 1.28 * k, -0.55, rz + _rng.randf_range(-0.7, 0.7)), 0.55 + _rng.randf_range(0.0, 0.15))
	# Mid-river boulder with a flat top — a landing to leap across to,
	# nestled downstream of the crossing.
	_rock(self, Vector3(RIVER_X, -0.9, rz + 7.0), 1.3, true)
	_rock(self, Vector3(RIVER_X + 0.8, -1.1, rz + 7.9), 0.6)
	_rock(self, Vector3(RIVER_X - 0.9, -1.1, rz + 6.2), 0.7)
	# The fallen tree CRACKED when it struck the boulder: two halves
	# bent down around the rock from either bank, tilted toward it.
	_fallen_log(Vector3(RIVER_X - 3.1, -0.35, rz + 7.0), 5.4, 0.0, 0.10)
	_fallen_log(Vector3(RIVER_X + 3.1, -0.35, rz + 7.0), 5.4, 0.0, -0.10)


func _on_water_entered(body: Node3D) -> void:
	if Engine.is_editor_hint() or _player == null or body != _player:
		return
	if not _in_water:
		# Remember where they fell in — the death effigy lands here, on
		# the bank, rather than mid-current.
		_water_entry_pos = body.global_position
	_in_water = true
	_player.in_water = true


func _on_water_exited(body: Node3D) -> void:
	if Engine.is_editor_hint() or _player == null or body != _player:
		return
	_in_water = false
	_player.in_water = false


func _on_death_pane(body: Node3D) -> void:
	if Engine.is_editor_hint() or _player == null or body != _player:
		return
	_death()


## Fade to black and return the player to the last-used Reality Tear.
func _death() -> void:
	if _dying or Engine.is_editor_hint():
		return
	_dying = true
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		_dying = false
		return
	var game := tree.get_first_node_in_group("game")
	if game and game.has_method("drown_player"):
		# Full death mechanics: the effigy lands where they fell in.
		game.drown_player(_water_entry_pos)
	# Re-arm once the player is out of the water.
	var timer := tree.create_timer(3.0)
	timer.timeout.connect(func():
		_dying = false
		_water_time = 0.0)


func _build_forest() -> void:
	# Pines and shrubs fill everything except: the road corridor, the
	# river, the arena, and the entry corridor.
	for x in range(58, 198, 7):
		for z in range(-80, 81, 7):
			var px := float(x) + _rng.randf_range(-2.5, 2.5)
			var pz := float(z) + _rng.randf_range(-2.5, 2.5)
			var road_d := absf(pz - road_z(px))
			var river_d := absf(px - RIVER_X)
			var arena_d := (Vector2(px, pz) - Vector2(ARENA_CENTER.x, ARENA_CENTER.z)).length()
			if road_d < 4.6 or river_d < 6.0 or arena_d < ARENA_RADIUS + 8.5:
				continue
			var roll := _rng.randf()
			if roll < 0.55:
				_pine(self, Vector3(px, 0, pz), _rng.randf_range(15.0, 22.0))
			elif roll < 0.8:
				_shrub(self, Vector3(px, 0, pz), _rng.randf_range(1.0, 1.8))
			else:
				_shrub(self, Vector3(px, 0, pz), _rng.randf_range(0.8, 1.4), true)
	# Dense thorn walls flanking the road so players keep to the path.
	for x in range(60, 196, 5):
		var z := road_z(float(x))
		if absf(x - RIVER_X) < 8.0:
			continue
		_shrub(self, Vector3(float(x), 0, z - 4.6), 1.3, true)
		_shrub(self, Vector3(float(x), 0, z + 4.6), 1.3, true)
	# Fallen trees to hop over along the road.
	_fallen_log(Vector3(78, 0.45, road_z(78.0) + 2.0), 6.0, 0.15)
	_fallen_log(Vector3(96, 0.45, road_z(96.0) + 2.5), 5.0, -0.3)
	_fallen_log(Vector3(150, 0.45, road_z(150.0) + 2.0), 6.5, 0.2)
	_fallen_log(Vector3(172, 0.45, road_z(172.0) + 3.0), 5.0, -0.1)


func _build_arena() -> void:
	# Circular clearing in an old impact crater: packed-earth floor ringed
	# by high, uneven, jagged rock walls (two staggered rings of tilted
	# slabs + rubble) instead of trees.
	var floor_mat := _mat(Color(0.26, 0.19, 0.12))
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = ARENA_RADIUS
	cyl.bottom_radius = ARENA_RADIUS
	cyl.height = 0.08
	cyl.material = floor_mat
	disc.mesh = cyl
	disc.position = Vector3(ARENA_CENTER.x, 0.05, ARENA_CENTER.z)
	add_child(disc)
	# Two staggered rock rings: tall jagged slabs, random tilt/yaw so the
	# crater feels broken and ancient, never a smooth circle.
	for ring in 2:
		var base_r := ARENA_RADIUS + 2.5 + 2.5 * float(ring)
		var slots := 16 + ring * 5
		var a := _rng.randf_range(0.0, 0.3)
		for k in slots:
			a += TAU / float(slots) + _rng.randf_range(-0.06, 0.06)
			var r := base_r + _rng.randf_range(-1.5, 1.5)
			var pos := Vector3(ARENA_CENTER.x + cos(a) * r, 0.0,
					ARENA_CENTER.z + sin(a) * r)
			var h := _rng.randf_range(5.0, 9.5) * (1.0 - 0.25 * float(ring))
			var w := _rng.randf_range(3.0, 6.0)
			var d := _rng.randf_range(2.5, 4.5)
			var slab := _box(self, Vector3(w, h, d),
					pos + Vector3(0, h * 0.38, 0), _mat(ROCK))
			slab.rotation = Vector3(
				_rng.randf_range(-0.12, 0.12),
				_rng.randf_range(0.0, PI),
				_rng.randf_range(-0.18, 0.18))
			# Rubble at the slab's foot.
			if _rng.randf() < 0.6:
				_rock(self, pos + Vector3(
					_rng.randf_range(-2.0, 2.0), -0.4,
					_rng.randf_range(-2.0, 2.0)),
					_rng.randf_range(0.7, 1.4))


func _build_tear() -> void:
	# The clearing's own Reality Tear — Rylmwalk back to the sandbox.
	var tear := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 3.6)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/tear.gdshader")
	q.material = sm
	tear.mesh = q
	tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tear.position = Vector3(ARENA_CENTER.x, 1.8, ARENA_CENTER.z)
	tear.script = preload("res://scripts/reality_tear.gd")
	add_child(tear)
	tear.set("destination_name", "Forest_clearing")
	var prompt := Label3D.new()
	prompt.text = "[E]"
	prompt.position = Vector3(0, 2.3, 0.05)
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.modulate = Color(1, 0.9, 0.5, 1)
	prompt.font_size = 64
	prompt.outline_size = 12
	tear.add_child(prompt)
	# A ring of stones to mark the shrine.
	for k in 8:
		var ang := TAU * k / 8.0
		_rock(self, Vector3(ARENA_CENTER.x + cos(ang) * 3.0, 0.1,
				ARENA_CENTER.z + sin(ang) * 3.0), 0.4)

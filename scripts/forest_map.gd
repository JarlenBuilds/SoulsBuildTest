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

const MUD := Color(0.13, 0.095, 0.06)
const ROAD := Color(0.185, 0.135, 0.08)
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
	_build_huntmaster_party()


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
	# Overcast green-grey sky (the concept art's oppressive cover) with
	# a nebula bleeding through the gaps, plus compatibility-safe
	# distance fog. A faint moon lights the mist from above.
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky_overcast.gdshader")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.12, 0.13)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.075, 0.09, 0.10)
	env.fog_density = 0.008
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.005
	env.volumetric_fog_albedo = Color(0.25, 0.3, 0.35)
	we.environment = env
	add_child(we)
	add_to_group("env")
	# (No FogVolume: "fog" shader volumes are unsupported by the
	# compatibility renderer and fall back to a giant grey box that
	# swallows the camera. The mist billboards carry the atmosphere.)
	# Moonlight: cold, dim, steep — the concept's pale top light.
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.68)
	moon.light_energy = 0.35
	moon.rotation = Vector3(-0.9, 0.6, 0)
	moon.shadow_enabled = true
	add_child(moon)
	_build_mist()


## Drifting mist billboards — big soft quads that sell the thick air
## (volumetric fog is unavailable in the compatibility renderer).
func _build_mist() -> void:
	var mist_shader := preload("res://shaders/mist_quad.gdshader")
	for i in 16:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(_rng.randf_range(18.0, 34.0), _rng.randf_range(6.0, 10.0))
		var sm := ShaderMaterial.new()
		sm.shader = mist_shader
		sm.set_shader_parameter("drift", _rng.randf_range(0.0, TAU))
		q.material = sm
		m.mesh = q
		m.position = Vector3(_rng.randf_range(60, 200), _rng.randf_range(2.0, 7.0),
			_rng.randf_range(-70, 70))
		m.rotation.y = _rng.randf_range(0.0, PI)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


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
	_box(self, Vector3(62, 1.0, 170), Vector3(85, -0.5, 0), _mud_material(MUD))
	_box(self, Vector3(102, 1.0, 170), Vector3(179, -0.5, 0), _mud_material(MUD))


func road_z(x: float) -> float:
	# The winding road's center line.
	return 18.0 * sin(x / 22.0) + 6.0 * sin(x / 7.3)


func _build_road() -> void:
	# Dirt ribbon following the winding center line, from the slope's base
	# to the arena. Slightly lighter, textured mud.
	var road_mat := _mud_material(ROAD)
	for i in range(60, 200, 4):
		# Skip segments over the river — no phantom walkways above water.
		if absf(float(i) + 2.0 - RIVER_X) < 9.5:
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
	sph.radius = r * 0.9
	cs.shape = sph
	body.add_child(cs)
	# A cluster of dark needle cones — reads as bramble/thorn from any
	# angle instead of a smooth dome.
	var cones := 5 + int(r * 3.0)
	for k in cones:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = _rng.randf_range(r * 0.22, r * 0.45)
		cm.height = _rng.randf_range(r * 1.1, r * 2.2)
		cm.radial_segments = 6
		cm.material = _mat(THORN if thorny else SHRUB)
		cone.mesh = cm
		var ang := TAU * _rng.randf()
		var rr := _rng.randf_range(0.0, r * 0.6)
		cone.position = Vector3(cos(ang) * rr, cm.height * 0.4,
			sin(ang) * rr)
		cone.rotation = Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(0, PI),
			_rng.randf_range(-0.35, 0.35))
		body.add_child(cone)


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
		sm.radial_segments = 6 + int(_rng.randf_range(0, 3))
		sm.rings = 4
		sm.material = _mat(ROCK if _rng.randf() > 0.4 else Color(0.20, 0.23, 0.19))
		mi.mesh = sm
		mi.position.y = -r * 0.25
		mi.rotation = Vector3(_rng.randf_range(0, PI), _rng.randf_range(0, PI), 0)
	body.add_child(cs)
	body.add_child(mi)


func _build_river() -> void:
	# A wide, deep channel cut north-south at RIVER_X. Crossing: one big
	# fallen trunk laid bank to bank (flat-topped, walkable) and a large
	# flat boulder as a second hop. The current still drags swimmers.
	var bed_w := 14.0
	_box(self, Vector3(bed_w, 0.4, 170), Vector3(RIVER_X, -1.9, 0), _mat(Color(0.10, 0.075, 0.05)))
	# Water plane (visual only; the current Area sits on top).
	var water := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(bed_w - 1.6, 0.05, 170)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = WATER
	wmat.roughness = 0.12
	wmat.metallic = 0.25
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.albedo_color.a = 0.82
	wm.material = wmat
	water.mesh = wm
	water.position = Vector3(RIVER_X, -1.35, 0)
	add_child(water)
	# Current: detect the player, drag them downstream.
	var current := Area3D.new()
	current.position = Vector3(RIVER_X, -0.6, 0)
	add_child(current)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(bed_w - 1.6, 1.6, 170)
	cs.shape = box
	current.add_child(cs)
	current.body_entered.connect(_on_water_entered)
	current.body_exited.connect(_on_water_exited)
	# Death pane further downstream.
	var pane := Area3D.new()
	pane.position = Vector3(RIVER_X, -1.0, 62)
	add_child(pane)
	var pcs := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(14, 3.0, 6)
	pcs.shape = pbox
	pane.add_child(pcs)
	pane.body_entered.connect(_on_death_pane)
	# THE CROSSING: one massive fallen trunk, bank to bank, with a flat
	# walkable top so the jump is a step, not a leap of faith.
	var rz := road_z(RIVER_X)
	var body := StaticBody3D.new()
	body.position = Vector3(RIVER_X, 0.32, rz)
	body.collision_layer = 33
	body.collision_mask = 0
	add_child(body)
	var lcs := CollisionShape3D.new()
	var lbox := BoxShape3D.new()
	lbox.size = Vector3(20.0, 0.9, 1.6)
	lcs.shape = lbox
	body.add_child(lcs)
	var log := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.62
	lm.bottom_radius = 0.62
	lm.height = 20.0
	lm.radial_segments = 9
	lm.material = _mat(FALLEN)
	log.mesh = lm
	log.rotation = Vector3(PI / 2, 0, 0)
	log.position = Vector3(0, -0.12, 0)
	body.add_child(log)
	# Broken stubs where it snapped from its stump, angled on both banks.
	_fallen_log(Vector3(RIVER_X - 10.6, 0.1, rz - 0.4), 3.4, 0.0, -0.18)
	_fallen_log(Vector3(RIVER_X + 10.6, 0.1, rz + 0.4), 3.4, 0.0, 0.18)
	# The great boulder downstream: flat-topped, an alternate hop.
	_rock(self, Vector3(RIVER_X, -0.55, rz + 7.5), 2.1, true)
	_rock(self, Vector3(RIVER_X + 1.4, -1.3, rz + 8.6), 1.0)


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
			if road_d < 4.6 or river_d < 9.0 or arena_d < ARENA_RADIUS + 8.5:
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
		if absf(x - RIVER_X) < 11.0:
			continue
		_shrub(self, Vector3(float(x), 0, z - 4.6), 1.3, true)
		_shrub(self, Vector3(float(x), 0, z + 4.6), 1.3, true)
	# Fallen trees to hop over along the road.
	_fallen_log(Vector3(78, 0.45, road_z(78.0) + 2.0), 6.0, 0.15)
	_fallen_log(Vector3(96, 0.45, road_z(96.0) + 2.5), 5.0, -0.3)
	_fallen_log(Vector3(150, 0.45, road_z(150.0) + 2.0), 6.5, 0.2)
	_fallen_log(Vector3(172, 0.45, road_z(172.0) + 3.0), 5.0, -0.1)
	# Muddy puddles along the road: dark, still, faintly reflective.
	var puddle_mat := StandardMaterial3D.new()
	puddle_mat.albedo_color = Color(0.06, 0.08, 0.09)
	puddle_mat.roughness = 0.08
	puddle_mat.metallic = 0.35
	for k in 14:
		var px := _rng.randf_range(62.0, 196.0)
		if absf(px - RIVER_X) < 9.0:
			continue
		var pd := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = _rng.randf_range(0.8, 2.0)
		disc.bottom_radius = disc.top_radius
		disc.height = 0.02
		disc.radial_segments = 10
		disc.material = puddle_mat
		pd.mesh = disc
		pd.position = Vector3(px, 0.045, road_z(px) + _rng.randf_range(-1.6, 1.6))
		add_child(pd)
	# Old stumps with jagged broken tops.
	for k in 10:
		var sx := _rng.randf_range(62.0, 196.0)
		var sz := road_z(sx) + _rng.randf_range(5.5, 9.0) * (1.0 if _rng.randf() > 0.5 else -1.0)
		if absf(sx - RIVER_X) < 8.0:
			continue
		var stump := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = _rng.randf_range(0.35, 0.6)
		sm.bottom_radius = sm.top_radius * 1.25
		sm.height = _rng.randf_range(0.8, 1.5)
		sm.radial_segments = 8
		sm.material = _mat(BARK)
		stump.mesh = sm
		stump.position = Vector3(sx, sm.height * 0.5, sz)
		stump.rotation = Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.08, 0.08))
		add_child(stump)
		var top := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.05
		tm.bottom_radius = sm.top_radius
		tm.height = 0.1
		tm.material = _mat(Color(0.09, 0.06, 0.04))
		top.mesh = tm
		top.position = Vector3(0, sm.height * 0.5 + 0.05, 0)
		stump.add_child(top)


func _build_arena() -> void:
	# The clearing per the 'Rylm Boss Landscape' concept: packed earth
	# hemmed by trees and broken rocks, opening onto a CLIFF EDGE on the
	# east — a sheer drop into a vast misty forest valley (the backdrop
	# is a painted panorama; falling off kills and returns the player).
	var floor_mat := _mat(Color(0.14, 0.10, 0.07))
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = ARENA_RADIUS
	cyl.bottom_radius = ARENA_RADIUS
	cyl.height = 0.08
	cyl.material = floor_mat
	disc.mesh = cyl
	disc.position = Vector3(ARENA_CENTER.x, 0.05, ARENA_CENTER.z)
	add_child(disc)
	# Broken ring of rocks and dead trees hemming west/north/south.
	for k in 26:
		var a := TAU * float(k) / 26.0
		if cos(a) > 0.45:  # leave the east face open: the cliff
			continue
		var r := ARENA_RADIUS + _rng.randf_range(1.0, 6.0)
		var pos := Vector3(ARENA_CENTER.x + cos(a) * r, 0.0,
			ARENA_CENTER.z + sin(a) * r)
		if _rng.randf() < 0.6:
			var h := _rng.randf_range(14.0, 20.0)
			_pine(self, pos, h, _rng.randf_range(0.5, 0.8))
		else:
			_rock(self, pos, _rng.randf_range(1.2, 2.6))
	# Scattered dead stumps and rocks across the clearing floor.
	for k in 9:
		var a := _rng.randf_range(0.0, TAU)
		var r := _rng.randf_range(6.0, ARENA_RADIUS - 4.0)
		var pos := Vector3(ARENA_CENTER.x + cos(a) * r, 0.0,
			ARENA_CENTER.z + sin(a) * r)
		if _rng.randf() < 0.5:
			_rock(self, pos, _rng.randf_range(0.6, 1.3))
	_build_cliff()


func _build_cliff() -> void:
	# Sheer rock face east of the clearing, dropping 30 m into fog.
	var lip_x := ARENA_CENTER.x + ARENA_RADIUS + 1.0  # ~232
	var rock := _mat(Color(0.13, 0.13, 0.15))
	# The face itself: tall dark slabs, slightly staggered.
	for k in 7:
		var z := -84.0 + 24.0 * float(k)
		var h := _rng.randf_range(26.0, 34.0)
		var w := _rng.randf_range(2.0, 5.0)
		_box(self, Vector3(w, h, 26.0), Vector3(lip_x + w * 0.4, -h / 2.0, z),
			rock, 33, true)
	# Lip rubble: broken rocks along the edge.
	for k in 12:
		var z := _rng.randf_range(-60.0, 60.0)
		_rock(self, Vector3(lip_x - _rng.randf_range(0.5, 3.0), -0.2, z),
			_rng.randf_range(0.5, 1.4))
	# The vast-forest panorama: a huge painted quad hanging in the fog
	# east of the cliff (receding misty ridges under the overcast).
	var back := MeshInstance3D.new()
	# Explicit-UV ArrayMesh (QuadMesh UVs misbehave in the compat
	# renderer for this shader — two triangles, UVs hand-set).
	var bq := ArrayMesh.new()
	var verts := PackedVector3Array([Vector3(-380, 150, 0), Vector3(380, 150, 0),
		Vector3(-380, -150, 0), Vector3(380, -150, 0)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0),
		Vector2(0, 1), Vector2(1, 1)])
	var idx := PackedInt32Array([0, 2, 1, 1, 2, 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	bq.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/valley_backdrop.gdshader")
	bq.surface_set_material(0, bm)
	back.mesh = bq
	back.position = Vector3(lip_x + 55.0, 10.0, 0)
	back.rotation.y = -PI / 2.0  # face west toward the cliff
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)
	# The vast forest below: REAL 3D silhouette rows descending into
	# the mist — dark unshaded cones, lighter with distance (fog).
	var row_specs := [
		[lip_x + 12.0, -2.5, 0.10, 5.0, 4.0, 7.0],
		[lip_x + 26.0, -7.0, 0.16, 7.0, 6.0, 10.0],
		[lip_x + 50.0, -14.0, 0.24, 10.0, 9.0, 15.0],
		[lip_x + 90.0, -26.0, 0.34, 16.0, 14.0, 22.0],
	]
	for rs in row_specs:
		var rx: float = rs[0]
		var ry: float = rs[1]
		var shade: float = rs[2]
		var spacing: float = rs[3]
		var hmin: float = rs[4]
		var hmax: float = rs[5]
		var z := -170.0
		while z < 170.0:
			if _rng.randf() < 0.85:
				var cone := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.02
				cm.bottom_radius = _rng.randf_range(spacing * 0.18, spacing * 0.34)
				cm.height = _rng.randf_range(hmin, hmax)
				cm.radial_segments = 7
				var cmat := StandardMaterial3D.new()
				cmat.albedo_color = Color(shade, shade + 0.015, shade + 0.02)
				cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				cm.material = cmat
				cone.mesh = cm
				cone.position = Vector3(rx + _rng.randf_range(-4.0, 4.0),
					ry + cm.height * 0.5, z)
				cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(cone)
			z += spacing
	# Kill volume below the lip: falling off = death, effigy at the edge.
	var kill := Area3D.new()
	kill.position = Vector3(lip_x + 16.0, -16.0, 0)
	add_child(kill)
	var ks := CollisionShape3D.new()
	var kb := BoxShape3D.new()
	kb.size = Vector3(26.0, 6.0, 340.0)
	ks.shape = kb
	kill.add_child(ks)
	kill.body_entered.connect(_on_fell)


func _on_fell(body: Node3D) -> void:
	if Engine.is_editor_hint() or _player == null or body != _player or _dying:
		return
	_dying = true
	var tree := get_tree()
	var game := tree.get_first_node_in_group("game") if tree != null else null
	if game and game.has_method("drown_player"):
		# The effigy lands at the cliff lip where they went over.
		var lip := Vector3(ARENA_CENTER.x + ARENA_RADIUS - 2.0, 0.2,
			clampf(body.global_position.z, -60.0, 60.0))
		game.drown_player(lip)
	var timer := tree.create_timer(3.0)
	timer.timeout.connect(func():
		_dying = false)


func _build_huntmaster_party() -> void:
	# The Huntmaster's warband staged at the cliff lip — meshes only for
	# now (AI and combat arrive with the proper enemy pass). Facing west
	# toward the clearing, as if awaiting the traveler.
	var base := Vector3(ARENA_CENTER.x + ARENA_RADIUS - 8.0, 0.0, 5.0)
	_huntmaster(base + Vector3(0, 0, 0))
	_wolf(base + Vector3(-5.0, 0, -6.5), 0.4)
	_wolf(base + Vector3(-3.0, 0, 7.5), -0.7)
	_wolf(base + Vector3(-8.5, 0, 2.0), 0.9)
	_hunter(base + Vector3(-13.0, 0, -3.5), 0.2)
	_hunter(base + Vector3(-11.0, 0, 5.5), -0.5)


func _huntmaster(base: Vector3) -> void:
	# Massive black stallion + deathly rider: tricorn, red coat, spear,
	# pistol at the hip. Facing west (-X): yaw = PI/2.
	var root := Node3D.new()
	root.position = base
	root.rotation.y = PI / 2.0
	add_child(root)
	var coat := _mat(Color(0.10, 0.10, 0.11), 0.85)   # stallion black
	var saddle := _mat(Color(0.09, 0.06, 0.05))
	var red := _mat(Color(0.34, 0.10, 0.10))
	var pale := _mat(Color(0.62, 0.58, 0.52))
	var dark := _mat(Color(0.06, 0.06, 0.07))
	# Stallion body.
	_prop(root, Vector3(0, 1.62, 0), Vector3(1.05, 1.15, 2.9), coat)
	_prop(root, Vector3(0, 2.1, -1.25), Vector3(0.55, 1.0, 0.7), coat, Vector3(0.5, 0, 0))  # neck
	_prop(root, Vector3(0, 2.62, -1.72), Vector3(0.42, 0.5, 0.95), coat)  # head
	_prop(root, Vector3(0, 2.95, -1.55), Vector3(0.34, 0.16, 0.7), dark)  # ears/mane crest
	for i in 4:
		var sx := 0.38 if i % 2 == 0 else -0.38
		var sz := -0.95 if i < 2 else 1.0
		_prop(root, Vector3(sx, 0.78, sz), Vector3(0.26, 1.55, 0.32), coat)
	_prop(root, Vector3(0, 1.7, 1.62), Vector3(0.14, 0.9, 0.14), coat, Vector3(0.5, 0, 0))  # tail
	# Saddle blanket.
	_prop(root, Vector3(0, 2.24, -0.1), Vector3(1.15, 0.16, 1.2), saddle)
	# Rider.
	_prop(root, Vector3(0, 2.85, -0.1), Vector3(0.62, 0.85, 0.5), red)  # coat torso
	_prop(root, Vector3(0, 3.5, -0.1), Vector3(0.3, 0.34, 0.3), pale)  # head
	var hat := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.06
	hm.bottom_radius = 0.46
	hm.height = 0.26
	hm.material = dark
	hat.mesh = hm
	hat.position = Vector3(0, 3.75, -0.1)
	root.add_child(hat)
	for i in 2:
		var sx := 0.34 if i == 0 else -0.34
		_prop(root, Vector3(sx, 2.45, -0.12), Vector3(0.24, 0.9, 0.28), dark)  # legs astride
	# Spear couched in the right hand, angled forward-down.
	var spear := MeshInstance3D.new()
	var spm := CylinderMesh.new()
	spm.top_radius = 0.03
	spm.bottom_radius = 0.045
	spm.height = 2.6
	spm.material = _mat(Color(0.16, 0.12, 0.08))
	spear.mesh = spm
	spear.position = Vector3(-0.5, 2.9, -0.55)
	spear.rotation = Vector3(1.15, 0, 0.25)
	root.add_child(spear)
	# Wheel-lock pistol at the hip.
	_prop(root, Vector3(-0.42, 2.62, -0.3), Vector3(0.09, 0.3, 0.42), dark, Vector3(0.4, 0, 0))


func _wolf(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var fur := _mat(Color(0.13, 0.11, 0.10), 0.9)
	# Hunched body: rump high, head low.
	_prop(root, Vector3(0, 0.72, 0.15), Vector3(0.42, 0.5, 1.15), fur, Vector3(0.18, 0, 0))
	_prop(root, Vector3(0, 0.6, -0.62), Vector3(0.3, 0.32, 0.42), fur)  # head
	_prop(root, Vector3(0, 0.52, -0.92), Vector3(0.16, 0.14, 0.3), fur)  # snout
	for i in 4:
		var sx := 0.15 if i % 2 == 0 else -0.15
		var sz := -0.42 if i < 2 else 0.5
		_prop(root, Vector3(sx, 0.26, sz), Vector3(0.11, 0.52, 0.13), fur)
	_prop(root, Vector3(0, 0.85, 0.75), Vector3(0.08, 0.5, 0.08), fur, Vector3(0.8, 0, 0))


func _hunter(pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var coat := _mat(Color(0.22, 0.16, 0.10))
	var dark := _mat(Color(0.07, 0.07, 0.08))
	for i in 2:
		var sx := 0.14 if i == 0 else -0.14
		_prop(root, Vector3(sx, 0.45, 0), Vector3(0.18, 0.9, 0.2), dark)
	_prop(root, Vector3(0, 1.25, 0), Vector3(0.5, 0.75, 0.34), coat)
	_prop(root, Vector3(0, 1.82, 0), Vector3(0.26, 0.3, 0.26), _mat(Color(0.55, 0.5, 0.45)))
	# Cloak: a thin cone behind.
	var cloak := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.55
	cm.height = 1.1
	cm.material = dark
	cloak.mesh = cm
	cloak.position = Vector3(0, 1.15, 0.18)
	cloak.rotation.x = 0.16
	root.add_child(cloak)
	# Long spear held vertical.
	var spear := MeshInstance3D.new()
	var spm := CylinderMesh.new()
	spm.top_radius = 0.025
	spm.bottom_radius = 0.04
	spm.height = 2.4
	spm.material = _mat(Color(0.16, 0.12, 0.08))
	spear.mesh = spm
	spear.position = Vector3(0.34, 1.2, 0.1)
	root.add_child(spear)


## Static prop mesh (no collision — staging visuals only, for now).
func _prop(parent: Node3D, pos: Vector3, size: Vector3, mat: Material,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size, mat)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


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

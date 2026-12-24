## CorridorMap — the Trial Run testing corridor, built west of the
## sandbox (opposite the forest). A roofed dungeon of five rooms:
##   R1: the 'Trial Run' Reality Tear.
##   Corridor A: ruin blockages (Real-only) + a plant door (Real/Life).
##   R2: gates — a ruined arch passable in Real, but plants block it
##       IN the Life Rylm only.
##   Corridor B: jumping puzzle over a pit (fall = back to the start)
##               with Rylm-only platforms.
##   R3: a slowly rotating pillar with two opposite-aligned walls.
##   Corridor C: pendulum axes + Rylm-bound totems.
##   R4: the BossBrute arena.
extends Node3D

const WALL_H := 6.0
const RYLM_LIFE := 1
const RYLM_DEATH := 2
const RYLM_SUBSTANCE := 3
const RYLM_SPIRIT := 4
const PhaseGeometry := preload("res://scripts/phase_geometry.gd")
const AxeTrap := preload("res://scripts/axe_trap.gd")
const TotemTrap := preload("res://scripts/totem_trap.gd")
const BossBrute := preload("res://scripts/boss_enemy.gd")

var _player = null
var _game: Node
var _pivot: Node3D
var _boss: Node3D
## Wall torches: [{light, flame_mat, phase}] — flickered centrally.
var _torches: Array = []
var _flicker_t := 0.0


func _ready() -> void:
	_game = get_tree().get_first_node_in_group("game")
	if Engine.is_editor_hint():
		return
	if _game != null:
		_player = _game.player
	_build()


# --- geometry helpers ---------------------------------------------------------

func _box(parent: Node, pos: Vector3, size: Vector3, col: Color) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	parent.add_child(cs)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mesh.mesh = bm
	parent.add_child(mesh)
	parent.position = pos


func _solid(pos: Vector3, size: Vector3, col: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 32
	body.collision_mask = 0
	_box(body, pos, size, col)
	add_child(body)


func _slab(pos: Vector3, size: Vector3, col: Color) -> void:
	_solid(pos, size, col)


func _deco(pos: Vector3, size: Vector3, col: Color) -> void:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mesh.mesh = bm
	add_child(mesh)
	mesh.position = pos + Vector3(0, size.y * 0.5, 0)


## A floor+ceiling box with walls on four sides, each wall optionally
## split by door gaps. gaps: {"N": [[a1,b1],...], "S": ..., "E": ..., "W": ...}
## Gap coordinates are along the wall's running axis (x for N/S, z for E/W).
func _shell(cx: float, cz: float, w: float, d: float, gaps: Dictionary = {},
		roofed := true) -> void:
	_slab(Vector3(cx, 0.0, cz), Vector3(w, 0.4, d), Color(0.16, 0.15, 0.17))
	if roofed:
		_slab(Vector3(cx, WALL_H, cz), Vector3(w, 0.4, d), Color(0.1, 0.09, 0.11))
	_seg_wall_x(cx - w / 2.0, cx + w / 2.0, cz - d / 2.0, gaps.get("N", []))
	_seg_wall_x(cx - w / 2.0, cx + w / 2.0, cz + d / 2.0, gaps.get("S", []))
	_seg_wall_z(cz - d / 2.0, cz + d / 2.0, cx - w / 2.0, gaps.get("W", []))
	_seg_wall_z(cz - d / 2.0, cz + d / 2.0, cx + w / 2.0, gaps.get("E", []))


## A wall running along X between x0..x1 at fixed z, with door gaps
## given as [from,to] spans along x.
func _seg_wall_x(x0: float, x1: float, z: float, gaps: Array) -> void:
	var spans: Array = []
	if gaps.is_empty():
		spans = [[x0, x1]]
	else:
		gaps = (gaps as Array).duplicate()
		gaps.sort_custom(func(a, b): return a[0] < b[0])
		var cursor := x0
		for gap in gaps:
			if gap[0] > cursor:
				spans.append([cursor, gap[0]])
			cursor = gap[1]
		if cursor < x1:
			spans.append([cursor, x1])
	for span in spans:
		var length: float = span[1] - span[0]
		if length <= 0.05:
			continue
		_solid(Vector3((span[0] + span[1]) / 2.0, 0.0, z), Vector3(length, WALL_H, 0.4),
			Color(0.22, 0.2, 0.23))


## A wall running along Z between z0..z1 at fixed x, with door gaps
## along z.
func _seg_wall_z(z0: float, z1: float, x: float, gaps: Array) -> void:
	var spans: Array = []
	if gaps.is_empty():
		spans = [[z0, z1]]
	else:
		gaps = (gaps as Array).duplicate()
		gaps.sort_custom(func(a, b): return a[0] < b[0])
		var cursor := z0
		for gap in gaps:
			if gap[0] > cursor:
				spans.append([cursor, gap[0]])
			cursor = gap[1]
		if cursor < z1:
			spans.append([cursor, z1])
	for span in spans:
		var length: float = span[1] - span[0]
		if length <= 0.05:
			continue
		_solid(Vector3(x, 0.0, (span[0] + span[1]) / 2.0), Vector3(0.4, WALL_H, length),
			Color(0.22, 0.2, 0.23))


## Phase geometry: solid only in the listed Rylms (0 = Real).
func _phase_block(parent: Node, pos: Vector3, size: Vector3, solids: Array[int],
		tint: Color, vanish := false) -> Node3D:
	var body := StaticBody3D.new()
	body.set_script(PhaseGeometry)
	body.solid_rylms = solids
	body.tint = tint
	body.vanish_when_passthrough = vanish
	_box(body, Vector3.ZERO, size, tint)
	parent.add_child(body)
	body.position = pos
	return body


# --- build --------------------------------------------------------------------

func _build() -> void:
	# == Room 1 — Trial Run (x -65..-45, z -10..10) ==
	_shell(-55.0, 0.0, 20.0, 20.0, {"W": [[-3.0, 3.0]]})
	_spawn_tear(Vector3(-50.0, 1.2, 0.0), "Trial Run")
	# == Corridor A — ruins (x -75..-65, z -3..3) ==
	_slab(Vector3(-70.0, 0.0, 0.0), Vector3(10.0, 0.4, 6.4), Color(0.16, 0.15, 0.17))
	_slab(Vector3(-70.0, WALL_H, 0.0), Vector3(10.0, 0.4, 6.4), Color(0.1, 0.09, 0.11))
	_seg_wall_x(-75.0, -65.0, -3.2, [])
	_seg_wall_x(-75.0, -65.0, 3.2, [])
	# Ruin blockages: solid ONLY in Real; translucent + walkable in any Rylm.
	for r in [
		[Vector3(-67.0, 1.5, -1.6), Vector3(1.4, 3.0, 2.6)],
		[Vector3(-68.8, 1.5, 1.6), Vector3(1.4, 3.0, 2.6)],
		[Vector3(-71.6, 1.5, 1.4), Vector3(1.4, 3.0, 3.0)],
		[Vector3(-73.4, 1.5, -1.5), Vector3(1.4, 3.0, 2.8)],
	]:
		_phase_block(self, r[0], r[1], [0], Color(0.4, 0.35, 0.28))
	# The plant door at the corridor's end: blocks Real AND Life.
	_phase_block(self, Vector3(-74.4, 1.6, 0.0), Vector3(0.9, 3.2, 6.0),
		[0, RYLM_LIFE], Color(0.15, 0.4, 0.15))
	# == Room 2 — gates (x -94..-76, z -9..9) ==
	_shell(-85.0, 0.0, 18.0, 18.0, {"E": [[-3.0, 3.0]], "N": [[-82.0, -76.0]]})
	# Ruined arch: side pillars, no blockage — passable in Real.
	_deco(Vector3(-85.0, 0.0, -4.6), Vector3(1.2, 3.4, 1.2), Color(0.3, 0.27, 0.22))
	_deco(Vector3(-85.0, 0.0, 4.6), Vector3(1.2, 3.4, 1.2), Color(0.3, 0.27, 0.22))
	_deco(Vector3(-85.0, 3.5, 0.0), Vector3(1.2, 0.6, 10.4), Color(0.3, 0.27, 0.22))
	# Plantlife that exists ONLY in the Life Rylm: walk Real, or shift
	# anywhere but Life.
	_phase_block(self, Vector3(-85.0, 1.6, 0.0), Vector3(1.0, 3.2, 8.2),
		[RYLM_LIFE], Color(0.2, 0.5, 0.2), true)
	# A lesson-board by the arch: this room TEACHES the Life gate.
	_sign(Vector3(-86.5, 1.6, 4.5), "THE LIFE GATE\nPassable in the Real —\nsealed only in Life")
	# == Corridor B — jumping puzzle (x -82..-76, z -9 .. -60) ==
	_slab(Vector3(-79.0, 0.0, -15.5), Vector3(6.0, 0.4, 13.0), Color(0.16, 0.15, 0.17))
	_slab(Vector3(-79.0, WALL_H, -34.5), Vector3(6.0, 0.4, 51.0), Color(0.1, 0.09, 0.11))
	_seg_wall_z(-60.0, -9.0, -82.0, [])
	_seg_wall_z(-60.0, -9.0, -76.0, [])
	# Entry ledge (z -22..-9) and the far ledge (z -60..-56) — the pit
	# between them (z -56..-22) has NO floor.
	_slab(Vector3(-79.0, 0.0, -58.0), Vector3(6.0, 0.4, 4.0), Color(0.16, 0.15, 0.17))
	_sign(Vector3(-80.8, 1.4, -19.5), "TRIAL OF THE PIT\nShift Rylms where the\npath is missing")
	# Climb-back step stack at the pit's far end (fall near the end can
	# walk back up; falls mid-pit reset to the start below).
	_solid(Vector3(-80.9, 0.5, -58.4), Vector3(1.0, 1.0, 2.4), Color(0.2, 0.19, 0.2))
	_solid(Vector3(-79.9, 1.2, -58.0), Vector3(1.0, 1.4, 2.4), Color(0.2, 0.19, 0.2))
	_solid(Vector3(-78.9, 1.9, -57.6), Vector3(1.0, 1.8, 2.4), Color(0.2, 0.19, 0.2))
	# Platforms across the pit: flat, wide, and close together (the armored
	# knight has a modest jump). Real platforms alternate with Rylm-only
	# ones — miss the shift and the gap doubles, so the Rylm does the work.
	for plat in [
		[Vector3(-79.0, 0.2, -25.5), 0],
		[Vector3(-79.0, 0.6, -29.5), RYLM_SUBSTANCE],
		[Vector3(-79.0, 0.2, -33.5), 0],
		[Vector3(-79.0, 0.6, -37.5), RYLM_SPIRIT],
		[Vector3(-79.0, 0.2, -41.5), 0],
		[Vector3(-79.0, 0.6, -45.5), RYLM_SUBSTANCE],
		[Vector3(-79.0, 0.2, -49.5), 0],
		[Vector3(-79.0, 0.6, -53.5), 0],
	]:
		if plat[1] == 0:
			_solid(plat[0], Vector3(3.0, 0.5, 3.0), Color(0.24, 0.22, 0.25))
		else:
			_phase_block(self, plat[0], Vector3(3.0, 0.5, 3.0), [plat[1]],
				Color(0.35, 0.4, 0.3), true)
	# == Room 3 — the rotating pillar (x -88..-70, z -79..-61) ==
	_shell(-79.0, -70.0, 18.0, 18.0, {"S": [[-82.0, -76.0]], "N": [[-82.0, -76.0]]})
	_pivot = Node3D.new()
	_pivot.position = Vector3(-79.0, 0.0, -70.0)
	add_child(_pivot)
	# Two walls on OPPOSITE sides of the pillar, opposite-aligned:
	# A solid in Real + Death, B solid in Real + Life + Substance +
	# Spirit — in any Rylm exactly one of the pair exists, so shifting
	# with the rotation lets you slip each wall in turn.
	var wa := _phase_block(_pivot, Vector3(0, 1.6, -4.2), Vector3(1.0, 3.2, 7.0),
		[0, RYLM_DEATH], Color(0.32, 0.28, 0.24))
	var wb := _phase_block(_pivot, Vector3(0, 1.6, 4.2), Vector3(1.0, 3.2, 7.0),
		[0, RYLM_LIFE, RYLM_SUBSTANCE, RYLM_SPIRIT], Color(0.28, 0.3, 0.32))
	# A central column the walls sweep from.
	_solid(Vector3(-79.0, 2.0, -70.0), Vector3(1.4, 4.0, 1.4), Color(0.25, 0.23, 0.2))
	# == Corridor C — traps (x -82..-76, z -79..-110; runs right up to
	# the boss room's south wall so there is no floorless seam) ==
	_slab(Vector3(-79.0, 0.0, -94.5), Vector3(6.0, 0.4, 31.0), Color(0.16, 0.15, 0.17))
	_slab(Vector3(-79.0, WALL_H, -94.5), Vector3(6.0, 0.4, 31.0), Color(0.1, 0.09, 0.11))
	_seg_wall_z(-110.0, -79.0, -82.0, [])
	_seg_wall_z(-110.0, -79.0, -76.0, [])
	for z in [-86.0, -94.0]:
		var axe := Node3D.new()
		axe.set_script(AxeTrap)
		axe.position = Vector3(-79.0, WALL_H - 0.2, z)
		add_child(axe)
	# Rylm-bound totems (Death): they shoot while you stand in Death.
	for x_off in [-1.8, 0.0, 1.8]:
		var totem := Node3D.new()
		totem.set_script(TotemTrap)
		totem.position = Vector3(-79.0 + x_off, 1.1, -101.0)
		totem.rylm_index = RYLM_DEATH
		add_child(totem)
	# == Room 4 — the boss arena (x -94..-64, z -140..-110), OPEN to
	# the sky for light and scale ==
	_shell(-79.0, -125.0, 30.0, 30.0, {"S": [[-82.0, -76.0]]}, false)
	_boss = StaticBody3D.new()
	_boss.set_script(BossBrute)
	# Grounded: legs meet the floor top (y = 0.2).
	_boss.position = Vector3(-79.0, 0.2, -125.0)
	_boss.room_bounds = [-94.0, -64.0, -140.0, -110.0]
	add_child(_boss)
	# Wake-up trigger at the entrance.
	var trigger := Area3D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var tcs := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(6.0, 4.0, 1.0)
	tcs.shape = tbox
	trigger.add_child(tcs)
	trigger.position = Vector3(-79.0, 2.0, -113.0)
	add_child(trigger)
	trigger.body_entered.connect(func(b) -> void:
		if b.is_in_group("player") and _boss != null:
			_boss.activate())
	# == Torches: warm light through every room and corridor ==
	_torch(Vector3(-64.4, 3.0, -5.0), Vector3(1, 0, 0))
	_torch(Vector3(-64.4, 3.0, 5.0), Vector3(1, 0, 0))
	_torch(Vector3(-45.6, 3.0, -5.0), Vector3(-1, 0, 0))
	_torch(Vector3(-58.0, 3.0, 9.6), Vector3(0, 0, -1))
	_torch(Vector3(-67.0, 3.0, -3.0), Vector3(0, 0, 1))
	_torch(Vector3(-71.0, 3.0, 3.0), Vector3(0, 0, -1))
	_torch(Vector3(-93.6, 3.0, 0.0), Vector3(1, 0, 0))
	_torch(Vector3(-76.4, 3.0, -4.0), Vector3(-1, 0, 0))
	_torch(Vector3(-85.0, 3.0, -8.6), Vector3(0, 0, 1))
	_torch(Vector3(-85.0, 3.0, 8.6), Vector3(0, 0, -1))
	for tz in [-12.0, -20.0, -28.0, -40.0, -50.0, -58.0]:
		_torch(Vector3(-81.7, 3.0, tz), Vector3(1, 0, 0))
	_torch(Vector3(-76.3, 3.0, -18.0), Vector3(-1, 0, 0))
	_torch(Vector3(-87.6, 3.0, -70.0), Vector3(1, 0, 0))
	_torch(Vector3(-70.4, 3.0, -70.0), Vector3(-1, 0, 0))
	_torch(Vector3(-79.0, 3.0, -78.6), Vector3(0, 0, 1))
	_torch(Vector3(-79.0, 3.0, -61.4), Vector3(0, 0, -1))
	_torch(Vector3(-81.7, 3.0, -82.0), Vector3(1, 0, 0))
	_torch(Vector3(-76.3, 3.0, -88.0), Vector3(-1, 0, 0))
	_torch(Vector3(-81.7, 3.0, -97.0), Vector3(1, 0, 0))
	# The arena: braziers ringing the fight.
	for ang in [0.0, 0.7, 1.4, 2.1, 2.8, 3.5, 4.2, 4.9]:
		var ring := Vector3(-79.0 + cos(ang) * 13.0, 3.0, -125.0 + sin(ang) * 13.0)
		var inward: Vector3 = (Vector3(-79.0, 3.0, -125.0) - ring).normalized()
		_torch(ring, inward)


## Slow rotation for the pillar trap + pit climb-back reset + torch flicker.
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _pivot != null:
		_pivot.rotate_y(0.55 * delta)
	# Torch flicker: two layered sines per torch, each with its own phase
	# so no two flames dance alike.
	_flicker_t += delta
	for torch in _torches:
		var ph: float = torch["phase"]
		var e: float = 0.9 + 0.22 * sin(_flicker_t * 7.0 + ph) \
			+ 0.1 * sin(_flicker_t * 13.0 + ph * 2.0)
		(torch["light"] as OmniLight3D).light_energy = 1.15 * e
		(torch["fmat"] as StandardMaterial3D).emission = Color(1.0, 0.55, 0.15) * e
	if _player == null:
		return
	var p: Vector3 = _player.global_position
	# Fell into the puzzle pit: back to the start ledge.
	if p.y < -6.0 and p.z < -18.0 and p.z > -62.0 and absf(p.x + 79.0) < 8.0:
		_player.global_position = Vector3(-79.0, 1.0, -19.0)
		_player.velocity = Vector3.ZERO


## A wooden lesson-board: post + readable sign for chamber purposes.
func _sign(pos: Vector3, text: String) -> void:
	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.12, 1.4, 0.12)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.22, 0.12)
	pm.material = wood
	post.mesh = pm
	post.position = pos + Vector3(0, -0.7, 0)
	add_child(post)
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 0.9, 0.08)
	bm.material = wood
	board.mesh = bm
	board.position = pos + Vector3(0, 0.45, 0)
	add_child(board)
	var label := Label3D.new()
	label.text = text
	label.modulate = Color(0.95, 0.9, 0.75)
	label.font_size = 40
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.pixel_size = 0.004
	label.position = pos + Vector3(0, 0.45, 0.06)
	add_child(label)


## A wall torch: bracket, an ember-glow flame, and a warm flickering
## point of light. `normal` is the wall's inward direction (the flame
## sits slightly off the wall along it).
func _torch(pos: Vector3, normal: Vector3) -> void:
	# Iron bracket.
	var bracket := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.7, 0.16)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.15, 0.13, 0.12)
	bm.material = bmat
	bracket.mesh = bm
	bracket.position = pos
	add_child(bracket)
	# The flame: a small glowing ember-blob on the bracket tip.
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.13
	fm.height = 0.26
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.62, 0.2)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.55, 0.15)
	fm.material = fmat
	flame.mesh = fm
	flame.position = pos + Vector3(0, 0.45, 0) + normal * 0.12
	add_child(flame)
	# The light itself.
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.4)
	light.omni_range = 9.0
	light.light_energy = 1.15
	light.position = pos + Vector3(0, 0.6, 0) + normal * 0.2
	add_child(light)
	_torches.append({"light": light, "fmat": fmat, "phase": randf() * TAU})


func _spawn_tear(pos: Vector3, dest_name: String) -> void:
	var tear := MeshInstance3D.new()
	tear.set_script(load("res://scripts/reality_tear.gd"))
	tear.set("destination_name", dest_name)
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 2.6)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/tear.gdshader")
	q.material = sm
	tear.mesh = q
	tear.position = pos
	tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tear)

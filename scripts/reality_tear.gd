## RealityTear — the Rylm2 reference made REAL (3D, not a billboard):
## a curved shard of torn reality built as displaced geometry, with
## broken fragments of the shard floating around it, a molten galaxy
## shader, a light ribbon pouring into a glowing pool, embers, and
## cool violet light. Sways when the player brushes past. Interaction
## (E) is handled by PhasingPoC.
extends MeshInstance3D

## Name shown in Rylmwalk menus for this destination.
@export var destination_name := "Testing_arena"

@onready var _mat: ShaderMaterial = get_active_material(0)

const PoolShader := preload("res://shaders/tear_pool.gdshader")

## Floating shard fragments (built in _ready).
var _fragments: Array = []


func _ready() -> void:
	add_to_group("tears")
	_build_shard_mesh()
	_build_fragments()
	_build_pool()
	_build_light()
	_build_embers()


## Port of the shader's silhouette (height units): tall kite + spikes
## + fixed jag. Shared by the main mesh and the fragments.
static func _silhouette(theta: float) -> float:
	var kite := 1.0 / (absf(cos(theta)) / 0.30 + absf(sin(theta)) / 0.92)
	var spikes := 0.0
	for i in 6:
		var fi := float(i)
		var a := fi * 1.047 + 0.35 + fi * 0.13
		var amp := 0.30 + 0.28 * _hsh(Vector2(fi, 7.0))
		var pulse := pow(maxf(cos((theta - a) * (7.0 + fi)), 0.0), 14.0)
		spikes += amp * pulse
	var jag := 0.05 * sin(theta * 9.0) + 0.03 * sin(theta * 23.0) \
		+ 0.04 * _hsh(Vector2(theta * 4.0, 0.4))
	return kite * (1.0 + spikes) + jag


static func _hsh(c: Vector2) -> float:
	return fposmod(sin(c.dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0)


## Build the curved shard as a displaced fan mesh. Vertices sit in the
## same quad-space the shader's fragment expects (x ±1.2, y ±2.0), so
## the existing galaxy/fire shading applies unchanged.
func _shard_mesh(scale_f: float = 1.0) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var N := 96
	# Center vertex first (fan hub).
	verts.append(Vector3(0, 0, 0.42 * scale_f))
	uvs.append(Vector2(0.5, 0.5))
	for i in N:
		var theta := TAU * float(i) / float(N)
		var r: float = _silhouette(theta)
		var qx := cos(theta) * r
		var qy := sin(theta) * r
		# Quad-space position: x = qx*4, y = qy*2.
		var x := qx * 4.0 * scale_f
		var y := qy * 2.0 * scale_f
		# Curved lens: dome toward +Z, flattening toward the rim, plus
		# crease ridges along fixed angles so the surface reads 3D.
		var rn := minf(r * scale_f, 1.0)
		var dz := 0.40 * (1.0 - rn * rn) + 0.06 * sin(theta * 5.0 + 1.0)
		verts.append(Vector3(x, y, dz * scale_f))
		uvs.append(Vector2(x / 2.4 + 0.5, y / 4.0 + 0.5))
	var idx := PackedInt32Array()
	for i in N:
		var j := (i + 1) % N
		idx.append_array([0, 1 + i, 1 + j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _mat != null:
		m.surface_set_material(0, _mat)
	return m


func _build_shard_mesh() -> void:
	mesh = _shard_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Broken pieces of the tear drifting in front of / behind the shard.
func _build_fragments() -> void:
	var specs := [
		[Vector3(0.42, 0.5, 0.55), 0.16, 0.0],
		[Vector3(-0.36, -0.35, 0.35), 0.11, 2.0],
		[Vector3(0.18, -0.62, -0.3), 0.09, 4.0],
		[Vector3(-0.5, 0.55, -0.25), 0.07, 1.2],
	]
	for s in specs:
		var frag := MeshInstance3D.new()
		frag.mesh = _shard_mesh(s[1])
		frag.position = s[0]
		frag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Fragments carry a dimmer core so their centers don't flare.
		if _mat != null:
			var fm: ShaderMaterial = _mat.duplicate()
			fm.set_shader_parameter("core_amt", 0.25)
			var sm: ArrayMesh = frag.mesh
			sm.surface_set_material(0, fm)
		add_child(frag)
		_fragments.append({"node": frag, "phase": s[2]})


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	# Fragments bob and slowly spin — torn pieces never hold still.
	for f in _fragments:
		var n: MeshInstance3D = f["node"]
		var ph: float = f["phase"]
		n.position.y += sin(t * 0.9 + ph) * 0.0006
		n.rotation.y = 0.35 * sin(t * 0.5 + ph)
		n.rotation.z = 0.2 * sin(t * 0.7 + ph * 2.0)
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or _mat == null:
		return
	# Player within 4 m stirs the tear.
	var near := clampf(1.0 - global_position.distance_to(p.global_position) / 4.0, 0.0, 1.0)
	_mat.set_shader_parameter("sway_amt", near)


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

## Probe: QUEUE item 3 terrain concept boards. Builds a self-contained
## stage (dark dusk light, mist, tree silhouettes, a 1.8 m scale capsule)
## and renders four candidate ground treatments on a REAL displaced
## ArrayMesh (uneven, muddy, dangerous — not flat slabs). Screenshots to
## /data/concepts/terrain/ (outside the repo, per the no-PNG-commit rule).
extends SceneTree

const OUT := "/data/concepts/terrain/"
const SIZE := 120.0   # ground extent (m)
const GRID := 160     # verts per side

var shader: Shader

func _init() -> void:
	_run()

func hashf(p: Vector2) -> float:
	return fmod(sin(p.dot(Vector2(127.1, 311.7))) * 43758.5453, 1.0)

func vn(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a := hashf(i)
	var b := hashf(i + Vector2(1, 0))
	var c := hashf(i + Vector2(0, 1))
	var d := hashf(i + Vector2(1, 1))
	var r: float = lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)
	return r - 0.5  # centered fbm

func fbm(p: Vector2) -> float:
	return vn(p * 0.35) * 0.72 + vn(p * 1.3) * 0.28

func track_x(z: float) -> float:
	return 6.0 * sin(z * 0.05) + 2.5 * sin(z * 0.13 + 1.7)

func height(x: float, z: float, variant: int) -> float:
	var h := fbm(Vector2(x, z)) * 1.4
	h += vn(Vector2(x, z) * 4.0) * 0.06
	if variant == 3:
		# carve the two ruts + slight verge crown (mirror of shader intent)
		var dx := x - track_x(z)
		for off in [-1.35, 1.35]:
			h -= (1.0 - sstep(0.3, 0.75, abs(dx - off))) * 0.38
	return h

func sstep(e0: float, e1: float, x: float) -> float:
	var t: float = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func build_ground(variant: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := SIZE / float(GRID - 1)
	var half := SIZE * 0.5
	for zi in GRID - 1:
		for xi in GRID - 1:
			var x0 := -half + xi * step
			var z0 := -half + zi * step
			var x1 := x0 + step
			var z1 := z0 + step
			var v00 := Vector3(x0, height(x0, z0, variant), z0)
			var v10 := Vector3(x1, height(x1, z0, variant), z0)
			var v01 := Vector3(x0, height(x0, z1, variant), z1)
			var v11 := Vector3(x1, height(x1, z1, variant), z1)
			# Clockwise from above: keep the top faces visible in Godot.
			for tri in [[v00, v11, v01], [v00, v10, v11]]:
				st.add_vertex(tri[0])
				st.add_vertex(tri[1])
				st.add_vertex(tri[2])
	st.generate_normals(false)
	var mi := MeshInstance3D.new()
	var arrays := st.commit_to_arrays()
	# UVs unused by the shader; world position drives it.
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("variant", variant)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func build_stage(variant: int) -> Node3D:
	var stage := Node3D.new()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.11, 0.14)
	env.ambient_light_energy = 2.6
	env.fog_enabled = false
	env.fog_light_color = Color(0.10, 0.12, 0.16)
	env.fog_density = 0.004
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 3.6
	sun.shadow_enabled = true
	stage.add_child(sun)
	stage.add_child(build_ground(variant))
	# Scale reference: a 1.8 m dark capsule (the player) standing nearby.
	var cap := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.8
	cap.mesh = cm
	var capmat := StandardMaterial3D.new()
	capmat.albedo_color = Color(0.05, 0.05, 0.06)
	cap.material_override = capmat
	cap.position = Vector3(2.4, height(2.4, 2.0, variant) + 0.9, 2.0)
	stage.add_child(cap)
	# Distant tree silhouettes (dark cones) to sell scale + mood.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.03, 0.05, 0.035)
	for i in 26:
		var cone := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var h := rng.randf_range(22.0, 38.0)
		c.top_radius = 0.25
		c.bottom_radius = rng.randf_range(1.8, 3.2)
		c.height = h
		cone.mesh = c
		cone.material_override = tmat
		var ang := rng.randf_range(-1.6, 1.6)
		var dist := rng.randf_range(38.0, 58.0)
		cone.position = Vector3(sin(ang) * dist * 0.8 + rng.randf_range(-8, 8), h * 0.5 - 0.4, -dist)
		cone.rotation.y = rng.randf_range(0.0, 6.28)
		stage.add_child(cone)
	return stage

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(OUT)
	shader = load("res://shaders/terrain_concept.gdshader")
	var names := ["a_mire_litter", "b_rock_root", "c_moss_carpet", "d_cart_ruts"]
	for v in 4:
		var stage := build_stage(v)
		root.add_child(stage)
		current_scene = stage
		var cam := Camera3D.new()
		cam.fov = 55.0
		cam.far = 400.0
		stage.add_child(cam)
		if v == 3:
			# Look straight DOWN the winding track so the ruts read.
			cam.position = Vector3(track_x(16.0), 2.1, 16.0)
			cam.look_at(Vector3(track_x(-30.0), 0.2, -30.0), Vector3.UP)
		else:
			cam.position = Vector3(6.0, 2.0, 14.0)
			cam.look_at(Vector3(0.0, 0.4, -14.0), Vector3.UP)
		cam.make_current()
		for i in 12:
			await process_frame
		await _shot("terrain_" + names[v])
		if v == 3:
			# Low eye-level shot along the track (ruts foreshorten but
			# the mood/scale reads). NOTE: a straight-down look_at with
			# UP collinear is invalid — never add a nadir diagnostic shot.
			cam.position = Vector3(track_x(8.0), 1.1, 8.0)
			cam.look_at(Vector3(track_x(-24.0), 0.1, -24.0), Vector3.UP)
			for i in 8:
				await process_frame
			await _shot("terrain_d_tracklevel")
		stage.queue_free()
		await process_frame
		await process_frame
	print("TERRAIN probe done")
	quit()

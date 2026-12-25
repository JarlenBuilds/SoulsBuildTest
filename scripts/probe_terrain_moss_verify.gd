## Verification pass, QUEUE item 3 (C Moss Carpet): why the board's broad
## areas go black, and is moss readable in REAL gameplay lighting?
## Renders the C-moss displaced ground under forest_map.gd's ACTUAL gameplay
## lighting (ambient 0.10/0.12/0.13 @1.0, moon 0.35 bluish, shadows on) at
## gameplay camera angles: over-shoulder view, deep-shade under-canopy view,
## and a close-up. Prefix arg via user arg 1 (e.g. "vc_before" / "vc_after").
## Screenshots to /data/concepts/terrain/ (outside repo, no-PNG rule).
extends SceneTree

const OUT := "/data/concepts/terrain/"
const SIZE := 120.0
const GRID := 160
const AMBIENT_E := 1.0  # gameplay-lighting variable under test (forest_map uses 1.0)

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
	return r - 0.5

func fbm(p: Vector2) -> float:
	return vn(p * 0.35) * 0.72 + vn(p * 1.3) * 0.28

func height(x: float, z: float) -> float:
	var h := fbm(Vector2(x, z)) * 1.4
	h += vn(Vector2(x, z) * 4.0) * 0.06
	return h

func build_ground() -> MeshInstance3D:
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
			var v00 := Vector3(x0, height(x0, z0), z0)
			var v10 := Vector3(x1, height(x1, z0), z0)
			var v01 := Vector3(x0, height(x0, z1), z1)
			var v11 := Vector3(x1, height(x1, z1), z1)
			# Godot uses clockwise front faces. Flipping normals alone leaves the top culled.
			for tri in [[v00, v11, v01], [v00, v10, v11]]:
				st.add_vertex(tri[0])
				st.add_vertex(tri[1])
				st.add_vertex(tri[2])
	st.generate_normals(false)
	var mi := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain_concept.gdshader")
	mat.set_shader_parameter("variant", 2)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func build_stage() -> Node3D:
	var stage := Node3D.new()
	# --- EXACT forest_map.gd gameplay lighting (lines 138-158) ---
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.12, 0.13)
	env.ambient_light_energy = AMBIENT_E
	env.fog_enabled = false
	we.environment = env
	stage.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.68)
	moon.light_energy = 0.35
	moon.rotation_degrees = Vector3(-48.0, 30.0, 0.0)
	moon.shadow_enabled = true
	stage.add_child(moon)
	stage.add_child(build_ground())
	# player scale capsule
	var cap := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.8
	cap.mesh = cm
	var capmat := StandardMaterial3D.new()
	capmat.albedo_color = Color(0.05, 0.05, 0.06)
	cap.material_override = capmat
	cap.position = Vector3(1.0, height(1.0, 2.0) + 0.9, 2.0)
	stage.add_child(cap)
	# CANOPY trees that CAST shadows — gameplay shade is tree shade.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.03, 0.05, 0.035)
	for i in 22:
		var cone := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var hh := rng.randf_range(22.0, 38.0)
		c.top_radius = 0.25
		c.bottom_radius = rng.randf_range(1.8, 3.2)
		c.height = hh
		cone.mesh = c
		cone.material_override = tmat
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var ang := rng.randf_range(-1.7, 1.7)
		var dist := rng.randf_range(16.0, 52.0)
		cone.position = Vector3(sin(ang) * dist + rng.randf_range(-6, 6), hh * 0.5 - 0.4, 2.0 - dist)
		cone.rotation.y = rng.randf_range(0.0, 6.28)
		stage.add_child(cone)
	return stage

func _shot(name: String, stage: Node3D) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)

func _run() -> void:
	await process_frame
	var prefix := "vc_before"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		prefix = args[0]
	var stage := build_stage()
	root.add_child(stage)
	current_scene = stage
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 400.0
	stage.add_child(cam)
	cam.make_current()

	# 1. Over-shoulder gameplay view: cam behind+above the capsule, like the
	# SpringArm rig — looks forward/down at the ground the player crosses.
	cam.position = Vector3(2.9, height(1.0, 2.0) + 2.6, 5.6)
	cam.look_at(Vector3(0.4, 0.2, -6.0), Vector3.UP)
	for i in 12:
		await process_frame
	await _shot(prefix + "_gameplay", stage)

	# 2. Deep shade: camera low inside tree shadow, looking across ground
	# that is fully under canopy shadow. Moon from (-48,30) -> shadows fall
	# toward +x/+z from trunks; stand in that band.
	cam.position = Vector3(9.5, 1.6, 9.5)
	cam.look_at(Vector3(4.0, 0.1, -2.0), Vector3.UP)
	for i in 8:
		await process_frame
	await _shot(prefix + "_deepshade", stage)

	# 3. Close-up gameplay: eye height 0.9 looking down at ground 2 m ahead
	# (loot/inspect distance) — moss fuzz and relief must read here.
	cam.position = Vector3(1.2, 0.9, 4.2)
	cam.look_at(Vector3(0.6, -0.5, 1.0), Vector3.UP)
	for i in 8:
		await process_frame
	await _shot(prefix + "_closeup", stage)

	print("MOSS VERIFY probe done ", prefix)
	quit()

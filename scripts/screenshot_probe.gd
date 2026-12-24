
extends SceneTree

func _init() -> void:
	_run()

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("/tmp/shot_" + name + ".png")
	print("SHOT ", name)

func _run() -> void:
	await process_frame
	var packed: PackedScene = load("res://scenes/test_arena.tscn")
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await process_frame
	# Skip the title flow.
	var title: Node = scene.find_child("TitleScreen*", true, false)
	if title == null:
		for c in scene.get_children():
			if c.get_script() != null and str(c.get_script().resource_path).contains("title_screen"):
				title = c
	if title != null and title.has_method("_begin_play"):
		title._begin_play()
	for i in 10:
		await process_frame
	var player: Node3D = scene.get("player")
	# Shot A: on the forest road looking down the winding path.
	player.global_position = Vector3(92.0, 1.0, 18.0 * sin(92.0 / 22.0) + 6.0 * sin(92.0 / 7.3))
	player.velocity = Vector3.ZERO
	var road_look: Vector3 = Vector3(120.0, 1.0, 18.0 * sin(120.0 / 22.0) + 6.0 * sin(120.0 / 7.3))
	player.look_at(road_look, Vector3.UP)
	player.rotation.x = 0.0
	for i in 20:
		await process_frame
	await _shot("forest_path")
	# Shot B: the clearing, looking east at the cliff + Huntmaster.
	player.global_position = Vector3(188.0, 1.0, 5.0)
	player.velocity = Vector3.ZERO
	player.look_at(Vector3(226.0, 2.0, 5.0), Vector3.UP)
	player.rotation.x = 0.0
	for i in 20:
		await process_frame
	await _shot("forest_cliff")
	# Force the gameplay camera to stare straight at the backdrop.
	var back: MeshInstance3D = scene.find_child("@MeshInstance3D@", true, false)
	for c in scene.find_children("*", "MeshInstance3D", true, false):
		if c.mesh != null and c.mesh.get_class() == "QuadMesh" and c.mesh.size.x > 500:
			back = c
	if back != null:
		print("BACKDROP at ", back.global_position, " rot ", back.global_rotation,
			" vis=", back.visible, " in_tree=", back.is_inside_tree(),
			" mat_shader=", (back.mesh.surface_get_material(0) as ShaderMaterial).shader.resource_path,
			" aabb=", back.get_aabb(), " xform_aabb=", back.global_transform * back.get_aabb())
	var cam: Camera3D = null
	for c in scene.find_children("*", "Camera3D", true, false):
		if c.is_current():
			cam = c
	# Stand the player AT the lip facing the valley (natural view).
	player.global_position = Vector3(228.0, 1.0, 5.0)
	player.velocity = Vector3.ZERO
	player.look_at(Vector3(287.0, 6.0, 5.0), Vector3.UP)
	player.rotation.x = 0.0
	for i in 25:
		await process_frame
	await _shot("backdrop_lip")
	# Bisect the environment: strip to BG_SKY-only like the iso test.
	var we2: WorldEnvironment = null
	for c in scene.find_children("*", "WorldEnvironment", true, false):
		we2 = c
	if we2 != null:
		var env2: Environment = we2.environment
		var keep := env2.duplicate()
		var stripped := Environment.new()
		stripped.background_mode = Environment.BG_SKY
		stripped.sky = keep.sky
		we2.environment = stripped
		await _shot("backdrop_lip_stripped")
		we2.environment = keep
		await _shot("backdrop_lip_full")
	if cam != null:
		cam.global_position = Vector3(240.0, 8.0, 5.0)
		cam.look_at(Vector3(288.0, 8.0, 0.0), Vector3.UP)
		# Discriminator: plain unshaded red material on the same quad.
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(1, 0, 0)
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		back.mesh.surface_set_material(0, red)
		await _shot("backdrop_red")
		back.mesh.surface_set_material(0, load("res://shaders/valley_backdrop.gdshader"))
		await _shot("backdrop_forced")
		print("cam far=", cam.far, " fov=", cam.fov)
		cam.global_position = Vector3(260.0, 12.0, 5.0)
		cam.look_at(Vector3(288.0, 12.0, 0.0), Vector3.UP)
		await _shot("backdrop_close")
		print("cam at ", cam.global_position, " looking ", -cam.global_transform.basis.z)
	print("PROBE done")
	quit()

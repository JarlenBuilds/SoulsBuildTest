extends SceneTree

func _initialize() -> void:
	call_deferred("shoot")

func shoot() -> void:
	var scene := load("res://agents/assets/rust_mantle.glb") as PackedScene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("323940")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.52
	var camera := Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.04
	root.add_child(camera)
	camera.position = Vector3(0,0.91,4)
	for a in [30,-135]:
		var sun := DirectionalLight3D.new()
		root.add_child(sun)
		sun.rotation_degrees = Vector3(-35,a,0)
		sun.light_energy = 1.55 if a == 30 else 2.2
	for i in range(3):
		var model := scene.instantiate() as Node3D
		root.add_child(model)
		model.position.x = (i-1)*1.09
		model.rotation_degrees.y = [180,122,-25][i]
	for i in range(6): await process_frame
	var path := "/data/concepts/scoundrel/mantle.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))
	camera.position = Vector3(-1.09,1.539,4)
	camera.size = 0.61
	for i in range(4): await process_frame
	path = "/data/concepts/scoundrel/hood.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))
	quit()

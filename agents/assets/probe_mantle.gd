extends SceneTree

func _initialize() -> void:
	call_deferred("shoot")

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _rotate_bone(skel: Skeleton3D, bone_name: String, euler_deg: Vector3) -> void:
	var idx := skel.find_bone(bone_name)
	if idx < 0:
		push_warning("Bone not found: " + bone_name)
		return
	var rest := skel.get_bone_pose_rotation(idx)
	var delta := Quaternion.from_euler(Vector3(deg_to_rad(euler_deg.x), deg_to_rad(euler_deg.y), deg_to_rad(euler_deg.z)))
	skel.set_bone_pose_rotation(idx, rest * delta)

func shoot() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600, 900)

	var scene := load("res://agents/assets/rust_mantle.glb") as PackedScene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b3138")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.92)
	env.ambient_light_energy = 0.44

	var camera := Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.08
	root.add_child(camera)
	camera.position = Vector3(0, 0.91, 4.0)

	# Key + rim lights (real shadow casting on key light so hood casts real depth too)
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-38, 28, 0)
	key.light_energy = 1.65
	key.shadow_enabled = true

	var rim := DirectionalLight3D.new()
	root.add_child(rim)
	rim.rotation_degrees = Vector3(-28, -140, 0)
	rim.light_energy = 1.9

	var models: Array[Node3D] = []
	for i in range(3):
		var model := scene.instantiate() as Node3D
		root.add_child(model)
		model.position.x = (i - 1) * 1.12
		model.rotation_degrees.y = [180.0, 118.0, -24.0][i]
		models.append(model)

	# Verify Skeleton3D presence and bone list
	var skel0 := _find_skeleton(models[0])
	if skel0 != null:
		var names: PackedStringArray = []
		for bi in range(skel0.get_bone_count()):
			names.append(skel0.get_bone_name(bi))
		print("SKELETON_FOUND bones=", skel0.get_bone_count(), " names=", ", ".join(names))
	else:
		push_error("NO Skeleton3D found in rust_mantle.glb!")

	for _f in range(6):
		await process_frame

	# 1. Full 3-view turnaround
	var path := "/data/concepts/scoundrel/r2_mantle.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	# 2. Hood + face close-up (front + 3/4 view side by side)
	models[2].visible = false
	models[0].position.x = -0.32
	models[0].rotation_degrees.y = 180.0
	models[1].position.x = 0.32
	models[1].rotation_degrees.y = 148.0
	camera.position = Vector3(0.0, 1.59, 4.0)
	camera.size = 0.56
	for _f in range(5):
		await process_frame
	path = "/data/concepts/scoundrel/r2_hood.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	# 3. Close-up of wrist bands (left) + boots (right) to verify zero clipping
	models[0].position = Vector3(-0.36, -0.05, 0.0)
	models[0].rotation_degrees.y = 152.0
	models[1].position = Vector3(0.36, 0.68, 0.0)
	models[1].rotation_degrees.y = 138.0
	camera.position = Vector3(0.0, 0.90, 4.0)
	camera.size = 0.68
	for _f in range(5):
		await process_frame
	path = "/data/concepts/scoundrel/r2_details.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	# 4. Posed Skeleton3D verification (left: combat guard pose, right: stride/dash pose)
	models[0].position = Vector3(-0.62, 0.0, 0.0)
	models[0].rotation_degrees.y = 155.0
	models[1].position = Vector3(0.62, 0.0, 0.0)
	models[1].rotation_degrees.y = 110.0

	var sk_a := _find_skeleton(models[0])
	if sk_a != null:
		_rotate_bone(sk_a, "Spine", Vector3(12, 0, 0))
		_rotate_bone(sk_a, "Head", Vector3(-8, 16, 0))
		_rotate_bone(sk_a, "UpperArm.L", Vector3(38, 0, 18))
		_rotate_bone(sk_a, "LowerArm.L", Vector3(55, 0, 0))
		_rotate_bone(sk_a, "UpperArm.R", Vector3(-25, 0, -14))
		_rotate_bone(sk_a, "LowerArm.R", Vector3(45, 0, 0))
		_rotate_bone(sk_a, "UpperLeg.L", Vector3(22, 0, 4))
		_rotate_bone(sk_a, "LowerLeg.L", Vector3(-28, 0, 0))
		_rotate_bone(sk_a, "UpperLeg.R", Vector3(-16, 0, -4))
		_rotate_bone(sk_a, "LowerLeg.R", Vector3(-14, 0, 0))
		_rotate_bone(sk_a, "MantleBack", Vector3(-18, 0, 0))

	var sk_b := _find_skeleton(models[1])
	if sk_b != null:
		_rotate_bone(sk_b, "Spine", Vector3(18, 0, 0))
		_rotate_bone(sk_b, "UpperArm.L", Vector3(-34, 0, 10))
		_rotate_bone(sk_b, "LowerArm.L", Vector3(35, 0, 0))
		_rotate_bone(sk_b, "UpperArm.R", Vector3(44, 0, -10))
		_rotate_bone(sk_b, "LowerArm.R", Vector3(60, 0, 0))
		_rotate_bone(sk_b, "UpperLeg.L", Vector3(-32, 0, 0))
		_rotate_bone(sk_b, "LowerLeg.L", Vector3(-42, 0, 0))
		_rotate_bone(sk_b, "UpperLeg.R", Vector3(36, 0, 0))
		_rotate_bone(sk_b, "LowerLeg.R", Vector3(-24, 0, 0))
		_rotate_bone(sk_b, "MantleBack", Vector3(-28, 0, 0))

	camera.position = Vector3(0.0, 0.90, 4.0)
	camera.size = 2.04
	for _f in range(6):
		await process_frame
	path = "/data/concepts/scoundrel/r2_rig_pose.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	quit()

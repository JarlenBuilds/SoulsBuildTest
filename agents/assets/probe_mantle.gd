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
	env.ambient_light_energy = 0.40

	var camera := Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.10
	root.add_child(camera)
	camera.position = Vector3(0, 0.93, 4.0)

	# Key + rim lights (tight directional shadow range so hood casts crisp real 3D shadow on upper face)
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-44, 28, 0)
	key.light_energy = 1.65
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 12.0
	key.shadow_bias = 0.015

	var rim := DirectionalLight3D.new()
	root.add_child(rim)
	rim.rotation_degrees = Vector3(-28, -140, 0)
	rim.light_energy = 1.85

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

	# 1. Full 3-view turnaround (front, 3/4 side, back)
	var path := "/data/concepts/scoundrel/r4_mantle.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	# 2. Hood + head close-up (3 views: Front, 3/4 Left, 3/4 Right-Profile to prove true 3D interior depth)
	models[2].visible = true
	models[0].position = Vector3(-0.44, 0.0, 0.0)
	models[0].rotation_degrees.y = 180.0
	models[1].position = Vector3(0.00, 0.0, 0.0)
	models[1].rotation_degrees.y = 148.0
	models[2].position = Vector3(0.44, 0.0, 0.0)
	models[2].rotation_degrees.y = 214.0
	camera.position = Vector3(0.0, 1.62, 4.0)
	camera.size = 0.64
	for _f in range(5):
		await process_frame
	path = "/data/concepts/scoundrel/r4_hood.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	# 3. Close-up of wrist bands (left) + boots (right) to confirm zero clipping preserved
	models[2].visible = false
	models[0].position = Vector3(-0.36, -0.05, 0.0)
	models[0].rotation_degrees.y = 152.0
	models[1].position = Vector3(0.36, 0.68, 0.0)
	models[1].rotation_degrees.y = 138.0
	camera.position = Vector3(0.0, 0.90, 4.0)
	camera.size = 0.68
	for _f in range(5):
		await process_frame
	path = "/data/concepts/scoundrel/r4_details.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	# 4. Posed Skeleton3D verification: 3 fluid dynamic poses
	#    Left: Combat Guard | Center: Mid-Stride Sprint (side-3/4) | Right: Crouched Stalker
	models[2].visible = true
	models[0].position = Vector3(-1.12, 0.0, 0.0)
	models[0].rotation_degrees.y = 155.0
	models[1].position = Vector3(0.0, 0.0, 0.0)
	models[1].rotation_degrees.y = 104.0
	models[2].position = Vector3(1.12, -0.10, 0.0)
	models[2].rotation_degrees.y = 142.0

	# Pose A: Combat Guard (balanced athletic stance, chest twist, soft mantle drape)
	var sk_a := _find_skeleton(models[0])
	if sk_a != null:
		_rotate_bone(sk_a, "Hips", Vector3(4, -10, 0))
		_rotate_bone(sk_a, "Spine", Vector3(8, 6, 0))
		_rotate_bone(sk_a, "Spine1", Vector3(6, 8, 0))
		_rotate_bone(sk_a, "Chest", Vector3(4, 10, 0))
		_rotate_bone(sk_a, "Neck", Vector3(-6, -8, 0))
		_rotate_bone(sk_a, "Head", Vector3(-6, -10, 0))
		_rotate_bone(sk_a, "Shoulder.L", Vector3(8, 0, 8))
		_rotate_bone(sk_a, "UpperArm.L", Vector3(36, 0, 14))
		_rotate_bone(sk_a, "LowerArm.L", Vector3(58, 0, -10))
		_rotate_bone(sk_a, "Shoulder.R", Vector3(-6, 0, -6))
		_rotate_bone(sk_a, "UpperArm.R", Vector3(-22, 0, -12))
		_rotate_bone(sk_a, "LowerArm.R", Vector3(46, 0, 8))
		_rotate_bone(sk_a, "UpperLeg.L", Vector3(24, 0, 5))
		_rotate_bone(sk_a, "LowerLeg.L", Vector3(-28, 0, 0))
		_rotate_bone(sk_a, "Foot.L", Vector3(8, 0, 0))
		_rotate_bone(sk_a, "UpperLeg.R", Vector3(-18, 0, -5))
		_rotate_bone(sk_a, "LowerLeg.R", Vector3(-16, 0, 0))
		_rotate_bone(sk_a, "Foot.R", Vector3(14, 0, 0))
		_rotate_bone(sk_a, "MantleBack1", Vector3(-14, 0, 0))
		_rotate_bone(sk_a, "MantleBack2", Vector3(-16, 0, 0))
		_rotate_bone(sk_a, "MantleSide.L", Vector3(12, 0, 10))
		_rotate_bone(sk_a, "MantleSide.R", Vector3(-10, 0, -8))

	# Pose B: Mid-Stride Sprint (hip/chest counter-rotation, full leg stride, S-curve billowing mantle)
	var sk_b := _find_skeleton(models[1])
	if sk_b != null:
		_rotate_bone(sk_b, "Hips", Vector3(8, 16, 0))
		_rotate_bone(sk_b, "Spine", Vector3(10, -8, 0))
		_rotate_bone(sk_b, "Spine1", Vector3(8, -10, 0))
		_rotate_bone(sk_b, "Chest", Vector3(6, -12, 0))
		_rotate_bone(sk_b, "Neck", Vector3(-12, 8, 0))
		_rotate_bone(sk_b, "Head", Vector3(-10, 8, 0))
		_rotate_bone(sk_b, "Shoulder.L", Vector3(-10, 0, 6))
		_rotate_bone(sk_b, "UpperArm.L", Vector3(-38, 0, 8))
		_rotate_bone(sk_b, "LowerArm.L", Vector3(52, 0, 0))
		_rotate_bone(sk_b, "Shoulder.R", Vector3(12, 0, -6))
		_rotate_bone(sk_b, "UpperArm.R", Vector3(46, 0, -8))
		_rotate_bone(sk_b, "LowerArm.R", Vector3(72, 0, 0))
		_rotate_bone(sk_b, "UpperLeg.L", Vector3(42, 0, 3))
		_rotate_bone(sk_b, "LowerLeg.L", Vector3(-48, 0, 0))
		_rotate_bone(sk_b, "Foot.L", Vector3(12, 0, 0))
		_rotate_bone(sk_b, "UpperLeg.R", Vector3(-36, 0, -3))
		_rotate_bone(sk_b, "LowerLeg.R", Vector3(-38, 0, 0))
		_rotate_bone(sk_b, "Foot.R", Vector3(-22, 0, 0))
		_rotate_bone(sk_b, "Toes.R", Vector3(28, 0, 0))
		_rotate_bone(sk_b, "MantleBack1", Vector3(-26, 0, 0))
		_rotate_bone(sk_b, "MantleBack2", Vector3(-28, 0, 0))
		_rotate_bone(sk_b, "MantleSide.L", Vector3(-22, 0, 12))
		_rotate_bone(sk_b, "MantleSide.R", Vector3(-14, 0, -10))
		_rotate_bone(sk_b, "MantleFront", Vector3(14, 0, 0))

	# Pose C: Crouched Stalker / Dodge (deep knee/hip bend, hunched spine, sweeping cloak)
	var sk_c := _find_skeleton(models[2])
	if sk_c != null:
		_rotate_bone(sk_c, "Hips", Vector3(14, 8, 0))
		_rotate_bone(sk_c, "Spine", Vector3(14, -4, 0))
		_rotate_bone(sk_c, "Spine1", Vector3(12, -4, 0))
		_rotate_bone(sk_c, "Chest", Vector3(8, -6, 0))
		_rotate_bone(sk_c, "Neck", Vector3(-18, 6, 0))
		_rotate_bone(sk_c, "Head", Vector3(-16, 8, 0))
		_rotate_bone(sk_c, "Shoulder.L", Vector3(10, 0, 10))
		_rotate_bone(sk_c, "UpperArm.L", Vector3(28, 0, 18))
		_rotate_bone(sk_c, "LowerArm.L", Vector3(68, 0, -12))
		_rotate_bone(sk_c, "Shoulder.R", Vector3(-8, 0, -10))
		_rotate_bone(sk_c, "UpperArm.R", Vector3(-26, 0, -18))
		_rotate_bone(sk_c, "LowerArm.R", Vector3(50, 0, 10))
		_rotate_bone(sk_c, "UpperLeg.L", Vector3(52, 0, 8))
		_rotate_bone(sk_c, "LowerLeg.L", Vector3(-68, 0, 0))
		_rotate_bone(sk_c, "Foot.L", Vector3(18, 0, 0))
		_rotate_bone(sk_c, "UpperLeg.R", Vector3(24, 0, -8))
		_rotate_bone(sk_c, "LowerLeg.R", Vector3(-56, 0, 0))
		_rotate_bone(sk_c, "Foot.R", Vector3(24, 0, 0))
		_rotate_bone(sk_c, "MantleBack1", Vector3(-18, 0, 0))
		_rotate_bone(sk_c, "MantleBack2", Vector3(-22, 0, 0))
		_rotate_bone(sk_c, "MantleSide.L", Vector3(-10, 0, 14))
		_rotate_bone(sk_c, "MantleSide.R", Vector3(-12, 0, -14))
		_rotate_bone(sk_c, "MantleFront", Vector3(18, 0, 0))

	camera.position = Vector3(0.0, 0.90, 4.0)
	camera.size = 2.08
	for _f in range(6):
		await process_frame
	path = "/data/concepts/scoundrel/r4_rig_pose.png"
	print(path, " save: ", root.get_texture().get_image().save_png(path))

	quit()

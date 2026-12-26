extends SceneTree

func _initialize() -> void:
	call_deferred("review")

func review() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var forest = load("res://scripts/forest_map.gd").new()
	forest._build_environment()
	for child in forest.get_children():
		child.reparent(world,false)
	forest.free()
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(110,130)
	floor_mesh.position.x = 110
	var moss := ShaderMaterial.new()
	moss.shader = load("res://shaders/terrain_moss_underlay.gdshader")
	floor_mesh.material_override = moss
	world.add_child(floor_mesh)
	var camera := Camera3D.new()
	world.add_child(camera)
	var kit := preload("res://agents/assets/forest_obstacles.gd").new()
	var index := 0
	for kind in ["E","F","D","G"]:
		for variant in [11,28] if kind != "D" else [11,27]:
			var obj := kit.build(kind,variant)
			world.add_child(obj)
			obj.position = Vector3(100+index*12+(0 if variant==11 else 5),0,0)
			print(kind,variant," ",obj.get_node("Brush").mesh.get_aabb()," bodies ",obj.get_child_count()-1)
		index += 1
	await physics_frame
	await physics_frame
	for x in [100.0,101.65,109.51,114.5,124.0,136.0]:
		var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,0.55,2),Vector3(x,0.55,-2),33))
		print(x," blocked=",not hit.is_empty())
	for shot in [["near",108.5,9,75],["far",108.5,40,75],["wood",132.5,9,75],["detail",110,6,52],["holly",102.5,7,54],["bracken",138.5,6,56]]:
		camera.fov = shot[3]
		camera.position = Vector3(shot[1],1.65,shot[2])
		camera.look_at(Vector3(shot[1],1.08,0))
		for tick in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		print(shot[0]," save=",root.get_texture().get_image().save_png("/data/concepts/vegetation/amend_"+shot[0]+".png"))
	quit()

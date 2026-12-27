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
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(180,180)
	var moss := ShaderMaterial.new()
	moss.shader = load("res://shaders/terrain_moss_underlay.gdshader")
	ground.material_override = moss
	world.add_child(ground)
	var camera := Camera3D.new()
	world.add_child(camera)
	var kit := preload("res://agents/assets/forest_trees.gd").new()
	var prototypes := []
	for spec in [["A",13,-26],["B",27,0],["C",19,25],["A",28,-38]]:
		var tree := kit.build(spec[0],spec[1])
		world.add_child(tree)
		tree.position.x = spec[2]
		prototypes.append(tree)
		var mesh: ArrayMesh = tree.get_node("Tree").mesh
		print(tree.name," bounds ",mesh.get_aabb()," tris ",mesh.surface_get_array_index_len(0)/3)
	await physics_frame
	await physics_frame
	for tree in prototypes:
		for offset in [0,3]:
			var center: Vector3 = tree.position+Vector3(offset,1,0)
			var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.BACK*4,center+Vector3.FORWARD*4,33))
			print(tree.name," offset ",offset," blocked=",not hit.is_empty())
			if hit.is_empty() != (offset==3):
				quit(1)
				return
	var folder := "/data/concepts/vegetation/"
	DirAccess.make_dir_recursive_absolute(folder)
	for shot in [["array",-5,18,60,18,44],["snag",26,6,35,14,50],["lane",0,1.65,14,5,65],["roots",0,1.65,9,1.8,56]]:
		if shot[0]=="array":
			var env := world.get_world_3d().environment
			var original := env.duplicate()
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color('91a6aa')
			env.ambient_light_color = Color('c3ced0')
			env.fog_enabled = false
			camera.position = Vector3(-5,18,60)
			camera.fov = 44
			camera.look_at(Vector3(-5,18,0))
			await RenderingServer.frame_post_draw
			print("study save=",root.get_texture().get_image().save_png(folder+"trees_study.png"))
			for child in world.get_children():
				if child is WorldEnvironment:
					child.environment = original
		if shot[0]=="lane":
			var idx := 0
			for pos in [Vector2(-5,5),Vector2(7,1),Vector2(-9,-4),Vector2(-4,-10),Vector2(6,-15),Vector2(14,-20),Vector2(-13,-24),Vector2(3,-36),Vector2(-7,-45)]:
				var copy: Node3D = prototypes[[0,3,1,3,0,1,0,2,3][idx]].duplicate()
				copy.position = Vector3(pos.x,0,pos.y)
				copy.rotation.y = idx*1.71
				world.add_child(copy)
				idx += 1
			prototypes[1].position.x = 18
		camera.fov = shot[5]
		camera.position = Vector3(shot[1],shot[2],shot[3])
		camera.look_at(Vector3(shot[1] if shot[0]!="roots" else -5,shot[4],5 if shot[0]=="roots" else 0))
		for tick in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		print(shot[0]," save=",root.get_texture().get_image().save_png(folder+"trees_"+shot[0]+".png"))
	quit()

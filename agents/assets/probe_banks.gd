extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var forest = load("res://scripts/forest_map.gd").new()
	root.add_child(forest)
	var cam := Camera3D.new()
	root.add_child(cam)
	await physics_frame
	await physics_frame
	var count := 0
	var high := 0.0
	for x in [70, 92, 114, 130, 151, 179, 205]:
		for z in range(-64,65,2):
			var p := Vector3(x, 0, z)
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.5,p-Vector3.UP*0.5,32)
			var hit := cam.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit and hit.collider.get_child(0) is CollisionShape3D and hit.collider.get_child(0).shape is ConcavePolygonShape3D:
				count += 1
				high = maxf(high,hit.position.y)
	print("Moss hits in populated map: ",count," highest: ", high)
	if DisplayServer.get_name() != "headless":
		var folder := "/data/concepts/terrain/variance/"
		DirAccess.make_dir_recursive_absolute(folder)
		for x in [74, 112, 142]:
			cam.position = Vector3(x, 2.1, forest.road_z(x))
			cam.look_at(Vector3(x+6,0,forest.road_z(x+6)))
			for varied in [false, true]:
				for mesh in forest.find_children("*", "MeshInstance3D", true, false):
					var mat := mesh.material_override as ShaderMaterial
					if mat and mat.shader == preload("res://shaders/terrain_moss_underlay.gdshader"):
						mat.set_shader_parameter("forest_detail", varied)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var path := folder + ("after_" if varied else "before_") + str(x) + ".png"
				if root.get_texture().get_image().save_png(path) != OK:
					quit(1)
					return
	quit(0 if count > 380 else 1)

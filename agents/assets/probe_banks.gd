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
		for x in [74, 112, 142]:
			cam.position = Vector3(x, 2.1, forest.road_z(x))
			cam.look_at(Vector3(x+6,0,forest.road_z(x+6)))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/data/concepts/terrain/bank_%d.png" % x)
	quit(0 if count > 380 else 1)

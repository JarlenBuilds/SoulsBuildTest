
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
	for i in 40:
		await process_frame
	var player: Node3D = scene.get("player")
	var tear: Node3D = null
	for t in get_nodes_in_group("tears"):
		if t.get("destination_name") == "Testing_arena":
			tear = t
	player.global_position = tear.global_position + Vector3(0, 0, 4.0)
	player.velocity = Vector3.ZERO
	player.look_at(tear.global_position, Vector3.UP)
	player.rotation.x = 0.0
	# Hide the ember particles to identify the white blobs.
	var parts: Node = null
	for c in tear.get_children():
		if c.get_class() == "CPUParticles3D":
			parts = c
	if parts != null:
		parts.visible = false
		await _shot("tear_noparts")
		parts.visible = true
	await _shot("tear")
	# Hide suspects one at a time and reshoot.
	var forest: Node = scene.find_child("ForestMap", true, false)
	if forest != null:
		forest.visible = false
		await _shot("tear_noforest")
		forest.visible = true
	var corridor: Node = scene.find_child("CorridorMap", true, false)
	if corridor != null:
		corridor.visible = false
		await _shot("tear_nocorridor")
		corridor.visible = true
	print("PROBE done")
	quit()

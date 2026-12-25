## Probe: capture the CURRENT in-game UI surfaces (title, creator,
## inventory, HUD) so the concept round starts from what exists.
## TEMP harness — delete after the concept round.
extends SceneTree

func _init() -> void:
	_run()

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("/tmp/ui_cur_" + name + ".png")
	print("SHOT ", name)

func _run() -> void:
	await process_frame
	var packed: PackedScene = load("res://scenes/test_arena.tscn")
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await process_frame
	var title: Node = null
	for c in scene.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).contains("title_screen"):
			title = c
	if title == null:
		title = scene.find_child("TitleScreen*", true, false)
	# 1. Title screen as booted.
	await _shot("title")
	# 2. Character creator: flip visibility + fill stats like the flow does.
	title._title_root.visible = false
	title._fill_stats()
	title._creator_root.visible = true
	await _shot("creator")
	# 3. Settings.
	title._creator_root.visible = false
	title._settings_root.visible = true
	await _shot("settings")
	title._settings_root.visible = false
	# 4. In-game: HUD, then inventory open.
	title._begin_play()
	for i in 15:
		await process_frame
	await _shot("hud")
	var inv: Node = null
	for c in scene.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).contains("inventory"):
			inv = c
	if inv != null:
		inv.open(scene.player)
		for i in 5:
			await process_frame
		await _shot("inventory")
	print("UI probe done")
	quit()

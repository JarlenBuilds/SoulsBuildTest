## Probe: capture the REAL in-game UI after the A4 + A3-border + fonts pass
## (title, orrery rotation re-shot, creator, settings, in-game pause menu,
## HUD, inventory). TEMP harness for the Dec 25 QUEUE-item-2 delivery.
extends SceneTree

const OUT := "/data/godot-project/agents/asset-agent/concepts/ui/final/"

func _init() -> void:
	_run()

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)

func _find(scene: Node, needle: String) -> Node:
	for c in scene.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).contains(needle):
			return c
	return scene.find_child("*", true, false) if false else null

func _run() -> void:
	await process_frame
	var packed: PackedScene = load("res://scenes/test_arena.tscn")
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await process_frame
	var title: Node = null
	var inv: Node = null
	var opts: Node = null
	for c in scene.get_children():
		var p := str(c.get_script().resource_path) if c.get_script() != null else ""
		if p.contains("title_screen"):
			title = c
		if p.contains("inventory"):
			inv = c
		if p.contains("options_menu"):
			opts = c
	# 1. Title screen as booted (A4 void astrolabe + fonts).
	await _shot("final_title")
	# 2. Same screen ~2s later: proves the orrery rings rotate (TIME-driven).
	for i in 120:
		await process_frame
	await _shot("final_title_rotate")
	# 3. Character creator with the gilt frame.
	title._title_root.visible = false
	title._fill_stats()
	title._creator_root.visible = true
	await _shot("final_creator")
	# 4. Settings with the gilt frame.
	title._creator_root.visible = false
	title._settings_root.visible = true
	await _shot("final_settings")
	title._settings_root.visible = false
	# 5. In-game: HUD (fonts applied, otherwise as-shipped).
	title._begin_play()
	for i in 15:
		await process_frame
	await _shot("final_hud")
	# 6. Pause (ESC options) menu with the gilt frame.
	opts.open()
	for i in 5:
		await process_frame
	await _shot("final_pause")
	opts.close()
	# 7. Inventory with the gilt frame.
	inv.open(scene.player)
	for i in 5:
		await process_frame
	await _shot("final_inventory")
	print("FINAL UI probe done")
	quit()

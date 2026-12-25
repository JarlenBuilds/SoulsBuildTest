## Probe: capture the creator text/padding fix + the astrolabe gauge
## restyle (full + partially-drained states). TEMP harness for the
## Dec 25 QUEUE-item-2 round-3 delivery.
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
		var p := str(c.get_script().resource_path) if c.get_script() != null else ""
		if p.contains("title_screen"):
			title = c
	# 1. Character creator with the larger text + padded panels.
	title._title_root.visible = false
	title._fill_stats()
	title._creator_root.visible = true
	await _shot("r3_creator")
	title._creator_root.visible = false
	# 2. In-game HUD with the astrolabe gauge, full resources.
	title._begin_play()
	for i in 15:
		await process_frame
	await _shot("r3_hud_full")
	# 3. Partially drained gauge (mid-fight look) — drive the shader
	# uniforms directly; the live signal wiring is unchanged.
	var g: ColorRect = scene.get_node("HUD/Gauge")
	g.material.set_shader_parameter("health_fill", 0.55)
	g.material.set_shader_parameter("stam_fill", 0.45)
	g.material.set_shader_parameter("bar_count", 4.0)
	g.material.set_shader_parameter("glow_count", 1.0)
	g.material.set_shader_parameter("fill0", 0.3)
	g.material.set_shader_parameter("fill1", 0.75)
	g.material.set_shader_parameter("fill2", 1.0)
	g.material.set_shader_parameter("fill3", 0.1)
	for i in 30:
		await process_frame
	await _shot("r3_hud_drained")
	print("R3 probe done")
	quit()

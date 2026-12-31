extends SceneTree

# Godot 4.8 Xvfb/llvmpipe capture probe for Item 7B — The Apprentice concept boards.
# Usage:
#   DISPLAY=:99 /data/.hermes/cache/scratch/Godot_v4.8-stable_linux.x86_64 \
#     --display-driver x11 --rendering-driver opengl3 \
#     --path /data/godot-project --resolution 1600x900 \
#     --script res://agents/assets/probe_apprentice_concepts.gd

const OUT_DIR := "/data/concepts/apprentice"
const PAIRS := [
	["source.png", "studies.png"],
	["details.png", "details_view.png"],
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600, 900)

	var rect := TextureRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(rect)

	for pair: Array in PAIRS:
		var src_path: String = "%s/%s" % [OUT_DIR, pair[0]]
		var dst_path: String = "%s/%s" % [OUT_DIR, pair[1]]
		var img := Image.load_from_file(src_path)
		if img == null or img.is_empty():
			push_error("Failed to load concept image: %s" % src_path)
			quit(1)
			return
		rect.texture = ImageTexture.create_from_image(img)
		await process_frame
		await process_frame
		var cap := root.get_texture().get_image()
		var err := cap.save_png(dst_path)
		if err != OK:
			push_error("Failed to save capture: %s (err=%d)" % [dst_path, err])
			quit(1)
			return
		print("Captured %s (%dx%d)" % [dst_path, cap.get_width(), cap.get_height()])

	quit(0)

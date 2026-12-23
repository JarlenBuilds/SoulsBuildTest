## CameraProbe — invisible detection volume mounted on the third-person
## camera. Masks ONLY the Environment_Solid layer (layer 6), which is set
## exclusively on static environment geometry (terrain, walls) — never on
## enemies, the player, or pickups. Layer is 0, so nothing in the world
## can collide with or otherwise interact with the probe itself.
##
## Intended use: when the probe overlaps a wall, the camera rig shortens
## its SpringArm3D length to "push" the camera toward the player. The
## overlap tracking is wired now; the rig hookup lands with landscaping.
class_name CameraProbe
extends Area3D

## Overlapping Environment_Solid bodies/areas, keyed by node.
var _overlaps: Dictionary = {}

## True while the camera is brushing any Environment_Solid geometry.
var blocked: bool :
	get:
		return not _overlaps.is_empty()


func _ready() -> void:
	collision_layer = 0
	# Layer 6 only: Environment_Solid (1 << 5 == 32).
	collision_mask = 32
	body_entered.connect(_on_entered)
	body_exited.connect(_on_exited)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _on_entered(body: Node3D) -> void:
	_overlaps[body] = true


func _on_exited(body: Node3D) -> void:
	_overlaps.erase(body)


func _on_area_entered(area: Node3D) -> void:
	_overlaps[area] = true


func _on_area_exited(area: Node3D) -> void:
	_overlaps.erase(area)
